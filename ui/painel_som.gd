class_name PainelSom
extends ColorRect
## Painel "Som": dois controles de volume separados (música e efeitos sonoros).
## Usado no título e na pausa. Esc / B (ou o botão Voltar) fecha e salva.

signal fechado

var _musica: HSlider
var _efeitos: HSlider
var _voltar: Button
var _rotulo_musica: Label
var _rotulo_efeitos: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0.05, 0.03, 0.04, 0.97)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false

	var titulo := Label.new()
	titulo.text = "SOM"
	titulo.add_theme_font_size_override("font_size", 16)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position = Vector2(0, 60)
	titulo.size = Vector2(480, 20)
	add_child(titulo)

	_musica = _linha("Música", 105, Sons.BUS_MUSICA)
	_efeitos = _linha("Efeitos sonoros", 145, Sons.BUS_EFEITOS)
	_musica.value_changed.connect(func(v: float): _mudou(Sons.BUS_MUSICA, v, _rotulo_musica))
	_efeitos.value_changed.connect(func(v: float): _mudou(Sons.BUS_EFEITOS, v, _rotulo_efeitos))
	_efeitos.drag_ended.connect(func(_alterou: bool): Sons.tocar("espada_acerta_carne", -3.0))

	_voltar = Button.new()
	_voltar.text = "Voltar"
	_voltar.position = Vector2(190, 195)
	_voltar.size = Vector2(100, 20)
	_voltar.pressed.connect(fechar)
	SonsUi.ligar(_voltar)
	add_child(_voltar)

	var dica := Label.new()
	dica.text = "← → ajusta   ·   [Esc / B] voltar"
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.modulate = Color(1, 1, 1, 0.55)
	dica.position = Vector2(0, 235)
	dica.size = Vector2(480, 12)
	add_child(dica)


func abrir() -> void:
	_musica.set_value_no_signal(Sons.volume(Sons.BUS_MUSICA) * 100.0)
	_efeitos.set_value_no_signal(Sons.volume(Sons.BUS_EFEITOS) * 100.0)
	_rotulo_musica.text = "%d%%" % roundi(_musica.value)
	_rotulo_efeitos.text = "%d%%" % roundi(_efeitos.value)
	visible = true
	_musica.grab_focus()


func fechar() -> void:
	if not visible:
		return
	visible = false
	Sons.salvar_config()
	fechado.emit()


func _input(evento: InputEvent) -> void:
	if visible and (evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("pausa")):
		get_viewport().set_input_as_handled()
		fechar()


func _mudou(bus: String, valor: float, rotulo: Label) -> void:
	Sons.definir_volume(bus, valor / 100.0)
	rotulo.text = "%d%%" % roundi(valor)


func _linha(nome: String, y: float, bus: String) -> HSlider:
	var l := Label.new()
	l.text = nome
	l.position = Vector2(80, y)
	l.size = Vector2(120, 16)
	add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.step = 5.0
	s.position = Vector2(205, y + 2)
	s.size = Vector2(150, 12)
	add_child(s)
	var p := Label.new()
	p.position = Vector2(365, y)
	p.size = Vector2(40, 16)
	add_child(p)
	if bus == Sons.BUS_MUSICA:
		_rotulo_musica = p
	else:
		_rotulo_efeitos = p
	return s
