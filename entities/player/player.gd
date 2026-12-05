class_name Player
extends CharacterBody2D
## Cavaleiro: anda, golpeia e rola, gastando estamina.
## A cor do corpo mostra a estamina (vermelho cheio, cinza vazio), como no Atari.

signal estamina_mudou(atual: float, maxima: float)

enum Estado { LIVRE, GOLPE, ROLAGEM }

const ARQUIVO_DADOS := "res://entities/player/data/player.json"
const PADRAO := {
	"velocidade": 90.0,
	"dano": 1,
	"estamina_maxima": 144.0,
	"estamina_regeneracao_por_segundo": 40.0,
	"estamina_atraso_regeneracao": 0.5,
	"custo_golpe": 48.0,
	"custo_rolagem": 64.0,
	"golpe_preparo": 0.10,
	"golpe_ativo": 0.12,
	"golpe_recuperacao": 0.25,
	"golpe_velocidade_multiplicador": 0.7,
	"rolagem_duracao": 0.35,
	"rolagem_velocidade": 190.0,
}
const COR_CHEIA := Color(0.85, 0.2, 0.15)
const COR_VAZIA := Color(0.5, 0.5, 0.5)
const COR_AVISO := Color(1.0, 0.65, 0.2)

var estado := Estado.LIVRE
var direcao_olhando := Vector2.DOWN
var estamina := 0.0
var invulneravel := false

var _dados: Dictionary = PADRAO.duplicate()
var _acertados: Array[Area2D] = []
var _atraso_regeneracao := 0.0

@onready var corpo: ColorRect = $Corpo
@onready var barra_estamina: ColorRect = $BarraEstamina
@onready var golpe: Area2D = $Golpe
@onready var golpe_visual: ColorRect = $Golpe/Visual


func _ready() -> void:
	_carregar_dados()
	estamina = _n("estamina_maxima")
	golpe.area_entered.connect(_ao_golpe_acertar)
	_atualizar_visual()


func _physics_process(delta: float) -> void:
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if estado == Estado.GOLPE:
		# pode andar durante o golpe, mais devagar; o golpe continua na direção em que começou
		velocity = entrada * _n("velocidade") * _n("golpe_velocidade_multiplicador")
	elif estado == Estado.LIVRE:
		velocity = entrada * _n("velocidade")
		if entrada != Vector2.ZERO:
			direcao_olhando = entrada.normalized()
		if Input.is_action_just_pressed("rolagem") and _gastar(_n("custo_rolagem")):
			_rolar(entrada)
		elif Input.is_action_just_pressed("atacar") and _gastar(_n("custo_golpe")):
			_golpear()
		_regenerar(delta)
	move_and_slide()
	_atualizar_visual()


func _carregar_dados() -> void:
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DADOS))
	if lido is Dictionary:
		_dados.merge(lido, true)
	else:
		push_warning("Não consegui ler %s; usando valores padrão." % ARQUIVO_DADOS)


func _n(chave: String) -> float:
	return float(_dados[chave])


func _gastar(custo: float) -> bool:
	if estamina < custo:
		return false
	estamina -= custo
	_atraso_regeneracao = _n("estamina_atraso_regeneracao")
	return true


func _regenerar(delta: float) -> void:
	if _atraso_regeneracao > 0.0:
		_atraso_regeneracao -= delta
		return
	estamina = minf(estamina + _n("estamina_regeneracao_por_segundo") * delta, _n("estamina_maxima"))


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, true).timeout


func _golpear() -> void:
	estado = Estado.GOLPE
	_acertados.clear()
	golpe.rotation = direcao_olhando.angle()
	corpo.modulate = COR_AVISO  # aviso: o golpe vem aí
	await _esperar(_n("golpe_preparo"))
	corpo.modulate = Color.WHITE
	golpe.monitoring = true
	golpe_visual.visible = true
	await _esperar(_n("golpe_ativo"))
	golpe.monitoring = false
	golpe_visual.visible = false
	await _esperar(_n("golpe_recuperacao"))
	estado = Estado.LIVRE


func _ao_golpe_acertar(area: Area2D) -> void:
	# um golpe só acerta cada alvo uma vez
	if area in _acertados or not area.has_method("receber_golpe"):
		return
	_acertados.append(area)
	area.receber_golpe(int(_dados["dano"]), self)


func _rolar(entrada: Vector2) -> void:
	estado = Estado.ROLAGEM
	invulneravel = true
	if entrada != Vector2.ZERO:
		direcao_olhando = entrada.normalized()
	velocity = direcao_olhando * _n("rolagem_velocidade")
	corpo.modulate = Color(1, 1, 1, 0.45)
	await _esperar(_n("rolagem_duracao"))
	velocity = Vector2.ZERO
	corpo.modulate = Color.WHITE
	invulneravel = false
	estado = Estado.LIVRE


func _atualizar_visual() -> void:
	var fracao := estamina / _n("estamina_maxima")
	corpo.color = COR_VAZIA.lerp(COR_CHEIA, fracao)
	barra_estamina.offset_right = -8.0 + 16.0 * fracao
	estamina_mudou.emit(estamina, _n("estamina_maxima"))
