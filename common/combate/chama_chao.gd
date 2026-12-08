class_name ChamaChao
extends Area2D
## Labareda que fica queimando no chão (linha de fogo do Escamado). Queima o cavaleiro e os inimigos
## (golpe do tipo "fogo"), de novo a cada "repete" segundos enquanto ficarem em cima. Some sozinha.

var parryable := false
var ignora_direcao := true

var _dano := 1
var _repete := 0.7
var _vida := 3.0
var _t := 0.0
var _ultimo := {}  # área -> instante do último acerto
var _dono: Node    # quem cuspiu não se queima


func iniciar(centro: Vector2, raio: float, duracao: float, dano: int, dono: Node = null) -> void:
	_dono = dono
	global_position = centro
	_vida = duracao
	_dano = dano
	z_index = 1
	collision_layer = 0
	collision_mask = 32 | 16
	monitorable = false
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raio
	forma.shape = c
	add_child(forma)
	scale = Vector2(0.3, 0.3)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.12)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= _vida:
		set_physics_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)
		return
	for area in get_overlapping_areas():
		if not area.has_method("receber_golpe") or (_dono != null and is_instance_valid(_dono) and area.get_parent() == _dono):
			continue
		if _ultimo.has(area) and _t - float(_ultimo[area]) < _repete:
			continue
		_ultimo[area] = _t
		area.receber_golpe(_dano, self, "fogo")
	queue_redraw()


func _draw() -> void:
	var r: float = (get_child(0) as CollisionShape2D).shape.radius
	var tremor := sin(_t * 25.0 + position.x) * 1.2
	draw_circle(Vector2(0, 1), r, Color(0.35, 0.08, 0.04, 0.6))                  # chão queimado
	draw_circle(Vector2(0, -1), r * 0.8 + tremor, Color(0.95, 0.3, 0.08, 0.85))
	draw_circle(Vector2(0, -3), r * 0.5 - tremor * 0.5, Color(1.0, 0.65, 0.15, 0.9))
	draw_circle(Vector2(0, -4), r * 0.22, Color(1.0, 0.92, 0.5, 0.95))
