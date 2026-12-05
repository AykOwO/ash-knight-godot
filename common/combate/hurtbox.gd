class_name Hurtbox
extends Area2D
## Área que pode ser atingida por golpes. Quem é dono dela escuta o sinal `atingido`.
## `ultimo_tipo` diz de que tipo foi o último golpe ("" = comum, "fogo" etc.).

signal atingido(dano: int, origem: Node)

var ultimo_tipo := ""


func receber_golpe(dano: int, origem: Node, tipo: String = "") -> void:
	ultimo_tipo = tipo
	atingido.emit(dano, origem)
