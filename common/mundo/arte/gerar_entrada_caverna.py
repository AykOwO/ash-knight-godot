"""Gera entrada_caverna.png: boca de caverna para portas em paredes laterais (pixel art, feita por código pela IA).
Desenhada para a parede da esquerda (a saída fica à esquerda, a sala à direita); na parede da direita usa-se flip_h.
Cores tiradas do tileset de caverna do Rafael. Rode: python gerar_entrada_caverna.py"""
import random
from PIL import Image

L, A = 28, 72            # largura x altura
random.seed(4)
CONTORNO = (25, 23, 22)
PEDRA = [(56, 38, 35), (74, 60, 50), (86, 65, 50), (108, 72, 52)]
LUZ = (138, 80, 52)
FUNDO = [(6, 5, 8), (12, 10, 14), (20, 16, 20), (30, 24, 28)]

img = Image.new("RGBA", (L, A), (0, 0, 0, 0))
px = img.load()
cy = A / 2
# buraco: elipse cortada pela borda esquerda (fundo da caverna fica à esquerda, mais escuro)
for y in range(A):
    for x in range(L):
        dy = (y - cy) / (A / 2 - 10)
        dx = x / (L - 8)
        if dx * dx + dy * dy <= 1.0:
            k = min(3, int((dx + abs(dy) * 0.4) * 4))   # mais claro na beira, mais escuro no fundo
            px[x, y] = FUNDO[k] + (255,)
# moldura de pedras irregulares em volta do buraco
for y in range(A):
    for x in range(L):
        dy = (y - cy) / (A / 2 - 10)
        dx = x / (L - 8)
        r = dx * dx + dy * dy
        ruido = random.random() * 0.25
        if 1.0 < r <= 1.55 + ruido and px[x, y][3] == 0:
            c = PEDRA[(x * 3 + y * 5 + random.randint(0, 2)) % 4]
            if y < cy and random.random() < 0.3:
                c = LUZ  # topo das pedras pega luz
            px[x, y] = c + (255,)
# contorno escuro de 1 px em volta de tudo
borda = []
for y in range(A):
    for x in range(L):
        if px[x, y][3] == 0:
            for vx, vy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + vx < L and 0 <= y + vy < A and px[x + vx, y + vy][3] and px[x + vx, y + vy][:3] not in FUNDO:
                    borda.append((x, y))
                    break
for x, y in borda:
    px[x, y] = CONTORNO + (255,)
# estalactites na boca
for sx in (6, 11, 17):
    for k in range(3 + sx % 3):
        y = int(cy - (A / 2 - 10) * (1 - (sx / (L - 8)) ** 2) ** 0.5) + k
        if 0 <= y < A:
            px[sx, y] = PEDRA[1] + (255,)
img.save("entrada_caverna.png")
print("ok", img.size)
