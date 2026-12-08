class_name FolhaSprites
## Monta um SpriteFrames a partir de uma folha de sprites (PNG em grade) e de um JSON que descreve
## a célula, a âncora (ponto dos pés dentro da célula) e as animações, uma por linha da folha.


## Cria um AnimatedSprite2D pronto: os pés (âncora) ficam na origem do nó + "pes".
static func criar_sprite(caminho_json: String, pes := Vector2.ZERO) -> AnimatedSprite2D:
	var d = JSON.parse_string(FileAccess.get_file_as_string(caminho_json))
	if not d is Dictionary:
		push_error("Folha de sprites inválida: %s" % caminho_json)
		return null
	var textura: Texture2D = load(d["imagem"])
	var cel := Vector2(d["celula"][0], d["celula"][1])
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var linha := 0
	for a in d["animacoes"]:
		var nome: String = a["nome"]
		frames.add_animation(nome)
		frames.set_animation_speed(nome, float(a["fps"]))
		frames.set_animation_loop(nome, bool(a["repete"]))
		var duracoes: Array = a.get("duracoes", [])
		for i in int(a["quadros"]):
			var at := AtlasTexture.new()
			at.atlas = textura
			at.region = Rect2(Vector2(i, linha) * cel, cel)
			frames.add_frame(nome, at, float(duracoes[i]) if i < duracoes.size() else 1.0)
		linha += 1
	var s := AnimatedSprite2D.new()
	s.name = "Sprite"
	s.sprite_frames = frames
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = pes
	var anc := Vector2(d["ancora"][0], d["ancora"][1])
	s.offset = -anc
	s.set_meta("ancora", anc)
	s.set_meta("celula", cel)
	s.set_meta("olha_para_esquerda", bool(d.get("olha_para_esquerda", true)))
	return s


## Vira o sprite para a direção x (>0 direita, <0 esquerda), mantendo os pés no lugar.
static func virar(s: AnimatedSprite2D, x: float) -> void:
	if absf(x) < 0.1:
		return
	var para_direita := x > 0.0
	var base_esquerda: bool = s.get_meta("olha_para_esquerda", true)
	s.flip_h = para_direita == base_esquerda
	var anc: Vector2 = s.get_meta("ancora")
	var cel: Vector2 = s.get_meta("celula")
	s.offset.x = -(cel.x - anc.x) if s.flip_h else -anc.x
