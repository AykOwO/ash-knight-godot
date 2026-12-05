extends CanvasLayer
## HUD provisório (só texto). O HUD de verdade, em forma de espada, vem depois.

@onready var texto: Label = $Texto

var _jogador: Player


func _ready() -> void:
	await get_tree().process_frame  # espera o jogador entrar no grupo
	_jogador = get_tree().get_first_node_in_group("jogador") as Player
	if _jogador == null:
		return
	_jogador.vida_mudou.connect(func(_a, _m): _atualizar())
	_jogador.pocoes_mudou.connect(func(_a): _atualizar())
	_atualizar()


func _atualizar() -> void:
	texto.text = "Vida %d/%d    Poções %d" % [_jogador.vida, _jogador.vida_maxima, _jogador.pocoes]
