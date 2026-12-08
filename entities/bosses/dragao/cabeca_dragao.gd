class_name CabecaDragao
extends Node2D
## Uma das duas cabeças que nascem na última fase do Dragão, num pescoço que sai do toco do peito.
## Se a vida chega a zero, a cabeça é cortada e deixa um toco; o toco só pára de renascer
## se for atingido por fogo (cauterizado). Fogo direto numa cabeça viva também cauteriza.

signal cauterizada(cabeca: CabecaDragao)

enum Estado { VIVA, TOCO, CAUTERIZADA }

const ARTE := "res://entities/bosses/dragao/arte/dragao_cabeca.json"
const PES := Vector2(0.0, 26.0)  ## o sprite fica com o pé (queixo) abaixo do centro da cabeça

var estado := Estado.VIVA
var vida := 0
var vida_maxima := 0
var atacando := false

var _tw: Tween

var _tempo_renascer := 6.0
var _id := 0
var _casa := Vector2.ZERO
var _raiz := Vector2.ZERO
var _t := 0.0
var _pescoco := CorrenteDragao.new()
var _sprite: AnimatedSprite2D
var _hurtbox: Hurtbox


func iniciar(posicao: Vector2, vida_inicial: int, tempo_renascer: float, raiz: Vector2) -> void:
	position = posicao
	_casa = posicao
	_raiz = raiz
	_t = posicao.x
	vida_maxima = ModoTeste.vida(vida_inicial)
	vida = vida_maxima
	_tempo_renascer = tempo_renascer
	_pescoco.final = ""
	_pescoco.escala_base = 1.7
	_pescoco.escala_ponta = 1.4
	_pescoco.onda = 1.0
	_pescoco.show_behind_parent = true
	add_child(_pescoco)
	_sprite = FolhaSprites.criar_sprite(ARTE, PES)
	_sprite.scale = Vector2(2.0, 2.0)
	add_child(_sprite)
	_sprite.play("idle")
	_sprite.animation_finished.connect(func(): _sprite.play("idle"))
	_hurtbox = Hurtbox.criar(Vector2(48, 40))
	add_child(_hurtbox)
	_hurtbox.atingido.connect(_ao_ser_atingida)
	_atualizar_visual()


func _process(delta: float) -> void:
	_t += delta
	if not atacando and estado == Estado.VIVA:
		_sprite.position.y = PES.y + sin(_t * 2.2) * 2.0
	# o pescoço vai do toco no peito até a cabeça, curvando para o lado
	_pescoco.inicio = _raiz - position
	_pescoco.controle = Vector2(0.0, _raiz.y - position.y) * 0.9
	var fim := Vector2(0.0, -8.0)
	if estado != Estado.VIVA:
		fim = _pescoco.inicio.lerp(fim, 0.55)
	_pescoco.fim = fim


## A cabeça recua no aviso e avança até o alvo quando o golpe cai (a zona de dano é do Dragão).
func atacar(alvo: Vector2, aviso: float, ativo: float) -> void:
	atacando = true
	var recuo := _casa + (_casa - alvo).normalized() * 14.0
	_tw = create_tween()
	var tw := _tw
	tw.tween_property(self, "position", recuo, aviso * 0.8)
	tw.tween_callback(_sprite.play.bind("mordida"))
	tw.tween_interval(aviso * 0.2)
	tw.tween_property(self, "position", alvo - Vector2(0.0, 6.0), 0.08)
	tw.tween_interval(ativo + 0.15)
	tw.tween_property(self, "position", _casa, 0.4)
	tw.tween_callback(func(): atacando = false)


func _ao_ser_atingida(dano: int, _origem: Node) -> void:
	var fogo := _hurtbox.ultimo_tipo == "fogo"
	match estado:
		Estado.VIVA:
			vida = maxi(vida - dano, 0)
			if vida <= 0:
				if fogo:
					_cauterizar()
				else:
					_cortar()
			else:
				_piscar()
		Estado.TOCO:
			if fogo:
				_cauterizar()


func _cortar() -> void:
	estado = Estado.TOCO
	_id += 1
	var id := _id
	_atualizar_visual()
	await get_tree().create_timer(_tempo_renascer).timeout
	if id == _id and estado == Estado.TOCO:
		estado = Estado.VIVA
		vida = vida_maxima
		Sons.tocar("dragao_cabeca_nasce", -4.0)
		_atualizar_visual()


func _cauterizar() -> void:
	estado = Estado.CAUTERIZADA
	Sons.tocar("dragao_cauterizar", -2.0)
	_id += 1
	_hurtbox.set_deferred("monitorable", false)
	_atualizar_visual()
	cauterizada.emit(self)


func _piscar() -> void:
	_sprite.modulate = Color(2.2, 2.2, 2.2)
	await get_tree().create_timer(0.1).timeout
	_atualizar_visual()


func _atualizar_visual() -> void:
	if estado != Estado.VIVA and _tw and _tw.is_valid():
		_tw.kill()
		atacando = false
		position = _casa
	_sprite.visible = estado == Estado.VIVA
	_sprite.modulate = Color.WHITE
	match estado:
		Estado.VIVA:
			_pescoco.final = ""
			position = _casa
		Estado.TOCO:
			_pescoco.final = "toco"
		Estado.CAUTERIZADA:
			_pescoco.final = "toco_cauterizado"
	# o alvo do toco fica na ponta do pescoço encolhido
	_hurtbox.position = Vector2.ZERO if estado == Estado.VIVA else (_raiz - position).lerp(Vector2(0, -8), 0.55)
