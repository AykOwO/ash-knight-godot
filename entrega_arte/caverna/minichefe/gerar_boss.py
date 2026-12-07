"""Gera o boss da caverna (crânio com chifres, olho na testa, manto com runa) em pixel art, com animações.
Feito pela IA (Claude Code) a partir de uma concept art enviada pelo Rafael (não copiada: pixels novos).
Visto de frente e simétrico, então o jogo pode espelhar (flip_h) sem problema."""
import math, os, sys
from PIL import Image, ImageDraw

RAIZ = r"e:\ash-knight-godot-main"
ART = RAIZ + r"\entrega_arte\caverna\minichefe"
ENT = RAIZ + r"\entities\bosses\guardiao_caverna"
PREV = sys.argv[1]
OUTLINE = (20, 10, 20, 255)

W, H = 84, 92
CX = 42

OSSO = (224, 216, 196)
OSSO_E = (170, 160, 140)
CHIFRE = (132, 30, 52)
CHIFRE_L = (176, 56, 72)
MANTO = (34, 28, 42)
MANTO_L = (58, 48, 68)
LASCA = (72, 90, 118)
LASCA_L = (112, 134, 162)
RUNA = (236, 112, 40)
RUNA_BRILHO = (255, 196, 96)
OLHO_ARO = (196, 44, 56)
OLHO_BRANCO = (244, 232, 224)
OLHO_PUPILA = (120, 20, 36)
RAIZ_COR = (66, 42, 38)
BRASA = (240, 120, 40)
TEIA = (176, 182, 198, 255)
SEM_SOMBRA = {RUNA, RUNA_BRILHO, OLHO_ARO, OLHO_BRANCO, OLHO_PUPILA, BRASA}


def novo():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def acabar(im):
    w, h = im.size
    px = im.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    po = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if (r, g, b) in SEM_SOMBRA:
                po[x, y] = (r, g, b, 255)
                continue
            cima = y == 0 or px[x, y - 1][3] == 0
            esq = x == 0 or px[x - 1, y][3] == 0
            baixo = y == h - 1 or px[x, y + 1][3] == 0
            dire = x == w - 1 or px[x + 1, y][3] == 0
            f = 1.0
            if cima or esq:
                f = 1.2
            elif baixo or dire:
                f = 0.74
            po[x, y] = (min(255, int(r * f)), min(255, int(g * f)), min(255, int(b * f)), 255)
    res = out.copy()
    pr = res.load()
    for y in range(h):
        for x in range(w):
            if po[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and po[xx, yy][3] != 0:
                        pr[x, y] = OUTLINE
                        break
    return res


def misturar(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def boss(dy=0, lean=0, spread=0.0, eye=1.0, glow=0.5, sink=0.0, head_dy=0, head_up=0.0,
         roots=1.0, horns_open=0.0, teia=0.0, onda=0.0, shards_down=0.0):
    im, d = novo()
    base = 86  # chão
    topo_manto = 40 + dy + sink * 30
    cx = CX + lean * 0.4  # o corpo acompanha um pouco a inclinação
    hx = CX + lean
    hy = 29 + dy + head_dy + sink * 44

    # raízes escuras no chão
    for sx, ex, ey in ((-14, -34, 88), (-10, -24, 89), (10, 24, 89), (14, 34, 88), (-6, -12, 90), (6, 12, 90)):
        d.line([(cx + sx, base), (cx + sx + (ex - sx) * 0.5, base + 1), (cx + ex, min(ey, H - 2))],
               fill=RAIZ_COR, width=2, joint="curve")

    # lascas de cristal azul-acinzentado, atrás do manto (abrem com 'spread')
    pontas = [(-1, 58, 14, 20), (-1, 52, 24, 4), (-1, 46, 28, -12), (-1, 42, 20, -26), (-1, 62, 20, 36),
              (1, 58, 14, 20), (1, 52, 24, 4), (1, 46, 28, -12), (1, 42, 20, -26), (1, 62, 20, 36)]
    for lado, ybase, comp, ang in pontas:
        a = math.radians(ang) + spread * 0.25 * (1 if ang > 0 else -1) * -1
        a = a - shards_down * 0.9 * (1 if ang < 0 else 0.2)
        comp2 = comp + spread * 8
        bx0, by0 = cx + lado * 7, ybase + dy + sink * 22
        tx = bx0 + lado * comp2 * math.cos(a)
        ty = by0 + comp2 * math.sin(a) + shards_down * 22
        nx, ny = -math.sin(a) * 3.2, math.cos(a) * 3.2
        d.polygon([(bx0 + nx, by0 + ny), (bx0 - nx, by0 - ny), (tx, ty)], fill=LASCA)
        d.line([(bx0, by0), (tx, ty)], fill=LASCA_L, width=1)

    # manto
    alt = base - topo_manto
    d.polygon([(cx - 11, topo_manto + 8), (cx + 11, topo_manto + 8), (cx + 17, base), (cx - 17, base)], fill=MANTO)
    d.ellipse([cx - 11, topo_manto, cx + 11, topo_manto + 18], fill=MANTO)
    d.line([(cx - 5, topo_manto + 12), (cx - 8, base - 2)], fill=MANTO_L, width=1)
    d.line([(cx + 6, topo_manto + 12), (cx + 9, base - 2)], fill=MANTO_L, width=1)

    # runa laranja (some quando o corpo afunda)
    if sink < 0.45:
        cor = misturar(RUNA, RUNA_BRILHO, glow)
        ry = 58 + dy
        d.line([(cx, ry), (cx + 6, ry + 8), (cx, ry + 16), (cx - 6, ry + 8), (cx, ry)], fill=cor, width=1)
        d.line([(cx - 3, ry + 6), (cx, ry + 10), (cx + 3, ry + 6)], fill=cor, width=1)
        d.line([(cx, ry + 2), (cx, ry + 5)], fill=cor, width=1)
        d.line([(cx, ry + 12), (cx, ry + 14)], fill=cor, width=1)

    # chifres (curvam para fora e para cima, ponta voltada para baixo)
    ho = horns_open * 4
    for lado in (-1, 1):
        pts = [(hx + lado * 9, hy - 6), (hx + lado * (16 + ho), hy - 13), (hx + lado * (24 + ho), hy - 13),
               (hx + lado * (29 + ho), hy - 6), (hx + lado * (28 + ho), hy + 2)]
        for i in range(len(pts) - 1):
            d.line([pts[i], pts[i + 1]], fill=CHIFRE, width=max(2, 5 - i))
        d.line([(pts[1][0], pts[1][1] - 1), (pts[2][0], pts[2][1] - 1)], fill=CHIFRE_L, width=1)

    # crânio
    d.ellipse([hx - 13, hy - 12, hx + 13, hy + 10], fill=OSSO)
    d.rectangle([hx - 8, hy + 6, hx + 8, hy + 14], fill=OSSO_E)
    for tx_ in (-6, -2, 2, 6):
        d.line([(hx + tx_, hy + 11), (hx + tx_, hy + 14)], fill=OUTLINE, width=1)
    d.ellipse([hx - 9, hy - 3, hx - 3, hy + 4], fill=OUTLINE)
    d.ellipse([hx + 3, hy - 3, hx + 9, hy + 4], fill=OUTLINE)
    d.polygon([(hx - 1, hy + 3), (hx + 1, hy + 3), (hx, hy + 7)], fill=OUTLINE)
    # tentáculos de osso sob o queixo
    for x0, x1, y1 in ((-7, -14, 22), (7, 14, 22), (-3, -4, 24), (3, 4, 24)):
        d.line([(hx + x0, hy + 12), (hx + (x0 + x1) / 2, hy + 18), (hx + x1, hy + y1)], fill=OSSO_E, width=2, joint="curve")
    # terceiro olho
    ey = hy - 8
    altura = max(1, round(5 * eye))
    d.ellipse([hx - 6, ey - altura - 1, hx + 6, ey + altura + 1], fill=OLHO_ARO)
    if eye > 0.25:
        d.ellipse([hx - 4, ey - max(1, altura - 1), hx + 4, ey + max(1, altura - 1)], fill=OLHO_BRANCO)
        d.ellipse([hx - 1, ey - 1, hx + 1, ey + 1], fill=OLHO_PUPILA)
    out = acabar(im)

    # depois do contorno: teias finas, brasas e onda de choque
    do = ImageDraw.Draw(out)
    for (x0, y0, x1, y1) in ((-26, -12, -10, 2), (26, -12, 10, 2), (-24, -10, -12, 12), (24, -10, 12, 12),
                             (-20, 8, -30, 24), (20, 8, 30, 24)):
        do.line([(hx + x0, hy + y0), (hx + x1, hy + y1)], fill=TEIA, width=1)
    if teia > 0:
        for k in range(-2, 3):
            ex = hx + k * 14
            do.line([(hx, hy + 12), (ex, hy + 12 + 22 * teia)], fill=TEIA, width=1)
    for sx, sy in ((-26, 88), (22, 89), (-12, 90), (32, 87)):
        do.point((cx + sx, min(sy, H - 2)), fill=BRASA)
    if onda > 0:
        r = 10 + onda * 30
        do.ellipse([CX - r, 82 - r * 0.28, CX + r, 82 + r * 0.28], outline=BRASA, width=2)
    return out


def anims():
    A = {}
    # parado: flutua devagar, a runa e o olho pulsam
    A["idle"] = [boss(dy=b, glow=g, eye=e, spread=s) for b, g, e, s in
                 ((0, 0.3, 1.0, 0.0), (-1, 0.6, 1.0, 0.1), (-2, 0.9, 0.9, 0.2), (-1, 0.6, 1.0, 0.1))]
    # andar (flutuar para perto): sobe e desce mais, lascas batem
    A["walk"] = [boss(dy=-abs(math.sin(i / 6 * math.pi * 2)) * 3, lean=3 * math.sin(i / 6 * math.pi * 2) * 0.5,
                      spread=0.2 + 0.25 * math.sin(i / 6 * math.pi * 2), glow=0.5) for i in range(6)]
    A["hit"] = [boss(lean=-4, dy=1, eye=0.3, spread=0.6, glow=1.0), boss(lean=-2, eye=0.6, spread=0.3, glow=0.7)]
    # morte: o olho fecha, as lascas caem, o manto afunda e o crânio cai no chão
    A["death"] = [boss(lean=-4, eye=0.3, spread=0.6, glow=1.0),
                  boss(lean=-3, eye=0.0, glow=0.2, sink=0.2, shards_down=0.3, spread=0.2),
                  boss(lean=-2, eye=0.0, glow=0.0, sink=0.5, shards_down=0.6, head_dy=2, horns_open=0.4, roots=0.5),
                  boss(lean=-1, eye=0.0, glow=0.0, sink=0.8, shards_down=0.9, head_dy=2, horns_open=0.7),
                  boss(lean=0, eye=0.0, glow=0.0, sink=1.0, shards_down=1.0, head_dy=0, horns_open=1.0)]
    # investida: recua e abaixa os chifres, depois dispara para a frente com as lascas para trás
    A["investida"] = [boss(lean=-5, dy=2, eye=0.5, glow=0.8, spread=-0.2),
                      boss(lean=-7, dy=3, eye=0.3, glow=1.0, spread=-0.4, head_dy=3),
                      boss(lean=8, dy=-1, eye=1.0, glow=1.0, spread=-0.5, head_dy=2),
                      boss(lean=6, dy=0, eye=0.8, glow=0.7, spread=-0.3)]
    # pancada: sobe com as lascas abertas e bate no chão (onda laranja)
    A["pancada"] = [boss(dy=-3, spread=0.5, glow=0.8, eye=0.7),
                    boss(dy=-8, spread=0.9, glow=1.0, eye=1.0, horns_open=0.3, head_up=0.5),
                    boss(dy=2, spread=1.1, glow=1.0, eye=0.5, onda=0.3),
                    boss(dy=0, spread=0.8, glow=0.8, eye=0.6, onda=0.9)]
    # raio do olho: o olho abre e brilha, a cabeça inclina para trás, dispara
    A["raio"] = [boss(eye=1.0, glow=0.8, head_dy=1, lean=-2),
                 boss(eye=1.0, glow=1.0, head_dy=-1, lean=-3, spread=0.3),
                 boss(eye=1.0, glow=1.0, head_dy=-2, lean=-4, spread=0.5, horns_open=0.4),
                 boss(eye=0.8, glow=0.9, head_dy=1, lean=2, spread=0.2)]
    # teia: abre as lascas e lança os fios
    A["teia"] = [boss(dy=-1, spread=0.4, glow=0.8, eye=0.8),
                 boss(dy=-3, spread=0.9, glow=1.0, eye=0.9, teia=0.3),
                 boss(dy=-2, spread=1.0, glow=1.0, eye=0.9, teia=0.9),
                 boss(dy=-1, spread=0.5, glow=0.7, eye=0.8, teia=0.2)]
    # recuo: afasta flutuando para trás
    A["recuo"] = [boss(dy=1, lean=2, spread=-0.1, glow=0.6),
                  boss(dy=-4, lean=-5, spread=0.5, glow=0.7, eye=0.8),
                  boss(dy=-2, lean=-3, spread=0.3, glow=0.5)]
    return A


VEL = {"idle": (5.0, True), "walk": (9.0, True), "hit": (8.0, False), "death": (5.0, False)}


def montar():
    A = anims()
    os.makedirs(ART, exist_ok=True)
    quadros = [(a, f) for a, fs in A.items() for f in fs]
    folha = Image.new("RGBA", (W * len(quadros), H), (0, 0, 0, 0))
    for i, (_a, f) in enumerate(quadros):
        folha.paste(f, (i * W, 0))
    folha.save(os.path.join(ART, "boss_folha.png"))
    sub, txt_anims, k = [], [], 0
    for anim, frames in A.items():
        ids = []
        for _f in frames:
            sub.append(f'[sub_resource type="AtlasTexture" id="A_{k}"]\natlas = ExtResource("1_folha")\n'
                       f'region = Rect2({k * W}, 0, {W}, {H})\n')
            ids.append(f"A_{k}")
            k += 1
        vel, loop = VEL.get(anim, (9.0, False))
        fr = ", ".join('{"duration": 1.0, "texture": SubResource("%s")}' % i for i in ids)
        txt_anims.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %s}' % (fr, "true" if loop else "false", anim, vel))
    txt = (f'[gd_resource type="SpriteFrames" load_steps={len(sub) + 2} format=3]\n\n'
           '[ext_resource type="Texture2D" path="res://entrega_arte/caverna/minichefe/boss_folha.png" id="1_folha"]\n\n'
           + "\n".join(sub) + "\n[resource]\nanimations = [" + ", ".join(txt_anims) + "]\n")
    open(os.path.join(ENT, "guardiao_frames.tres"), "w", encoding="utf-8", newline="\n").write(txt)
    esc = 2
    linhas = list(A.items())
    prev = Image.new("RGBA", (W * 6 * esc, H * len(linhas) * esc), (62, 46, 40, 255))
    for r, (_a, fs) in enumerate(linhas):
        for c, f in enumerate(fs):
            prev.alpha_composite(f.resize((W * esc, H * esc), Image.NEAREST), (c * W * esc, r * H * esc))
    prev.save(os.path.join(PREV, "prev_boss.png"))
    # projéteis: bola de fogo do olho (10x10) e fio de teia (8x8)
    im = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 8, 8], fill=OLHO_ARO)
    d.ellipse([3, 3, 6, 6], fill=RUNA_BRILHO)
    acabar_pequeno = lambda i, ss: i  # sem contorno extra: a cor já destaca
    im.save(os.path.join(ART, "raio.png"))
    im = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([1, 1, 6, 6], outline=(214, 220, 236, 255), width=1)
    d.line([(0, 3), (7, 4)], fill=(214, 220, 236, 255))
    d.line([(3, 0), (4, 7)], fill=(214, 220, 236, 255))
    im.save(os.path.join(ART, "teia.png"))
    print(len(quadros), "quadros")


montar()
