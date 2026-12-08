class_name Pilar
extends Node2D
## Pilar das ruínas, em pé numa casa de pedra na beira do abismo.
## Leva golpes da espada (ou o osso do Esqueleto) e tomba para o lado de "direcao_queda",
## virando uma ponte de "comprimento" casas sobre o abismo (avisa o ChaoRuinas).
## Fica com rachaduras depois do primeiro golpe. Uma vez tombado, continua tombado até fechar o jogo
## (assim quem volta pelo outro lado da ponte não fica sem caminho).

const CASA := 16
const PASTA := "res://entrega_arte/ruinas/cenario/larchrow-16x16-dungeon-tileset/Tiles/"

@export var direcao_queda := Vector2i.RIGHT  # direita, esquerda ou baixo
@export var comprimento := 2                  # casas de ponte (2 ou 3)
@export var golpes := 2

static var derrubados := {}  # chave (sala + nome) -> true

var tombado := false
var _pe: Node2D          # pivô na base do pilar; as peças sobem a partir dele
var _base: Sprite2D
var _corpo: StaticBody2D
var _hurtbox: Hurtbox


func _ready() -> void:
	add_to_group("pilares")
	_pe = Node2D.new()
	_pe.position = Vector2(0, CASA / 2.0)
	add_child(_pe)
	# base (com o pé), fuste (o meio liso, esticado) e capitel; total = comprimento casas
	_base = _peca("pillar_bottom.png", -CASA / 2.0)
	var meio := comprimento - 2
	for i in meio:
		var f := _peca("pillar_bottom.png", -CASA * (1.5 + i))
		f.region_enabled = true
		f.region_rect = Rect2(0, 0, 16, 10)
		f.scale.y = 1.6  # o fuste é igual em toda a altura: esticar não aparece
	_peca("pillar_top.png", -CASA * (comprimento - 0.5))
	_corpo = StaticBody2D.new()
	_corpo.collision_layer = 1  # mundo: bloqueia o cavaleiro, os inimigos e os tiros
	_corpo.collision_mask = 0
	_corpo.set_meta("pilar", self)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(12, 12)
	forma.shape = r
	forma.position = Vector2(0, 2)
	_corpo.add_child(forma)
	add_child(_corpo)
	_hurtbox = Hurtbox.criar(Vector2(14, 24))
	_hurtbox.position = Vector2(0, -4)
	_hurtbox.atingido.connect(_ao_golpe)
	add_child(_hurtbox)
	if derrubados.has(_chave()):
		_tombar.call_deferred(true)


func _chave() -> String:
	return str(owner.scene_file_path if owner else "") + "/" + name


func _peca(arquivo: String, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PASTA + arquivo)
	s.position = Vector2(0, y)
	_pe.add_child(s)
	return s


func _ao_golpe(_dano: int, _origem: Node) -> void:
	receber_impacto()


## Um golpe (espada ou osso). O último derruba.
func receber_impacto() -> void:
	if tombado:
		return
	golpes -= 1
	Sons.tocar("espada_acerta_metal", -4.0, 0.08)
	if golpes > 0:
		_base.texture = load(PASTA + "pillar_broken.png")  # rachou
		var t := create_tween()
		t.tween_property(_pe, "position:x", 2.0, 0.04)
		t.tween_property(_pe, "position:x", -2.0, 0.06)
		t.tween_property(_pe, "position:x", 0.0, 0.04)
		return
	_tombar()


func _tombar(ja_caido := false) -> void:
	tombado = true
	derrubados[_chave()] = true
	_hurtbox.queue_free()
	_corpo.queue_free()
	var d := Vector2(direcao_queda)
	# em pé o pilar aponta para cima (0, -1); gira até apontar para a direção da queda
	var angulo := Vector2.UP.angle_to(d)
	# deitado, ele começa na borda da casa e cobre as casas seguintes, no meio da linha
	if ja_caido:
		_pe.rotation = angulo
		_pe.position = d * CASA / 2.0
	else:
		var t := create_tween().set_parallel()
		t.tween_property(_pe, "rotation", angulo, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(_pe, "position", d * CASA / 2.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		await t.finished
		Sons.tocar("dragao_garra_chao", -2.0, 0.1)  # (sem som próprio ainda)
		HitStop.aplicar(0.08)
	var chao := get_tree().get_first_node_in_group("chao_ruinas")
	if chao:
		var origem: Vector2i = chao.casa_de(global_position)
		var casas: Array[Vector2i] = []
		for i in range(1, comprimento + 1):
			casas.append(origem + direcao_queda * i)
		chao.firmar(casas)
