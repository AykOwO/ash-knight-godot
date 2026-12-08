class_name Labirinto
extends Node2D
## Labirinto da caverna, montado em código a partir de uma semente fixa: é sempre o mesmo labirinto,
## dá para decorar o caminho. Cada célula tem 64 px (corredor de 48 + parede de 16).
## As paredes têm colisão, arte (tiles do Rafael) e bloqueiam a luz (LightOccluder2D):
## com a sala escura, o cavaleiro só enxerga o corredor em que está.

const CELULA := 64
const PAREDE := 16

@export var colunas := 15
@export var linhas := 8
@export var semente := 7
@export var atalhos := 6  # paredes extras abertas: alguns caminhos em círculo, não só becos
@export var saida_oeste := 4  # linha da abertura na parede da esquerda (-1 = nenhuma)
@export var saida_leste := 3  # linha da abertura na parede da direita (-1 = nenhuma)
@export var texturas_piso: Array[Texture2D] = []
@export var texturas_parede: Array[Texture2D] = []

const REVESTIMENTO := preload("res://common/mundo/revestimento.gd")

# passagens abertas: chave "i,j>i2,j2" (sempre da menor para a maior)
var _abertas := {}


func _ready() -> void:
	add_to_group("labirinto")
	_gerar()
	var piso := Node2D.new()
	piso.set_script(REVESTIMENTO)
	piso.texturas = texturas_piso
	piso.tamanho = tamanho()
	piso.semente = semente
	piso.z_index = -1
	add_child(piso)
	_construir_paredes()


func tamanho() -> Vector2:
	return Vector2(colunas * CELULA + PAREDE, linhas * CELULA + PAREDE)


## Centro de uma célula, em coordenadas da sala (para pôr inimigos, fogueira e entradas).
static func centro(i: int, j: int) -> Vector2:
	return Vector2(i * CELULA + PAREDE + 24, j * CELULA + PAREDE + 24)


func _chave(a: Vector2i, b: Vector2i) -> String:
	if a.x > b.x or (a.x == b.x and a.y > b.y):
		var t := a
		a = b
		b = t
	return "%d,%d>%d,%d" % [a.x, a.y, b.x, b.y]


func _aberta(a: Vector2i, b: Vector2i) -> bool:
	return _abertas.has(_chave(a, b))


func _gerar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var visitada := {}
	var pilha: Array[Vector2i] = [Vector2i(0, 0)]
	visitada[Vector2i(0, 0)] = true
	var dirs := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
	while not pilha.is_empty():
		var atual: Vector2i = pilha.back()
		var vizinhas: Array[Vector2i] = []
		for d in dirs:
			var v: Vector2i = atual + d
			if v.x >= 0 and v.y >= 0 and v.x < colunas and v.y < linhas and not visitada.has(v):
				vizinhas.append(v)
		if vizinhas.is_empty():
			pilha.pop_back()
			continue
		var prox := vizinhas[rng.randi() % vizinhas.size()]
		_abertas[_chave(atual, prox)] = true
		visitada[prox] = true
		pilha.append(prox)
	var feitos := 0
	var tentativas := 0
	while feitos < atalhos and tentativas < 500:
		tentativas += 1
		var c := Vector2i(rng.randi() % colunas, rng.randi() % linhas)
		var d: Vector2i = [Vector2i.RIGHT, Vector2i.DOWN][rng.randi() % 2]
		var v := c + d
		if v.x < colunas and v.y < linhas and not _aberta(c, v):
			_abertas[_chave(c, v)] = true
			feitos += 1


func _construir_paredes() -> void:
	var corpo := StaticBody2D.new()
	corpo.name = "Paredes"
	add_child(corpo)
	var cantos := {}
	# paredes horizontais (linha y = j), juntando trechos seguidos num só retângulo
	for j in linhas + 1:
		var inicio := -1
		for i in colunas + 1:
			var tem := i < colunas and (j == 0 or j == linhas or not _aberta(Vector2i(i, j - 1), Vector2i(i, j)))
			if tem and inicio < 0:
				inicio = i
			elif not tem and inicio >= 0:
				_parede(corpo, Rect2(inicio * CELULA, j * CELULA, (i - inicio) * CELULA + PAREDE, PAREDE))
				for k in range(inicio, i + 1):
					cantos[Vector2i(k, j)] = true
				inicio = -1
	# paredes verticais (coluna x = i), com as aberturas das portas
	for i in colunas + 1:
		var inicio := -1
		for j in linhas + 1:
			var tem := j < linhas
			if tem:
				if i == 0:
					tem = j != saida_oeste
				elif i == colunas:
					tem = j != saida_leste
				else:
					tem = not _aberta(Vector2i(i - 1, j), Vector2i(i, j))
			if tem and inicio < 0:
				inicio = j
			elif not tem and inicio >= 0:
				_parede(corpo, Rect2(i * CELULA, inicio * CELULA, PAREDE, (j - inicio) * CELULA + PAREDE))
				for k in range(inicio, j + 1):
					cantos[Vector2i(i, k)] = true
				inicio = -1
	# pilares soltos nos cantos que nenhuma parede tocou
	for i in colunas + 1:
		for j in linhas + 1:
			if not cantos.has(Vector2i(i, j)):
				_parede(corpo, Rect2(i * CELULA, j * CELULA, PAREDE, PAREDE))


func _parede(corpo: StaticBody2D, r: Rect2) -> void:
	var forma := CollisionShape2D.new()
	var ret := RectangleShape2D.new()
	ret.size = r.size
	forma.shape = ret
	forma.position = r.get_center()
	corpo.add_child(forma)
	var visual := Node2D.new()
	visual.set_script(REVESTIMENTO)
	visual.texturas = texturas_parede
	visual.tamanho = r.size
	visual.semente = int(r.position.x * 7 + r.position.y)
	visual.position = r.position
	add_child(visual)
	var oclusor := LightOccluder2D.new()
	var poli := OccluderPolygon2D.new()
	poli.polygon = PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)])

	poli.cull_mode = OccluderPolygon2D.CULL_COUNTER_CLOCKWISE  # a face da parede virada para a luz fica iluminada
	oclusor.occluder = poli
	add_child(oclusor)


func celula_de(ponto_local: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi((ponto_local.x - 40.0) / CELULA), 0, colunas - 1),
			clampi(roundi((ponto_local.y - 40.0) / CELULA), 0, linhas - 1))


## Para os inimigos não agarrarem nas paredes: devolve o próximo ponto (global) do caminho
## pelas células até o alvo. Na mesma célula, devolve o próprio alvo.
func proximo_ponto(de: Vector2, alvo: Vector2) -> Vector2:
	var a := celula_de(to_local(de))
	var b := celula_de(to_local(alvo))
	if a == b:
		return alvo
	# busca em largura a partir do alvo: cada célula aponta para o passo seguinte rumo ao alvo
	var veio := {b: b}
	var fila: Array[Vector2i] = [b]
	while not fila.is_empty() and not veio.has(a):
		var c: Vector2i = fila.pop_front()
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if v.x >= 0 and v.y >= 0 and v.x < colunas and v.y < linhas and not veio.has(v) and _aberta(c, v):
				veio[v] = c
				fila.append(v)
	if not veio.has(a):
		return alvo
	var prox: Vector2i = veio[a]
	var meu_centro := centro(a.x, a.y)
	var local := to_local(de)
	# fora do eixo do corredor? primeiro volta para o meio da célula, assim não raspa na quina
	var dir := Vector2(prox - a)
	var desvio := (local - meu_centro) - dir * (local - meu_centro).dot(dir)
	if desvio.length() > 6.0:
		return to_global(meu_centro + dir * (local - meu_centro).dot(dir))
	return to_global(centro(prox.x, prox.y))
