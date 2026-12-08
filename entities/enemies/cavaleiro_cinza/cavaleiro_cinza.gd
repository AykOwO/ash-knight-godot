class_name CavaleiroCinza
extends Inimigo
## Cavaleiro de Cinza (salão do castelo): o escudo segura os golpes que vêm da frente enquanto ele
## anda ou prepara o golpe. Abre a guarda depois de golpear (descanso), quando é aparado ou se o
## golpe vem de trás. Quando "morre", vira um monte de cinzas e se levanta depois de "renascer"
## segundos. Só morre de vez com fogo (sopro do cavaleiro, fogo do Dragão), que também atravessa o escudo.

const ARTE := "res://entities/enemies/cavaleiro_cinza/arte/cavaleiro_cinza.json"
const CLAREAR := Color(1.4, 1.35, 1.35)  # a arte é escura para o salão na penumbra

var _frente := 1.0          # 1 = olhando para a direita, -1 = esquerda
var _em_cinzas := false
var _cinzas_id := 0


func _ready() -> void:
	sprite = FolhaSprites.criar_sprite(ARTE, Vector2(0, 8))
	if sprite != null:
		sprite.self_modulate = CLAREAR
		add_child(sprite)
	super()


func _physics_process(delta: float) -> void:
	if _em_cinzas:
		velocity = Vector2.ZERO
		return
	super(delta)
	if _jogador != null and sprite != null and estado != Estado.AVISO and estado != Estado.ATAQUE \
			and estado != Estado.MORTO:
		var dx := _jogador.global_position.x - global_position.x
		if absf(dx) > 3.0:
			_frente = signf(dx)
	if sprite != null:
		FolhaSprites.virar(sprite, _frente)


func _escudo_erguido() -> bool:
	return estado == Estado.OCIOSO or estado == Estado.PERSEGUE or estado == Estado.AVISO


func _vem_da_frente(origem: Node) -> bool:
	if not (origem is Node2D):
		return false
	return signf((origem as Node2D).global_position.x - global_position.x) == _frente


func _ao_ser_atingido(dano: int, origem: Node) -> void:
	var fogo: bool = $Hurtbox.ultimo_tipo == "fogo"
	if _em_cinzas:
		if fogo:
			_apagar_de_vez()
		return
	if estado == Estado.MORTO:
		return
	if fogo:
		dano *= int(dados.get("multiplicador_fogo", 2))
	elif _escudo_erguido() and _vem_da_frente(origem):
		_bloquear(origem)
		return
	super(dano, origem)


func _bloquear(origem: Node) -> void:
	Sons.tocar_em("espada_acerta_metal", global_position, -3.0, 0.08)
	if sprite != null and estado != Estado.AVISO:
		sprite.play("block")
		sprite.speed_scale = 1.0
	if origem is Node2D:
		_recuo = (global_position - (origem as Node2D).global_position).normalized() \
				* float(dados.get("recuo_bloqueio", 60.0))


## Sem fogo, a "morte" vira cinzas; com fogo (o último golpe foi de fogo), morre de vez.
func _morrer() -> void:
	if $Hurtbox.ultimo_tipo == "fogo":
		super()
		return
	_virar_cinzas()


func _virar_cinzas() -> void:
	_em_cinzas = true
	_cinzas_id += 1
	var id := _cinzas_id
	_acao_id += 1  # cancela ataque em andamento
	estado = Estado.MORTO
	velocity = Vector2.ZERO
	_recuo = Vector2.ZERO
	_desligar_hitbox()
	$Colisao.set_deferred("disabled", true)  # dá para passar por cima das cinzas
	Sons.tocar_em(_som("morte", "inimigo_morte"), global_position, -3.0)
	if sprite != null:
		sprite.speed_scale = 1.0
		sprite.play("death")
	await _esperar(float(dados.get("renascer", 6.0)))
	if id != _cinzas_id or not _em_cinzas:
		return
	# levanta: a morte de trás para a frente
	if sprite != null:
		sprite.play_backwards("death")
		await _esperar(_duracao_anim("morrer"))
		if id != _cinzas_id or not _em_cinzas:
			return
	_em_cinzas = false
	vida = vida_maxima
	vida_mudou.emit(vida, vida_maxima)
	$Colisao.set_deferred("disabled", false)
	estado = Estado.PERSEGUE
	_atualizar_cor()


## Fogo nas cinzas: some de vez.
func _apagar_de_vez() -> void:
	_em_cinzas = false
	_cinzas_id += 1
	$Hurtbox/Forma.set_deferred("disabled", true)
	Sons.tocar_em("magia_fogo_jato", global_position, -6.0)
	morreu.emit(self)
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate", Color(1.0, 0.4, 0.1, 0.0), 0.6)
	t.tween_property(self, "scale", Vector2(1.2, 0.3), 0.6)
	t.chain().tween_callback(queue_free)
