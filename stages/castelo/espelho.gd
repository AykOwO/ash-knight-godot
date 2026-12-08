class_name Espelho
extends Node2D
## Espelho de bronze num pedestal (salão do castelo). Quando o facho do olho do Dragão bate nele,
## a luz sai refletida (o OlharDragao calcula o caminho); onde o raio refletido passa, cai fogo.
## Cada golpe da espada gira o espelho 45°. Bloqueia a passagem e faz sombra, como as colunas.

const COMPRIMENTO := 16.0

@export_range(0, 135, 45) var angulo := 0  # inclinação da face, em graus (0, 45, 90 ou 135)

var _giro: Node2D
var _corpo: StaticBody2D
var _brilho := 0.0  # aceso pelo facho (desenho)
var _tween: Tween


func _ready() -> void:
	add_to_group("espelhos")
	_giro = Node2D.new()
	_giro.rotation_degrees = angulo
	add_child(_giro)
	_corpo = StaticBody2D.new()
	_corpo.collision_layer = 1
	_corpo.collision_mask = 0
	_corpo.set_meta("espelho", self)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(COMPRIMENTO, 5)
	forma.shape = r
	_corpo.add_child(forma)
	_giro.add_child(_corpo)
	var h := Hurtbox.criar(Vector2(18, 18))
	h.atingido.connect(_ao_golpe)
	add_child(h)


func rid() -> RID:
	return _corpo.get_rid()


## Direção em que a luz sai, para a luz chegando na direção "dir" (as duas faces refletem).
func refletir(dir: Vector2) -> Vector2:
	var normal := Vector2.from_angle(_giro.rotation).orthogonal()
	return dir.bounce(normal).normalized()


func acender() -> void:
	_brilho = 0.15


func _ao_golpe(_dano: int, origem: Node) -> void:
	if not (origem is Node2D and origem.is_in_group("jogador")):
		return  # só a espada gira (o fogo não)
	angulo = (angulo + 45) % 180
	Sons.tocar_em("espada_acerta_metal", global_position, -4.0, 0.1)
	# gira até o ângulo novo (mesmo com golpes seguidos, antes do giro anterior acabar)
	var alvo := float(angulo)
	while alvo < _giro.rotation_degrees - 1.0:
		alvo += 180.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_giro, "rotation_degrees", alvo, 0.15)


func _process(delta: float) -> void:
	_brilho = maxf(_brilho - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	# pedestal de pedra
	draw_rect(Rect2(-6, 3, 12, 6), Color(0.32, 0.3, 0.36))
	draw_rect(Rect2(-6, 3, 12, 2), Color(0.45, 0.42, 0.5))
	# a face de bronze, inclinada
	var d := Vector2.from_angle(_giro.rotation) * COMPRIMENTO / 2.0
	var cor := Color(1.0, 0.92, 0.55) if _brilho > 0.0 else Color(0.78, 0.6, 0.3)
	draw_line(-d, d, Color(0.3, 0.2, 0.1), 5.0)
	draw_line(-d, d, cor, 3.0)
	draw_line(-d * 0.6, -d * 0.1, Color(1, 1, 0.9, 0.9), 1.0)  # reflexo
