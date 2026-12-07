"""Gera a tocha de parede (16x24, 4 quadros) como pixel art. Feito pela IA (Claude Code)."""
import os, sys
from PIL import Image

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

PAL = {
    ".": (0, 0, 0, 0),
    "k": (18, 10, 26, 255),     # contorno
    "d": (52, 48, 70, 255),     # aço escuro
    "m": (88, 84, 110, 255),    # aço médio
    "l": (128, 124, 150, 255),  # aço claro
    "o": (214, 120, 80, 255),   # reflexo laranja da chama
    "r": (190, 50, 40, 255),    # borda vermelha da chama
    "Y": (250, 190, 80, 255),   # chama laranja-amarela
    "y": (250, 240, 170, 255),  # miolo da chama
}

CORPO = [  # linhas 8 a 23
    "..kmmmmmmmmmmk..",
    ".kolmmmmmmmmdok.",
    ".kolmmmmmmmmddk.",
    "..kodmmmmmmddk..",
    "...kkdddddddkk..",
    ".....kddddk.....",
    "......kodk......",
    "......kldk......",
    "......kodk......",
    ".....kkdmkk.....",
    "......kldk......",
    "......kodk......",
    "......kldk......",
    ".....kkodkk.....",
    "...kkmoodmkk....",
    "...kkkkkkkkk....",
]

CHAMAS = [  # linhas 0 a 8, quatro quadros
    [
        "................",
        ".......r........",
        ".......rr.......",
        "......rYYr......",
        "......rYyYr.....",
        ".....rYyyyYr....",
        ".....rYyyyYr....",
        "....rYyyyyyYr...",
        ".....rYyyyYr....",
    ],
    [
        "................",
        "................",
        "........r.......",
        ".......rr.......",
        "......rYYr......",
        "......rYyYr.....",
        ".....rYyyyYr....",
        "....rYyyyyyYr...",
        ".....rYyyyYr....",
    ],
    [
        "................",
        "......r.........",
        "......rr........",
        "......rYr.......",
        ".....rYYYr......",
        "......rYyYr.....",
        ".....rYyyyYr....",
        "....rYyyyyyYr...",
        ".....rYyyyYr....",
    ],
    [
        "................",
        "................",
        ".......r........",
        "......rrr.......",
        "......rYYr......",
        ".....rYyyYr.....",
        ".....rYyyyYr....",
        "....rYyyyyyYr...",
        ".....rYyyyYr....",
    ],
]

frames = []
for n, chama in enumerate(CHAMAS, 1):
    assert len(CORPO) == 16 and len(chama) == 9
    im = Image.new("RGBA", (16, 24))
    for linha in CORPO + chama:
        assert len(linha) == 16, linha
    # corpo primeiro, chama por cima
    for y, linha in enumerate(CORPO):
        for x, c in enumerate(linha):
            im.putpixel((x, y + 9 - 1), PAL[c])  # CORPO começa na linha 8
    for y, linha in enumerate(chama):
        for x, c in enumerate(linha):
            if c != ".":
                im.putpixel((x, y), PAL[c])
    im.save(os.path.join(OUT, f"tocha_{n}.png"))
    frames.append(im)

folha = Image.new("RGBA", (16 * 4, 24))
for i, f in enumerate(frames):
    folha.paste(f, (16 * i, 0))
folha.save(os.path.join(OUT, "tocha_folha.png"))

# prévia ampliada sobre a rocha da caverna (só para conferir; não vai para o jogo)
prev = Image.new("RGBA", (16 * 4 * 8, 24 * 8), (92, 64, 44, 255))
prev.alpha_composite(folha.resize((folha.width * 8, folha.height * 8), Image.NEAREST))
prev.save(sys.argv[2])
