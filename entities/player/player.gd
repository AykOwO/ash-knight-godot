class_name Player
extends CharacterBody2D
## Cavaleiro (versão de teste): anda em 8 direções e guarda para onde está virado.

const DADOS := "res://entities/player/data/player.json"

var velocidade := 90.0
var direcao_olhando := Vector2.DOWN


func _ready() -> void:
	var texto := FileAccess.get_file_as_string(DADOS)
	var dados = JSON.parse_string(texto)
	if dados is Dictionary:
		velocidade = dados.get("velocidade", velocidade)
	else:
		push_warning("Não consegui ler %s; usando valores padrão." % DADOS)


func _physics_process(_delta: float) -> void:
	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	velocity = entrada * velocidade
	move_and_slide()
	if entrada != Vector2.ZERO:
		direcao_olhando = entrada.normalized()
