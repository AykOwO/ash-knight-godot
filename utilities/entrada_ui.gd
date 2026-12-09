extends Node
## Garante que os menus respondam ao controle: confirmar no botão A (Xis) e voltar no B (Bola).
## Sem isto, o botão focado não aceitava o botão do controle (só Enter, Espaço e mouse).


func _ready() -> void:
	_adicionar("ui_accept", JOY_BUTTON_A)
	_adicionar("ui_cancel", JOY_BUTTON_B)
	# tela cheia: F11 (ou Alt+Enter) liga e desliga
	if not InputMap.has_action("tela_cheia"):
		InputMap.add_action("tela_cheia")
		var f11 := InputEventKey.new()
		f11.keycode = KEY_F11
		InputMap.action_add_event("tela_cheia", f11)
		var alt_enter := InputEventKey.new()
		alt_enter.keycode = KEY_ENTER
		alt_enter.alt_pressed = true
		InputMap.action_add_event("tela_cheia", alt_enter)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("tela_cheia"):
		var cheia := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cheia else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()


func _adicionar(acao: String, botao: JoyButton) -> void:
	for e in InputMap.action_get_events(acao):
		if e is InputEventJoypadButton and e.button_index == botao:
			return
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	InputMap.action_add_event(acao, ev)
