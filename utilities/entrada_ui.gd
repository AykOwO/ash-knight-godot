extends Node
## Garante que os menus respondam ao controle: confirmar no botão A (Xis) e voltar no B (Bola).
## Sem isto, o botão focado não aceitava o botão do controle (só Enter, Espaço e mouse).


func _ready() -> void:
	_adicionar("ui_accept", JOY_BUTTON_A)
	_adicionar("ui_cancel", JOY_BUTTON_B)


func _adicionar(acao: String, botao: JoyButton) -> void:
	for e in InputMap.action_get_events(acao):
		if e is InputEventJoypadButton and e.button_index == botao:
			return
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	InputMap.action_add_event(acao, ev)
