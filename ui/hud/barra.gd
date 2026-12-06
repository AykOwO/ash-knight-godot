class_name Barra
extends Control
## Barra de vida/mana feita com a moldura do pixel-hud-free (fundo, preenchimento cortado no valor, moldura).

const BASE := "res://entrega_arte/comum/interface/pixel-hud-free/1x/"

var _fundo: NinePatchRect
var _preench: TextureRect
var _moldura: NinePatchRect
var _largura_util := 60.0


## `cor`: "health" ou "mana"; `largura`: largura total em pixels (a altura é 10).
func configurar(cor: String, largura: float) -> void:
	custom_minimum_size = Vector2(largura, 10)
	size = Vector2(largura, 10)
	_largura_util = largura - 4.0
	_fundo = _moldura_de("bars/bar_plain_under.png", largura)
	_preench = TextureRect.new()
	_preench.texture = load(BASE + "fills/fill_plain_%s.png" % cor)
	_preench.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preench.stretch_mode = TextureRect.STRETCH_SCALE
	_preench.position = Vector2(2, 2)
	_preench.size = Vector2(_largura_util, 6)
	add_child(_preench)
	_moldura = _moldura_de("bars/bar_plain_over.png", largura)


func definir(fracao: float) -> void:
	_preench.size.x = _largura_util * clampf(fracao, 0.0, 1.0)


func _moldura_de(arquivo: String, largura: float) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = load(BASE + arquivo)
	n.patch_margin_left = 3
	n.patch_margin_right = 3
	n.patch_margin_top = 3
	n.patch_margin_bottom = 3
	n.size = Vector2(largura, 10)
	add_child(n)
	return n
