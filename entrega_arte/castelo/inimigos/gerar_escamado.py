"""Gera o Escamado (filhote de dragão do castelo) em pixel art, desenhado por código.
Feito pela IA (Claude Code), no mesmo estilo dos monstros da caverna (sombreado simples + contorno).
Olha para a DIREITA. Saída: entities/enemies/escamado/arte/escamado.png + .json (lido por FolhaSprites).
Uso: python gerar_escamado.py <raiz do projeto> [prévia.png]"""
import json, math, os, sys
from PIL import Image, ImageDraw

RAIZ = sys.argv[1]
SAIDA = os.path.join(RAIZ, "entities", "enemies", "escamado", "arte")
W, H = 40, 32
OUTLINE = (22, 12, 20, 255)
ESCAMA = (196, 62, 42)
ESCAMA_E = (138, 36, 34)
BARRIGA = (234, 168, 92)
CHIFRE = (232, 220, 190)
ASA = (112, 30, 44)
OLHO = (255, 222, 90)
BOCA = (60, 14, 18)
FOGO = [(255, 236, 140), (255, 160, 50), (230, 70, 30)]


def acabar(im, sem_sombra=()):
    """Luz no alto à esquerda e contorno escuro de 1 px (igual aos monstros da caverna)."""
    w, h = im.size
    px = im.load()
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    po = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if (r, g, b) in sem_sombra:
                po[x, y] = (r, g, b, 255)
                continue
            cima = y == 0 or px[x, y - 1][3] == 0
            esq = x == 0 or px[x - 1, y][3] == 0
            baixo = y == h - 1 or px[x, y + 1][3] == 0
            dire = x == w - 1 or px[x + 1, y][3] == 0
            f = 1.22 if (cima or esq) else (0.72 if (baixo or dire) else 1.0)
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


def escamado(bob=0, passo=0.0, cabeca=(0, 0), boca=0, asa=0, fogo=0):
    """bob: sobe/desce o corpo; passo: fase das patas (rad); cabeca: desloca a cabeça;
    boca: 0 fechada, 1 aberta; asa: 0 dobrada, 1 erguida; fogo: tamanho da labareda na boca."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    by = 20 + bob
    # cauda: curva para trás e para cima, afinando
    pts = [(11, by + 2), (7, by + 1), (4, by - 2), (3, by - 6)]
    for i in range(len(pts) - 1):
        d.line([pts[i], pts[i + 1]], fill=ESCAMA, width=max(1, 4 - i))
    d.polygon([(2, by - 6), (4, by - 9), (5, by - 5)], fill=ESCAMA_E)  # ponta da cauda
    # patas de trás (escura) e da frente
    for x0, cor, fase in ((13, ESCAMA_E, passo), (16, ESCAMA_E, passo + math.pi),
                          (22, ESCAMA, passo + math.pi), (25, ESCAMA, passo)):
        dx = round(math.sin(fase) * 1.5)
        dy = -1 if math.cos(fase) > 0.6 else 0
        d.line([(x0, by + 3), (x0 + dx, H - 2 + dy)], fill=cor, width=2)
        d.point((x0 + dx + 1, H - 2 + dy), fill=cor)
    # corpo e barriga
    d.ellipse([10, by - 5, 27, by + 5], fill=ESCAMA)
    d.ellipse([13, by, 26, by + 5], fill=BARRIGA)
    # asa (membrana) nas costas
    if asa:
        d.polygon([(15, by - 4), (10, by - 15), (17, by - 12), (21, by - 14), (21, by - 4)], fill=ASA)
        d.line([(15, by - 4), (10, by - 15)], fill=ESCAMA_E, width=1)
    else:
        d.polygon([(13, by - 4), (11, by - 10), (17, by - 9), (22, by - 5)], fill=ASA)
        d.line([(13, by - 4), (11, by - 10)], fill=ESCAMA_E, width=1)
    # cristas nas costas
    for x in (17, 20, 23):
        d.point((x, by - 6), fill=ESCAMA_E)
    # pescoço e cabeça
    hx, hy = 30 + cabeca[0], by - 8 + cabeca[1]
    d.line([(24, by - 2), (hx - 2, hy + 2)], fill=ESCAMA, width=5)
    d.ellipse([hx - 4, hy - 4, hx + 4, hy + 3], fill=ESCAMA)
    d.polygon([(hx - 3, hy - 2), (hx - 7, hy - 5), (hx - 2, hy - 4)], fill=CHIFRE)  # chifres curtos, para trás
    d.polygon([(hx - 1, hy - 4), (hx - 4, hy - 7), (hx + 1, hy - 4)], fill=CHIFRE)
    if boca:
        d.polygon([(hx + 2, hy - 2), (hx + 8, hy - 2), (hx + 7, hy), (hx + 3, hy)], fill=ESCAMA)  # mandíbula de cima
        d.polygon([(hx + 2, hy + 1), (hx + 7, hy + 3), (hx + 2, hy + 3)], fill=ESCAMA_E)         # de baixo
        d.line([(hx + 3, hy + 1), (hx + 6, hy + 2)], fill=BOCA)
    else:
        d.rectangle([hx + 2, hy - 1, hx + 7, hy + 2], fill=ESCAMA)  # focinho
        d.point((hx + 7, hy - 1), fill=ESCAMA_E)                       # narina
    d.rectangle([hx, hy - 2, hx + 1, hy - 1], fill=OLHO)
    im = acabar(im, sem_sombra=(OLHO,) + tuple(FOGO))
    if fogo:
        d = ImageDraw.Draw(im)
        fx, fy = hx + 8, hy + 1
        for i, cor in enumerate(reversed(FOGO)):
            r = fogo - i
            if r > 0:
                d.ellipse([fx - r + i, fy - r, fx + r + i, fy + r], fill=cor + (255,))
    return im


def morto(passo_morte):
    """Cai de lado e vira fumaça."""
    base = escamado(bob=2)
    if passo_morte == 0:
        return base
    achatado = base.resize((W, max(4, int(H * (0.7 if passo_morte == 1 else 0.45)))), Image.NEAREST)
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    im.paste(achatado, (0, H - achatado.height))
    if passo_morte >= 2:
        px = im.load()
        for y in range(H):
            for x in range(W):
                r, g, b, a = px[x, y]
                if a:
                    k = 0.55 if passo_morte == 2 else 0.35
                    px[x, y] = (int(r * k), int(g * k), int(b * k), a if passo_morte == 2 else a // 2)
    if passo_morte == 3:
        d = ImageDraw.Draw(im)
        for cx, cy, r in ((14, 22, 3), (21, 19, 4), (27, 23, 3)):
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(120, 110, 115, 170))
    return im


ANIMS = [
    ("idle", [escamado(bob=0), escamado(bob=1)], 3, True),
    ("walk", [escamado(passo=k * math.pi / 2, bob=(k % 2)) for k in range(4)], 8, True),
    ("spit", [escamado(cabeca=(-2, -1), asa=1), escamado(cabeca=(-3, -2), asa=1),
              escamado(cabeca=(1, 1), boca=1, fogo=3), escamado(cabeca=(1, 1), boca=1, fogo=2)], 8, False),
    ("death", [morto(i) for i in range(4)], 7, False),
]

folha = Image.new("RGBA", (W * max(len(a[1]) for a in ANIMS), H * len(ANIMS)), (0, 0, 0, 0))
for linha, (_, quadros, _, _) in enumerate(ANIMS):
    for i, q in enumerate(quadros):
        folha.paste(q, (i * W, linha * H))
os.makedirs(SAIDA, exist_ok=True)
folha.save(os.path.join(SAIDA, "escamado.png"))
meta = {
    "imagem": "res://entities/enemies/escamado/arte/escamado.png",
    "celula": [W, H], "ancora": [19, H - 1], "olha_para_esquerda": False,
    "animacoes": [{"nome": n, "quadros": len(q), "fps": fps, "repete": rep} for n, q, fps, rep in ANIMS],
}
with open(os.path.join(SAIDA, "escamado.json"), "w", encoding="utf-8") as f:
    json.dump(meta, f, ensure_ascii=False, indent="\t")
if len(sys.argv) > 2:
    bg = Image.new("RGBA", folha.size, (60, 50, 70, 255))
    bg.alpha_composite(folha)
    bg.resize((folha.width * 5, folha.height * 5), Image.NEAREST).save(sys.argv[2])
print("ok", folha.size)
