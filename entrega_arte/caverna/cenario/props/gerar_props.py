"""Gera os props da caverna (cogumelos, ossos, caveiras) em pixel art. Feito pela IA (Claude Code)."""
import os, sys
from PIL import Image

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

PAL = {
    ".": (0, 0, 0, 0),
    "k": (34, 20, 44, 255),      # contorno
    "P": (118, 66, 160, 255),    # chapéu roxo
    "p": (84, 44, 122, 255),     # chapéu roxo escuro
    "h": (156, 106, 198, 255),   # brilho do chapéu
    "d": (58, 30, 88, 255),      # sombra sob o chapéu
    "c": (244, 228, 176, 255),   # pintas creme
    "s": (232, 212, 172, 255),   # caule
    "b": (186, 160, 124, 255),   # sombra do caule
    "L": (232, 224, 202, 255),   # osso claro
    "M": (186, 174, 146, 255),   # osso sombra
    "e": (240, 200, 60, 255),    # olho brilhante
}

COGUMELO = [
    "....kkkkkk....",
    "..kkhPPPPpkk..",
    ".khPPccPPPPpk.",
    ".kPPPccPPccpk.",
    "kPPPPPPPPccppk",
    "kPPPPccPPPpppk",
    "kddddddddddddk",
    ".kkkkkkkkkkkk.",
    "....ksssbk....",
    "....ksssbk....",
    "....ksssbk....",
    "....ksssbk....",
    "...kksssbkk...",
    "...kkkkkkkk...",
]

COGUMELO_PEQUENO = [
    "..kkkk..",
    ".khPcPpk",
    "kPcPPPpk",
    "kddddddk",
    ".kkkkkk.",
    "..ksbk..",
    "..ksbk..",
    ".kksbkk.",
    ".kkkkkk.",
]

CAVEIRA = [
    "..kkkkkkkk..",
    ".kLLLLLLLLk.",
    "kLLLLLLLLLLk",
    "kLLkkLLkkLLk",
    "kLLkkLLkkLMk",
    "kLLLLLkLLLMk",
    ".kMLLLLLLMk.",
    "..kLkLkLkk..",
    "...kkkkkk...",
]

CAVEIRA_CHIFRES = [
    "kk............kk",
    "kLk..........kLk",
    "kLLk........kLLk",
    ".kLLLkkkkkkLLLk.",
    "..kkLLLLLLLLkk..",
    "....kLLLLLLk....",
    "....kLkLLkLk....",
    "....kLkLLkLk....",
    "....kLLkkLLk....",
    ".....kLLLLk.....",
    ".....kLkkLk.....",
    "......kkkk......",
]


def de_ascii(linhas, sombrear=True):
    w = max(len(l) for l in linhas)
    for l in linhas:
        assert len(l) == w, (len(l), w, l)
    im = Image.new("RGBA", (w, len(linhas)))
    for y, l in enumerate(linhas):
        for x, c in enumerate(l):
            im.putpixel((x, y), PAL[c])
    return im


def osso(tamanho, p0, p1):
    """Osso em linha reta de p0 a p1 com duas pontas arredondadas e contorno."""
    w, h = tamanho
    forma = set()
    (x0, y0), (x1, y1) = p0, p1
    n = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(n + 1):
        t = i / n if n else 0
        forma.add((round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t)))
    # pontas: dois nós em cada extremo, perpendiculares ao osso
    dx, dy = x1 - x0, y1 - y0
    px, py = (-1, 1) if dx * dy > 0 else ((0, 1) if dy == 0 else (1, 0))
    if dy == 0:
        px, py = 0, 1
    elif dx == 0:
        px, py = 1, 0
    for (ex, ey) in (p0, p1):
        for s in (-1, 1):
            forma.add((ex + px * s, ey + py * s))
            forma.add((ex + px * s * 1, ey + py * s * 1))
    im = Image.new("RGBA", (w, h))
    for (x, y) in forma:
        if 0 <= x < w and 0 <= y < h:
            im.putpixel((x, y), PAL["L"])
    for (x, y) in list(forma):
        if (x + 1, y) not in forma and (x, y + 1) not in forma:
            if 0 <= x < w and 0 <= y < h:
                im.putpixel((x, y), PAL["M"])
    contorno = set()
    for (x, y) in forma:
        for ddx in (-1, 0, 1):
            for ddy in (-1, 0, 1):
                q = (x + ddx, y + ddy)
                if q not in forma and 0 <= q[0] < w and 0 <= q[1] < h:
                    contorno.add(q)
    for q in contorno:
        im.putpixel(q, PAL["k"])
    return im


props = {
    "cogumelo": de_ascii(COGUMELO),
    "cogumelo_pequeno": de_ascii(COGUMELO_PEQUENO),
    "caveira": de_ascii(CAVEIRA),
    "caveira_chifres": de_ascii(CAVEIRA_CHIFRES),
    "osso_1": osso((14, 14), (3, 11), (10, 4)),
    "osso_2": osso((14, 14), (3, 3), (10, 10)),
    "osso_3": osso((14, 8), (3, 4), (10, 4)),
}

for nome, im in props.items():
    im.save(os.path.join(OUT, nome + ".png"))

# prévia ampliada (só para conferir; não vai para o jogo)
esc = 8
largura = sum(im.width + 3 for im in props.values()) + 3
prev = Image.new("RGBA", (largura * esc, 20 * esc), (92, 64, 44, 255))
x = 3
for im in props.values():
    prev.alpha_composite(im.resize((im.width * esc, im.height * esc), Image.NEAREST), (x * esc, 3 * esc))
    x += im.width + 3
prev.save(sys.argv[2])
