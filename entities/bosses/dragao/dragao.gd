class_name Dragao
extends Node2D
## O Dragão Vermelho, chefe final. Só parte dele aparece: cabeça, garras (os ataques no chão) e cauda.
## Fase 1: garras e cabeça. Fase 2: a cauda também ataca (e pode ser atingida). Fúria com pouca vida.
## Fase 3: a cabeça é cortada e nascem duas; elas renascem até serem cauterizadas com fogo.
## Os números ficam em `data/dragao.json`. As partes são retângulos provisórios, montados por código.

signal morreu(chefe: Node)

enum Fase { UM, DOIS, TRES }

const ARQUIVO := "res://entities/bosses/dragao/data/dragao.json"
const COR_CABECA := Color(0.75, 0.12, 0.1)
const COR_ATORDOADO := Color(0.5, 0.85, 1.0)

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
var _id_atordoamento := 0
var _id_cauda := 0
var _indice := 0
var _jogador: Node2D
var _cabeca: Node2D
var _cabeca_visual := ColorRect.new()
var _cauda: Node2D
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
	_montar_cabeca()
	_montar_cauda()
	_ciclo()


func nome() -> String:
	return str(dados.get("nome", "Dragão"))


## Para o HUD: a barra só aparece enquanto o chefe está em combate.
func engajado() -> bool:
	return _ativo and not _morto


# --- montagem ----------------------------------------------------------------

func _montar_cabeca() -> void:
	_cabeca = Node2D.new()
	_cabeca.position = Vector2(240, 56)
	add_child(_cabeca)
	_cabeca_visual.size = Vector2(60, 44)
	_cabeca_visual.position = Vector2(-30, -22)
	_cabeca_visual.color = COR_CABECA
	_cabeca_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cabeca.add_child(_cabeca_visual)
	var hurtbox := Hurtbox.criar(Vector2(64, 48))
	_cabeca.add_child(hurtbox)
	hurtbox.atingido.connect(func(dano: int, _o: Node): _causar_dano(dano))


func _montar_cauda() -> void:
	_cauda = Node2D.new()
	_cauda.visible = false
	add_child(_cauda)
	var visual := ColorRect.new()
	visual.size = Vector2(40, 30)
	visual.position = Vector2(-20, -15)
	visual.color = Color(0.55, 0.08, 0.08)
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cauda.add_child(visual)
	_cauda_hurtbox = Hurtbox.criar(Vector2(44, 34))
	_cauda_hurtbox.monitorable = false
	_cauda.add_child(_cauda_hurtbox)
	_cauda_hurtbox.atingido.connect(func(dano: int, _o: Node): _causar_dano(dano))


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
		get_tree().call_group("hud", "mensagem", "O Dragão está furioso: a cauda ataca!")


## Parry: o Dragão fica atordoado e leva dano dobrado.
func ser_aparado() -> void:
	if _morto or _em_transicao or fase == Fase.TRES:
		return
	_atordoado = true
	_id_atordoamento += 1
	var id := _id_atordoamento
	_cabeca_visual.color = COR_ATORDOADO
	await get_tree().create_timer(float(dados["tempo_atordoado"])).timeout
	if id == _id_atordoamento:
		_atordoado = false
		_cabeca_visual.color = COR_CABECA


func _piscar() -> void:
	_cabeca_visual.color = Color.WHITE
	await get_tree().create_timer(0.1).timeout
	_cabeca_visual.color = COR_ATORDOADO if _atordoado else COR_CABECA


func _decapitar() -> void:
	_em_transicao = true
	fase = Fase.TRES
	_atordoado = false
	_cabeca.visible = false
	Sons.tocar("dragao_cabeca_cortada", -1.0)
	_cabeca.get_child(1).set_deferred("monitorable", false)  # hurtbox da cabeça cortada
	get_tree().call_group("hud", "mensagem", "A cabeça foi cortada... e duas nascem! Cauterize com fogo.")
	await get_tree().create_timer(1.5).timeout
	if _morto:
		return
	Sons.tocar("dragao_cabeca_nasce", -2.0)
	for x in dados["cabecas_posicoes_x"]:
		var cabeca := CabecaDragao.new()
		add_child(cabeca)
		cabeca.iniciar(Vector2(float(x), 60.0), int(dados["cabeca_vida"]), float(dados["cabeca_renasce"]))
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
	Sons.tocar("minichefe_derrotado", 0.0)
	get_tree().call_group("hud", "mensagem", "O Dragão Vermelho foi derrotado")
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
	match nome_ataque:
		"garra_esmaga", "mordida":
			_zona(alvo, tamanho, aviso, a)
		"garra_esmaga_dupla":
			var lado := -1.0 if alvo.x > 240.0 else 1.0  # o segundo golpe cai do lado com mais espaço
			_zona(alvo, tamanho, aviso, a)
			_zona(alvo + Vector2(70.0 * lado, 0.0), tamanho, aviso, a)
		"cuspe":
			_zona(Vector2(240.0, alvo.y), tamanho, aviso, a)
		"cuspe_vertical":
			_zona(Vector2(alvo.x, 135.0), tamanho, aviso, a)
		"cauda":
			var y := clampf(alvo.y, 60.0, 210.0)
			_zona(Vector2(240.0, y), tamanho, aviso, a)
			_emergir_cauda(y, aviso + float(a["ativo"]) + float(dados["cauda_exposta"]))
		"mordida_dupla":
			_zona(alvo, tamanho, aviso, a)
			await get_tree().create_timer(0.6).timeout
			_zona(_jogador.global_position, tamanho, aviso, a)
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
			som = "magia_fogo_jato"
	await get_tree().create_timer(aviso).timeout
	if not _morto:
		Sons.tocar(som, -2.0)


func _zona(centro: Vector2, tamanho: Vector2, aviso: float, a: Dictionary) -> void:
	var zona := ZonaDano.new()
	add_child(zona)
	zona.parryable = bool(a.get("parryable", true))
	zona.iniciar(centro, tamanho, aviso, float(a["ativo"]), int(a["dano"]), self)


func _emergir_cauda(y: float, duracao: float) -> void:
	_id_cauda += 1
	var id := _id_cauda
	_cauda.position = Vector2(452.0, y)
	_cauda.visible = true
	_cauda_hurtbox.monitorable = true
	await get_tree().create_timer(duracao).timeout
	if id == _id_cauda:
		_cauda.visible = false
		_cauda_hurtbox.monitorable = false
