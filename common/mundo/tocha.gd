extends Node2D
## Tocha de parede: chama animada e luz que tremula (cada tocha com fase própria).

var _tempo := 0.0
var _fase := 0.0

@onready var luz: PointLight2D = $Luz
@onready var chama: AnimatedSprite2D = $Chama


func _ready() -> void:
	_fase = randf() * TAU
	chama.play("default")
	chama.frame = randi() % chama.sprite_frames.get_frame_count("default")


func _process(delta: float) -> void:
	_tempo += delta
	var tremor := 0.5 + 0.5 * sin(_tempo * 17.0 + _fase) * sin(_tempo * 6.1 + _fase)
	luz.energy = 0.85 + 0.25 * tremor
