extends Node
## Autoload `HitStop`: congela o jogo por um instante para dar peso ao impacto.
## Uso: HitStop.aplicar(0.06)

const ESCALA_CONGELADA := 0.05

var _id := 0


func aplicar(duracao: float) -> void:
	_id += 1
	var id := _id
	Engine.time_scale = ESCALA_CONGELADA
	# o último parâmetro faz este timer ignorar o time_scale, senão o congelamento nunca acabaria
	await get_tree().create_timer(duracao, true, false, true).timeout
	if id == _id:
		Engine.time_scale = 1.0
