class_name SonsUi
## Sons de interface (pacote Ironcrypt, escolhido pelo Pedro): passar o foco e confirmar nos botões.

const PASTA := "res://entrega_arte/comum/interface/Ironcrypt_Dark_Fantasy_UI_Free_Sample/sfx/"


static func ligar(botao: Button) -> void:
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.volume_db = -8.0
	p.bus = "Efeitos"
	botao.add_child(p)
	botao.focus_entered.connect(func(): _tocar(p, "ui_hover.ogg"))
	botao.pressed.connect(func(): _tocar(p, "ui_confirm.ogg"))


static func _tocar(p: AudioStreamPlayer, arquivo: String) -> void:
	p.stream = load(PASTA + arquivo)
	p.play()
