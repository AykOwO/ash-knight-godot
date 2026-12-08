class_name Projetil
extends Area2D
## Projétil de inimigo (tiro). Voa em linha reta, machuca o cavaleiro (que pode defender ou fazer parry)
## e some ao bater numa parede ou ao acabar o tempo. Com "quiques" > 0 ele rebate nas paredes (o osso do Esqueleto).

var direcao := Vector2.RIGHT
var velocidade := 120.0
var dano := 1
var empurra := 0.0  # lido pelo cavaleiro ao ser atingido (como nos inimigos)
var _tempo := 2.0
var quiques := 0       # quantas vezes ainda rebate na parede antes de sumir
var giro := 0.0        # radianos por segundo (o osso gira no ar)
var _visual: Node2D


func iniciar(dir: Vector2, vel: float, dano_: int, tempo: float, textura: String) -> void:
	direcao = dir
	velocidade = vel
	dano = dano_
	_tempo = tempo
	collision_layer = 64  # golpe_inimigo
	collision_mask = 33   # hurtbox_jogador (32) + mundo (1)
	monitorable = false
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 4.0
	forma.shape = circulo
	add_child(forma)
	if textura != "" and ResourceLoader.exists(textura):
		var s := Sprite2D.new()
		s.texture = load(textura)
		add_child(s)
		_visual = s
	else:
		var r := ColorRect.new()
		r.color = Color(0.5, 0.9, 0.3)
		r.offset_left = -3.0
		r.offset_top = -3.0
		r.offset_right = 3.0
		r.offset_bottom = 3.0
		add_child(r)
	area_entered.connect(_ao_area)
	body_entered.connect(_ao_corpo)


func _physics_process(delta: float) -> void:
	var passo := direcao * velocidade * delta
	if quiques > 0:
		# olha à frente: se o passo atravessa uma parede, reflete a direção na normal dela
		# (o alcance acompanha o tamanho do projétil, para rebater na borda e não no meio do sprite)
		var raio := 4.0 * scale.x
		var consulta := PhysicsRayQueryParameters2D.create(global_position, global_position + passo + direcao * raio, 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(consulta)
		if not hit.is_empty():
			if hit["collider"].has_meta("pilar"):  # o osso bate num pilar das ruínas e ajuda a derrubá-lo
				hit["collider"].get_meta("pilar").receber_impacto()
			direcao = direcao.bounce(hit["normal"]).normalized()
			quiques -= 1
			passo = direcao * velocidade * delta
	position += passo
	if _visual != null:
		_visual.rotation += giro * delta
	_tempo -= delta
	if _tempo <= 0.0:
		queue_free()


func _ao_area(area: Area2D) -> void:
	if area.has_method("receber_golpe"):
		area.receber_golpe(dano, self)
		queue_free()


func _ao_corpo(_corpo: Node2D) -> void:
	if quiques <= 0:
		queue_free()


## O cavaleiro fez parry no tiro: ele se desfaz.
func ser_aparado() -> void:
	queue_free()
