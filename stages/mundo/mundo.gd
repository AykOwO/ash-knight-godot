extends Node
## Mundo: guarda o cavaleiro e o HUD, troca as salas, cuida das fogueiras e do salvamento.
## O mapa está em `salas.json`.

const ARQUIVO := "res://stages/mundo/salas.json"
const TEMPO_FADE := 0.2

var _salas: Dictionary = {}
var _inicio: Dictionary = {}
var _sala_atual: Node
var _sala_id := ""
var _ocupado := false
var _retorno: Dictionary = {}  # última fogueira: {"sala": String, "pos": Vector2}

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
	_inicio = dados["inicio"]
	var salvo := SaveJogo.carregar()
	if salvo.has("retorno"):
		var r: Dictionary = salvo["retorno"]
		_retorno = {"sala": str(r["sala"]), "pos": Vector2(float(r["x"]), float(r["y"]))}
		jogador.pocoes_maximas = int(salvo.get("pocoes_maximas", jogador.pocoes_maximas))
		jogador.restaurar()
		_carregar(_retorno["sala"])
		jogador.global_position = _retorno["pos"]
	else:
		_ir_para_inicio()


func ir_para(sala: String, entrada: String) -> void:
	if _ocupado or not _salas.has(sala):
		return
	await _transicao(func():
		_carregar(sala)
		_colocar_na_entrada(entrada))


## Chamado pela fogueira: cura, enche as poções, recarrega a sala (os inimigos voltam) e salva.
func descansar(fogueira: Fogueira) -> void:
	if _ocupado:
		return
	await _transicao(func():
		_retorno = {"sala": _sala_id, "pos": fogueira.ponto_de_retorno()}
		jogador.restaurar()
		_salvar()
		_carregar(_sala_id)
		jogador.global_position = _retorno["pos"])


## Chamado quando o cavaleiro morre: volta para a última fogueira (ou o início).
func reaparecer() -> void:
	_ocupado = false  # a morte vale mesmo no meio de uma troca de sala
	await _transicao(func():
		jogador.restaurar()
		if _retorno.is_empty():
			_ir_para_inicio()
		else:
			_carregar(_retorno["sala"])
			jogador.global_position = _retorno["pos"])


func _transicao(trocar: Callable) -> void:
	_ocupado = true
	jogador.set_physics_process(false)
	jogador.velocity = Vector2.ZERO
	await _mudar_fade(1.0)
	trocar.call()
	await _mudar_fade(0.0)
	jogador.set_physics_process(true)
	_ocupado = false


func _ir_para_inicio() -> void:
	_carregar(_inicio["sala"])
	_colocar_na_entrada(_inicio["entrada"])


func _carregar(sala: String) -> void:
	if _sala_atual:
		contenedor.remove_child(_sala_atual)
		_sala_atual.queue_free()
	_sala_id = sala
	_sala_atual = load(_salas[sala]).instantiate()
	contenedor.add_child(_sala_atual)


func _colocar_na_entrada(entrada: String) -> void:
	var marcador := _sala_atual.get_node_or_null("Entradas/" + entrada) as Node2D
	if marcador:
		jogador.global_position = marcador.global_position
	else:
		push_warning("Sala '%s' não tem a entrada '%s'" % [_sala_id, entrada])


func _salvar() -> void:
	SaveJogo.gravar({
		"retorno": {"sala": _retorno["sala"], "x": _retorno["pos"].x, "y": _retorno["pos"].y},
		"pocoes_maximas": jogador.pocoes_maximas,
	})


func _mudar_fade(alvo: float) -> void:
	var t := create_tween()
	t.tween_property(fade, "modulate:a", alvo, TEMPO_FADE)
	await t.finished
