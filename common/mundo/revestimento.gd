extends Node2D
## Preenche um retângulo com tiles 16x16 sorteados (semente fixa: sempre igual).

@export var texturas: Array[Texture2D] = []
@export var tamanho := Vector2(16, 16)
@export var semente := 1
@export var passo := 16

func _draw() -> void:
	if texturas.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for y in range(0, int(tamanho.y), passo):
		for x in range(0, int(tamanho.x), passo):
			draw_texture(texturas[rng.randi() % texturas.size()], Vector2(x, y))
