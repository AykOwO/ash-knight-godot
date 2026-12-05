extends CanvasLayer
## HUD provisório (texto + barra do chefe). O HUD de verdade, em forma de espada, vem depois.

const LARGURA_BARRA := 316.0

@onready var texto: Label = $Texto
@onready var painel_chefe: Control = $Chefe
@onready var nome_chefe: Label = $Chefe/Nome
@onready var vida_chefe: ColorRect = $Chefe/Vida
@onready var mensagem_label: Label = $Mensagem

var _jogador: Player
var _chefe: Chefe
var _mensagem_id := 0


func _ready() -> void:
	add_to_group("hud")
	painel_chefe.visible = false
	mensagem_label.visible = false
	await get_tree().process_frame  # espera o jogador entrar no grupo
	_jogador = get_tree().get_first_node_in_group("jogador") as Player
	if _jogador == null:
		return


func _process(_delta: float) -> void:
	if _jogador != null:
		_atualizar()
	if _chefe == null:
		return
	if not is_instance_valid(_chefe) or _chefe.estado == Inimigo.Estado.OCIOSO \
			or _chefe.estado == Inimigo.Estado.MORTO:
		painel_chefe.visible = false
		_chefe = null
		return
	vida_chefe.size.x = LARGURA_BARRA * float(_chefe.vida) / float(_chefe.vida_maxima)


## Chamado pelo chefe quando entra em combate.
func mostrar_chefe(chefe: Chefe) -> void:
	_chefe = chefe
	nome_chefe.text = chefe.nome()
	painel_chefe.visible = true


func mensagem(texto_novo: String) -> void:
	_mensagem_id += 1
	var id := _mensagem_id
	mensagem_label.text = texto_novo
	mensagem_label.visible = true
	await get_tree().create_timer(2.5).timeout
	if id == _mensagem_id:
		mensagem_label.visible = false


func _atualizar() -> void:
	texto.text = "Vida %d/%d    Poções %d/%d\nMana %d/%d    Magia: %s" % [
		_jogador.vida, _jogador.vida_maxima, _jogador.pocoes, _jogador.pocoes_maximas,
		_jogador.mana, _jogador.mana_maxima, _jogador.nome_magia_atual()]
