class_name ZonaDano
extends Area2D
## Área de ataque no chão: aparece como aviso (laranja), fica ativa (vermelha) e some.
## Atinge o cavaleiro. Se ele fizer parry, a zona é cancelada e o dono (o chefe) fica atordoado.

var parryable := true       # false para ataques de fogo, que só se bloqueia ou se desvia
var ignora_direcao := true  # o escudo vale de qualquer lado (a zona não vem "de um lado")

var _dono: Node
var _dano := 1
var _cancelada := false
var _acertados: Array[Area2D] = []
var _visual := ColorRect.new()


func iniciar(centro: Vector2, tamanho: Vector2, aviso: float, ativo: float, dano: int, dono: Node) -> void:
	_dono = dono
	_dano = dano
	global_position = centro
	collision_layer = 64  # golpe_inimigo
	collision_mask = 32   # hurtbox_jogador
	monitoring = false
	monitorable = false
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = tamanho
	forma.shape = retangulo
	add_child(forma)
	_visual.size = tamanho
	_visual.position = -tamanho / 2.0
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_visual)
	_executar(aviso, ativo)


func _executar(aviso: float, ativo: float) -> void:
	_visual.color = Color(1.0, 0.65, 0.2, 0.3)
	await get_tree().create_timer(aviso).timeout
	if _cancelada:
		queue_free()
		return
	_visual.color = Color(1.0, 0.2, 0.1, 0.7)
	monitoring = true
	var decorrido := 0.0
	while decorrido < ativo and not _cancelada:
		for area in get_overlapping_areas():
			if area in _acertados or not area.has_method("receber_golpe"):
				continue
			_acertados.append(area)
			area.receber_golpe(_dano, self)
		await get_tree().physics_frame
		decorrido += get_physics_process_delta_time()
	queue_free()


## Chamado pelo cavaleiro quando faz o parry nesta zona.
func ser_aparado() -> void:
	if _cancelada:
		return
	_cancelada = true
	set_deferred("monitoring", false)
	_visual.visible = false
	if is_instance_valid(_dono) and _dono.has_method("ser_aparado"):
		_dono.ser_aparado()
