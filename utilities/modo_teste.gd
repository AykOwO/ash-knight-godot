class_name ModoTeste
## Atalhos para o grupo testar o jogo. Liga e desliga em utilities/modo_teste.json.
## Desligue tudo antes da entrega.

const ARQUIVO := "res://utilities/modo_teste.json"
static var _dados = null


static func ligado(chave: String) -> bool:
	if _dados == null:
		var lido = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO)) if FileAccess.file_exists(ARQUIVO) else null
		_dados = lido if lido is Dictionary else {}
	return bool(_dados.get(chave, false))


## Vida de inimigos e chefes: 1 se "inimigos_com_1_de_vida" estiver ligado.
static func vida(normal: int) -> int:
	return 1 if ligado("inimigos_com_1_de_vida") else normal
