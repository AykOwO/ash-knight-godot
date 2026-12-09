extends CanvasLayer
## HUD: corações (vida), barra de mana, poções, chaves e barra do chefe, com a arte do pixel-hud-free e dos ícones Kyrise.

const LARGURA_BARRA := 320.0
const ICONES := "res://entrega_arte/comum/interface/pixel-hud-free/1x/icons/"
const KYRISE := "res://entrega_arte/ruinas/itens/Kyrise's 16x16 RPG Icon Pack - V1.3/icons/16x16/"
const CHAVE_ICONE := {"ruinas": "key_01d.png", "caverna": "key_01e.png"}

@onready var painel_chefe: Control = $Chefe
@onready var nome_chefe: Label = $Chefe/Nome
@onready var mensagem_label: Label = $Mensagem
@onready var vitoria: Control = $Vitoria

var _jogador: Player
var _chefe: Node  # Chefe ou Dragao: precisa de nome(), engajado(), vida e vida_maxima
var _mensagem_id := 0
var _coracoes: Array[TextureRect] = []
var _barra_mana: Barra
var _barra_chefe: Barra
var _label_magia: Label
var _icone_magia: TextureRect
var _icone_mostrado := ""
var _label_pocoes: Label
var _chaves_box: HBoxContainer
var _chaves_mostradas := ""


func _ready() -> void:
	add_to_group("hud")
	_montar()
	add_child(Pausa.new())
	painel_chefe.visible = false
	mensagem_label.visible = false
	vitoria.visible = false
	await get_tree().process_frame  # espera o jogador entrar no grupo
	_jogador = get_tree().get_first_node_in_group("jogador") as Player
	if _jogador == null:
		return


func _process(_delta: float) -> void:
	if _jogador != null:
		_atualizar()
	if _chefe == null:
		return
	if not is_instance_valid(_chefe) or not _chefe.is_inside_tree() or not _chefe.engajado():
		painel_chefe.visible = false
		_chefe = null
		return
	_barra_chefe.definir(float(_chefe.vida) / float(_chefe.vida_maxima))


## Chamado pelo chefe quando entra em combate.
func mostrar_chefe(chefe: Node) -> void:
	_chefe = chefe
	nome_chefe.text = chefe.nome()
	painel_chefe.visible = true


## Chamado pelo mundo ao trocar de sala: a barra do chefe fica para trás.
func esconder_chefe() -> void:
	_chefe = null
	painel_chefe.visible = false


func mostrar_vitoria() -> void:
	vitoria.visible = true


func _unhandled_input(evento: InputEvent) -> void:
	if vitoria.visible and evento.is_action_pressed("confirmar"):
		get_tree().change_scene_to_file("res://stages/titulo/creditos.tscn")


func mensagem(texto_novo: String, segundos := 2.5) -> void:
	_mensagem_id += 1
	var id := _mensagem_id
	mensagem_label.text = texto_novo
	mensagem_label.visible = true
	await get_tree().create_timer(segundos).timeout
	if id == _mensagem_id:
		mensagem_label.visible = false


func _montar() -> void:
	var caixa := VBoxContainer.new()
	caixa.position = Vector2(6, 6)
	caixa.add_theme_constant_override("separation", 3)
	add_child(caixa)
	var linha_vida := HBoxContainer.new()
	linha_vida.add_theme_constant_override("separation", 0)
	caixa.add_child(linha_vida)
	for i in 8:  # até 8 corações (16 de vida); os que não existem ficam escondidos
		var c := TextureRect.new()
		c.custom_minimum_size = Vector2(16, 16)
		linha_vida.add_child(c)
		_coracoes.append(c)
	var linha_mana := HBoxContainer.new()
	linha_mana.add_theme_constant_override("separation", 4)
	caixa.add_child(linha_mana)
	_barra_mana = Barra.new()
	linha_mana.add_child(_barra_mana)
	_barra_mana.configurar("mana", 64)
	_icone_magia = TextureRect.new()
	_icone_magia.custom_minimum_size = Vector2(24, 24)
	_icone_magia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icone_magia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icone_magia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	linha_mana.add_child(_icone_magia)
	_label_magia = Label.new()
	linha_mana.add_child(_label_magia)
	var linha_pocao := HBoxContainer.new()
	linha_pocao.add_theme_constant_override("separation", 2)
	caixa.add_child(linha_pocao)
	var icone := TextureRect.new()
	icone.texture = load(KYRISE + "potion_02a.png")
	linha_pocao.add_child(icone)
	_label_pocoes = Label.new()
	linha_pocao.add_child(_label_pocoes)
	_chaves_box = HBoxContainer.new()
	_chaves_box.position = Vector2(440, 6)
	add_child(_chaves_box)
	_barra_chefe = Barra.new()
	_barra_chefe.position = Vector2(80, 246)
	painel_chefe.add_child(_barra_chefe)
	_barra_chefe.configurar("health", LARGURA_BARRA)


func _atualizar() -> void:
	var meio := int(ceil(_jogador.vida_maxima / 2.0))
	for i in _coracoes.size():
		var c := _coracoes[i]
		c.visible = i < meio
		var resto := _jogador.vida - i * 2
		var nome := "heart_full" if resto >= 2 else ("heart_half" if resto == 1 else "heart_empty")
		c.texture = load(ICONES + nome + ".png")
	_barra_mana.definir(float(_jogador.mana) / float(_jogador.mana_maxima))
	_label_magia.text = _jogador.nome_magia_atual()
	var icone := _jogador.icone_magia_atual()
	if icone != _icone_mostrado:
		_icone_mostrado = icone
		_icone_magia.texture = load(icone) if icone != "" else null
		_icone_magia.visible = icone != ""
	_label_pocoes.text = "x%d" % _jogador.pocoes
	var mundo := get_tree().get_first_node_in_group("mundo")
	var chaves: Array = mundo.get("_chaves") if mundo != null and mundo.get("_chaves") != null else []
	var chave_txt := ",".join(PackedStringArray(chaves))
	if chave_txt != _chaves_mostradas:
		_chaves_mostradas = chave_txt
		for f in _chaves_box.get_children():
			f.queue_free()
		for k in chaves:
			var t := TextureRect.new()
			t.texture = load(KYRISE + str(CHAVE_ICONE.get(k, "key_01a.png")))
			_chaves_box.add_child(t)
