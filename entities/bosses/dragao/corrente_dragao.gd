class_name CorrenteDragao
extends Node2D
## Uma corrente de gomos de escama ao longo de uma curva: a cauda do Dragão e os pescoços das hidras.
## A arte (um gomo que se repete, a ponta e os tocos) vem de `arte/dragao_cauda.json`.
## Desenhada em _draw: posições em coordenadas locais deste nó.

const ARQUIVO := "res://entities/bosses/dragao/arte/dragao_cauda.json"
const CENTRO_Y := 13.0  ## linha central do gomo, em pixels da arte (espinhos para cima)

static var _pedacos: Dictionary = {}

var inicio := Vector2.ZERO
var controle := Vector2.ZERO
var fim := Vector2.ZERO
## Quanto da curva aparece, de 0 (nada) a 1 (do início ao fim). Serve para a cauda sair da parede.
var parte := 1.0
var escala_base := 2.0
var escala_ponta := 1.4
var onda := 0.0  ## amplitude da ondulação, em pixels da tela
var final := "ponta"  ## "ponta", "toco", "toco_cauterizado" ou "" (sem peça no fim)
var espinhos_para_cima := true

var _t := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _pedacos.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		var tex: Texture2D = load(d["imagem"])
		for nome in d["pedacos"]:
			var r: Array = d["pedacos"][nome]
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(r[0], r[1], r[2], r[3])
			_pedacos[nome] = at


func _process(delta: float) -> void:
	_t += delta
	if visible:
		queue_redraw()


func _ponto(s: float) -> Vector2:
	var u := 1.0 - s
	return u * u * inicio + 2.0 * u * s * controle + s * s * fim


func _draw() -> void:
	if parte <= 0.0 or _pedacos.is_empty():
		return
	var gomo: Texture2D = _pedacos["gomo"]
	# comprimento aproximado da curva
	var comprimento := 0.0
	var antes := inicio
	for i in range(1, 17):
		var p := _ponto(i / 16.0)
		comprimento += antes.distance_to(p)
		antes = p
	var passo := gomo.get_width() * 0.75  # em pixels da arte; os gomos se sobrepõem um pouco
	var desenhado := 0.0
	var limite := comprimento * parte
	var ultimo := inicio
	var ang_ultimo := 0.0
	var esc_ultima := escala_base
	while desenhado < limite:
		var s := desenhado / maxf(comprimento, 1.0)
		var esc := lerpf(escala_base, escala_ponta, s)
		var p := _ponto(s)
		var dir := (_ponto(minf(s + 0.01, 1.0)) - _ponto(maxf(s - 0.01, 0.0))).normalized()
		var normal := dir.orthogonal()
		p += normal * sin(desenhado * 0.05 + _t * 6.0) * onda * (0.3 + s)
		_desenhar(gomo, p, dir.angle(), esc, CENTRO_Y)
		ultimo = p
		ang_ultimo = dir.angle()
		esc_ultima = esc
		desenhado += passo * esc
	if final != "" and _pedacos.has(final):
		var tex: Texture2D = _pedacos[final]
		if final == "ponta":
			_desenhar(tex, ultimo + Vector2.from_angle(ang_ultimo) * passo * esc_ultima * 0.5, ang_ultimo, esc_ultima, CENTRO_Y, true)
		else:  # toco: o corte aponta para onde a corrente ia
			draw_set_transform(ultimo, ang_ultimo + PI / 2.0, Vector2(esc_ultima, esc_ultima))
			draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height() * 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _desenhar(tex: Texture2D, p: Vector2, ang: float, esc: float, cy: float, da_esquerda := false) -> void:
	# virado para a esquerda, a textura ficaria de cabeça para baixo: espelha na vertical
	var vira := 1.0 if (absf(wrapf(ang, -PI, PI)) <= PI / 2.0) == espinhos_para_cima else -1.0
	draw_set_transform(p, ang, Vector2(esc, esc * vira))
	var x := 0.0 if da_esquerda else -tex.get_width() / 2.0
	draw_texture(tex, Vector2(x, -cy))
