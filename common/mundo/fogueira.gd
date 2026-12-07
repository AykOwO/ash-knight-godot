class_name Fogueira
extends StaticBody2D
## Fogueira: ponto de descanso e de salvamento. Descansar cura o cavaleiro, enche as poções,
## faz os inimigos voltarem e grava o jogo. Também é onde ele reaparece ao morrer.

@export var id := ""
@export var libera_magia := ""  # magia aprendida ao descansar aqui pela primeira vez

static var _ja_acesas: Array[String] = []  # fogueiras em que já se descansou nesta sessão

var _jogador: Player
var _tempo := 0.0
var _fagulhas: CPUParticles2D  # explosão ao descansar

@onready var luz: PointLight2D = $Luz
@onready var aviso: Label = $Aviso


func _ready() -> void:
	$Alcance.body_entered.connect(_ao_entrar)
	$Alcance.body_exited.connect(_ao_sair)
	aviso.visible = false
	_criar_particulas()


func _process(delta: float) -> void:
	_tempo += delta
	var tremor := 0.5 + 0.5 * sin(_tempo * 19.0) * sin(_tempo * 7.3)
	luz.energy = 0.9 + 0.25 * tremor
	if _jogador != null and Input.is_action_just_pressed("interagir") \
			and _jogador.estado == Player.Estado.LIVRE:
		var mundo := get_tree().get_first_node_in_group("mundo")
		if mundo:
			# a primeira vez que se descansa numa fogueira, ela "acende"; depois só se descansa
			Sons.tocar("fogueira_descansar" if id in _ja_acesas else "fogueira_acender", -4.0)
			_ja_acesas.append(id)
			_fagulhas.restart()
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


## Brasas que sobem o tempo todo e uma explosão de fagulhas quando o cavaleiro descansa.
## (CPUParticles2D: funciona igual no renderizador Compatibility.)
func _criar_particulas() -> void:
	var brasas := _particulas(12, 1.8, 14.0, 26.0, 20.0)
	brasas.emitting = true
	add_child(brasas)
	_fagulhas = _particulas(26, 0.9, 35.0, 75.0, 180.0)
	_fagulhas.one_shot = true
	_fagulhas.explosiveness = 0.9
	_fagulhas.emitting = false
	add_child(_fagulhas)


func _particulas(quantidade: int, vida: float, vel_min: float, vel_max: float, abertura: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = Vector2(0, -8)
	p.z_index = 2
	p.amount = quantidade
	p.lifetime = vida
	p.local_coords = false
	p.direction = Vector2.UP
	p.spread = abertura / 2.0
	p.gravity = Vector2(0, -12)
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 4.0
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([Color(1.0, 0.85, 0.4, 1.0), Color(1.0, 0.45, 0.1, 0.8), Color(0.6, 0.15, 0.05, 0.0)])
	rampa.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = rampa
	var material_p := CanvasItemMaterial.new()
	material_p.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # brilha mesmo no escuro
	p.material = material_p
	return p
