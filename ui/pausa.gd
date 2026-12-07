class_name Pausa
extends Control
## Menu de pausa (Esc / Start): Continuar, Controles e Voltar ao título. Pausa a árvore inteira.

var _menu: VBoxContainer
var _controles: Control
var _painel_som: PainelSom


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.75)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var titulo := Label.new()
	titulo.text = "PAUSA"
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 70)
	titulo.size = Vector2(480, 20)
	add_child(titulo)
	_menu = VBoxContainer.new()
	_menu.position = Vector2(170, 110)
	_menu.size = Vector2(140, 80)
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	_botao("Continuar", _fechar)
	_botao("Controles", _ver_controles)
	_botao("Som", _ver_som)
	_botao("Voltar ao título", _ao_titulo)
	_painel_som = PainelSom.new()
	add_child(_painel_som)
	_painel_som.fechado.connect(_voltar_do_controles)
	_controles = ColorRect.new()
	(_controles as ColorRect).color = Color(0.05, 0.03, 0.04, 0.97)
	_controles.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controles.visible = false
	add_child(_controles)
	var texto := Label.new()
	texto.text = "CONTROLES\n\n" + load("res://stages/titulo/titulo.gd").CONTROLES + "\n\n[Esc / B] voltar"
	texto.position = Vector2(30, 20)
	texto.size = Vector2(420, 240)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_controles.add_child(texto)


func _botao(rotulo: String, acao: Callable) -> void:
	var b := Button.new()
	b.text = rotulo
	b.pressed.connect(acao)
	SonsUi.ligar(b)
	_menu.add_child(b)


func _input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pausa"):
		return
	get_viewport().set_input_as_handled()
	if _controles.visible:
		_voltar_do_controles()
	elif visible:
		_fechar()
	elif _pode_abrir():
		_abrir()


## Não abre durante a tela de vitória nem enquanto o jogo já está pausado por outra coisa.
func _pode_abrir() -> bool:
	return not get_tree().paused and not get_tree().get_first_node_in_group("hud").vitoria.visible


func _abrir() -> void:
	visible = true
	get_tree().paused = true
	_menu.get_child(0).grab_focus()


func _fechar() -> void:
	visible = false
	get_tree().paused = false


func _ver_controles() -> void:
	_controles.visible = true
	_menu.visible = false


func _ver_som() -> void:
	_menu.visible = false
	_painel_som.abrir()


func _voltar_do_controles() -> void:
	_controles.visible = false
	_menu.visible = true
	_menu.get_child(0).grab_focus()


func _ao_titulo() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://stages/titulo/titulo.tscn")
