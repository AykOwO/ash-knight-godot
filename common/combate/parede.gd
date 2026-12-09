class_name Parede
extends RefCounted
## Linha de visão para o combate: golpe e magia do cavaleiro não atingem quem está atrás de uma parede.

## Verdadeiro se não há parede (camada 1) entre `de` e o dono do `alvo`. Só vale para corpos que andam
## (CharacterBody2D); o Dragão é um Node2D com corpo sólido próprio na camada 1, então fica de fora.
static func livre(de: Node2D, alvo: Area2D) -> bool:
	var dono := alvo.get_parent()
	if not (dono is CharacterBody2D):
		return true
	var consulta := PhysicsRayQueryParameters2D.create(de.global_position, (dono as Node2D).global_position, 1)
	return de.get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()
