class_name Hurtbox
extends Area2D
## Área que pode ser atingida por golpes. Quem é dono dela escuta o sinal `atingido`.
## `ultimo_tipo` diz de que tipo foi o último golpe ("" = comum, "fogo" etc.).

signal atingido(dano: int, origem: Node)

var ultimo_tipo := ""


## Cria uma hurtbox retangular só com código (útil para chefes montados por script).
static func criar(tamanho: Vector2) -> Hurtbox:
	var h := Hurtbox.new()
	h.collision_layer = 16  # hurtbox_inimigo
	h.collision_mask = 0
	h.monitoring = false
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = tamanho
	forma.shape = retangulo
	h.add_child(forma)
	return h


func receber_golpe(dano: int, origem: Node, tipo: String = "") -> void:
	ultimo_tipo = tipo
	atingido.emit(dano, origem)
