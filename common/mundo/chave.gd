class_name Chave
extends Area2D
## Chave largada por um minichefe. Ao pegar, vai para o inventário (em `mundo`).

@export var id := ""
@export var nome := "Chave"

var _tempo := 0.0

@onready var visual: ColorRect = $Visual


func _ready() -> void:
	body_entered.connect(_ao_entrar)


func _process(delta: float) -> void:
	_tempo += delta
	visual.position.y = sin(_tempo * 4.0) * 2.0


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo is Player:
		return
	Sons.tocar("chave_pegar", -4.0)
	var mundo := get_tree().get_first_node_in_group("mundo")
	if mundo:
		mundo.coletar_chave(id)
		get_tree().call_group("hud", "mensagem", "%s obtida" % nome)
	queue_free()
