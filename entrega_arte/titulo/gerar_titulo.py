"""Gera a arte da tela de título (pixel art feita por código, 240x135 ampliada 2x).
Uso: python gerar_titulo.py  ->  titulo.png (480x270)"""
import random, math
from PIL import Image, ImageDraw

W, H = 240, 135
img = Image.new("RGB", (W, H))
d = ImageDraw.Draw(img)
rnd = random.Random(7)

# céu em faixas (degradê com cara de pixel art)
topo, base = (10, 6, 16), (74, 22, 22)
for y in range(H):
    t = min(1.0, y / (H * 0.78)) ** 1.6
    c = tuple(int(topo[i] + (base[i] - topo[i]) * t) for i in range(3))
    d.line([(0, y), (W, y)], fill=c)
# estrelas
for _ in range(70):
    x, y = rnd.randrange(W), rnd.randrange(70)
    v = rnd.choice([(120, 110, 130), (190, 180, 190), (90, 80, 100)])
    d.point((x, y), fill=v)

# lua rubra com brilho
MX, MY = 200, 34
for r, c in ((34, (40, 14, 20)), (28, (62, 20, 24)), (23, (96, 30, 28))):
    d.ellipse([MX - r, MY - r, MX + r, MY + r], fill=c)
d.ellipse([MX - 18, MY - 18, MX + 18, MY + 18], fill=(214, 96, 52))
d.ellipse([MX - 14, MY - 16, MX + 14, MY + 12], fill=(236, 140, 70))
for cx, cy, r in ((MX - 6, MY - 4, 3), (MX + 6, MY + 5, 2), (MX + 2, MY - 10, 2)):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(200, 100, 56))

SIL = (8, 5, 12)
SIL2 = (20, 10, 20)

# montanhas distantes
pts = [(0, 100)]
x = 0
while x < W:
    x += rnd.randrange(8, 18)
    pts.append((x, 84 + rnd.randrange(-14, 10) + int(8 * math.sin(x / 30))))
pts += [(W, 100), (W, H), (0, H)]
d.polygon(pts, fill=SIL2)

# castelo no alto da colina à direita
cx0 = 150
d.polygon([(110, H), (126, 96), (150, 90), (236, 92), (240, 100), (240, H)], fill=SIL)
def torre(x, y, w, h, topo=True):
    d.rectangle([x, y, x + w, y + h], fill=SIL)
    if topo:
        for i in range(0, w + 1, 4):
            d.rectangle([x + i, y - 3, x + i + 1, y], fill=SIL)
torre(160, 70, 34, 24)      # corpo
torre(150, 64, 12, 30)      # torre esquerda
torre(194, 58, 14, 36)      # torre alta
torre(212, 66, 14, 28)
d.polygon([(194, 58), (201, 46), (208, 58)], fill=SIL)   # chapéu
d.polygon([(150, 64), (156, 54), (162, 64)], fill=SIL)
d.line([(201, 46), (201, 40)], fill=SIL)
# janelas acesas
for x, y in ((155, 66), (155, 78), (199, 66), (199, 78), (217, 76), (170, 80), (180, 80), (170, 72)):
    d.rectangle([x, y, x + 1, y + 2], fill=(255, 170, 60))
    d.point((x, y), fill=(255, 220, 120))

# Kalameet voando diante da lua
def asa(px, py, s, cima):
    # asa de morcego: três dedos
    a = []
    pontas = [(-34, -26), (-46, -6), (-36, 12), (-22, 8)]
    for (dx, dy) in pontas:
        a.append((px + dx * s, py + (dy if cima else dy * 0.6 + 8) * s))
    d.polygon([(px, py)] + a + [(px - 8 * s, py + 6 * s)], fill=(52,22,32))
dx, dy = 138, 30
asa(dx, dy, 1.0, True)
# asa direita espelhada
d.polygon([(dx, dy), (dx + 34, dy - 26), (dx + 46, dy - 6), (dx + 36, dy + 12), (dx + 22, dy + 8), (dx + 8, dy + 6)], fill=(52,22,32))
d.ellipse([dx - 9, dy - 4, dx + 9, dy + 12], fill=(52,22,32))             # corpo
d.polygon([(dx - 4, dy + 8), (dx + 4, dy + 8), (dx + 1, dy + 30), (dx - 2, dy + 34)], fill=(52,22,32))  # cauda
d.polygon([(dx - 6, dy - 2), (dx - 18, dy - 12), (dx - 10, dy - 14), (dx - 4, dy - 6)], fill=(52,22,32))  # pescoço/cabeça
d.polygon([(dx - 18, dy - 12), (dx - 25, dy - 12), (dx - 18, dy - 9)], fill=(52,22,32))               # focinho
d.point((dx - 17, dy - 12), fill=(255, 120, 40))                                              # olho
d.polygon([(dx + 6, dy - 2), (dx + 18, dy - 12), (dx + 10, dy - 14), (dx + 4, dy - 6)], fill=(52,22,32))
d.polygon([(dx + 18, dy - 12), (dx + 25, dy - 12), (dx + 18, dy - 9)], fill=(52,22,32))
d.point((dx + 17, dy - 12), fill=(255, 120, 40))
# fogo saindo da boca esquerda
for i, (fx, fy, c) in enumerate([(-30, -11, (255, 200, 80)), (-36, -10, (255, 140, 40)), (-42, -9, (214, 70, 30)), (-47, -8, (140, 40, 30))]):
    d.rectangle([dx + fx, dy + fy, dx + fx + 4, dy + fy + 2], fill=c)

# chão em primeiro plano + cavaleiro à esquerda
d.polygon([(0, 112), (40, 108), (80, 114), (120, 118), (W, 120), (W, H), (0, H)], fill=SIL)
kx, ky = 38, 108   # pés do cavaleiro
d.rectangle([kx - 3, ky - 8, kx + 3, ky], fill=SIL)                # pernas
d.rectangle([kx - 4, ky - 20, kx + 4, ky - 8], fill=SIL)           # torso
d.rectangle([kx - 3, ky - 27, kx + 3, ky - 20], fill=SIL)          # elmo
d.rectangle([kx - 1, ky - 31, kx + 1, ky - 27], fill=SIL)          # penacho
d.rectangle([kx + 5, ky - 18, kx + 6, ky - 6], fill=SIL)           # espada
d.rectangle([kx + 5, ky - 34, kx + 6, ky - 18], fill=(60, 50, 60))
d.rectangle([kx + 3, ky - 17, kx + 8, ky - 16], fill=SIL)
d.rectangle([kx - 9, ky - 20, kx - 5, ky - 10], fill=SIL)          # escudo
d.point((kx - 7, ky - 15), fill=(255, 140, 50))
d.point((kx + 1, ky - 24), fill=(255, 150, 60))                    # olhar
# capa ao vento
d.polygon([(kx - 4, ky - 19), (kx - 16, ky - 10), (kx - 22, ky - 4), (kx - 4, ky - 8)], fill=SIL2)

# brasas subindo
for _ in range(46):
    x, y = rnd.randrange(W), rnd.randrange(30, H - 8)
    c = rnd.choice([(255, 150, 50), (255, 200, 90), (214, 80, 30), (150, 50, 30)])
    d.point((x, y), fill=c)
    if rnd.random() < 0.25:
        d.point((x + 1, y - 1), fill=c)

# vinheta: escurece as bordas e o miolo de baixo (o menu fica legível)
px = img.load()
for y in range(H):
    for x in range(W):
        r, g, b = px[x, y]
        v = 1.0
        dist = math.hypot((x - W / 2) / (W / 2), (y - H / 2) / (H / 2))
        v -= 0.35 * max(0.0, dist - 0.55)
        v -= 0.38 * max(0.0, 1 - abs(x - W / 2) / 70) * max(0.0, min(1.0, (y - 50) / 20))
        v = max(0.35, v)
        px[x, y] = (int(r * v), int(g * v), int(b * v))

img.resize((W * 2, H * 2), Image.NEAREST).save("titulo.png")
print("ok")
