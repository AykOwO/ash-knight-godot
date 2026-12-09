extends Control
## Tela de título: Continuar (se houver save), Novo jogo, Controles, Som, Créditos e Sair. Funciona com teclado, mouse e controle.

const MUNDO := "res://stages/mundo/mundo.tscn"
const CONTROLES := """MOVER: WASD  /  direcional ou analógico
ATACAR: botão esquerdo do mouse  /  X (Quadrado)
DEFENDER E APARAR: botão direito do mouse  /  LB (L1)
ROLAR: Espaço  /  A (Xis)
USAR MAGIA: E  /  RT (R2)
TROCAR MAGIA: R  /  RB (R1)
POÇÃO: Shift  /  Y (Triângulo)
INTERAGIR (fogueira, chave): F  /  B (Bola)
CONFIRMAR: Enter  /  A (Xis)
PAUSA: Esc  /  Start
TELA CHEIA: F11  (ou Alt+Enter)

Ataques e magias saem na direção em que o cavaleiro olha.
Aparar no instante do golpe inimigo atordoa o inimigo."""

var _menu: VBoxContainer
var _painel_controles: Control
var _painel_som: PainelSom


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.04)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var arte := TextureRect.new()  # arte da tela inicial (entrega_arte/titulo/gerar_titulo.py)
	arte.texture = load("res://entrega_arte/titulo/titulo.png")
	arte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arte.set_anchors_preset(Control.PRESET_FULL_RECT)
	arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arte)

	var titulo := Label.new()
	titulo.text = "ASH KNIGHT"
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color(0.95, 0.55, 0.2))
	titulo.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.02))
	titulo.add_theme_constant_override("outline_size", 6)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 50)
	titulo.size = Vector2(480, 40)
	add_child(titulo)

	var sub := Label.new()
	sub.text = "Só teme a escuridão quem não possui luz em si mesmo."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.6)
	sub.position = Vector2(0, 92)
	sub.size = Vector2(480, 12)
	add_child(sub)

	_menu = VBoxContainer.new()
	_menu.position = Vector2(180, 118)
	_menu.size = Vector2(120, 100)
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	var primeiro: Button = null
	if SaveJogo.existe():
		primeiro = _botao("Continuar", _continuar)
	var novo := _botao("Novo jogo", _novo_jogo)
	_botao("Controles", _mostrar_controles)
	_botao("Som", _mostrar_som)
	_botao("Créditos", func(): get_tree().change_scene_to_file("res://stages/titulo/creditos.tscn"))
	_botao("Sair", func(): get_tree().quit())
	(primeiro if primeiro != null else novo).grab_focus()

	_painel_controles = ColorRect.new()
	(_painel_controles as ColorRect).color = Color(0.05, 0.03, 0.04, 0.97)
	_painel_controles.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painel_controles.visible = false
	add_child(_painel_controles)
	var texto := Label.new()
	texto.text = "CONTROLES\n\n" + CONTROLES + "\n\n[Esc / B] voltar"
	texto.position = Vector2(30, 20)
	texto.size = Vector2(420, 240)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_painel_controles.add_child(texto)

	_painel_som = PainelSom.new()
	add_child(_painel_som)
	_painel_som.fechado.connect(func():
		_menu.visible = true
		_menu.get_child(0).grab_focus())
	Sons.tocar_musica("musica_ambiente")


func _botao(rotulo: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = rotulo
	b.pressed.connect(acao)
	SonsUi.ligar(b)
	_menu.add_child(b)
	return b


func _continuar() -> void:
	get_tree().change_scene_to_file(MUNDO)


func _novo_jogo() -> void:
	SaveJogo.apagar()
	get_tree().change_scene_to_file(MUNDO)


func _mostrar_controles() -> void:
	_painel_controles.visible = true
	_menu.visible = false


func _mostrar_som() -> void:
	_menu.visible = false
	_painel_som.abrir()


func _unhandled_input(evento: InputEvent) -> void:
	if _painel_controles.visible and (evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa")):
		_painel_controles.visible = false
		_menu.visible = true
		_menu.get_child(0).grab_focus()
		get_viewport().set_input_as_handled()
