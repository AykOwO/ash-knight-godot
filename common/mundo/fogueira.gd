class_name Fogueira
extends StaticBody2D
## Fogueira: ponto de descanso e de salvamento. Descansar cura o cavaleiro, enche as poções,
## faz os inimigos voltarem e grava o jogo. Também é onde ele reaparece ao morrer.

@export var id := ""
@export var libera_magia := ""  # magia aprendida ao descansar aqui pela primeira vez

var _jogador: Player
var _tempo := 0.0

@onready var luz: PointLight2D = $Luz
@onready var chama: ColorRect = $Chama
@onready var aviso: Label = $Aviso


func _ready() -> void:
	$Alcance.body_entered.connect(_ao_entrar)
	$Alcance.body_exited.connect(_ao_sair)
	aviso.visible = false


func _process(delta: float) -> void:
	_tempo += delta
	var tremor := 0.5 + 0.5 * sin(_tempo * 19.0) * sin(_tempo * 7.3)
	luz.energy = 0.9 + 0.25 * tremor
	chama.scale.y = 0.85 + 0.3 * tremor
	if _jogador != null and Input.is_action_just_pressed("interagir") \
			and _jogador.estado == Player.Estado.LIVRE:
		var mundo := get_tree().get_first_node_in_group("mundo")
		if mundo:
			mundo.descansar(self)


## Onde o cavaleiro aparece ao descansar ou morrer.
func ponto_de_retorno() -> Vector2:
	return global_position + Vector2(0, 22)


func _ao_entrar(corpo: Node2D) -> void:
	if corpo is Player:
		_jogador = corpo
		aviso.visible = true


func _ao_sair(corpo: Node2D) -> void:
	if corpo == _jogador:
		_jogador = null
		aviso.visible = false
