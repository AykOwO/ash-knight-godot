extends StaticBody2D
## Boneco de treino: fica parado, conta os golpes que leva e, de vez em quando, ataca o cavaleiro
## com aviso (laranja). Se for aparado (parry), fica atordoado (azul claro).
## Provisório: os números abaixo vão para um arquivo de dados quando existirem inimigos de verdade.

enum Estado { OCIOSO, AVISO, ATAQUE, ATORDOADO }

const COR_NORMAL := Color(0.45, 0.4, 0.35)
const COR_AVISO := Color(1.0, 0.65, 0.2)
const COR_ATORDOADO := Color(0.5, 0.85, 1.0)
const INTERVALO := 2.5
const TEMPO_AVISO := 0.6
const TEMPO_ATIVO := 0.15
const TEMPO_ATORDOADO := 1.5
const DANO := 1

var estado := Estado.OCIOSO
var acertos := 0

var _acertados: Array[Area2D] = []
var _ataque_id := 0
var _piscando := false

@onready var corpo: ColorRect = $Corpo
@onready var rotulo: Label = $Rotulo
@onready var ataque: Area2D = $Ataque
@onready var ataque_visual: ColorRect = $Ataque/Visual


func _ready() -> void:
	$Hurtbox.atingido.connect(_ao_ser_atingido)
	ataque.area_entered.connect(_ao_ataque_acertar)
	_ciclo()


func _ciclo() -> void:
	while true:
		await _esperar(INTERVALO)
		if estado == Estado.OCIOSO:
			await _atacar()


func _atacar() -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	_ataque_id += 1
	var id := _ataque_id
	estado = Estado.AVISO
	_acertados.clear()
	ataque.rotation = (jogador.global_position - global_position).angle()
	_atualizar_cor()
	await _esperar(TEMPO_AVISO)
	if id != _ataque_id:
		return  # foi aparado durante o aviso
	estado = Estado.ATAQUE
	ataque.monitoring = true
	ataque_visual.visible = true
	_atualizar_cor()
	await _esperar(TEMPO_ATIVO)
	if id != _ataque_id:
		return
	ataque.monitoring = false
	ataque_visual.visible = false
	estado = Estado.OCIOSO
	_atualizar_cor()


func _ao_ataque_acertar(area: Area2D) -> void:
	if area in _acertados or not area.has_method("receber_golpe"):
		return
	_acertados.append(area)
	area.receber_golpe(DANO, self)


## Chamado pelo cavaleiro quando faz o parry.
func ser_aparado() -> void:
	_ataque_id += 1  # cancela o ataque em andamento
	ataque.set_deferred("monitoring", false)
	ataque_visual.visible = false
	estado = Estado.ATORDOADO
	rotulo.text = "PARRY!"
	_atualizar_cor()
	await _esperar(TEMPO_ATORDOADO)
	if estado == Estado.ATORDOADO:
		estado = Estado.OCIOSO
		rotulo.text = "Acertos: %d" % acertos
		_atualizar_cor()


func _ao_ser_atingido(dano: int, _origem: Node) -> void:
	acertos += dano
	if estado != Estado.ATORDOADO:
		rotulo.text = "Acertos: %d" % acertos
	_piscando = true
	_atualizar_cor()
	await _esperar(0.1)
	_piscando = false
	_atualizar_cor()


func _atualizar_cor() -> void:
	if _piscando:
		corpo.color = Color.WHITE
		return
	match estado:
		Estado.AVISO:
			corpo.color = COR_AVISO
		Estado.ATORDOADO:
			corpo.color = COR_ATORDOADO
		_:
			corpo.color = COR_NORMAL


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout
