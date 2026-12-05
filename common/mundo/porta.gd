class_name Porta
extends Area2D
## Porta entre salas. Ao encostar nela, o cavaleiro vai para a sala `destino`,
## chegando no marcador `entrada` (um nó de "Entradas" da sala de destino).

@export var destino := ""
@export var entrada := ""
@export var tamanho := Vector2(40, 16)

@onready var forma: CollisionShape2D = $Forma
@onready var visual: ColorRect = $Visual


func _ready() -> void:
	var retangulo := RectangleShape2D.new()
	retangulo.size = tamanho
	forma.shape = retangulo
	visual.offset_left = -tamanho.x / 2.0
	visual.offset_right = tamanho.x / 2.0
	visual.offset_top = -tamanho.y / 2.0
	visual.offset_bottom = tamanho.y / 2.0
	body_entered.connect(_ao_entrar)


func _ao_entrar(corpo: Node2D) -> void:
	if corpo is Player:
		var mundo := get_tree().get_first_node_in_group("mundo")
		if mundo:
			mundo.ir_para(destino, entrada)
