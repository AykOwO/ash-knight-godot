class_name Chefe
extends Inimigo
## Minichefe ou chefe: um inimigo com nome, barra de vida na tela, que não volta depois de derrotado
## e larga uma chave. Os ataques e as fases ficam no JSON, como em qualquer inimigo.

@export var id := ""     # identifica o chefe no save
@export var chave := ""  # id da chave que ele larga
@export var magia := ""  # id da magia que ele libera ao ser derrotado

var _anunciado := false


func _ready() -> void:
	add_to_group("chefe")
	super()


func _physics_process(delta: float) -> void:
	super(delta)
	if estado == Estado.OCIOSO:
		_anunciado = false
	elif estado != Estado.MORTO and not _anunciado:
		_anunciado = true
		get_tree().call_group("hud", "mostrar_chefe", self)


## Para o HUD: a barra só aparece enquanto o chefe está em combate.
func engajado() -> bool:
	return estado != Estado.OCIOSO and estado != Estado.MORTO


func nome() -> String:
	return str(dados.get("nome", "Chefe"))
