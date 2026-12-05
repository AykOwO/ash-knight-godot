class_name SaveJogo
## Salvamento em arquivo JSON (user://save.json). O jogo só salva ao descansar na fogueira.

const ARQUIVO := "user://save.json"
const VERSAO := 1


static func existe() -> bool:
	return FileAccess.file_exists(ARQUIVO)


static func carregar() -> Dictionary:
	if not existe():
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if dados is Dictionary and int(dados.get("versao", 0)) == VERSAO:
		return dados
	push_warning("Save ignorado: formato inválido ou de outra versão.")
	return {}


static func gravar(dados: Dictionary) -> void:
	dados["versao"] = VERSAO
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if arquivo == null:
		push_error("Não consegui gravar o save (erro %d)." % FileAccess.get_open_error())
		return
	arquivo.store_string(JSON.stringify(dados, "\t"))


static func apagar() -> void:
	if existe():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO))
