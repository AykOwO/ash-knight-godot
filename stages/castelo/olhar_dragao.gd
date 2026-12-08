class_name OlharDragao
extends Node2D
## O olho do Dragão numa janela do salão: um facho de luz que varre o chão de um lado para o outro.
## Paredes, colunas e estátuas (camada 1) fazem sombra. Se o cavaleiro fica no facho, o olho trava
## nele, o segue e manda fogo onde ele está (FogoDragao), que queima também os inimigos.
## Números em stages/castelo/data/olhar.json.

const ARQUIVO := "res://stages/castelo/data/olhar.json"
const COR_FACHO := Color(1.0, 0.75, 0.35, 0.22)
const COR_FACHO_TRAVADO := Color(1.0, 0.35, 0.15, 0.3)

var dados := {}
var angulo := 0.0           # graus; 0 = direita, 90 = baixo
var travado := false        # o olho te viu e está te seguindo
var _sentido := 1.0
var _visto_por := 0.0       # há quanto tempo o cavaleiro está no facho
var _sumido_por := 0.0      # há quanto tempo, travado, o olho não te vê
var _proximo_fogo := 0.0
var _alerta := 0.0          # tempo que o olho fica preso no cavaleiro depois do sino (não o perde)
var _pontos := PackedVector2Array()
var _material := CanvasItemMaterial.new()


func _ready() -> void:
	add_to_group("olhar_dragao")
	var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not lido is Dictionary:
		push_error("Olhar sem dados: %s" % ARQUIVO)
		set_physics_process(false)
		return
	dados = lido
	angulo = _n("varredura_de_graus")
	_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _material
	z_index = 5
	# o salão fica na penumbra, para o facho aparecer
	var penumbra := CanvasModulate.new()
	penumbra.color = Color(0.55, 0.5, 0.6)
	get_parent().add_child.call_deferred(penumbra)


func _n(chave: String) -> float:
	return float(dados[chave])


func _physics_process(delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var ve := jogador != null and _ve(jogador)
	if travado:
		_seguir(jogador, ve, delta)
	else:
		_varrer(delta)
		_visto_por = _visto_por + delta if ve else 0.0
		if _visto_por >= _n("tempo_para_ver"):
			_travar()
	_calcular_facho()
	queue_redraw()


func _varrer(delta: float) -> void:
	angulo += _sentido * _n("varredura_graus_por_segundo") * delta
	if angulo >= _n("varredura_ate_graus"):
		angulo = _n("varredura_ate_graus")
		_sentido = -1.0
	elif angulo <= _n("varredura_de_graus"):
		angulo = _n("varredura_de_graus")
		_sentido = 1.0


func _travar() -> void:
	travado = true
	_sumido_por = 0.0
	_proximo_fogo = 0.0
	Sons.tocar("aviso_ataque", -4.0)


func _seguir(jogador: Node2D, ve: bool, delta: float) -> void:
	if jogador != null:
		var alvo := rad_to_deg((jogador.global_position - global_position).angle())
		var dif := wrapf(alvo - angulo, -180.0, 180.0)
		var passo := _n("seguir_graus_por_segundo") * delta
		angulo += clampf(dif, -passo, passo)
		angulo = clampf(angulo, _n("varredura_de_graus"), _n("varredura_ate_graus"))
	_sumido_por = 0.0 if ve else _sumido_por + delta
	_alerta = maxf(_alerta - delta, 0.0)
	if _sumido_por >= _n("perder_de_vista") and _alerta <= 0.0:
		travado = false  # te perdeu: volta a varrer de onde parou
		_visto_por = 0.0
		return
	_proximo_fogo -= delta
	if ve and _proximo_fogo <= 0.0:
		_proximo_fogo = _n("fogo_intervalo")
		_soltar_fogo(jogador.global_position)


## O Sineiro tocou o sino: o olho vira direto para o cavaleiro e fica preso nele por um tempo,
## mesmo que ele se esconda (o fogo só cai quando o olho o vê de fato).
func alertar() -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	if not travado:
		_travar()
	_alerta = _n("alerta_duracao")
	var alvo := rad_to_deg((jogador.global_position - global_position).angle())
	alvo = angulo + wrapf(alvo - angulo, -180.0, 180.0)  # mesma volta que "angulo" (130 a 230)
	angulo = clampf(alvo, _n("varredura_de_graus"), _n("varredura_ate_graus"))


func _soltar_fogo(onde: Vector2) -> void:
	var fogo := FogoDragao.new()
	get_parent().add_child(fogo)
	fogo.iniciar(onde, _n("fogo_raio"), _n("fogo_aviso"), _n("fogo_duracao"), int(_n("fogo_dano")))


## O cavaleiro está dentro do cone e sem nada (camada 1) entre ele e o olho?
func ve_ponto(p: Vector2) -> bool:
	var para := p - global_position
	if para.length() > _n("alcance"):
		return false
	if absf(wrapf(rad_to_deg(para.angle()) - angulo, -180.0, 180.0)) > _n("abertura_graus") / 2.0:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, p, 1)
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _ve(jogador: Node2D) -> bool:
	if jogador.get("caindo") == true or int(jogador.get("vida")) <= 0:
		return false
	return ve_ponto(jogador.global_position)


func _calcular_facho() -> void:
	_pontos = PackedVector2Array([Vector2.ZERO])
	var espaco := get_world_2d().direct_space_state
	var n := int(_n("raios"))
	var ab := _n("abertura_graus")
	for i in n + 1:
		var a := deg_to_rad(angulo - ab / 2.0 + ab * i / n)
		var fim := global_position + Vector2.from_angle(a) * _n("alcance")
		var hit := espaco.intersect_ray(PhysicsRayQueryParameters2D.create(global_position, fim, 1))
		_pontos.append((hit["position"] if not hit.is_empty() else fim) - global_position)


func _draw() -> void:
	if _pontos.size() >= 3:
		draw_colored_polygon(_pontos, COR_FACHO_TRAVADO if travado else COR_FACHO)
	# o olho: amarelo com a pupila em fenda, vermelho quando te vê
	var cor := Color(1.0, 0.3, 0.1) if travado else Color(1.0, 0.85, 0.3)
	draw_circle(Vector2.ZERO, 10.0, cor * Color(1, 1, 1, 0.3))
	draw_circle(Vector2.ZERO, 6.0, cor)
	var d := Vector2.from_angle(deg_to_rad(angulo))
	draw_line(d * 2.0 - d.orthogonal() * 4.5, d * 2.0 + d.orthogonal() * 4.5, Color(0.1, 0.02, 0.0), 2.0)
