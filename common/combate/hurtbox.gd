class_name Hurtbox
extends Area2D
## Área que pode ser atingida por golpes. Quem é dono dela escuta o sinal `atingido`.

signal atingido(dano: int, origem: Node)


func receber_golpe(dano: int, origem: Node) -> void:
	atingido.emit(dano, origem)
