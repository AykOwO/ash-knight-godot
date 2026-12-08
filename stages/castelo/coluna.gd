class_name Coluna
extends Node2D
## Coluna de mármore ou estátua de cavaleiro do salão do castelo: bloqueia a passagem e faz sombra
## no facho do olho do Dragão (corpo na camada 1, como as paredes).

const PASTA := "res://entrega_arte/ruinas/cenario/larchrow-16x16-dungeon-tileset/Tiles/"
const PECAS := {
	"coluna": ["pillar_marble_bottom.png", "pillar_marble_top.png"],
	"estatua": ["statue_knight_bottom.png", "statue_knight_top.png"],
}

@export_enum("coluna", "estatua") var tipo := "coluna"


func _ready() -> void:
	var pecas: Array = PECAS[tipo]
	for i in 2:
		var s := Sprite2D.new()
		s.texture = load(PASTA + pecas[i])
		s.position = Vector2(0, -16 * i)
		add_child(s)
	var corpo := StaticBody2D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 14)
	forma.shape = r
	forma.position = Vector2(0, 1)
	corpo.add_child(forma)
	add_child(corpo)
