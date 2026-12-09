"""Desenha os efeitos das 3 magias do cavaleiro (pixels, por código). Feito pela IA (Claude Code).
Tudo desenhado virado para a direita; o jogo gira o efeito para onde o cavaleiro olha.
Cada folha: linha 'aviso' (1 quadro, fica apagado enquanto a magia carrega) e linha 'ativo'.
Uso: python gerar_magias.py [pasta_saida]"""
import os, sys, json, math
import numpy as np
from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = sys.argv[1] if len(sys.argv) > 1 else os.path.join(AQUI, '..', '..', 'entities', 'player', 'magias', 'arte')
RES = 'res://entities/player/magias/arte/'
CONTORNO = (45, 12, 18, 255)


def bezier(p0, p1, p2, t):
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def disco(a, cx, cy, r, cor):
    h, w = a.shape[:2]
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if 0 <= x < w and 0 <= y < h and (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                a[y, x] = cor


# ------------------------------------------------------------------ garra (44x44)
def garra(ate, apagar=0.0):
    """Três riscos de garra em arco, da ponta de cima à de baixo. 'ate' = quanto já foi riscado (0..1)."""
    a = np.zeros((44, 44, 4), np.uint8)
    rng = np.random.default_rng(7)
    for k, desl in enumerate((-9, 0, 9)):
        # curva de cima-esquerda para baixo-direita, com a barriga virada para a esquerda
        p0, p1, p2 = (8 + desl * 0.5, 3), (4 + desl, 24), (30 + desl * 1.2, 41)
        passos = 60
        for etapa, (cor, esc) in enumerate(((CONTORNO, 1.35), ((190, 30, 40, 255), 1.0), ((255, 140, 40, 255), 0.62), ((255, 240, 190, 255), 0.28))):
            for i in range(int(passos * ate) + 1):
                t = i / passos
                x, y = bezier(p0, p1, p2, t)
                larg = (0.6 + 4.2 * math.sin(math.pi * t) ** 0.8) * esc * (1 - apagar * 0.7)
                if etapa == 0:
                    larg += 0.9
                if larg > 0.4:
                    disco(a, x, y, larg / 2 + (0.5 if etapa < 3 else 0), cor)
    if apagar > 0:  # no fim, o risco se desfaz em faíscas
        m = rng.random((44, 44)) < apagar * 0.55
        a[m] = 0
    return a


# ------------------------------------------------------------------ mandíbula (62x38)
def mandibula(angulo, brilho=0.0):
    img = Image.new('RGBA', (62, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    H = (5.0, 19.0)
    osso, sombra, dente = (232, 222, 190, 255), (168, 148, 118, 255), (250, 246, 228, 255)
    if brilho:
        osso, sombra, dente = (255, 255, 235, 255), (255, 235, 190, 255), (255, 255, 255, 255)

    def rot(px, py, theta):
        c, s = math.cos(theta), math.sin(theta)
        return (H[0] + px * c - py * s, H[1] + px * s + py * c)

    ang = math.radians(angulo)
    # interior da boca: vermelho incandescente entre as mandíbulas
    def interior(x, cima):
        return rot(x, 4, -ang) if cima else rot(x, -4, ang)

    d.polygon([H, interior(30, True), interior(30, False)], fill=(205, 45, 30, 255))
    for cima in (True, False):
        def mundo(x, y):
            return rot(x, y, -ang) if cima else rot(x, -y, ang)
        corpo = [(0, -6), (38, -5), (56, 0), (46, 3), (0, 6)]
        d.polygon([mundo(x, y) for x, y in corpo], fill=osso, outline=CONTORNO)
        faixa = [(0, 1), (40, 1), (52, 2), (46, 3), (0, 6)]
        d.polygon([mundo(x, y) for x, y in faixa], fill=sombra)
        for x in (13, 22, 31, 40):
            tri = [(x - 3, 3), (x + 3, 3), (x + 0.5, 11 if x < 36 else 9)]
            d.polygon([mundo(px, py) for px, py in tri], fill=dente, outline=CONTORNO)
    return np.asarray(img)


# ------------------------------------------------------------------ sopro (92x42)
def sopro(fase, forca=1.0):
    W, H = 92, 42
    rng = np.random.default_rng(100 + int(fase * 10))
    a = np.zeros((H, W, 4), np.uint8)
    dentro = np.zeros((H, W), bool)
    valor = np.zeros((H, W))
    for x in range(W):
        u = x / (W - 1)
        meia = (3.0 + 17.0 * u ** 0.75) * forca
        ondula = 1 + 0.22 * math.sin(0.42 * x + fase) + 0.16 * math.sin(0.95 * x - 1.7 * fase) + 0.1 * math.sin(1.9 * x + 2.3 * fase)
        desvio = 2.2 * u * math.sin(0.23 * x + 0.9 * fase)
        for y in range(H):
            r = abs(y - H / 2 - desvio) / max(meia * ondula, 0.5)
            fim = 1 - u ** 3 * (0.4 + 0.6 * rng.random())
            if r < fim and (u < 0.82 or rng.random() > (u - 0.82) * 4):
                dentro[y, x] = True
                valor[y, x] = 1 - r - 0.55 * u
    cores = [(0.6, (255, 250, 210)), (0.38, (255, 205, 70)), (0.2, (255, 130, 30)), (-9, (205, 45, 20))]
    for y in range(H):
        for x in range(W):
            if dentro[y, x]:
                for lim, c in cores:
                    if valor[y, x] > lim:
                        a[y, x] = (*c, 255)
                        break
    # contorno vermelho-escuro em volta da chama
    borda = np.zeros((H, W), bool)
    borda[1:] |= dentro[:-1]; borda[:-1] |= dentro[1:]; borda[:, 1:] |= dentro[:, :-1]; borda[:, :-1] |= dentro[:, 1:]
    a[borda & ~dentro] = (110, 20, 15, 255)
    for _ in range(9):  # faíscas
        x = int(rng.integers(30, W - 2)); y = int(H / 2 + rng.normal(0, 13))
        if 0 <= y < H and not dentro[y, x]:
            a[y, x] = (255, 200, 80, 255)
    return a


def folha(nome, aviso, ativo, fps, repete):
    quadros = [aviso] + ativo
    h, w = quadros[0].shape[:2]
    W = Image.new('RGBA', (w * len(ativo), h * 2), (0, 0, 0, 0))
    W.alpha_composite(Image.fromarray(aviso), (0, 0))
    for i, q in enumerate(ativo):
        W.alpha_composite(Image.fromarray(q), (i * w, h))
    os.makedirs(SAIDA, exist_ok=True)
    W.save(os.path.join(SAIDA, nome + '.png'))
    json.dump({'imagem': RES + nome + '.png', 'celula': [w, h], 'ancora': [w // 2, h // 2], 'olha_para_esquerda': False,
               'animacoes': [{'nome': 'aviso', 'quadros': 1, 'fps': 1, 'repete': False},
                             {'nome': 'ativo', 'quadros': len(ativo), 'fps': fps, 'repete': repete}]},
              open(os.path.join(SAIDA, nome + '.json'), 'w', encoding='utf-8'), indent=1)
    return W


if __name__ == '__main__':
    pv = []
    pv.append(folha('magia_garra', garra(1.0, 0.0), [garra(0.4), garra(0.75), garra(1.0), garra(1.0, 0.8)], 33, False))
    pv.append(folha('magia_mandibula', mandibula(34), [mandibula(24), mandibula(12), mandibula(2, 1.0), mandibula(0, 1.0)], 30, False))
    pv.append(folha('magia_sopro', sopro(0.0, 0.5), [sopro(i * 1.6) for i in range(4)], 12, True))
    G = Image.new('RGBA', (400, 330), (90, 95, 100, 255))
    y = 0
    for p in pv:
        G.alpha_composite(p, (0, y)); y += p.height + 2
    G.save(os.path.join(AQUI, 'previa.png'))
