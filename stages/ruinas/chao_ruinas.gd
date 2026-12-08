class_name ChaoRuinas
extends Node2D
## Chão das ruínas sobre um abismo. O mapa é uma grade de casas de 16 px:
##   "." pedra firme   "x" pedra rachada (racha ao pisar, cai e volta depois)   "o" abismo
## O caminho principal é sempre de pedra firme; as rachadas são só atalhos.
## O cavaleiro que pisa no abismo (fora da rolagem) cai: perde 1 coração e volta à última pedra firme.
## Os inimigos não andam no abismo (camada 8 "abismo" bloqueia só eles); voadores ignoram.
## O desenho do abismo usa os tiles chasm_NN da larchrow (cantos: 1 = sup. esq., 2 = sup. dir., 4 = inf. esq., 8 = inf. dir.),
## cada tile desenhado entre 4 casas (grade dupla).

const CASA := 16
const PASTA := "res://entrega_arte/ruinas/cenario/larchrow-16x16-dungeon-tileset/Tiles/"
const TEMPO_RACHANDO := 0.7   # quanto a pedra treme antes de cair
const TEMPO_VOLTAR := 5.0     # quanto tempo a pedra rachada fica caída

@export var mapa: PackedStringArray = []

var _abismo_tex: Array[Texture2D] = []
var _rachadura: Texture2D
var _cascalho: Texture2D
var _rachando := {}   # Vector2i -> segundos restantes tremendo
var _caidas := {}     # Vector2i -> segundos até voltar
var _pontes := {}     # Vector2i -> true: casas cobertas por um pilar tombado
var _corpo: StaticBody2D
var _ultimo_seguro := Vector2.ZERO


func _ready() -> void:
	add_to_group("chao_ruinas")
	_abismo_tex.append(null)
	for i in range(1, 16):
		_abismo_tex.append(load(PASTA + "chasm_%02d.png" % i))
	_rachadura = load(PASTA + "floor_cracks.png")
	_cascalho = load(PASTA + "floor_rubble.png")
	_corpo = StaticBody2D.new()
	_corpo.collision_layer = 128  # camada 8: abismo (só os inimigos colidem)
	_corpo.collision_mask = 0
	add_child(_corpo)
	_montar_colisao()


# --- consulta ------------------------------------------------------------------

func casa_de(pos: Vector2) -> Vector2i:
	var local := to_local(pos)
	return Vector2i(floori(local.x / CASA), floori(local.y / CASA))


func _letra(c: Vector2i) -> String:
	if _pontes.has(c):
		return "."
	if c.y < 0 or c.y >= mapa.size() or c.x < 0 or c.x >= mapa[c.y].length():
		return "."  # fora do mapa: parede/borda, conta como firme
	return mapa[c.y][c.x]


func _vazia(c: Vector2i) -> bool:
	return not _pontes.has(c) and (_letra(c) == "o" or _caidas.has(c))


## Um pilar tombou: essas casas viram chão firme (ponte).
func firmar(casas: Array[Vector2i]) -> void:
	for c in casas:
		_pontes[c] = true
		_caidas.erase(c)
		_rachando.erase(c)
	_montar_colisao()


## true se nesse ponto não há chão (abismo ou pedra rachada que já caiu).
func eh_abismo(pos: Vector2) -> bool:
	return _vazia(casa_de(pos))


# --- jogo ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var mudou := false
	for c in _rachando.keys():
		_rachando[c] -= delta
		if _rachando[c] <= 0.0:
			_rachando.erase(c)
			_caidas[c] = TEMPO_VOLTAR
			Sons.tocar("dragao_garra_chao", -10.0, 0.15)  # (sem som próprio ainda)
			mudou = true
	for c in _caidas.keys():
		_caidas[c] -= delta
		if _caidas[c] <= 0.0 and not _tem_alguem_em(c):
			_caidas.erase(c)
			mudou = true
	if mudou:
		_montar_colisao()
	_vigiar_jogador()
	queue_redraw()


func _vigiar_jogador() -> void:
	var p := get_tree().get_first_node_in_group("jogador")
	if p == null or not p.has_method("cair") or p.caindo:
		return
	var c := casa_de(p.global_position)
	var l := _letra(c)
	if _vazia(c):
		if not p.rolando():  # rolando, o cavaleiro passa por cima de um buraco curto
			p.cair(_ultimo_seguro)
		return
	if l == "x":
		if not _rachando.has(c):
			_rachando[c] = TEMPO_RACHANDO
			Sons.tocar("passo_cascalho_2", -2.0, 0.1)
	elif l == ".":
		_ultimo_seguro = to_global(Vector2(c) * CASA + Vector2.ONE * CASA / 2.0)


func _tem_alguem_em(c: Vector2i) -> bool:
	var p := get_tree().get_first_node_in_group("jogador")
	return p != null and casa_de(p.global_position) == c


# --- colisão dos inimigos com o abismo -----------------------------------------

func _montar_colisao() -> void:
	for f in _corpo.get_children():
		f.queue_free()
	for y in mapa.size():
		var x := 0
		var largura := mapa[y].length()
		while x < largura:
			if not _vazia(Vector2i(x, y)):
				x += 1
				continue
			var ini := x
			while x < largura and _vazia(Vector2i(x, y)):
				x += 1
			var forma := CollisionShape2D.new()
			var r := RectangleShape2D.new()
			r.size = Vector2((x - ini) * CASA, CASA)
			forma.shape = r
			forma.position = Vector2((ini + x) * CASA / 2.0, y * CASA + CASA / 2.0)
			_corpo.add_child(forma)


# --- desenho ---------------------------------------------------------------------

func _draw() -> void:
	if mapa.is_empty():
		return
	var linhas := mapa.size()
	var colunas := mapa[0].length()
	# pedras rachadas (inteiras ou tremendo)
	for y in linhas:
		for x in colunas:
			var c := Vector2i(x, y)
			if _letra(c) == "x" and not _caidas.has(c):
				var tremor := Vector2.ZERO
				if _rachando.has(c):
					tremor = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round()
				draw_texture(_cascalho, Vector2(c) * CASA + tremor)  # pedra solta: cascalho + rachaduras
				draw_texture(_rachadura, Vector2(c) * CASA + tremor)
	# abismo em grade dupla: o tile (x, y) fica entre as casas (x-1..x, y-1..y)
	for y in linhas + 1:
		for x in colunas + 1:
			var m := 0
			if _vazia(Vector2i(x - 1, y - 1)): m |= 1
			if _vazia(Vector2i(x, y - 1)): m |= 2
			if _vazia(Vector2i(x - 1, y)): m |= 4
			if _vazia(Vector2i(x, y)): m |= 8
			if m != 0:
				draw_texture(_abismo_tex[m], Vector2(x * CASA - CASA / 2.0, y * CASA - CASA / 2.0))
