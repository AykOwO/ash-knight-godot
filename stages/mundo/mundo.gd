extends Node
## Mundo: guarda o cavaleiro e o HUD, troca as salas, cuida das fogueiras e do salvamento.
## O mapa está em `salas.json`.

const ARQUIVO := "res://stages/mundo/salas.json"
const TEMPO_FADE := 0.2
const TAMANHO_TELA := Vector2(480, 270)
const ESCURIDAO_PADRAO := Color(0.62, 0.62, 0.72, 1)
## Salas podem trazer, como metadata no nó raiz: "tamanho" (Vector2, sala maior que a tela: a câmera segue),
## "escuridao" (Color) e "luz_jogador" (bool: o cavaleiro carrega uma luz que as paredes bloqueiam).

var _salas: Dictionary = {}
var _inicio: Dictionary = {}
var _sala_atual: Node
var _sala_id := ""
var _ocupado := false
var _retorno: Dictionary = {}  # última fogueira: {"sala": String, "pos": Vector2}
var _chaves: Array[String] = []
var _chefes_derrotados: Array[String] = []

@onready var contenedor: Node = $Sala
@onready var jogador: Player = $Player
@onready var fade: ColorRect = $Transicao/Fade
@onready var escuridao: CanvasModulate = $Escuridao

var _camera: Camera2D
var _lanterna: PointLight2D


func _ready() -> void:
	add_to_group("mundo")
	_criar_camera_e_lanterna()
	Sons.tocar_musica("musica_ambiente")
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not dados is Dictionary:
		push_error("Não consegui ler %s" % ARQUIVO)
		return
	_salas = dados["salas"]
	_inicio = dados["inicio"]
	var salvo := SaveJogo.carregar()
	jogador.pocoes_maximas = int(salvo.get("pocoes_maximas", jogador.pocoes_maximas))
	_chaves.assign(salvo.get("chaves", []))
	_chefes_derrotados.assign(salvo.get("chefes_derrotados", []))
	for id in salvo.get("magias", []):
		jogador.liberar_magia(str(id))
	jogador.restaurar()
	if salvo.has("retorno"):
		var r: Dictionary = salvo["retorno"]
		_retorno = {"sala": str(r["sala"]), "pos": Vector2(float(r["x"]), float(r["y"]))}
		_carregar(_retorno["sala"])
		jogador.global_position = _retorno["pos"]
	else:
		_ir_para_inicio()


## Id da sala atual (ex.: "caverna_1"). Usado para escolher o som dos passos.
func sala_id() -> String:
	return _sala_id


func ir_para(sala: String, entrada: String) -> void:
	if _ocupado or not _salas.has(sala):
		return
	Sons.tocar("porta_trocar_sala", -6.0)
	await _transicao(func():
		_carregar(sala)
		_colocar_na_entrada(entrada))


## Chamado pela fogueira: cura, enche as poções, recarrega a sala (os inimigos voltam) e salva.
func descansar(fogueira: Fogueira) -> void:
	if _ocupado:
		return
	await _transicao(func():
		_retorno = {"sala": _sala_id, "pos": fogueira.ponto_de_retorno()}
		jogador.restaurar()
		_aprender_magia(fogueira.libera_magia)
		_salvar()
		_carregar(_sala_id)
		jogador.global_position = _retorno["pos"])


## Chamado quando o cavaleiro morre: volta para a última fogueira (ou o início).
func reaparecer() -> void:
	_ocupado = false  # a morte vale mesmo no meio de uma troca de sala
	await _transicao(func():
		jogador.restaurar()
		if _retorno.is_empty():
			_ir_para_inicio()
		else:
			_carregar(_retorno["sala"])
			jogador.global_position = _retorno["pos"])


func tem_chaves(lista: PackedStringArray) -> bool:
	for id in lista:
		if not id in _chaves:
			return false
	return true


func coletar_chave(id: String) -> void:
	if not id in _chaves:
		_chaves.append(id)
		_salvar()


func _ao_chefe_morrer(chefe: Node) -> void:
	if chefe.id in _chefes_derrotados:
		return
	_chefes_derrotados.append(chefe.id)
	if chefe.id == "dragao":
		_salvar()
		await get_tree().create_timer(2.5).timeout
		get_tree().call_group("hud", "mostrar_vitoria")
		return
	jogador.pocoes_maximas += 1  # cada minichefe dá mais uma poção
	jogador.pocoes += 1
	jogador.pocoes_mudou.emit(jogador.pocoes)
	get_tree().call_group("hud", "mensagem", "%s derrotado: +1 poção" % chefe.nome())
	_aprender_magia(chefe.magia)
	_soltar_chave(chefe.chave, chefe.global_position)
	_salvar()


func _aprender_magia(id: String) -> void:
	if id == "" or id in jogador.magias_liberadas:
		return
	jogador.liberar_magia(id)
	Sons.tocar("item_pegar", -4.0)
	get_tree().call_group("hud", "mensagem", "Magia aprendida: %s (R troca, E usa)" % jogador.nome_magia_atual())


## Magia recebida ao passar pela porta do Dragão: já fica selecionada, com som e aviso sobre cauterizar.
func conceder_magia(id: String) -> void:
	if id in jogador.magias_liberadas:
		return
	jogador.liberar_magia(id)  # a magia nova já vem selecionada
	Sons.tocar("item_pegar", -2.0)
	Sons.tocar("sopro_fogo_inicio", -3.0)
	get_tree().call_group("hud", "mensagem", "Magia aprendida: %s (já selecionada, E usa)
Cauterize as cabeças cortadas do dragão com o fogo, ou elas renascem!" % jogador.nome_magia_atual(), 6.0)
	_salvar()


func _soltar_chave(id: String, posicao: Vector2) -> void:
	if id == "" or id in _chaves:
		return
	var chave: Chave = load("res://common/mundo/chave.tscn").instantiate()
	chave.id = id
	chave.nome = "Chave: " + id
	chave.position = posicao
	_sala_atual.add_child.call_deferred(chave)


func _preparar_chefes() -> void:
	for no in get_tree().get_nodes_in_group("chefe"):
		if no.id in _chefes_derrotados:
			_soltar_chave(no.chave, no.global_position)  # larga de novo se a chave não foi pega
			no.queue_free()
		else:
			no.morreu.connect(_ao_chefe_morrer)


func _transicao(trocar: Callable) -> void:
	_ocupado = true
	jogador.set_physics_process(false)
	jogador.velocity = Vector2.ZERO
	await _mudar_fade(1.0)
	trocar.call()
	await _mudar_fade(0.0)
	jogador.set_physics_process(true)
	_ocupado = false


func _ir_para_inicio() -> void:
	_carregar(_inicio["sala"])
	_colocar_na_entrada(_inicio["entrada"])


func _carregar(sala: String) -> void:
	get_tree().call_group("hud", "esconder_chefe")
	if _sala_atual:
		contenedor.remove_child(_sala_atual)
		_sala_atual.queue_free()
	_sala_id = sala
	_sala_atual = load(_salas[sala]).instantiate()
	contenedor.add_child(_sala_atual)
	_preparar_chefes()
	_aplicar_ambiente()


func _colocar_na_entrada(entrada: String) -> void:
	var marcador := _sala_atual.get_node_or_null("Entradas/" + entrada) as Node2D
	if marcador:
		jogador.global_position = marcador.global_position
	else:
		push_warning("Sala '%s' não tem a entrada '%s'" % [_sala_id, entrada])


func _salvar() -> void:
	var dados := {
		"pocoes_maximas": jogador.pocoes_maximas,
		"chaves": _chaves,
		"chefes_derrotados": _chefes_derrotados,
		"magias": jogador.magias_liberadas,
	}
	if not _retorno.is_empty():
		dados["retorno"] = {"sala": _retorno["sala"], "x": _retorno["pos"].x, "y": _retorno["pos"].y}
	SaveJogo.gravar(dados)


func _mudar_fade(alvo: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "modulate:a", alvo, TEMPO_FADE)
	await t.finished


func _criar_camera_e_lanterna() -> void:
	_camera = Camera2D.new()
	_camera.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	jogador.add_child(_camera)
	_camera.make_current()
	_lanterna = PointLight2D.new()
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 192
	tex.height = 192
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_lanterna.texture = tex
	_lanterna.color = Color(1.0, 0.85, 0.65)
	_lanterna.energy = 1.1
	_lanterna.shadow_enabled = true
	_lanterna.shadow_filter = Light2D.SHADOW_FILTER_NONE  # sombra dura, combina com pixel art
	_lanterna.enabled = false
	jogador.add_child(_lanterna)


## Ajusta câmera, escuridão e luz do cavaleiro para a sala que acabou de entrar.
func _aplicar_ambiente() -> void:
	var tam: Vector2 = _sala_atual.get_meta("tamanho", TAMANHO_TELA)
	_camera.limit_left = 0
	_camera.limit_top = 0
	_camera.limit_right = int(maxf(tam.x, TAMANHO_TELA.x))
	_camera.limit_bottom = int(maxf(tam.y, TAMANHO_TELA.y))
	escuridao.color = _sala_atual.get_meta("escuridao", ESCURIDAO_PADRAO)
	var escura: bool = _sala_atual.get_meta("luz_jogador", false)
	_lanterna.enabled = escura
	if escura:  # nas salas escuras toda luz respeita as paredes (fogueira, tochas)
		for luz in _sala_atual.find_children("*", "PointLight2D", true, false):
			luz.shadow_enabled = true
