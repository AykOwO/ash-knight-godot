class_name CabecaDragao
extends Node2D
## Uma das duas cabeças que nascem na última fase do Dragão.
## Se a vida chega a zero, a cabeça é cortada e deixa um toco; o toco só pára de renascer
## se for atingido por fogo (cauterizado). Fogo direto numa cabeça viva também cauteriza.

signal cauterizada(cabeca: CabecaDragao)

enum Estado { VIVA, TOCO, CAUTERIZADA }

const COR_VIVA := Color(0.75, 0.12, 0.1)
const COR_TOCO := Color(0.35, 0.05, 0.05)
const COR_CAUTERIZADA := Color(0.2, 0.2, 0.2)

var estado := Estado.VIVA
var vida := 0
var vida_maxima := 0

var _tempo_renascer := 6.0
var _id := 0
var _corpo := ColorRect.new()
var _hurtbox: Hurtbox


func iniciar(posicao: Vector2, vida_inicial: int, tempo_renascer: float) -> void:
	position = posicao
	vida_maxima = ModoTeste.vida(vida_inicial)
	vida = vida_maxima
	_tempo_renascer = tempo_renascer
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corpo)
	_hurtbox = Hurtbox.criar(Vector2(48, 40))
	add_child(_hurtbox)
	_hurtbox.atingido.connect(_ao_ser_atingida)
	_atualizar_visual()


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
	_corpo.color = Color.WHITE
	await get_tree().create_timer(0.1).timeout
	_atualizar_visual()


func _atualizar_visual() -> void:
	match estado:
		Estado.VIVA:
			_corpo.size = Vector2(44, 36)
			_corpo.color = COR_VIVA
		Estado.TOCO:
			_corpo.size = Vector2(22, 14)
			_corpo.color = COR_TOCO
		Estado.CAUTERIZADA:
			_corpo.size = Vector2(22, 14)
			_corpo.color = COR_CAUTERIZADA
	_corpo.position = -_corpo.size / 2.0
