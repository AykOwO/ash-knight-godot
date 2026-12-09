class_name Inimigo
extends CharacterBody2D
## Inimigo genérico guiado por dados (JSON): persegue o cavaleiro e repete um ciclo de ataques.
## Todo ataque é telegrafado: o inimigo fica laranja antes de bater e pode ser aparado (parry).
## Para criar um inimigo novo: uma cena com este script + um JSON no formato de `verme/data/verme.json`.

signal morreu(inimigo: Inimigo)
signal vida_mudou(atual: int, maxima: int)

enum Estado { OCIOSO, PERSEGUE, AVISO, ATAQUE, DESCANSO, ATORDOADO, MORTO }

const COR_AVISO := Color(1.0, 0.65, 0.2)
const COR_ATORDOADO := Color(0.5, 0.85, 1.0)

@export_file("*.json") var arquivo_dados: String
@export var cor_normal := Color(0.4, 0.6, 0.3)
@export var avisa_com_cor := true  # false: sem tom laranja antes de bater (inimigos comuns de arte pronta)

var dados: Dictionary = {}
var vida := 0
var vida_maxima := 0
var estado := Estado.OCIOSO

var _ciclo_i := 0
var _acao_id := 0
var _piscando := false
var _acertados: Array[Area2D] = []
var _jogador: Node2D
var _dir_ataque := Vector2.RIGHT
var _ataque_atual: Dictionary = {}
var _olhar := "down"  # para quem tem animações por direção (_left, _right...)
var empurra := 0.0  # força do empurrão do ataque atual (lida pelo cavaleiro ao ser atingido)
var _recuo := Vector2.ZERO  # empurrão do golpe do cavaleiro; some sozinho
var _caindo := false
var _contato: Area2D  # dano por encostar (só inimigos comuns); a rolagem do cavaleiro atravessa sem dano
var _parry_critico := false
var _ultimo_nome := ""
var _proximo_nome := ""  # ataque já sorteado (JSON "aleatorio": true)

@onready var corpo: ColorRect = $Corpo
@onready var ataque: Area2D = $Ataque
@onready var ataque_forma: CollisionShape2D = $Ataque/Forma
@onready var ataque_visual: ColorRect = $Ataque/Visual
@onready var sprite := get_node_or_null("Sprite") as AnimatedSprite2D  # opcional: arte animada


func _ready() -> void:
	var lido = JSON.parse_string(FileAccess.get_file_as_string(arquivo_dados))
	if lido is Dictionary:
		dados = lido
	else:
		push_error("Inimigo sem dados válidos: %s" % arquivo_dados)
		set_physics_process(false)
		return
	if sprite == null and dados.has("arte"):
		# arte em folha + JSON (FolhaSprites); "arte_pes": onde ficam os pés em relação ao nó
		var pes: Array = dados.get("arte_pes", [0, 8])
		sprite = FolhaSprites.criar_sprite(str(dados["arte"]), Vector2(pes[0], pes[1]))
		if sprite != null:
			add_child(sprite)
	vida_maxima = ModoTeste.vida(int(dados["vida"]))
	vida = vida_maxima
	if not bool(dados.get("voa", false)):
		set_collision_mask_value(8, true)  # não anda sobre o abismo das ruínas (camada 8)
	ataque_forma.shape = RectangleShape2D.new()  # uma forma própria por inimigo
	ataque.area_entered.connect(_ao_ataque_acertar)
	_criar_contato()
	$Hurtbox.atingido.connect(_ao_ser_atingido)
	if sprite != null:
		corpo.visible = false
		_tocar("dormir" if _achar_anim("dormir") != "" else "parado")
	_atualizar_cor()


func _physics_process(_delta: float) -> void:
	if _jogador == null:
		_jogador = get_tree().get_first_node_in_group("jogador") as Node2D
		if _jogador == null:
			return
	var para := _jogador.global_position - global_position
	var distancia := para.length()
	if sprite != null and estado != Estado.ATAQUE and estado != Estado.AVISO and estado != Estado.MORTO:
		if sprite.has_meta("ancora"):
			FolhaSprites.virar(sprite, para.x if absf(para.x) > 2.0 else 0.0)  # folha de FolhaSprites
		elif dados.get("flip", true):
			if absf(para.x) > 2.0:
				sprite.flip_h = para.x < 0.0
		else:
			var novo := ("right" if para.x > 0.0 else "left") if absf(para.x) > absf(para.y) \
					else ("down" if para.y > 0.0 else "up")
			if novo != _olhar:
				_olhar = novo
				_atualizar_arte()
	match estado:
		Estado.OCIOSO:
			velocity = Vector2.ZERO
			if distancia <= float(dados["deteccao"]) and _enxerga(_jogador):
				_despertar()
		Estado.PERSEGUE:
			var proximo := _proximo_ataque()
			if distancia <= float(_dados_ataque(proximo)["alcance"]) and _enxerga(_jogador):
				velocity = Vector2.ZERO
				_atacar(proximo)
			else:
				velocity = (_rumo() - global_position).normalized() * float(dados["velocidade"])
			if distancia > float(dados["deteccao"]) * 1.5:
				estado = Estado.OCIOSO
		Estado.ATAQUE:
			velocity = _dir_ataque * float(_ataque_atual.get("avanco", 0.0))
		_:
			velocity = Vector2.ZERO
	if estado != Estado.MORTO:
		velocity += _recuo
	move_and_slide()
	_atualizar_recuo(_delta)
	_checar_contato()


# --- dano de contato ---------------------------------------------------------

func _criar_contato() -> void:
	if is_in_group("chefe") or int(dados.get("dano_contato", 1)) <= 0:
		return
	_contato = Area2D.new()
	_contato.collision_layer = 0
	_contato.collision_mask = 32  # hurtbox_jogador
	_contato.monitorable = false
	var forma := CollisionShape2D.new()
	var base := $Colisao as CollisionShape2D
	var r := RectangleShape2D.new()
	r.size = (base.shape as RectangleShape2D).size + Vector2(4, 4)
	forma.shape = r
	forma.position = base.position
	_contato.add_child(forma)
	add_child(_contato)


## Encostar no inimigo machuca, a não ser que ele esteja atordoado/dormindo ou o cavaleiro esteja rolando.
func _checar_contato() -> void:
	if _contato == null or estado == Estado.MORTO or estado == Estado.ATORDOADO or estado == Estado.OCIOSO:
		return
	if _jogador != null and _jogador.has_method("rolando") and _jogador.rolando():
		return
	for area in _contato.get_overlapping_areas():
		if area.has_method("receber_golpe"):
			empurra = float(dados.get("empurra_contato", 60.0))
			area.receber_golpe(int(dados.get("dano_contato", 1)), self)
			return


# --- recuo e queda no abismo (ruínas) ------------------------------------------

## Enquanto recua do golpe, o abismo não segura o inimigo; se ele parar em cima, cai e morre.
func _atualizar_recuo(delta: float) -> void:
	if _recuo == Vector2.ZERO:
		return
	_recuo = _recuo.move_toward(Vector2.ZERO, 900.0 * delta)
	var chao := get_tree().get_first_node_in_group("chao_ruinas")
	if chao and not _caindo and estado != Estado.MORTO and chao.eh_abismo(global_position):
		_cair()
		return
	if _recuo == Vector2.ZERO and not bool(dados.get("voa", false)):
		set_collision_mask_value(8, true)


func _cair() -> void:
	_caindo = true
	vida = 0
	vida_mudou.emit(vida, vida_maxima)
	Sons.tocar_em(_som("morte", "inimigo_morte"), global_position, -3.0)
	estado = Estado.MORTO
	_acao_id += 1
	_recuo = Vector2.ZERO
	velocity = Vector2.ZERO
	_desligar_hitbox()
	$Colisao.set_deferred("disabled", true)
	$Hurtbox/Forma.set_deferred("disabled", true)
	morreu.emit(self)
	var t := create_tween().set_parallel()
	t.tween_property(self, "scale", scale * 0.1, 0.45)
	t.tween_property(self, "modulate", Color(0.2, 0.2, 0.2, 0.0), 0.45)
	t.chain().tween_callback(queue_free)


func _proximo_ataque() -> String:
	var ciclo: Array = dados["ciclo"]
	if not bool(dados.get("aleatorio", false)):
		return ciclo[_ciclo_i % ciclo.size()]
	# sorteia (sem repetir o último) entre os ataques; prefere os que alcançam o cavaleiro agora
	if _proximo_nome == "":
		var distancia := global_position.distance_to(_jogador.global_position) if _jogador != null else 0.0
		var opcoes: Array = []
		for nome in dados["ataques"].keys():
			if nome != _ultimo_nome:
				opcoes.append(nome)
		var perto: Array = opcoes.filter(func(n): return float(_dados_ataque(n)["alcance"]) >= distancia)
		if not perto.is_empty() and randf() < 0.75:
			opcoes = perto
		_proximo_nome = opcoes[randi() % opcoes.size()]
	return _proximo_nome


func _dados_ataque(nome: String) -> Dictionary:
	return dados["ataques"][nome]


func _atacar(nome: String) -> void:
	var a := _dados_ataque(nome)
	_acao_id += 1
	var id := _acao_id
	_ciclo_i += 1
	_ultimo_nome = nome
	_proximo_nome = ""
	_ataque_atual = a
	empurra = float(a.get("empurra", 0.0))
	_acertados.clear()
	_dir_ataque = (_jogador.global_position - global_position).normalized()
	_preparar_hitbox(a)
	estado = Estado.AVISO
	_atualizar_cor()
	_tocar_ataque(a, float(a["aviso"]) * _fator("aviso"))
	var som_aviso := str(a.get("som_aviso", ""))
	if som_aviso == "" and avisa_com_cor and (int(a["dano"]) > 0 or a.has("projetil")):
		som_aviso = "aviso_ataque"  # o aviso laranja também avisa com som
	if som_aviso != "":
		Sons.tocar_em(som_aviso, global_position, -6.0)
	await _esperar(float(a["aviso"]) * _fator("aviso") * _jitter())
	if id != _acao_id:
		return  # aparado ou morto durante o aviso
	estado = Estado.ATAQUE
	var som_ataque := str(a.get("som_ataque", ""))
	if som_ataque == "" and int(a["dano"]) > 0:
		som_ataque = "inimigo_ataque"
	if som_ataque != "":
		Sons.tocar_em(som_ataque, global_position, -4.0)
	if a.has("projetil"):
		_disparar(a["projetil"])
	if a.has("linha_fogo"):
		_cuspir_linha(a["linha_fogo"])
	if int(a["dano"]) > 0:
		ataque.monitoring = true
		ataque_visual.visible = true
	_atualizar_cor()
	await _esperar(float(a["ativo"]))
	if id != _acao_id:
		return
	_desligar_hitbox()
	estado = Estado.DESCANSO
	await _esperar(float(a.get("descanso", dados["descanso"])) * _fator("descanso") * _jitter())
	if id != _acao_id:
		return
	estado = Estado.PERSEGUE
	_atualizar_cor()


## Variação aleatória dos tempos (JSON "aleatorio"): o chefe fica menos previsível.
func _jitter() -> float:
	return randf_range(0.7, 1.3) if bool(dados.get("aleatorio", false)) else 1.0


## Multiplicador da fase atual (o JSON pode ter "fases": [{"vida_ate": 0.5, "aviso": 0.8, "descanso": 0.6}]).
## Quanto menos vida, mais rápido o inimigo telegrafa e menos ele descansa.
func _fator(chave: String) -> float:
	var fator := 1.0
	var fracao := float(vida) / float(vida_maxima)
	for fase in dados.get("fases", []):
		if fracao <= float(fase["vida_ate"]):
			fator = float(fase.get(chave, 1.0))
	return fator


func _preparar_hitbox(a: Dictionary) -> void:
	var tamanho := Vector2(float(a["hitbox_tamanho"][0]), float(a["hitbox_tamanho"][1]))
	var deslocamento := float(a["hitbox_deslocamento"])
	(ataque_forma.shape as RectangleShape2D).size = tamanho
	ataque.rotation = _dir_ataque.angle()
	ataque_forma.position = Vector2(deslocamento, 0)
	ataque_visual.offset_left = deslocamento - tamanho.x / 2.0
	ataque_visual.offset_right = deslocamento + tamanho.x / 2.0
	ataque_visual.offset_top = -tamanho.y / 2.0
	ataque_visual.offset_bottom = tamanho.y / 2.0


## Ataque de tiro: o JSON do ataque traz "projetil" (velocidade, dano, tempo, origem, textura).
## Opcional: "quantidade" e "abertura" (graus) para um leque de tiros (360 = anel em volta);
## "escala" (tamanho, padrão 1,5), "quiques" (rebate nas paredes) e "giro".
func _disparar(p: Dictionary) -> void:
	var n := int(p.get("quantidade", 1))
	var abertura := deg_to_rad(float(p.get("abertura", 0.0)))
	for i in n:
		var dir := _dir_ataque
		if abertura >= TAU - 0.01:
			dir = _dir_ataque.rotated(TAU * float(i) / float(n))  # anel completo em volta do inimigo
		elif n > 1:
			dir = _dir_ataque.rotated(lerpf(-abertura / 2.0, abertura / 2.0, float(i) / float(n - 1)))
		var tiro := Projetil.new()
		tiro.quiques = int(p.get("quiques", 0))
		tiro.giro = float(p.get("giro", 0.0))
		tiro.scale = Vector2.ONE * float(p.get("escala", 1.5))  # projéteis maiores (pedido do Ayko)
		get_parent().add_child(tiro)
		var saida := global_position + dir * float(p.get("origem", 16.0))
		# colado na parede, o tiro nasceria dentro dela e a atravessaria: nasce no próprio inimigo
		var consulta := PhysicsRayQueryParameters2D.create(global_position, saida, 1)
		if not get_world_2d().direct_space_state.intersect_ray(consulta).is_empty():
			saida = global_position
		tiro.global_position = saida
		tiro.iniciar(dir, float(p["velocidade"]), int(p["dano"]), float(p.get("tempo", 2.0)), str(p.get("textura", "")))


## Ataque "linha_fogo": labaredas no chão (ChamaChao), uma atrás da outra na direção do ataque,
## até a parede. JSON: pedacos, espaco, intervalo, duracao, raio, dano.
func _cuspir_linha(l: Dictionary) -> void:
	var espaco := get_world_2d().direct_space_state
	var anterior := global_position
	for i in int(l["pedacos"]):
		var ponto := global_position + _dir_ataque * float(l["espaco"]) * (i + 1)
		var q := PhysicsRayQueryParameters2D.create(anterior, ponto, 1)
		if not espaco.intersect_ray(q).is_empty():
			return  # bateu na parede ou numa coluna
		anterior = ponto
		var chama := ChamaChao.new()
		get_parent().add_child(chama)
		chama.iniciar(ponto, float(l["raio"]), float(l["duracao"]), int(l["dano"]), self)
		await _esperar(float(l["intervalo"]))
		if estado == Estado.MORTO:
			return


func _desligar_hitbox() -> void:
	ataque.set_deferred("monitoring", false)
	ataque_visual.visible = false


func _ao_ataque_acertar(area: Area2D) -> void:
	if area in _acertados or not area.has_method("receber_golpe"):
		return
	_acertados.append(area)
	area.receber_golpe(int(_ataque_atual["dano"]), self)


## Chamado pelo cavaleiro quando faz o parry.
func ser_aparado() -> void:
	if estado == Estado.MORTO:
		return
	_acao_id += 1
	var id := _acao_id
	_desligar_hitbox()
	estado = Estado.ATORDOADO
	_parry_critico = true
	_atualizar_cor()
	_tocar("dano")
	await _esperar(float(dados.get("tempo_parry", 1.2)))
	_parry_critico = false
	if id == _acao_id and estado == Estado.ATORDOADO:
		estado = Estado.PERSEGUE
		_atualizar_cor()


func _ao_ser_atingido(dano: int, _origem: Node) -> void:
	if estado == Estado.MORTO:
		return
	if estado == Estado.ATORDOADO:
		# aparado: golpe crítico (multiplicador maior que o do simples atordoamento)
		dano *= int(dados.get("multiplicador_parry", 3)) if _parry_critico else int(dados["multiplicador_dano_atordoado"])
		if _parry_critico:
			Sons.tocar_em("espada_acerta_carne", global_position, -1.0)
			_piscar_critico()
	vida = maxi(vida - dano, 0)
	vida_mudou.emit(vida, vida_maxima)
	if vida <= 0:
		_morrer()
		return
	_recuar(_origem)
	Sons.tocar_em(_som("dano", "inimigo_dano"), global_position, -5.0)
	_piscando = true
	_atualizar_cor()
	await _esperar(0.1)
	_piscando = false
	_atualizar_cor()


func _piscar_critico() -> void:
	var alvo: CanvasItem = sprite if sprite != null else corpo
	alvo.modulate = Color(3, 2.4, 0.6)
	var t := create_tween()
	t.tween_interval(0.12)
	t.tween_callback(_atualizar_cor)


## O golpe do cavaleiro empurra o inimigo para longe dele (JSON "recuo"; chefes não recuam).
func _recuar(origem: Node) -> void:
	var forca := float(dados.get("recuo", 0.0 if is_in_group("chefe") else 180.0))
	if forca <= 0.0 or not (origem is Node2D) or not origem.is_in_group("jogador"):
		return
	var dir := (global_position - (origem as Node2D).global_position).normalized()
	_recuo = dir * forca
	set_collision_mask_value(8, false)  # pode ser empurrado para o abismo


## Som de dano ou de morte: o JSON pode trazer "sons": {"dano": ..., "morte": ...}.
func _som(chave: String, padrao: String) -> String:
	return str(dados.get("sons", {}).get(chave, padrao))


func _morrer() -> void:
	Sons.tocar_em(_som("morte", "inimigo_morte"), global_position, -3.0)
	estado = Estado.MORTO
	_acao_id += 1
	velocity = Vector2.ZERO
	_desligar_hitbox()
	$Colisao.set_deferred("disabled", true)
	$Hurtbox/Forma.set_deferred("disabled", true)
	morreu.emit(self)
	var t := create_tween()
	if _achar_anim("morrer") != "":
		_tocar("morrer")
		t.tween_interval(_duracao_anim("morrer"))
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)


func _atualizar_cor() -> void:
	if sprite != null:
		_atualizar_arte()
		return
	if _piscando:
		corpo.color = Color.WHITE
		return
	match estado:
		Estado.AVISO:
			corpo.color = COR_AVISO
		Estado.ATORDOADO:
			corpo.color = COR_ATORDOADO
		_:
			corpo.color = cor_normal


## Com arte animada: a cor vira um tom sobre o sprite (laranja = aviso, azul = atordoado).
func _atualizar_arte() -> void:
	if _piscando:
		sprite.modulate = Color(3, 3, 3)
		return
	match estado:
		Estado.AVISO:
			sprite.modulate = COR_AVISO if avisa_com_cor else Color.WHITE
		Estado.ATORDOADO:
			sprite.modulate = COR_ATORDOADO
		_:
			sprite.modulate = Color.WHITE
	if estado == Estado.PERSEGUE:
		_tocar("voar")
	elif estado == Estado.DESCANSO:
		_tocar("parado")


## Procura a animação pelo nome do jogo: troca pelo nome da arte (JSON "animacoes") e prefere a versão da direção.
func _achar_anim(nome: String) -> String:
	if sprite == null:
		return ""
	var arte: String = str(dados.get("animacoes", {}).get(nome, nome))
	for candidata in [arte + "_" + _olhar, arte]:
		if sprite.sprite_frames.has_animation(candidata):
			return candidata
	return ""


func _tocar(nome: String) -> void:
	var anim := _achar_anim(nome)
	if anim != "":
		sprite.speed_scale = 1.0
		if sprite.animation != anim or not sprite.is_playing():
			sprite.play(anim)


func _duracao_anim(nome: String) -> float:
	var anim := _achar_anim(nome)
	var q := sprite.sprite_frames
	return q.get_frame_count(anim) / q.get_animation_speed(anim)


## A animação do ataque se estica para ocupar o aviso e o golpe (o aviso laranja é o tempo certo de reagir).
func _tocar_ataque(a: Dictionary, aviso: float) -> void:
	var nome := str(a.get("anim", ""))
	if _achar_anim(nome) == "":
		return
	sprite.play(_achar_anim(nome))
	sprite.speed_scale = _duracao_anim(nome) / maxf(aviso + float(a["ativo"]), 0.05)


## Inimigo parado que percebe o cavaleiro: acorda (se tiver animação) e depois persegue.
func _despertar() -> void:
	if _achar_anim("acordar") == "":
		estado = Estado.PERSEGUE
		_atualizar_cor()
		return
	_acao_id += 1
	var id := _acao_id
	estado = Estado.DESCANSO
	_tocar("acordar")
	await _esperar(_duracao_anim("acordar"))
	if id == _acao_id and estado == Estado.DESCANSO:
		estado = Estado.PERSEGUE
		_atualizar_cor()


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


## Para onde andar: direto no cavaleiro, ou pelo caminho do labirinto (sem agarrar nas paredes).
func _rumo() -> Vector2:
	var lab := get_tree().get_first_node_in_group("labirinto")
	if lab != null:
		return lab.proximo_ponto(global_position, _jogador.global_position)
	return _jogador.global_position


## Sem parede no meio? (no labirinto o inimigo não percebe o cavaleiro através das paredes)
func _enxerga(alvo: Node2D) -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(global_position, alvo.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()
