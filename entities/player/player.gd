class_name Player
extends CharacterBody2D
## Cavaleiro: anda, golpeia, rola, defende e faz parry, gastando estamina.
## A cor do corpo mostra a estamina (vermelho cheio, cinza vazio), como no Atari.

signal estamina_mudou(atual: float, maxima: float)
signal vida_mudou(atual: int, maxima: int)
signal pocoes_mudou(quantidade: int)

enum Estado { LIVRE, GOLPE, ROLAGEM, DEFESA, BEBENDO, CONJURANDO }

const ARQUIVO_DADOS := "res://entities/player/data/player.json"
const ARQUIVO_MAGIAS := "res://entities/player/data/magias.json"
const ARQUIVO_ARTE := "res://entities/player/arte/cavaleiro.json"
const PADRAO := {
	"velocidade": 90.0,
	"dano": 1,
	"vida_inicial": 6,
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
	"custo_defender": 12.0,
	"defesa_velocidade_multiplicador": 0.5,
	"defesa_recarga": 0.25,
	"parry_janela": 0.18,
	"parry_estamina_devolvida": 30.0,
	"custo_bloqueio_por_dano": 30.0,
	"invulnerabilidade_apos_dano": 1.0,
	"pocoes_iniciais": 1,
	"pocao_cura": 2,
	"pocao_duracao": 0.9,
	"pocao_velocidade_multiplicador": 0.4,
	"hitstop_acerto": 0.06,
	"hitstop_parry": 0.12,
	"hitstop_dano": 0.1,
	"dano_queda": 1,
	"queda_duracao": 0.45,
	"estamina_faixas": [0.75, 0.5, 0.25],
}
const COR_CHEIA := Color(0.85, 0.2, 0.15)
const COR_VAZIA := Color(0.5, 0.5, 0.5)
const COR_AVISO := Color(1.0, 0.65, 0.2)
const COR_DEFESA := Color(0.6, 0.8, 1.0)
const COR_MAGIA := Color(0.8, 0.5, 1.0)
const COR_ESCUDO := Color(0.6, 0.85, 1.0, 0.8)
const COR_ESCUDO_PARRY := Color(1.0, 0.95, 0.4, 0.95)
## Tons do cavaleiro por faixa de estamina (cheia -> vazia): saturação, brilho, matiz do pano.
const TONS_ESTAMINA := [
	[1.35, 1.1, Vector3(1.0, 1.0, 1.0)],    # vermelho vivo
	[0.9, 0.6, Vector3(0.8, 0.45, 0.85)],  # vinho
	[0.0, 1.2, Vector3(1.0, 1.0, 1.0)],     # cinza claro
	[0.0, 0.55, Vector3(1.0, 1.0, 1.0)],    # cinza escuro
]

var estado := Estado.LIVRE
var direcao_olhando := Vector2.DOWN
var estamina := 0.0
var vida := 0
var vida_maxima := 0
var pocoes := 0
var pocoes_maximas := 0
var mana := 0.0
var mana_maxima := 100.0
var magias_liberadas: Array[String] = []
var magia_atual := 0
var invulneravel := false  # durante a rolagem

var _dados: Dictionary = PADRAO.duplicate()
var _acertados: Array[Area2D] = []
var _atraso_regeneracao := 0.0
var _parry_restante := 0.0
var _recarga_defesa := 0.0
var _inv_dano := 0.0
var _bebida_id := 0
var _magias: Dictionary = {}
var _ordem_magias: Array = []
var _atraso_mana := 0.0
var _mult_conjura := 0.3
var _empurrao := Vector2.ZERO  # rajada de vento de inimigos; some sozinha
var caindo := false  # caiu no abismo das ruínas

@onready var corpo: ColorRect = $Corpo
@onready var barra_estamina: ColorRect = $BarraEstamina
@onready var golpe: Area2D = $Golpe
@onready var golpe_visual: ColorRect = $Golpe/Visual
@onready var escudo: Node2D = $Escudo
@onready var escudo_visual: ColorRect = $Escudo/Visual
var sprite: AnimatedSprite2D  # arte do cavaleiro (sem ela, o quadrado colorido de antes)


func _ready() -> void:
	add_to_group("jogador")
	_carregar_dados()
	_carregar_magias()
	estamina = _n("estamina_maxima")
	vida_maxima = int(_dados["vida_inicial"])
	vida = vida_maxima
	pocoes_maximas = int(_dados["pocoes_iniciais"])
	pocoes = pocoes_maximas
	golpe.area_entered.connect(_ao_golpe_acertar)
	$Hurtbox.atingido.connect(_ao_ser_atingido)
	_criar_sprite()
	_atualizar_visual()


func _physics_process(delta: float) -> void:
	if caindo:
		return
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	_inv_dano = maxf(_inv_dano - delta, 0.0)
	_recarga_defesa = maxf(_recarga_defesa - delta, 0.0)
	match estado:
		Estado.GOLPE:
			# anda durante o golpe, mais devagar; o golpe segue na direção em que começou
			velocity = entrada * _n("velocidade") * _n("golpe_velocidade_multiplicador")
		Estado.CONJURANDO:
			velocity = entrada * _n("velocidade") * _mult_conjura
		Estado.BEBENDO:
			velocity = entrada * _n("velocidade") * _n("pocao_velocidade_multiplicador")
		Estado.DEFESA:
			# anda devagar com o escudo erguido, sem virar (a direção fica a do início da defesa)
			velocity = entrada * _n("velocidade") * _n("defesa_velocidade_multiplicador")
			_parry_restante = maxf(_parry_restante - delta, 0.0)
			if Input.is_action_just_pressed("rolagem") and _gastar(_n("custo_rolagem")):
				_rolar(entrada)
			elif not Input.is_action_pressed("defender"):
				_sair_da_defesa()
		Estado.LIVRE:
			velocity = entrada * _n("velocidade")
			if entrada != Vector2.ZERO:
				direcao_olhando = entrada.normalized()
			if Input.is_action_just_pressed("rolagem") and _gastar(_n("custo_rolagem")):
				_rolar(entrada)
			elif Input.is_action_just_pressed("atacar") and _gastar(_n("custo_golpe")):
				_golpear()
			elif Input.is_action_just_pressed("magia_usar") and _pode_conjurar():
				_conjurar()
			elif Input.is_action_just_pressed("magia_usar") and not magias_liberadas.is_empty():
				Sons.tocar("magia_sem_mana", -4.0)
			elif Input.is_action_just_pressed("pocao") and pocoes > 0 and vida < vida_maxima:
				_beber()
			elif Input.is_action_just_pressed("pocao") and pocoes <= 0:
				Sons.tocar("pocao_vazia", -8.0)
			elif Input.is_action_pressed("defender") and _recarga_defesa <= 0.0 \
					and _gastar(_n("custo_defender")):
				_defender()
			if Input.is_action_just_pressed("magia_trocar"):
				_trocar_magia()
			_regenerar(delta)
	_regenerar_mana(delta)
	velocity += _empurrao
	_empurrao = _empurrao.move_toward(Vector2.ZERO, 700.0 * delta)
	move_and_slide()
	_atualizar_visual()


func _carregar_dados() -> void:
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_DADOS))
	if lido is Dictionary:
		_dados.merge(lido, true)
	else:
		push_warning("Não consegui ler %s; usando valores padrão." % ARQUIVO_DADOS)


func _carregar_magias() -> void:
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_MAGIAS))
	if lido is Dictionary:
		_magias = lido["magias"]
		_ordem_magias = lido["ordem"]
		mana_maxima = float(lido["mana_maxima"])
		mana = mana_maxima
		_dados["mana_regeneracao_por_segundo"] = lido["mana_regeneracao_por_segundo"]
		_dados["mana_atraso_regeneracao"] = lido["mana_atraso_regeneracao"]
	else:
		push_warning("Não consegui ler %s" % ARQUIVO_MAGIAS)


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


# --- golpe -------------------------------------------------------------------

func _golpear() -> void:
	estado = Estado.GOLPE
	_acertados.clear()
	golpe.rotation = direcao_olhando.angle()
	corpo.modulate = COR_AVISO  # aviso: o golpe vem aí
	await _esperar(_n("golpe_preparo"))
	corpo.modulate = Color.WHITE
	Sons.tocar("espada_golpe_ar", -4.0, 0.06)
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
	if not Parede.livre(self, area):
		return  # alvo do outro lado de uma parede
	_acertados.append(area)
	area.receber_golpe(int(_dados["dano"]), self)
	Sons.tocar("espada_acerta_carne", -3.0, 0.08)
	HitStop.aplicar(_n("hitstop_acerto"))


# --- rolagem -----------------------------------------------------------------

func _rolar(entrada: Vector2) -> void:
	_esconder_escudo()
	estado = Estado.ROLAGEM
	invulneravel = true
	if entrada != Vector2.ZERO:
		direcao_olhando = entrada.normalized()
	velocity = direcao_olhando * _n("rolagem_velocidade")
	corpo.modulate = Color(1, 1, 1, 0.45)
	set_collision_mask_value(3, false)  # rola por dentro dos inimigos (camada 3 = inimigo)
	# o inimigo também deixa de colidir com o cavaleiro; sem isso ele era empurrado junto
	var atravessados: Array[PhysicsBody2D] = []
	for c in get_tree().root.find_children("*", "CharacterBody2D", true, false):
		if c != self and (c as CharacterBody2D).collision_layer & 4:
			c.add_collision_exception_with(self)
			atravessados.append(c)
	Sons.tocar("rolagem", -5.0, 0.05)
	await _esperar(_n("rolagem_duracao"))
	velocity = Vector2.ZERO
	set_collision_mask_value(3, true)
	for c in atravessados:
		if is_instance_valid(c):
			c.remove_collision_exception_with(self)
	corpo.modulate = Color.WHITE
	invulneravel = false
	estado = Estado.LIVRE


func rolando() -> bool:
	return estado == Estado.ROLAGEM


# --- queda no abismo (ruínas) ------------------------------------------------

## Pisou no abismo: encolhe como se caísse, volta na última pedra firme e perde vida.
func cair(destino: Vector2) -> void:
	caindo = true
	velocity = Vector2.ZERO
	_empurrao = Vector2.ZERO
	_esconder_escudo()
	estado = Estado.LIVRE
	var t := create_tween()
	t.tween_property(self, "scale", Vector2.ONE * 0.1, _n("queda_duracao"))
	await t.finished
	global_position = destino
	scale = Vector2.ONE
	caindo = false
	_levar_dano(int(_n("dano_queda")))


# --- defesa e parry ----------------------------------------------------------

func _defender() -> void:
	estado = Estado.DEFESA
	_parry_restante = _n("parry_janela")
	escudo.rotation = direcao_olhando.angle()
	escudo.visible = true
	corpo.modulate = COR_DEFESA


func _sair_da_defesa() -> void:
	_esconder_escudo()
	estado = Estado.LIVRE
	_recarga_defesa = _n("defesa_recarga")


func _esconder_escudo() -> void:
	escudo.visible = false
	corpo.modulate = Color.WHITE


func _ao_ser_atingido(dano: int, atacante: Node) -> void:
	if invulneravel or _inv_dano > 0.0:
		return
	var origem := atacante as Node2D
	# zonas de ataque no chão (Dragão) não vêm "de um lado": o escudo vale de qualquer direção
	var sem_direcao: bool = origem != null and origem.get("ignora_direcao") == true
	var da_frente: bool = sem_direcao or (origem != null and
			direcao_olhando.dot((origem.global_position - global_position).normalized()) > 0.0)
	if estado == Estado.DEFESA and da_frente:
		if _parry_restante > 0.0 and atacante.get("parryable") != false:
			_fazer_parry(atacante)
			return
		var custo := _n("custo_bloqueio_por_dano") * dano
		if estamina >= custo:
			estamina -= custo
			_atraso_regeneracao = _n("estamina_atraso_regeneracao")
			_piscar(Color.WHITE)
			Sons.tocar("defender", -3.0, 0.05)
			return
		estamina = 0.0  # guarda quebrada: leva o golpe
	if origem != null and float(origem.get("empurra") if origem.get("empurra") != null else 0.0) > 0.0:
		_empurrao = (global_position - origem.global_position).normalized() * float(origem.get("empurra"))
	_levar_dano(dano)


func _fazer_parry(atacante: Node) -> void:
	estamina = minf(estamina + _n("parry_estamina_devolvida"), _n("estamina_maxima"))
	_piscar(COR_ESCUDO_PARRY)
	Sons.tocar("parry", -2.0)
	HitStop.aplicar(_n("hitstop_parry"))
	if atacante.has_method("ser_aparado"):
		atacante.ser_aparado()


func _piscar(cor: Color) -> void:
	corpo.modulate = cor
	var volta := COR_DEFESA if estado == Estado.DEFESA else Color.WHITE
	create_tween().tween_property(corpo, "modulate", volta, 0.15)


# --- magias ------------------------------------------------------------------

func liberar_magia(id: String) -> void:
	if id in magias_liberadas or not _magias.has(id):
		return
	magias_liberadas.append(id)
	magias_liberadas.sort_custom(func(a: String, b: String): return _ordem_magias.find(a) < _ordem_magias.find(b))
	magia_atual = magias_liberadas.find(id)  # a magia nova já vem selecionada


## Caminho do ícone da magia atual (vazio se não há magia).
func icone_magia_atual() -> String:
	if magias_liberadas.is_empty():
		return ""
	return str(_magias[magias_liberadas[magia_atual]].get("icone", ""))


func nome_magia_atual() -> String:
	if magias_liberadas.is_empty():
		return "nenhuma"
	return str(_magias[magias_liberadas[magia_atual]]["nome"])


func _trocar_magia() -> void:
	if magias_liberadas.size() > 1:
		magia_atual = (magia_atual + 1) % magias_liberadas.size()
		Sons.tocar("magia_trocar", -8.0)


func _pode_conjurar() -> bool:
	if magias_liberadas.is_empty():
		return false
	var dados: Dictionary = _magias[magias_liberadas[magia_atual]]
	# além da mana, a magia pede estamina (1 ponto = 48): sem ela não dá para spammar
	return mana >= float(dados["custo"]) and estamina >= float(dados.get("custo_estamina", 48.0))


func _regenerar_mana(delta: float) -> void:
	if _atraso_mana > 0.0:
		_atraso_mana -= delta
		return
	mana = minf(mana + _n("mana_regeneracao_por_segundo") * delta, mana_maxima)


func _conjurar() -> void:
	var dados: Dictionary = _magias[magias_liberadas[magia_atual]]
	mana -= float(dados["custo"])
	_gastar(float(dados.get("custo_estamina", 48.0)))
	_atraso_mana = _n("mana_atraso_regeneracao")
	estado = Estado.CONJURANDO
	_mult_conjura = float(dados["velocidade_multiplicador"])
	corpo.modulate = COR_MAGIA
	var efeito := Magia.new()
	if dados["seguir"]:
		add_child(efeito)  # o sopro acompanha o cavaleiro
	else:
		get_parent().add_child(efeito)
	efeito.iniciar(dados, global_position, direcao_olhando, self)
	await _esperar(float(dados["conjura"]))
	corpo.modulate = Color.WHITE
	if estado == Estado.CONJURANDO:
		estado = Estado.LIVRE


# --- poção -------------------------------------------------------------------

func _beber() -> void:
	estado = Estado.BEBENDO
	pocoes -= 1
	pocoes_mudou.emit(pocoes)
	_bebida_id += 1
	var id := _bebida_id
	corpo.modulate = Color(0.5, 1.0, 0.5)
	Sons.tocar("pocao_beber", -6.0)
	await _esperar(_n("pocao_duracao"))
	if id != _bebida_id:
		return  # foi interrompida pelo dano
	corpo.modulate = Color.WHITE
	vida = mini(vida + int(_dados["pocao_cura"]), vida_maxima)
	vida_mudou.emit(vida, vida_maxima)
	estado = Estado.LIVRE


# --- dano --------------------------------------------------------------------

func _levar_dano(dano: int) -> void:
	if estado == Estado.BEBENDO:  # dano interrompe a bebida e a poção se perde
		_bebida_id += 1
		corpo.modulate = Color.WHITE
		estado = Estado.LIVRE
	vida = maxi(vida - dano, 0)
	vida_mudou.emit(vida, vida_maxima)
	HitStop.aplicar(_n("hitstop_dano"))
	_inv_dano = _n("invulnerabilidade_apos_dano")
	if vida <= 0:
		_morrer()
	else:
		Sons.tocar("dano_jogador", -3.0, 0.04)


func _morrer() -> void:
	Sons.tocar("morte_jogador", -2.0)
	set_physics_process(false)
	corpo.color = Color.BLACK
	if sprite:
		sprite.play("death")
	await get_tree().create_timer(1.0).timeout
	var mundo := get_tree().get_first_node_in_group("mundo")
	if mundo:
		mundo.reaparecer()  # volta para a última fogueira
	else:
		get_tree().reload_current_scene()  # só nas salas de teste, sem mundo


# --- fogueira ----------------------------------------------------------------

## Cura tudo e cancela qualquer ação em andamento. Usado ao descansar e ao reaparecer.
func restaurar() -> void:
	vida = vida_maxima
	estamina = _n("estamina_maxima")
	mana = mana_maxima
	pocoes = pocoes_maximas
	estado = Estado.LIVRE
	invulneravel = false
	_inv_dano = 0.0
	_parry_restante = 0.0
	_bebida_id += 1
	corpo.modulate = Color.WHITE
	escudo.visible = false
	golpe_visual.visible = false
	golpe.set_deferred("monitoring", false)
	vida_mudou.emit(vida, vida_maxima)
	pocoes_mudou.emit(pocoes)
	set_physics_process(true)
	if sprite:
		sprite.play("idle")


# --- visual ------------------------------------------------------------------

func _atualizar_visual() -> void:
	var fracao := estamina / _n("estamina_maxima")
	corpo.color = COR_VAZIA.lerp(COR_CHEIA, fracao)
	barra_estamina.offset_right = -8.0 + 16.0 * fracao
	escudo_visual.color = COR_ESCUDO_PARRY if _parry_restante > 0.0 else COR_ESCUDO
	modulate.a = 0.4 if _inv_dano > 0.0 and int(_inv_dano * 20.0) % 2 == 0 else 1.0
	_atualizar_sprite()
	estamina_mudou.emit(estamina, _n("estamina_maxima"))


# --- arte ----------------------------------------------------------------------

## O sprite do cavaleiro substitui o quadrado: o quadrado e a faixa do golpe ficam invisíveis
## (continuam lá, com as cores de estado, que passam para o sprite de leve).
## A estamina aparece na cor: vermelho vivo, vinho, cinza claro, cinza escuro.
func _criar_sprite() -> void:
	if not FileAccess.file_exists(ARQUIVO_ARTE):
		return
	sprite = FolhaSprites.criar_sprite(ARQUIVO_ARTE, Vector2(0, 6))
	if sprite == null:
		return
	add_child(sprite)
	move_child(sprite, corpo.get_index() + 1)
	corpo.self_modulate.a = 0.0
	golpe_visual.self_modulate.a = 0.0
	barra_estamina.visible = false  # a estamina aparece na cor do cavaleiro, como no Atari
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://common/arte/cor_estamina.gdshader")
	sprite.material = mat
	sprite.play("idle")


func _atualizar_sprite() -> void:
	if sprite == null:
		return
	var anim := "idle"
	match estado:
		Estado.GOLPE: anim = "attack"
		Estado.ROLAGEM: anim = "roll"
		Estado.DEFESA: anim = "block"
		Estado.CONJURANDO: anim = "cast"
		_: anim = "walk" if velocity.length() > 5.0 else "idle"
	if sprite.animation != anim:
		sprite.play(anim)
	FolhaSprites.virar(sprite, direcao_olhando.x)
	var cor := Color.WHITE.lerp(corpo.modulate, 0.35)
	cor.a = corpo.modulate.a
	sprite.modulate = cor
	var tom: Array = TONS_ESTAMINA[_faixa_estamina()]
	var mat := sprite.material as ShaderMaterial
	mat.set_shader_parameter("saturacao", tom[0])
	mat.set_shader_parameter("brilho", tom[1])
	mat.set_shader_parameter("matiz", tom[2])


## 0 = cheia (vermelho vivo) ... 3 = quase vazia (cinza escuro).
func _faixa_estamina() -> int:
	var fracao := estamina / _n("estamina_maxima")
	var faixas: Array = _dados["estamina_faixas"]
	for i in faixas.size():
		if fracao >= float(faixas[i]):
			return i
	return faixas.size()
