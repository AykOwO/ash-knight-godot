class_name FogoDragao
extends Area2D
## O sopro que o Dragão manda onde o olho te viu: um círculo de aviso que se fecha e, depois,
## uma explosão de fogo que atinge o cavaleiro e também os inimigos (golpe do tipo "fogo").
## Não dá para fazer parry; o escudo segura gastando estamina, de qualquer lado.

var parryable := false
var ignora_direcao := true

var _raio := 20.0
var _dano := 1
var _aviso := 0.8
var _t := 0.0
var _ativo := false
var _acertados: Array[Area2D] = []


func iniciar(centro: Vector2, raio: float, aviso: float, duracao: float, dano: int) -> void:
	global_position = centro
	_raio = raio
	_aviso = aviso
	_dano = dano
	z_index = 4
	collision_layer = 0
	collision_mask = 32 | 16  # hurtbox do cavaleiro e dos inimigos
	monitoring = false
	monitorable = false
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raio
	forma.shape = c
	add_child(forma)
	Sons.tocar_em("dragao_cuspe_aviso", centro, -8.0)
	await get_tree().create_timer(aviso, false).timeout
	_ativo = true
	_t = 0.0
	monitoring = true
	Sons.tocar_em("dragao_fogo_olho", centro, -3.0, 0.1)
	var decorrido := 0.0
	while decorrido < duracao:
		for area in get_overlapping_areas():
			if area in _acertados or not area.has_method("receber_golpe"):
				continue
			_acertados.append(area)
			area.receber_golpe(_dano, self, "fogo")
		await get_tree().physics_frame
		decorrido += get_physics_process_delta_time()
	monitoring = false
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not _ativo:
		# aviso: anel laranja e um disco que cresce até fechar o círculo
		var f := clampf(_t / _aviso, 0.0, 1.0)
		draw_circle(Vector2.ZERO, _raio, Color(1.0, 0.5, 0.1, 0.15))
		draw_arc(Vector2.ZERO, _raio, 0.0, TAU, 32, Color(1.0, 0.55, 0.15, 0.8), 1.0)
		draw_circle(Vector2.ZERO, _raio * f, Color(1.0, 0.45, 0.1, 0.3))
		return
	# fogo: discos que tremem, do vermelho por fora ao amarelo no meio
	var tremor := sin(_t * 40.0) * 1.5
	draw_circle(Vector2.ZERO, _raio + tremor, Color(0.9, 0.2, 0.05, 0.75))
	draw_circle(Vector2(0, -2), _raio * 0.7 - tremor, Color(1.0, 0.55, 0.1, 0.85))
	draw_circle(Vector2(0, -3), _raio * 0.35, Color(1.0, 0.9, 0.4, 0.95))
