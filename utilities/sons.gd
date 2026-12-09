extends Node
## Autoload `Sons`: toca os efeitos sonoros de `entrega_som/` pelo nome do arquivo (sem a extensão) e a música.
## Dois canais de volume separados (menu "Som"): "Musica" e "Efeitos". Os volumes ficam salvos em user://som.cfg.
## Uso: Sons.tocar("parry")   Sons.tocar_em("goblin_golpe", global_position)   Sons.tocar_musica("musica_ambiente")

const RAIZ := "res://entrega_som/"
const PASTAS := ["combate", "magias", "chefes_e_inimigos", "mundo_e_interface", "musica"]
const VOZES := 16
const DISTANCIA_CHEIA := 90.0  # até aqui o som toca no volume normal; depois vai ficando mais baixo
const ARQUIVO_CONFIG := "user://som.cfg"
const BUS_MUSICA := "Musica"
const BUS_EFEITOS := "Efeitos"
const MUSICA_PADRAO := 0.7
const EFEITOS_PADRAO := 1.0

var historico: PackedStringArray = []  # últimos sons tocados (para conferir em testes)

var _vozes: Array[AudioStreamPlayer] = []
var _cache: Dictionary = {}
var _avisados: Dictionary = {}
var _musica: AudioStreamPlayer
var _musica_atual := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_garantir_bus(BUS_MUSICA)
	_garantir_bus(BUS_EFEITOS)
	_carregar_config()
	for i in VOZES:
		var v := AudioStreamPlayer.new()
		v.bus = BUS_EFEITOS
		add_child(v)
		_vozes.append(v)


# --- volumes (0.0 a 1.0) -----------------------------------------------------

func volume(bus: String) -> float:
	var i := AudioServer.get_bus_index(bus)
	return db_to_linear(AudioServer.get_bus_volume_db(i)) if not AudioServer.is_bus_mute(i) else 0.0


func definir_volume(bus: String, valor: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	valor = clampf(valor, 0.0, 1.0)
	AudioServer.set_bus_mute(i, valor <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(valor, 0.001)))


func salvar_config() -> void:
	var c := ConfigFile.new()
	c.set_value("som", "musica", volume(BUS_MUSICA))
	c.set_value("som", "efeitos", volume(BUS_EFEITOS))
	c.save(ARQUIVO_CONFIG)


func _carregar_config() -> void:
	var c := ConfigFile.new()
	var musica := MUSICA_PADRAO
	var efeitos := EFEITOS_PADRAO
	if c.load(ARQUIVO_CONFIG) == OK:
		musica = float(c.get_value("som", "musica", MUSICA_PADRAO))
		efeitos = float(c.get_value("som", "efeitos", EFEITOS_PADRAO))
	definir_volume(BUS_MUSICA, musica)
	definir_volume(BUS_EFEITOS, efeitos)


func _garantir_bus(nome: String) -> void:
	if AudioServer.get_bus_index(nome) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, nome)
	AudioServer.set_bus_send(i, "Master")


# --- música ------------------------------------------------------------------

## Toca a música em loop (a mesma música não reinicia se já estiver tocando).
func tocar_musica(nome: String, volume_db := -2.0) -> void:
	if nome == _musica_atual and _musica != null and _musica.playing:
		return
	var som := _carregar(nome)
	if som == null:
		return
	if _musica == null:
		_musica = AudioStreamPlayer.new()
		_musica.bus = BUS_MUSICA
		add_child(_musica)
	_musica_atual = nome
	_musica.stream = som
	_musica.volume_db = -40.0
	_musica.play()
	create_tween().tween_property(_musica, "volume_db", volume_db, 2.0)


func parar_musica() -> void:
	if _musica != null:
		_musica.stop()
	_musica_atual = ""


# --- efeitos -----------------------------------------------------------------

func tocar(nome: String, volume_db := 0.0, variacao := 0.0) -> AudioStreamPlayer:
	var som := _carregar(nome, true)
	if som == null:
		return null
	historico.append(nome)
	if historico.size() > 64:
		historico.remove_at(0)
	var voz: AudioStreamPlayer = null
	for v in _vozes:
		if not v.playing:
			voz = v
			break
	if voz == null:  # todas ocupadas: reaproveita a primeira
		voz = _vozes[0]
		_vozes.append(_vozes.pop_front())
	voz.stream = som
	voz.volume_db = volume_db
	voz.pitch_scale = 1.0 + randf_range(-variacao, variacao)
	voz.play()
	return voz


## Som que vem de um lugar da sala: fica mais baixo quanto mais longe do cavaleiro.
func tocar_em(nome: String, posicao: Vector2, volume_db := 0.0, variacao := 0.05) -> AudioStreamPlayer:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador != null:
		var queda := clampf((posicao.distance_to(jogador.global_position) - DISTANCIA_CHEIA) / 5.0, 0.0, 40.0)
		volume_db -= queda
		if queda >= 30.0:
			return null
	return tocar(nome, volume_db, variacao)


## Som que repete até `parar_loop` (o arquivo precisa estar com Loop ligado no import).
func iniciar_loop(nome: String, volume_db := 0.0) -> AudioStreamPlayer:
	var som := _carregar(nome)
	if som == null:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = som
	p.bus = BUS_EFEITOS
	p.volume_db = volume_db
	add_child(p)
	p.play()
	return p


func parar_loop(p: AudioStreamPlayer) -> void:
	if p == null or not is_instance_valid(p):
		return
	var t := create_tween()
	t.tween_property(p, "volume_db", -40.0, 0.12)
	t.tween_callback(p.queue_free)


## `uma_vez`: se o arquivo está marcado para repetir (loop), devolve uma cópia que toca uma vez só.
## Sem isso, um som de loop tocado como efeito comum nunca para (era o chiado que crescia na sala do Dragão).
func _carregar(nome: String, uma_vez := false) -> AudioStream:
	var chave := nome + ("#1" if uma_vez else "")
	if _cache.has(chave):
		return _cache[chave]
	for pasta in PASTAS:
		for extensao in [".ogg", ".wav"]:  # os sons do jogo são .ogg (menores); .wav ainda funciona
			var caminho: String = RAIZ + pasta + "/" + nome + extensao
			if not ResourceLoader.exists(caminho):
				continue
			var som: AudioStream = load(caminho)
			if uma_vez and som is AudioStreamWAV and (som as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_DISABLED:
				som = som.duplicate()
				(som as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
			elif uma_vez and som is AudioStreamOggVorbis and (som as AudioStreamOggVorbis).loop:
				som = som.duplicate()
				(som as AudioStreamOggVorbis).loop = false
			_cache[chave] = som
			return som
	if not _avisados.has(nome):
		_avisados[nome] = true
		push_warning("Sons: não achei o som '%s'" % nome)
	return null
