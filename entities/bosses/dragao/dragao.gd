class_name Dragao
extends Node2D
## O Dragão, chefe final: corpo de frente no alto da sala, asas, garras que descem nos golpes e cauda que varre a sala.
## Fase 1: garras e cabeça. Fase 2: a cauda também ataca (e pode ser atingida). Fúria com pouca vida.
## Fase 3: a cabeça é cortada e nascem duas; elas renascem até serem cauterizadas com fogo.
## Os números ficam em `data/dragao.json`. A arte (em `arte/`, gerada por
## entrega_arte/castelo/dragao/gerar_dragao.py) é mostrada em escala 2, bem pixelada.

signal morreu(chefe: Node)

enum Fase { UM, DOIS, TRES }

const ARQUIVO := "res://entities/bosses/dragao/data/dragao.json"
const ARTE := "res://entities/bosses/dragao/arte/"
const ESCALA := Vector2(2.0, 2.0)
const TOM_NORMAL := Color(1, 1, 1)
const TOM_ATORDOADO := Color(0.6, 0.85, 1.35)
const TOM_FURIA := Color(1.35, 0.78, 0.82)

@export var id := "dragao"
@export var chave := ""
@export var magia := ""

var dados: Dictionary = {}
var vida := 0
var vida_maxima := 0
var fase := Fase.UM

var _ativo := false
var _morto := false
var _em_transicao := false
var _atordoado := false
var _piscando := false
var _t := 0.0
var _id_atordoamento := 0
var _id_cauda := 0
var _indice := 0
var _jogador: Node2D
var _pes := Vector2(240, 124)
var _corpo: AnimatedSprite2D
var _asas: Array[AnimatedSprite2D] = []
var _alvo: Hurtbox  ## onde o jogador acerta o Dragão: peito e garras da frente
var _solido: StaticBody2D
var _cauda: CorrenteDragao
var _cauda_hurtbox: Hurtbox
var _cabecas: Array[CabecaDragao] = []


func _ready() -> void:
	add_to_group("chefe")
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not lido is Dictionary:
		push_error("Dragão sem dados válidos: %s" % ARQUIVO)
		return
	dados = lido
	vida_maxima = ModoTeste.vida(int(dados["vida"]))
	vida = vida_maxima
	_pes = _vetor("corpo_pes")
	_montar_corpo()
	_montar_cauda()
	_ciclo()


func _process(delta: float) -> void:
	# a arte não troca de quadro (os quadros da folha não se alinham): respira e bate as asas por código
	_t += delta
	if _corpo == null or _morto:
		return
	_corpo.position.y = _pes.y + sin(_t * 2.0) * 1.5
	for i in _asas.size():
		var lado := -1.0 if i == 0 else 1.0
		_asas[i].rotation = sin(_t * 2.4) * 0.07 * lado
		_asas[i].scale.y = 2.0 * (1.0 + sin(_t * 2.4 + 0.8) * 0.025)


func nome() -> String:
	return str(dados.get("nome", "Dragão"))


## Para o HUD: a barra só aparece enquanto o chefe está em combate.
func engajado() -> bool:
	return _ativo and not _morto


func _vetor(chave_dados: String) -> Vector2:
	var v: Array = dados[chave_dados]
	return Vector2(float(v[0]), float(v[1]))


# --- montagem ----------------------------------------------------------------

func _montar_corpo() -> void:
	for lado in [-1.0, 1.0]:  # asas atrás do corpo; a arte é a asa direita, a esquerda é espelhada
		var asa := FolhaSprites.criar_sprite(ARTE + "dragao_asa.json", _pes + Vector2(34.0 * lado, -24.0))
		asa.scale = Vector2(2.0 * lado, 2.0)
		add_child(asa)
		asa.play("voo")
		_asas.append(asa)
	_corpo = FolhaSprites.criar_sprite(ARTE + "dragao_corpo.json", _pes)
	_corpo.scale = ESCALA
	add_child(_corpo)
	_corpo.play("idle")
	var tam_solido := _vetor("corpo_solido")
	_solido = StaticBody2D.new()
	_solido.collision_layer = 1
	_solido.collision_mask = 0
	var forma := CollisionShape2D.new()
	var ret := RectangleShape2D.new()
	ret.size = tam_solido
	forma.shape = ret
	_solido.add_child(forma)
	_solido.position = _pes - Vector2(0.0, 12.0 + tam_solido.y / 2.0)
	add_child(_solido)
	var tam_alvo := _vetor("corpo_alvo")
	_alvo = Hurtbox.criar(tam_alvo)
	_alvo.position = _pes - Vector2(0.0, tam_alvo.y / 2.0)
	add_child(_alvo)
	_alvo.atingido.connect(func(dano: int, _o: Node): _causar_dano(dano))


func _montar_cauda() -> void:
	_cauda = CorrenteDragao.new()
	_cauda.visible = false
	_cauda.z_index = 4
	_cauda.escala_base = 2.0
	_cauda.escala_ponta = 1.3
	add_child(_cauda)
	_cauda_hurtbox = Hurtbox.criar(Vector2(440.0, float(dados["cauda_hurtbox_altura"])))
	_cauda_hurtbox.monitorable = false
	add_child(_cauda_hurtbox)
	_cauda_hurtbox.atingido.connect(func(dano: int, _o: Node): _causar_dano(dano))


## Cor do corpo: branco ao levar golpe, azulado atordoado, avermelhado na fúria.
func _tom() -> void:
	var cor := TOM_NORMAL
	if _piscando:
		cor = Color(2.2, 2.2, 2.2)
	elif _atordoado:
		cor = TOM_ATORDOADO
	elif _fator_furia() < 1.0:
		cor = TOM_FURIA
	_corpo.modulate = cor
	for asa in _asas:
		asa.modulate = cor


# --- combate -----------------------------------------------------------------

func _causar_dano(dano: int) -> void:
	if _morto or _em_transicao or fase == Fase.TRES:
		return
	if _atordoado:
		dano *= int(dados["multiplicador_dano_atordoado"])
	vida = maxi(vida - dano, 0)
	_piscar()
	if vida <= 0:
		_decapitar()
	elif fase == Fase.UM and float(vida) / float(vida_maxima) <= float(dados["fase2_vida"]):
		fase = Fase.DOIS
		_indice = 0
		get_tree().call_group("hud", "mensagem", "%s está furioso: a cauda ataca!" % nome())


## Parry: o Dragão fica atordoado e leva dano dobrado.
func ser_aparado() -> void:
	if _morto or _em_transicao or fase == Fase.TRES:
		return
	_atordoado = true
	_id_atordoamento += 1
	var id := _id_atordoamento
	_tom()
	await get_tree().create_timer(float(dados["tempo_atordoado"])).timeout
	if id == _id_atordoamento:
		_atordoado = false
		_tom()


func _piscar() -> void:
	_piscando = true
	_tom()
	await get_tree().create_timer(0.1).timeout
	_piscando = false
	_tom()


func _decapitar() -> void:
	_em_transicao = true
	fase = Fase.TRES
	_atordoado = false
	_tom()
	_corpo.play("sem_cabeca")
	Sons.tocar("dragao_cabeca_cortada", -1.0)
	_alvo.set_deferred("monitorable", false)  # agora só as cabeças novas contam
	get_tree().call_group("hud", "mensagem", "A cabeça foi cortada... e duas nascem! Cauterize com fogo.")
	await get_tree().create_timer(1.5).timeout
	if _morto:
		return
	Sons.tocar("dragao_cabeca_nasce", -2.0)
	# os pescoços saem do toco do pescoço cortado, no alto do peito
	var raiz := _pes + Vector2(6.0, -86.0)
	for x in dados["cabecas_posicoes_x"]:
		var cabeca := CabecaDragao.new()
		add_child(cabeca)
		cabeca.iniciar(Vector2(float(x), float(dados["cabecas_y"])), int(dados["cabeca_vida"]),
				float(dados["cabeca_renasce"]), raiz)
		cabeca.cauterizada.connect(_ao_cabeca_cauterizada)
		_cabecas.append(cabeca)
	vida_maxima = _cabecas.size()  # a barra passa a contar cabeças
	vida = vida_maxima
	_indice = 0
	_em_transicao = false


func _ao_cabeca_cauterizada(_cabeca_cauterizada: CabecaDragao) -> void:
	vida = _cabecas.filter(func(c: CabecaDragao): return c.estado != CabecaDragao.Estado.CAUTERIZADA).size()
	if vida <= 0:
		_morrer()


func _morrer() -> void:
	_morto = true
	_corpo.pause()
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.35, 0.3, 0.4, 0.0), 2.5)
	_solido.queue_free()
	Sons.tocar("minichefe_derrotado", 0.0)
	get_tree().call_group("hud", "mensagem", "%s foi derrotado" % nome())
	morreu.emit(self)


# --- ataques -----------------------------------------------------------------

func _ciclo() -> void:
	while _jogador == null:
		await get_tree().physics_frame
		_jogador = get_tree().get_first_node_in_group("jogador") as Node2D
	await get_tree().create_timer(float(dados["intro"])).timeout
	_ativo = true
	Sons.tocar("dragao_rugido", 0.0)
	get_tree().call_group("hud", "mostrar_chefe", self)
	while not _morto:
		if _atordoado or _em_transicao:
			await get_tree().create_timer(0.2).timeout
			continue
		var ciclo: Array = dados["ciclos"][str(int(fase) + 1)]
		var nome_ataque: String = ciclo[_indice % ciclo.size()]
		_indice += 1
		await _executar(nome_ataque)
		await get_tree().create_timer(float(dados["descanso"]) * _fator_furia()).timeout


func _fator_furia() -> float:
	if fase == Fase.DOIS and float(vida) / float(vida_maxima) <= float(dados["furia_vida"]):
		return float(dados["furia_fator"])
	return 1.0


func _executar(nome_ataque: String) -> void:
	var a: Dictionary = dados["ataques"][nome_ataque]
	var aviso := float(a["aviso"]) * _fator_furia()
	var alvo := _jogador.global_position
	var tamanho := Vector2(float(a["tamanho"][0]), float(a["tamanho"][1]))
	_som_do_ataque(nome_ataque, aviso)
	var ativo := float(a["ativo"])
	match nome_ataque:
		"garra_esmaga":
			_zona(alvo, tamanho, aviso, a)
			_garra(alvo, tamanho, aviso, ativo)
		"mordida":
			_zona(alvo, tamanho, aviso, a)
			_morder(alvo, aviso, ativo)
		"garra_esmaga_dupla":
			var lado := -1.0 if alvo.x > 240.0 else 1.0  # o segundo golpe cai do lado com mais espaço
			_zona(alvo, tamanho, aviso, a)
			_zona(alvo + Vector2(70.0 * lado, 0.0), tamanho, aviso, a)
			_garra(alvo, tamanho, aviso, ativo)
			_garra(alvo + Vector2(70.0 * lado, 0.0), tamanho, aviso, ativo)
		"cuspe":
			_zona(Vector2(240.0, alvo.y), tamanho, aviso, a)
		"cuspe_vertical":
			_zona(Vector2(alvo.x, 135.0), tamanho, aviso, a)
		"cauda":
			var y := clampf(alvo.y, 60.0, 210.0)
			_zona(Vector2(240.0, y), tamanho, aviso, a)
			_emergir_cauda(y, aviso, ativo, float(dados["cauda_exposta"]))
		"mordida_dupla":
			_zona(alvo, tamanho, aviso, a)
			_morder(alvo, aviso, ativo)
			await get_tree().create_timer(0.6).timeout
			var alvo2 := _jogador.global_position
			_zona(alvo2, tamanho, aviso, a)
			_morder(alvo2, aviso, ativo)
	await get_tree().create_timer(aviso + float(a["ativo"]) + 0.1).timeout


## Toca o som do ataque na hora em que ele cai (depois do aviso).
func _som_do_ataque(nome_ataque: String, aviso: float) -> void:
	var som := "dragao_garra_chao"
	match nome_ataque:
		"cauda":
			som = "dragao_cauda"
		"mordida", "mordida_dupla":
			som = "magia_mandibula_morde"
		"cuspe", "cuspe_vertical":
			som = "dragao_cuspe"
			Sons.tocar("dragao_cuspe_aviso", -4.0)
	await get_tree().create_timer(aviso).timeout
	if not _morto:
		Sons.tocar(som, -2.0)


func _zona(centro: Vector2, tamanho: Vector2, aviso: float, a: Dictionary) -> void:
	var zona := ZonaDano.new()
	add_child(zona)
	zona.parryable = bool(a.get("parryable", true))
	zona.iniciar(centro, tamanho, aviso, float(a["ativo"]), int(a["dano"]), self)


## A garra desce do alto sobre a zona do golpe e crava no chão quando ele cai.
func _garra(centro: Vector2, tamanho: Vector2, aviso: float, ativo: float) -> void:
	var g := FolhaSprites.criar_sprite(ARTE + "dragao_garra.json", Vector2.ZERO)
	g.scale = ESCALA
	g.z_index = 5
	var anim := "esquerda" if centro.x < _pes.x else "direita"
	g.animation = anim
	var chao := centro + Vector2(0.0, tamanho.y / 2.0)
	g.position = chao + Vector2(0.0, -80.0)
	g.modulate = Color(0.2, 0.15, 0.3, 0.0)  # começa como sombra
	add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate", Color(0.45, 0.4, 0.6, 0.75), aviso * 0.8)
	tw.parallel().tween_property(g, "position", chao + Vector2(0.0, -46.0), aviso)
	tw.tween_property(g, "position", chao, 0.06).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(g, "modulate", Color.WHITE, 0.06)
	tw.tween_callback(g.play.bind(anim))
	tw.tween_interval(ativo + 0.35)
	tw.tween_property(g, "modulate:a", 0.0, 0.3)
	tw.tween_callback(g.queue_free)


## Mordida: na fase 3 a cabeça viva mais perto avança pelo pescoço; antes, o corpo morde e as
## mandíbulas aparecem sobre a zona na hora do golpe.
func _morder(alvo: Vector2, aviso: float, ativo: float) -> void:
	if fase == Fase.TRES:
		var perto: CabecaDragao = null
		for c in _cabecas:
			if c.estado == CabecaDragao.Estado.VIVA and not c.atacando and \
					(perto == null or c.position.distance_to(alvo) < perto.position.distance_to(alvo)):
				perto = c
		if perto:
			perto.atacar(alvo, aviso, ativo)
		return
	get_tree().create_timer(maxf(aviso - 0.2, 0.0)).timeout.connect(_abrir_boca)
	await get_tree().create_timer(aviso).timeout
	if _morto:
		return
	var m := FolhaSprites.criar_sprite(ARTE + "dragao_cabeca.json", alvo + Vector2(0.0, 26.0))
	m.z_index = 5
	m.scale = ESCALA * 0.6
	add_child(m)
	m.play("mordida")
	var tw := m.create_tween()
	tw.tween_property(m, "scale", ESCALA, 0.08)
	tw.tween_interval(ativo + 0.1)
	tw.tween_property(m, "modulate:a", 0.0, 0.2)
	tw.tween_callback(m.queue_free)


## O corpo abre a boca e avança um pouco (bote), depois volta.
func _abrir_boca() -> void:
	if _morto or fase == Fase.TRES:
		return
	_corpo.play("mordida")
	var tw := create_tween()
	tw.tween_property(_corpo, "scale", ESCALA * 1.1, 0.12)
	tw.tween_interval(0.45)
	tw.tween_property(_corpo, "scale", ESCALA, 0.25)
	tw.tween_callback(func():
		if not _morto and fase != Fase.TRES:
			_corpo.play("idle"))


## A cauda sai da parede da direita: a ponta chacoalha no aviso e, no golpe, varre a sala toda.
## Fica estendida (e pode ser atingida) por um tempo e depois recolhe.
func _emergir_cauda(y: float, aviso: float, ativo: float, exposta: float) -> void:
	_id_cauda += 1
	var id := _id_cauda
	_cauda.inicio = Vector2(500.0, y)
	_cauda.fim = Vector2(22.0, y)
	_cauda.controle = Vector2(262.0, y + 16.0)
	_cauda.parte = 0.0
	_cauda.onda = 3.0
	_cauda.visible = true
	var tw := _cauda.create_tween()
	tw.tween_property(_cauda, "parte", 0.16, aviso * 0.4)
	tw.tween_interval(aviso * 0.6)
	tw.tween_property(_cauda, "parte", 1.0, ativo).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if id == _id_cauda:
			_cauda.onda = 1.2
			_cauda_hurtbox.position = Vector2(250.0, y)
			_cauda_hurtbox.monitorable = true)
	tw.tween_interval(exposta)
	tw.tween_callback(func():
		if id == _id_cauda:
			_cauda_hurtbox.monitorable = false)
	tw.tween_property(_cauda, "parte", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		if id == _id_cauda:
			_cauda.visible = false)


func _draw() -> void:  # sombra sob o corpo
	draw_set_transform(_pes + Vector2(0.0, -4.0), 0.0, Vector2(1.0, 0.18))
	draw_circle(Vector2.ZERO, 78.0, Color(0, 0, 0, 0.35))
