class_name Magia
extends Area2D
## Efeito de uma magia do cavaleiro: aparece como aviso (área transparente), fica ativo causando dano
## e some. Tudo vem do JSON (`magias.json`). Magias com `intervalo_dano` > 0 causam dano em pulsos (sopro).

var _dados: Dictionary = {}
var _dono: Node
var _acertados: Array[Area2D] = []

var _visual := ColorRect.new()
var _sprite: AnimatedSprite2D  ## a arte da magia (se o JSON tiver "arte"); senão, um retângulo colorido
var _loop: AudioStreamPlayer  # som que repete enquanto a magia está ativa (sopro de fogo)


func _exit_tree() -> void:
	Sons.parar_loop(_loop)  # também ao trocar de sala no meio da magia


func iniciar(dados: Dictionary, posicao: Vector2, direcao: Vector2, dono: Node) -> void:
	_dados = dados
	_dono = dono
	global_position = posicao
	rotation = direcao.angle()
	collision_layer = 8   # golpe_jogador
	collision_mask = 16   # hurtbox_inimigo
	monitoring = false
	monitorable = false
	var tamanho := Vector2(float(dados["tamanho"][0]), float(dados["tamanho"][1]))
	var deslocamento := float(dados["deslocamento"])
	var forma := CollisionShape2D.new()
	var retangulo := RectangleShape2D.new()
	retangulo.size = tamanho
	forma.shape = retangulo
	forma.position = Vector2(deslocamento, 0)
	add_child(forma)
	if dados.has("arte"):
		_sprite = FolhaSprites.criar_sprite(str(dados["arte"]), Vector2(deslocamento, 0))
		_sprite.z_index = 1
		add_child(_sprite)
	else:
		_visual.position = Vector2(deslocamento, 0) - tamanho / 2.0
		_visual.size = tamanho
		_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_visual)
	_executar()


func _executar() -> void:
	if _sprite:
		_sprite.modulate = Color(1, 1, 1, 0.45)
		_sprite.play("aviso")
	else:
		_visual.color = _cor("cor_aviso")
	if _dados.has("som_inicio"):
		Sons.tocar(str(_dados["som_inicio"]), -3.0)
	await get_tree().create_timer(float(_dados["aviso"]), true, true).timeout
	if _sprite:
		_sprite.modulate = Color.WHITE
		var frames := _sprite.sprite_frames
		if not frames.get_animation_loop("ativo"):  # os quadros passam durante o tempo ativo
			frames.set_animation_speed("ativo", frames.get_frame_count("ativo") / maxf(float(_dados["ativo"]), 0.05))
		_sprite.play("ativo")
	else:
		_visual.color = _cor("cor_ativo")
	monitoring = true
	if _dados.has("som_loop"):
		_loop = Sons.iniciar_loop(str(_dados["som_loop"]), -6.0)
	var intervalo := float(_dados["intervalo_dano"])
	var duracao := float(_dados["ativo"])
	var decorrido := 0.0
	var proximo_pulso := 0.0
	while decorrido < duracao:
		if intervalo > 0.0 and decorrido >= proximo_pulso:
			_acertados.clear()  # novo pulso: pode acertar de novo
			proximo_pulso += intervalo
		_golpear_sobrepostos()
		await get_tree().physics_frame
		decorrido += get_physics_process_delta_time()
	queue_free()


func _golpear_sobrepostos() -> void:
	for area in get_overlapping_areas():
		if area in _acertados or not area.has_method("receber_golpe"):
			continue
		if _dono is Node2D and not Parede.livre(_dono, area):
			continue  # não atinge através de parede (tenta de novo no próximo quadro)
		_acertados.append(area)
		area.receber_golpe(int(_dados["dano"]), _dono, str(_dados.get("tipo", "")))
		HitStop.aplicar(0.05)


func _cor(chave: String) -> Color:
	var c: Array = _dados[chave]
	return Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
