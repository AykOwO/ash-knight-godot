extends Sprite2D
## Tesouro do Dragão espalhado pelo salão (enfeite, arte MorbidEmber, MIT).
## Moedas ficam no chão, debaixo de quem passa; o baú bloqueia e faz sombra no facho do olho.

const PASTA := "res://entrega_arte/morbidember/"
const ARTE := {
	"pilha_grande": "gold-coin_pile-L_01.png",
	"pilha_pequena": "gold-coin_pile-S_01.png",
	"moeda": "gold-coin_single_01.png",
	"bau": "chest_closed_01.png",
}

@export_enum("pilha_grande", "pilha_pequena", "moeda", "bau") var tipo := "pilha_pequena"


func _ready() -> void:
	texture = load(PASTA + ARTE[tipo])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tipo == "moeda":
		scale = Vector2(0.5, 0.5)  # a moeda sozinha é grande demais ao lado do cavaleiro
	if tipo != "bau":
		return  # fica no chão: vem antes do cavaleiro na árvore, então é desenhado debaixo dele
	var corpo := StaticBody2D.new()
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 22)
	forma.shape = r
	forma.position = Vector2(0, 8)
	corpo.add_child(forma)
	add_child(corpo)
