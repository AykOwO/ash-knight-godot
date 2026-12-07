"""Gera as salas da caverna (.tscn) e uma prévia em PNG. Feito pela IA (Claude Code)."""
import random, sys
from PIL import Image

RAIZ = r"e:\ash-knight-godot-main"
CAVE = RAIZ + r"\entrega_arte\caverna\cenario\cave-tileset-beast\cave.png"
PROPS = RAIZ + r"\entrega_arte\caverna\cenario\props"
TOCHA = RAIZ + r"\entrega_arte\caverna\cenario\tocha\tocha_1.png"
PREV_DIR = sys.argv[1]

RES_CAVE = "res://entrega_arte/caverna/cenario/cave-tileset-beast/cave.png"
RES_PROPS = "res://entrega_arte/caverna/cenario/props/"

# tiles (coluna, linha) na folha cave.png (16x16)
PISO_LISO = [(0, 9), (1, 9), (0, 10), (1, 10), (3, 9)]
PISO_PEDRAS = [(0, 7), (0, 8), (1, 8), (3, 7), (4, 7), (3, 8), (4, 8), (5, 8), (4, 9)]
PISO = PISO_LISO * 4 + PISO_PEDRAS  # liso 4x mais provável
PAREDE_TOPO = [(12, 0), (13, 0), (14, 0), (15, 0)]
PAREDE = [(c, l) for l in (1, 2) for c in (12, 13, 14, 15)]
ARCO = (3, 0, 48, 48)  # entrada da caverna (3x3 tiles)

PROPS_DEF = {
    "cogumelo": (14, 14), "cogumelo_pequeno": (8, 9), "caveira": (12, 9),
    "caveira_chifres": (16, 12), "osso_1": (14, 14), "osso_2": (14, 14), "osso_3": (14, 8),
}

SALAS = {
    "sala_caverna_1": {
        "paredes": [  # (x, y, w, h)
            (0, 0, 480, 16), (0, 254, 480, 16),
            (0, 16, 16, 99), (0, 155, 16, 99), (464, 16, 16, 99), (464, 155, 16, 99),
        ],
        "portas": [("Porta_leste", 472, "hub", "oeste"), ("Porta_oeste", 8, "caverna_2", "leste")],
        "entradas": [("inicio", 240, 135), ("leste", 448, 135), ("oeste", 32, 135)],
        "extras": [
            ("Fogueira", "R_1", 370, 200, 'id = "caverna"'),
            ("Aranha", "R_3", 150, 70, ""), ("Goblin", "R_2", 140, 200, ""), ("Centopeia", "R_4", 260, 135, ""),
        ],
        "tochas": [(96, 16), (240, 16), (384, 16), (8, 65), (8, 205), (472, 65), (472, 205)],
        "props": [("osso_3", 36, 242), ("cogumelo_pequeno", 444, 244)],
    },
    "sala_caverna_2": {
        "paredes": [
            (0, 0, 480, 16), (0, 254, 480, 16), (0, 16, 16, 238),
            (464, 16, 16, 99), (464, 155, 16, 99),
        ],
        "portas": [("Porta_leste", 472, "caverna_1", "oeste")],
        "entradas": [("inicio", 240, 135), ("leste", 448, 135)],
        "extras": [("GuardiaoCaverna", "R_1", 130, 135, "")],
        "tochas": [(96, 16), (240, 16), (384, 16), (8, 65), (8, 205), (472, 65), (472, 205)],
        "props": [("osso_3", 36, 242), ("cogumelo_pequeno", 444, 244)],
    },
}

EXTRA_RES = {
    "sala_caverna_1": {"R_1": "res://common/mundo/fogueira.tscn",
                       "R_2": "res://entities/enemies/goblin/goblin.tscn",
                       "R_3": "res://entities/enemies/aranha/aranha.tscn",
                       "R_4": "res://entities/enemies/centopeia/centopeia.tscn"},
    "sala_caverna_2": {"R_1": "res://entities/bosses/guardiao_caverna/guardiao_caverna.tscn"},
}


def emitir(nome, sp):
    atlas_ids = {}  # (col,lin,w,h) -> id

    def atlas(c, l, w=16, h=16):
        k = (c, l, w, h)
        if k not in atlas_ids:
            atlas_ids[k] = f"A_{c}_{l}_{w}"
        return atlas_ids[k]

    rng = random.Random(7)
    piso_ids = [atlas(c, l) for c, l in PISO]
    topo_ids = [atlas(c, l) for c, l in PAREDE_TOPO]
    parede_ids = [atlas(c, l) for c, l in PAREDE]

    ext = [("PackedScene", "res://common/mundo/porta.tscn", "R_0"),
           ("PackedScene", "res://common/mundo/tocha.tscn", "R_T"),
           ("Script", "res://common/mundo/revestimento.gd", "R_S"),
           ("Texture2D", RES_CAVE, "T_CAVE")]
    for rid, path in EXTRA_RES[nome].items():
        ext.append(("PackedScene", path, rid))
    usados = sorted({p[0] for p in sp["props"]})
    for p in usados:
        ext.append(("Texture2D", RES_PROPS + p + ".png", "P_" + p))

    formas = {}
    sub = []
    for (x, y, w, h) in sp["paredes"]:
        formas.setdefault((w, h), f"S_{w}x{h}")
    for (w, h), sid in formas.items():
        sub.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = Vector2({w}, {h})\n')
    for (c, l, w, h), aid in atlas_ids.items():
        sub.append(f'[sub_resource type="AtlasTexture" id="{aid}"]\natlas = ExtResource("T_CAVE")\n'
                   f'region = Rect2({c * 16}, {l * 16}, {w}, {h})\n')

    n_load = len(ext) + len(sub) + 1
    o = [f"[gd_scene load_steps={n_load} format=3]\n"]
    for t, p, i in ext:
        o.append(f'[ext_resource type="{t}" path="{p}" id="{i}"]')
    o.append("")
    o.extend(sub)

    def lista(ids):
        return "[" + ", ".join(f'SubResource("{i}")' for i in ids) + "]"

    o.append('[node name="Sala" type="Node2D"]\n')
    o.append(f'[node name="Piso" type="Node2D" parent="."]\nscript = ExtResource("R_S")\n'
             f'texturas = {lista(piso_ids)}\ntamanho = Vector2(480, 270)\nsemente = 11\n')
    o.append('[node name="Paredes" type="StaticBody2D" parent="."]\n')
    for i, (x, y, w, h) in enumerate(sp["paredes"]):
        o.append(f'[node name="Forma{i}" type="CollisionShape2D" parent="Paredes"]\n'
                 f'position = Vector2({x + w / 2}, {y + h / 2})\nshape = SubResource("{formas[(w, h)]}")\n')
    for i, (x, y, w, h) in enumerate(sp["paredes"]):
        ids = topo_ids if (y == 0 and w == 480) else parede_ids
        o.append(f'[node name="Visual{i}" type="Node2D" parent="."]\nposition = Vector2({x}, {y})\n'
                 f'script = ExtResource("R_S")\ntexturas = {lista(ids)}\ntamanho = Vector2({w}, {h})\nsemente = {i + 1}\n')
    arcos = []  # as entradas em arco foram retiradas (ficavam estranhas para fora da parede)
    o.append('[node name="Props" type="Node2D" parent="."]\n')
    for i, (p, x, y) in enumerate(sp["props"]):
        o.append(f'[node name="Prop{i}" type="Sprite2D" parent="Props"]\nposition = Vector2({x}, {y})\n'
                 f'texture = ExtResource("P_{p}")\n')
    o.append('[node name="Entradas" type="Node2D" parent="."]\n')
    for (en, ex, ey) in sp["entradas"]:
        o.append(f'[node name="{en}" type="Marker2D" parent="Entradas"]\nposition = Vector2({ex}, {ey})\n')
    for (pn, px, dest, ent) in sp["portas"]:
        o.append(f'[node name="{pn}" parent="." instance=ExtResource("R_0")]\nposition = Vector2({px}, 135)\n'
                 f'destino = "{dest}"\nentrada = "{ent}"\ntamanho = Vector2(16, 40)\n')
    for (en, rid, ex, ey, extra) in sp["extras"]:
        o.append(f'[node name="{en}" parent="." instance=ExtResource("{rid}")]\nposition = Vector2({ex}, {ey})\n'
                 + (extra + "\n" if extra else "") )
    o.append('[node name="Tochas" type="Node2D" parent="."]\n')
    for i, (x, y) in enumerate(sp["tochas"]):
        o.append(f'[node name="Tocha{i}" parent="Tochas" instance=ExtResource("R_T")]\nposition = Vector2({x}, {y})\n')

    with open(RAIZ + rf"\stages\caverna\{nome}.tscn", "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(o))

    # prévia (aproximada: o sorteio do Godot é outro)
    cave = Image.open(CAVE).convert("RGBA")

    def tile(c, l, w=16, h=16):
        return cave.crop((c * 16, l * 16, c * 16 + w, l * 16 + h))

    im = Image.new("RGBA", (480, 270), (0, 0, 0, 255))
    for y in range(0, 270, 16):
        for x in range(0, 480, 16):
            im.alpha_composite(tile(*rng.choice(PISO)), (x, y))
    for i, (x, y, w, h) in enumerate(sp["paredes"]):
        pool = PAREDE_TOPO if (y == 0 and w == 480) else PAREDE
        for yy in range(0, h, 16):
            for xx in range(0, w, 16):
                im.alpha_composite(tile(*rng.choice(pool)), (x + xx, y + yy))
    for (cx, esq) in arcos:
        a = tile(*ARCO).rotate(90 if esq else -90)
        im.alpha_composite(a, (cx - 24, 135 - 24))
    # porta (retângulo escuro da cena porta)
    for (pn, px, _d, _e) in sp["portas"]:
        for yy in range(115, 155):
            for xx in range(px - 8, px + 8):
                im.putpixel((xx, yy), (10, 10, 18, 255))
    for (p, x, y) in sp["props"]:
        pi = Image.open(PROPS + "\\" + p + ".png").convert("RGBA")
        im.alpha_composite(pi, (x - pi.width // 2, y - pi.height // 2))
    to = Image.open(TOCHA).convert("RGBA")
    for (x, y) in sp["tochas"]:
        im.alpha_composite(to, (x - 8, y - 12))
    im = im.resize((960, 540), Image.NEAREST)
    im.save(PREV_DIR + rf"\prev_{nome}.png")


for n, s in SALAS.items():
    emitir(n, s)
print("ok")
