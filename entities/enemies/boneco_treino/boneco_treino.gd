extends StaticBody2D
## Boneco de treino: não ataca nem morre. Conta os golpes recebidos e pisca em branco.

const COR_NORMAL := Color(0.45, 0.4, 0.35)

var acertos := 0

@onready var corpo: ColorRect = $Corpo
@onready var rotulo: Label = $Rotulo


func _ready() -> void:
	$Hurtbox.atingido.connect(_ao_ser_atingido)


func _ao_ser_atingido(dano: int, _origem: Node) -> void:
	acertos += dano
	rotulo.text = "Acertos: %d" % acertos
	corpo.color = Color.WHITE
	await get_tree().create_timer(0.1).timeout
	corpo.color = COR_NORMAL
