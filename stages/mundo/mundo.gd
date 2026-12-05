extends Node
## Mundo: guarda o cavaleiro e o HUD e troca as salas. O mapa está em `salas.json`.

const ARQUIVO := "res://stages/mundo/salas.json"
const TEMPO_FADE := 0.2

var _salas: Dictionary = {}
var _sala_atual: Node
var _ocupado := false

@onready var contenedor: Node = $Sala
@onready var jogador: Player = $Player
@onready var fade: ColorRect = $Transicao/Fade


func _ready() -> void:
	add_to_group("mundo")
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if not dados is Dictionary:
		push_error("Não consegui ler %s" % ARQUIVO)
		return
	_salas = dados["salas"]
	_carregar(dados["inicio"]["sala"], dados["inicio"]["entrada"])


func ir_para(sala: String, entrada: String) -> void:
	if _ocupado or not _salas.has(sala):
		return
	_ocupado = true
	jogador.set_physics_process(false)
	jogador.velocity = Vector2.ZERO
	await _mudar_fade(1.0)
	_carregar(sala, entrada)
	await _mudar_fade(0.0)
	jogador.set_physics_process(true)
	_ocupado = false


func _carregar(sala: String, entrada: String) -> void:
	if _sala_atual:
		contenedor.remove_child(_sala_atual)
		_sala_atual.queue_free()
	_sala_atual = load(_salas[sala]).instantiate()
	contenedor.add_child(_sala_atual)
	var marcador := _sala_atual.get_node_or_null("Entradas/" + entrada) as Node2D
	if marcador:
		jogador.global_position = marcador.global_position
	else:
		push_warning("Sala '%s' não tem a entrada '%s'" % [sala, entrada])


func _mudar_fade(alvo: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "modulate:a", alvo, TEMPO_FADE)
	await t.finished
