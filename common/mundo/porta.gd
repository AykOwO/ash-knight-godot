class_name Porta
extends Area2D
## Porta entre salas. Ao encostar nela, o cavaleiro vai para a sala `destino`,
## chegando no marcador `entrada` (um nó de "Entradas" da sala de destino).
## Se `chaves_necessarias` não estiver vazia, a porta fica trancada até ter todas.

@export var destino := ""
@export var entrada := ""
@export var tamanho := Vector2(40, 16)
@export var chaves_necessarias := PackedStringArray()
@export var libera_magia := ""  # magia recebida ao passar por esta porta (Sopro de Fogo: porta do Dragão)

var _trancada := false

@onready var forma: CollisionShape2D = $Forma
@onready var visual: ColorRect = $Visual
@onready var bloqueio_forma: CollisionShape2D = $Bloqueio/Forma
@onready var aviso: Label = $Aviso


func _ready() -> void:
	# a área de toque é um pouco maior que a abertura, para sentir o encontro mesmo com o bloqueio
	var area := RectangleShape2D.new()
	area.size = tamanho + Vector2(10, 10)
	forma.shape = area
	var bloqueio := RectangleShape2D.new()
	bloqueio.size = tamanho
	bloqueio_forma.shape = bloqueio
	visual.offset_left = -tamanho.x / 2.0
	visual.offset_right = tamanho.x / 2.0
	visual.offset_top = -tamanho.y / 2.0
	visual.offset_bottom = tamanho.y / 2.0
	aviso.visible = false
	body_entered.connect(_ao_entrar)
	_atualizar_trava()


func _process(_delta: float) -> void:
	if not chaves_necessarias.is_empty():
		_atualizar_trava()


func _atualizar_trava() -> void:
	var mundo := get_tree().get_first_node_in_group("mundo")
	var trancada: bool = not chaves_necessarias.is_empty() and \
			(mundo == null or not mundo.tem_chaves(chaves_necessarias))
	if trancada == _trancada and bloqueio_forma.disabled == not trancada:
		return
	_trancada = trancada
	bloqueio_forma.disabled = not trancada
	visual.color = Color(0.4, 0.08, 0.08) if trancada else Color(0.04, 0.04, 0.07)


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo is Player:
		return
	if _trancada:
		aviso.visible = true
		get_tree().create_timer(1.5).timeout.connect(func(): aviso.visible = false)
		return
	var mundo := get_tree().get_first_node_in_group("mundo")
	if mundo:
		if libera_magia != "":
			mundo.conceder_magia(libera_magia)
		mundo.ir_para(destino, entrada)
