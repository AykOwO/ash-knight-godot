class_name Selo
extends Node2D
## Selo mágico que fecha a porta do Dragão. Só se rompe com a luz do olho REFLETIDA nos espelhos
## (o facho direto não o afeta): precisa de "tempo" segundos de luz, somados. Rompido, fica rompido
## até fechar o jogo.

const PASTA := "res://entrega_arte/ruinas/cenario/larchrow-16x16-dungeon-tileset/Tiles/"

@export var tamanho := Vector2(44, 12)
@export var tempo := 1.5

static var rompidos := {}

var _calor := 0.0
var _t := 0.0
var _corpo: StaticBody2D
var _grades: Array[Sprite2D] = []


func _ready() -> void:
	if rompidos.has(_chave()):
		queue_free()
		return
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load(PASTA + "bars_door.png")
		s.position = Vector2(-16 + 16 * i, -2)
		add_child(s)
		_grades.append(s)
	_corpo = StaticBody2D.new()
	_corpo.collision_layer = 1
	_corpo.collision_mask = 0
	_corpo.set_meta("selo", self)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	forma.shape = r
	_corpo.add_child(forma)
	add_child(_corpo)


func _chave() -> String:
	return str(owner.scene_file_path if owner else "") + "/" + name


## Chamado a cada quadro em que um raio refletido bate no selo.
func aquecer(delta: float) -> void:
	if _calor >= tempo:
		return
	_calor += delta
	if _calor >= tempo:
		_romper()


func _romper() -> void:
	rompidos[_chave()] = true
	_corpo.queue_free()
	Sons.tocar("dragao_cabeca_cortada", -2.0)
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate", Color(3, 2, 1, 0), 0.6)
	t.tween_property(self, "scale", Vector2(1.3, 1.3), 0.6)
	t.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	_calor = maxf(_calor - delta * 0.1, 0.0) if _calor < tempo else _calor  # esfria devagar
	queue_redraw()


func _draw() -> void:
	# runa no meio das grades: roxa, vai ficando laranja e branca com o calor
	var f := clampf(_calor / tempo, 0.0, 1.0)
	var cor := Color(0.6, 0.2, 0.9).lerp(Color(1.0, 0.6, 0.2), f).lerp(Color.WHITE, f * f * 0.6)
	var pulso := 0.8 + 0.2 * sin(_t * 4.0)
	draw_circle(Vector2(0, -2), 7.0 + f * 2.0, Color(cor, 0.25 * pulso))
	draw_arc(Vector2(0, -2), 6.0, 0.0, TAU, 20, cor, 1.0)
	for i in 3:
		var a := _t * 0.8 + TAU * i / 3.0
		draw_line(Vector2(0, -2) + Vector2.from_angle(a) * 2.0, Vector2(0, -2) + Vector2.from_angle(a) * 5.0, cor, 1.0)
