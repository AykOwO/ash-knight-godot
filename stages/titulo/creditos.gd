extends Control
## Créditos que sobem pela tela. O texto fica em data/creditos.txt (o grupo pode editar à vontade).
## Confirmar acelera; Pausa volta ao título. Ao terminar, volta ao título sozinho.

const TEXTO := "res://stages/titulo/data/creditos.txt"
const TITULO := "res://stages/titulo/titulo.tscn"
const VELOCIDADE := 18.0  ## pixels por segundo

var _texto := Label.new()


func _ready() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.05, 0.03, 0.04)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_texto.text = FileAccess.get_file_as_string(TEXTO)
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto.size = Vector2(480, 0)
	_texto.position = Vector2(0, 280)
	add_child(_texto)
	var dica := Label.new()
	dica.text = "Confirmar: acelerar    Pausa: voltar"
	dica.modulate = Color(1, 1, 1, 0.4)
	dica.position = Vector2(4, 256)
	add_child(dica)
	dica.create_tween().tween_property(dica, "modulate:a", 0.0, 1.0).set_delay(4.0)
	Sons.tocar_musica("musica_ambiente")


func _process(delta: float) -> void:
	var v := VELOCIDADE * (5.0 if Input.is_action_pressed("confirmar") else 1.0)
	_texto.position.y -= v * delta
	if _texto.position.y + _texto.size.y < -10.0:
		_voltar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_voltar()


func _voltar() -> void:
	set_process(false)
	get_tree().change_scene_to_file(TITULO)
