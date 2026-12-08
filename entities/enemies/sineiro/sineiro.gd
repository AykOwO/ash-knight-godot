class_name Sineiro
extends Inimigo
## Sineiro (salão do castelo): servo pequeno e fraco que foge do cavaleiro. Quando o vê, sacode o
## sino (aviso de "toque_aviso" s) e, se não for morto antes, toca: o olho do Dragão vira direto para
## o cavaleiro e fica preso nele (OlharDragao.alertar). Toca de novo a cada "toque_intervalo" s.

var _recarga := 0.0
var _tocando := false
var _sacode := 0.0  # tempo do sino balançando (desenho)


func _ready() -> void:
	super()
	_recarga = float(dados.get("toque_primeiro", 2.0))


func _physics_process(delta: float) -> void:
	if estado == Estado.MORTO:
		return
	if _jogador == null:
		_jogador = get_tree().get_first_node_in_group("jogador") as Node2D
		if _jogador == null:
			return
	var para := _jogador.global_position - global_position
	var dist := para.length()
	var ve := dist <= float(dados["deteccao"]) and _enxerga(_jogador)
	_recarga -= delta
	velocity = Vector2.ZERO
	if not _tocando:
		if ve and _recarga <= 0.0 and get_tree().get_first_node_in_group("olhar_dragao") != null:
			_tocar_sino()
		elif dist < float(dados["fuga"]):
			velocity = _rota_de_fuga(-para.normalized()) * float(dados["velocidade"])
	_virar_para(velocity if velocity.length() > 1.0 else para)
	_tocar("voar" if velocity.length() > 1.0 else "parado")
	velocity += _recuo
	move_and_slide()
	_atualizar_recuo(delta)
	if _tocando:
		_sacode += delta
	queue_redraw()


## Foge para longe; encostado numa parede, escorrega para o lado em vez de travar.
func _rota_de_fuga(dir: Vector2) -> Vector2:
	var espaco := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + dir * 20.0, 1)
	var hit := espaco.intersect_ray(q)
	if hit.is_empty():
		return dir
	var lado: Vector2 = dir.slide(hit["normal"])
	if lado.length() < 0.2:
		lado = Vector2(hit["normal"]).orthogonal()
	return lado.normalized()


func _virar_para(v: Vector2) -> void:
	if v.length() < 0.5:
		return
	var novo := ("right" if v.x > 0.0 else "left") if absf(v.x) > absf(v.y) else ("down" if v.y > 0.0 else "up")
	_olhar = novo  # _tocar escolhe a animação da direção


func _tocar_sino() -> void:
	_tocando = true
	_sacode = 0.0
	_acao_id += 1
	var id := _acao_id
	Sons.tocar_em("aviso_ataque", global_position, -4.0)
	await _esperar(float(dados["toque_aviso"]))
	if id != _acao_id or estado == Estado.MORTO:
		return
	Sons.tocar("sino_alarme", -2.0)
	var olho := get_tree().get_first_node_in_group("olhar_dragao")
	if olho != null:
		olho.alertar()
	_tocando = false
	_recarga = float(dados["toque_intervalo"])


func _draw() -> void:
	if estado == Estado.MORTO:
		return
	# o sino na mão, acima da cabeça; balança e brilha enquanto ele se prepara para tocar
	var giro := sin(_sacode * 30.0) * 0.6 if _tocando else 0.0
	var base := Vector2(0, -12)
	var cor := Color(1.0, 0.85, 0.3) if _tocando else Color(0.8, 0.6, 0.25)
	draw_set_transform(base, giro, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-1, -3), Vector2(1, -3), Vector2(3, 2), Vector2(-3, 2)]), cor)
	draw_line(Vector2(-3, 2), Vector2(3, 2), cor.darkened(0.4), 1.0)
	draw_circle(Vector2(0, 3), 0.8, cor.darkened(0.5))
	draw_set_transform(Vector2.ZERO)
	if _tocando:
		draw_arc(base, 6.0 + fmod(_sacode * 12.0, 4.0), 0.0, TAU, 16, Color(1.0, 0.85, 0.3, 0.6), 1.0)
