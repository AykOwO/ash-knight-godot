"""Gera os 3 monstros da caverna (goblin, aranha, centopeia) em pixel art, com animações.
Feito pela IA (Claude Code): desenha cada quadro por código (esqueleto de pontos + formas) e monta
a folha de sprites e o SpriteFrames do Godot. Todos olham para a DIREITA (o jogo espelha com flip_h)."""
import math, os, sys
from PIL import Image, ImageDraw

RAIZ = r"e:\ash-knight-godot-main"
ART = RAIZ + r"\entrega_arte\caverna\inimigos"
ENT = RAIZ + r"\entities\enemies"
PREV = sys.argv[1]
OUTLINE = (22, 12, 20, 255)


def novo(w, h):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def acabar(im, sem_sombra=()):
    """Sombreamento simples (luz no alto à esquerda) e contorno escuro de 1 px."""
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
            f = 1.0
            if cima or esq:
                f = 1.22
            elif baixo or dire:
                f = 0.72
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


def no_chao(im, margem=1):
    """Desloca a imagem para o ponto mais baixo encostar no chão (borda de baixo - margem)."""
    bb = im.getbbox()
    if bb is None:
        return im
    dy = (im.height - margem) - bb[3]
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (0, dy))
    return out


def escurecer(im, f):
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (int(r * f), int(g * f), int(b * f), a)
    return out


# ============================ GOBLIN ============================
G_PELE = (214, 84, 40)
G_PELE_E = (168, 56, 32)
G_PANO = (74, 40, 40)
G_CLAVA = (128, 74, 46)
BRANCO = (255, 255, 255)

G_BASE = dict(hip=(22, 34), sh=(24, 23), head=(26, 16), ft_f=(27, 45), ft_b=(17, 45),
              hand_f=(31, 30), tip=(37, 19), hand_b=(17, 31))


def gp(**kw):
    p = dict(G_BASE)
    p.update(kw)
    return p


def goblin(p):
    W = H = 48
    im, d = novo(W, H)
    sh, hip, hd = p["sh"], p["hip"], p["head"]

    def membro(a, b, w, cor, dobra=(0, 0)):
        j = ((a[0] + b[0]) / 2 + dobra[0], (a[1] + b[1]) / 2 + dobra[1])
        d.line([a, j, b], fill=cor, width=w, joint="curve")

    membro(sh, p["hand_b"], 3, G_PELE_E, (-1, 2))
    for ft, cor in ((p["ft_b"], G_PELE_E), (p["ft_f"], G_PELE)):
        membro(hip, ft, 4, cor, (2, 0))
        d.rectangle([ft[0] - 2, ft[1] - 1, ft[0] + 3, ft[1]], fill=cor)
    d.polygon([(sh[0] - 4, sh[1]), (sh[0] + 4, sh[1]), (hip[0] + 4, hip[1]), (hip[0] - 4, hip[1])], fill=G_PELE)
    d.polygon([(hip[0] - 4, hip[1] - 2), (hip[0] + 4, hip[1] - 2), (hip[0] + 3, hip[1] + 6), (hip[0] - 3, hip[1] + 6)], fill=G_PANO)
    cx, cy = hd
    d.polygon([(cx - 4, cy - 3), (cx - 12, cy - 8), (cx - 5, cy + 1)], fill=G_PELE_E)
    d.ellipse([cx - 6, cy - 6, cx + 6, cy + 5], fill=G_PELE)
    d.polygon([(cx + 3, cy - 5), (cx + 8, cy - 10), (cx + 6, cy - 3)], fill=G_PELE)
    d.rectangle([cx + 6, cy - 1, cx + 8, cy + 1], fill=G_PELE)
    d.rectangle([cx + 1, cy - 2, cx + 3, cy - 1], fill=BRANCO)
    d.line([(cx + 1, cy + 3), (cx + 5, cy + 3)], fill=(70, 20, 20), width=1)
    membro(sh, p["hand_f"], 3, G_PELE, (-1, 2))
    d.line([p["hand_f"], p["tip"]], fill=G_CLAVA, width=3)
    tx, ty = p["tip"]
    d.ellipse([tx - 3, ty - 3, tx + 3, ty + 3], fill=G_CLAVA)
    return acabar(im, {BRANCO})


def goblin_anims():
    A = {}
    A["idle"] = [goblin(gp(sh=(24, 23 + b), head=(26, 16 + b), hand_f=(31, 30 + b), tip=(37, 19 + b), hand_b=(17, 31 + b)))
                 for b in (0, 1, 1, 0)]
    walk = []
    for i in range(6):
        ph = i / 6 * 2 * math.pi
        s, c = math.sin(ph), math.cos(ph)
        bob = 1 if abs(s) < 0.4 else 0
        walk.append(goblin(gp(hip=(22, 34 - 1 + bob), ft_f=(22 + 6 * s, 45 - 3 * max(0, c)), ft_b=(22 - 6 * s, 45 - 3 * max(0, -c)),
                              hand_b=(17 - 3 * s, 31), hand_f=(31 - 2 * s, 30), tip=(37 - 2 * s, 19))))
    A["walk"] = walk
    # golpe: prepara (clava para trás e para cima), segura, golpeia, termina
    A["golpe"] = [
        goblin(gp(hip=(21, 35), sh=(20, 25), head=(21, 18), hand_f=(19, 16), tip=(11, 5), ft_f=(25, 45), ft_b=(15, 45), hand_b=(13, 29))),
        goblin(gp(hip=(21, 35), sh=(19, 24), head=(20, 17), hand_f=(21, 12), tip=(14, 1), ft_f=(25, 45), ft_b=(15, 45), hand_b=(12, 28))),
        goblin(gp(hip=(25, 34), sh=(28, 25), head=(31, 19), hand_f=(36, 26), tip=(44, 32), ft_f=(33, 45), ft_b=(20, 45), hand_b=(20, 30))),
        goblin(gp(hip=(26, 35), sh=(30, 28), head=(33, 23), hand_f=(37, 34), tip=(45, 41), ft_f=(34, 45), ft_b=(21, 45), hand_b=(21, 32))),
    ]
    # avanço: abaixa, encolhe, dispara para a frente com a clava na horizontal
    A["avanco"] = [
        goblin(gp(hip=(20, 37), sh=(21, 28), head=(22, 22), hand_f=(24, 30), tip=(32, 28), ft_f=(25, 45), ft_b=(14, 45), hand_b=(13, 33))),
        goblin(gp(hip=(24, 33), sh=(30, 26), head=(34, 21), hand_f=(37, 28), tip=(45, 26), ft_f=(33, 42), ft_b=(17, 41), hand_b=(20, 31))),
        goblin(gp(hip=(25, 35), sh=(31, 28), head=(35, 23), hand_f=(38, 30), tip=(46, 28), ft_f=(35, 45), ft_b=(20, 45), hand_b=(22, 33))),
    ]
    # recuo: abaixa, salta para trás, aterra com a guarda
    A["recuo"] = [
        goblin(gp(hip=(22, 37), sh=(22, 28), head=(23, 22), hand_f=(28, 30), tip=(34, 22), ft_f=(26, 45), ft_b=(16, 45))),
        goblin(gp(hip=(18, 31), sh=(17, 21), head=(16, 14), hand_f=(24, 24), tip=(30, 14), ft_f=(21, 40), ft_b=(11, 41), hand_b=(10, 26))),
        goblin(gp(hip=(17, 35), sh=(17, 25), head=(17, 18), hand_f=(26, 28), tip=(33, 19), ft_f=(22, 45), ft_b=(11, 45), hand_b=(10, 29))),
    ]
    hit1 = goblin(gp(sh=(22, 24), head=(20, 17), hand_f=(33, 24), tip=(40, 17), hand_b=(12, 28)))
    hit2 = goblin(gp(sh=(20, 25), head=(17, 19), hand_f=(32, 27), tip=(40, 22), hand_b=(10, 30), hip=(21, 35)))
    A["hit"] = [hit1, hit2]
    A["death"] = [hit2] + [_girar(hit2, ang, (22, 34), dy) for ang, dy in ((35, 2), (70, 7), (90, 11))]
    A["death"][-1] = no_chao(A["death"][-1])
    return A


def _girar(im, ang, centro, dy):
    r = im.rotate(ang, resample=Image.NEAREST, center=centro)
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(r, (0, dy))
    return out


# ============================ ARANHA ============================
S_CORPO = (50, 58, 74)
S_PERNA = (40, 46, 60)
S_PERNA_L = (30, 34, 46)
S_LISTRA = (72, 156, 72)
S_OLHO = (232, 64, 64)
S_PRESA = (214, 210, 190)
S_VENENO = (120, 232, 90)

LEGS = [(-9, -17), (-5, -9), (5, 10), (9, 18)]  # (joelho dx, pé dx) por perna, de trás para a frente


def aranha(p):
    W, H = 60, 44
    im, d = novo(W, H)
    bx, by = p["body"]
    gy = p.get("ground", 41)
    knee_h = p.get("knee_h", 9) + 4
    splay = p.get("splay", 1.0)
    ph = p.get("ph")
    lift_all = p.get("lift", 0)
    curl = p.get("curl", 0.0)

    def pernas(hips, cor, w, fase_extra):
        for i, (hx, hy) in enumerate(hips):
            kx, fx = LEGS[i]
            kx, fx = kx * splay, fx * splay
            fx = fx * (1 - curl * 0.6)
            lift = lift_all
            if ph is not None:
                s = math.sin(ph + i * math.pi / 2 + fase_extra)
                fx += 3 * s
                lift += 3 * max(0.0, math.sin(ph + i * math.pi / 2 + fase_extra + 1.3))
            if i == 3 and p.get("front_up"):
                fx += 4
                lift += p["front_up"]
            joelho = (hx + kx, hy - knee_h - curl * 6)
            pe = (hx + fx, gy - lift - curl * 14)
            d.line([(hx, hy), joelho, pe], fill=cor, width=w, joint="curve")

    far = [(bx - 2 + 3.5 * i + 2, by + 1) for i in range(4)]
    near = [(bx - 4 + 3.5 * i, by + 3) for i in range(4)]
    pernas(far, S_PERNA_L, 2, math.pi)
    # abdômen com listras verdes
    ab = [bx - 21, by - 11, bx + 3, by + 9]
    d.ellipse(ab, fill=S_CORPO)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse(ab, fill=255)
    listras = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dl = ImageDraw.Draw(listras)
    for sx in (-17, -11, -5):
        dl.line([(bx + sx + 2, by - 11), (bx + sx, by - 1), (bx + sx + 2, by + 9)], fill=S_LISTRA, width=2, joint="curve")
    camada = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    camada.paste(listras, (0, 0), mask)
    im.alpha_composite(camada)
    # cefalotórax, olhos, presas
    cx, cy = bx + 8 + p.get("hdx", 0), by + 1 + p.get("hdy", 0)
    d.ellipse([cx - 7, cy - 6, cx + 7, cy + 6], fill=S_CORPO)
    d.rectangle([cx + 3, cy - 3, cx + 4, cy - 2], fill=S_OLHO)
    d.rectangle([cx + 6, cy - 2, cx + 7, cy - 1], fill=S_OLHO)
    d.rectangle([cx + 1, cy - 4, cx + 2, cy - 4], fill=S_OLHO)
    fo = p.get("fang", 0)
    d.line([(cx + 6, cy + 3), (cx + 7 + fo, cy + 7 + (1 if fo else 0))], fill=S_PRESA, width=1)
    d.line([(cx + 3, cy + 4), (cx + 3 - (1 if fo else 0) + fo // 2, cy + 8)], fill=S_PRESA, width=1)
    pernas(near, S_PERNA, 2, 0.0)
    g = p.get("glow", 0)
    if g:
        d.ellipse([cx + 7, cy + 2, cx + 7 + g, cy + 2 + g], fill=S_VENENO)
    return acabar(im, {S_OLHO, S_PRESA, S_VENENO})


def aranha_anims():
    A = {}
    base = dict(body=(28, 30))
    A["idle"] = [aranha(dict(body=(28, 30 + b), hdy=b)) for b in (0, 1, 1, 0)]
    A["walk"] = [aranha(dict(body=(28, 30 + (1 if i % 3 == 0 else 0)), ph=i / 6 * 2 * math.pi)) for i in range(6)]
    A["salto"] = [
        aranha(dict(body=(28, 34), knee_h=12, splay=1.25)),
        aranha(dict(body=(28, 35), knee_h=13, splay=1.35, hdy=1)),
        aranha(dict(body=(30, 19), knee_h=6, splay=1.1, lift=13, hdy=-1)),
        aranha(dict(body=(31, 21), knee_h=5, splay=1.2, lift=11, hdy=1, fang=3)),
        aranha(dict(body=(29, 34), knee_h=12, splay=1.3)),
    ]
    A["tiro"] = [
        aranha(dict(body=(28, 32), hdy=-4, front_up=5, knee_h=10)),
        aranha(dict(body=(27, 33), hdy=-7, hdx=-1, front_up=8, knee_h=10, glow=2)),
        aranha(dict(body=(27, 33), hdy=-6, front_up=8, knee_h=10, fang=2, glow=4)),
        aranha(dict(body=(28, 31), hdy=-2, front_up=2)),
    ]
    A["golpe"] = [
        aranha(dict(body=(27, 31), hdx=-3, knee_h=10)),
        aranha(dict(body=(29, 31), hdx=4, hdy=1, fang=4, knee_h=10)),
        aranha(dict(body=(29, 31), hdx=4, hdy=2, knee_h=10)),
        aranha(dict(body=(28, 30))),
    ]
    A["hit"] = [aranha(dict(body=(26, 28), splay=1.3, hdx=-2, knee_h=11)),
                aranha(dict(body=(27, 31), splay=1.15, hdx=-1, hdy=1))]
    morta = [aranha(dict(body=(27, 30), splay=1.3, knee_h=11)),
             aranha(dict(body=(28, 30), curl=0.3, splay=1.0)),
             aranha(dict(body=(28, 30), curl=0.7)),
             aranha(dict(body=(28, 30), curl=1.0))]
    A["death"] = [morta[0], morta[1]] + [no_chao(m.transpose(Image.FLIP_TOP_BOTTOM)) for m in morta[2:]]
    return A


# ============================ CENTOPEIA ============================
C_PLACA = (60, 46, 52)
C_RIM = (176, 52, 62)
C_PERNA = (200, 70, 76)
C_PONTA = (120, 142, 176)
C_OLHO = (244, 204, 70)


def centopeia(p):
    W, H = 76, 40
    im, d = novo(W, H)
    hx, hy = p["head"]
    step, amp, ph = p["step"], p["amp"], p["ph"]
    n = 11
    pts = []
    for i in range(n):
        x = hx - i * step
        y = hy + amp * math.sin(ph - i * 0.6) * min(1.0, i / 3.0)
        pts.append((x, y))
    walk = p.get("walk", False)
    curl = p.get("curl", 0.0)

    def pernas(cor, dx, camada):
        for i in range(1, n):
            x, y = pts[i]
            r = 6.0 - 0.33 * i
            anc = (x + dx, y + r * 0.5)
            fase = (math.sin(ph * 2 - i * 0.9 + camada) if walk else 0.4 * math.sin(i + camada))
            pe = (x + dx - 3 + 3 * fase, y + r + 5 - curl * 6)
            d.line([anc, pe], fill=cor, width=1)
            d.point(pe, fill=C_PONTA)

    pernas(escurecer(Image.new("RGBA", (1, 1), C_PERNA + (255,)), 0.6).getpixel((0, 0))[:3], 2, math.pi)
    for i in range(n - 1, -1, -1):
        x, y = pts[i]
        r = 6.4 - 0.34 * i if i else 7.2
        d.ellipse([x - r * 0.95, y - r, x + r * 0.95, y + r], fill=C_RIM)
        d.ellipse([x - r * 0.95 + 1, y - r + 1, x + r * 0.95 - 1, y + r - 1.5], fill=C_PLACA)
    pernas(C_PERNA, 0, 0.0)
    # cabeça: antenas, olhos, pinças
    o = p.get("open", 0.3)
    d.line([(hx + 3, hy - 5), (hx + 9, hy - 10)], fill=C_RIM, width=1)
    d.line([(hx + 5, hy - 4), (hx + 12, hy - 7)], fill=C_RIM, width=1)
    d.rectangle([hx + 3, hy - 2, hx + 4, hy - 1], fill=C_OLHO)
    d.rectangle([hx + 5, hy, hx + 6, hy + 1], fill=C_OLHO)
    d.line([(hx + 5, hy + 3), (hx + 11, hy + 5 + 3 * o), (hx + 12, hy + 9 + 3 * o)], fill=C_PONTA, width=2, joint="curve")
    d.line([(hx + 5, hy + 1), (hx + 11, hy + 1 - 3 * o), (hx + 13, hy + 5 - 4 * o)], fill=C_PONTA, width=2, joint="curve")
    return acabar(im, {C_OLHO, C_PONTA})


def centopeia_anims():
    A = {}
    A["idle"] = [centopeia(dict(head=(60, 26), step=5.4, amp=2.5, ph=i * 0.8)) for i in range(4)]
    A["walk"] = [centopeia(dict(head=(60, 26), step=5.4, amp=3, ph=i / 6 * 2 * math.pi, walk=True)) for i in range(6)]
    A["avanco"] = [
        centopeia(dict(head=(54, 18), step=3.8, amp=8, ph=1.2, open=0.6)),
        centopeia(dict(head=(66, 26), step=6.2, amp=1, ph=0.5, open=1.0)),
        centopeia(dict(head=(68, 27), step=6.4, amp=0.6, ph=0.2, open=0.8)),
        centopeia(dict(head=(62, 26), step=5.6, amp=2, ph=0.6, open=0.3)),
    ]
    A["golpe"] = [
        centopeia(dict(head=(54, 22), step=4.6, amp=5, ph=1.5, open=0.5)),
        centopeia(dict(head=(56, 17), step=4.2, amp=6, ph=1.7, open=1.0)),
        centopeia(dict(head=(66, 28), step=5.4, amp=2, ph=1.0, open=1.0)),
        centopeia(dict(head=(66, 28), step=5.4, amp=2, ph=0.8, open=0.1)),
    ]
    A["recuo"] = [
        centopeia(dict(head=(60, 26), step=5.0, amp=4, ph=1.0, open=0.5)),
        centopeia(dict(head=(52, 24), step=4.0, amp=7, ph=2.0, open=0.3)),
        centopeia(dict(head=(50, 25), step=3.8, amp=7, ph=2.4, open=0.2)),
    ]
    A["hit"] = [centopeia(dict(head=(54, 22), step=4.4, amp=7, ph=2.0, open=1.0)),
                centopeia(dict(head=(56, 24), step=4.8, amp=5, ph=1.2, open=0.6))]
    morta = [centopeia(dict(head=(54, 22), step=4.4, amp=7, ph=2.0, open=1.0)),
             centopeia(dict(head=(58, 24), step=5.0, amp=5, ph=1.0, open=0.8, curl=0.4)),
             centopeia(dict(head=(60, 25), step=5.4, amp=2, ph=0.4, open=0.6, curl=0.8)),
             centopeia(dict(head=(60, 25), step=5.4, amp=1, ph=0.2, open=0.4, curl=1.0))]
    A["death"] = [morta[0], morta[1]] + [no_chao(m.transpose(Image.FLIP_TOP_BOTTOM)) for m in morta[2:]]
    return A


# ============================ montagem ============================
VEL = {"idle": (5.0, True), "walk": (9.0, True), "hit": (8.0, False), "death": (6.0, False)}


ESCALA = 0.75  # os monstros foram reduzidos a 75% do tamanho desenhado


def reduzir(im, f=ESCALA):
    nw, nh = round(im.width * f), round(im.height * f)
    r = im.resize((nw, nh), Image.BOX)
    px = r.load()
    for y in range(nh):
        for x in range(nw):
            c = px[x, y]
            px[x, y] = (c[0], c[1], c[2], 255) if c[3] >= 120 else (0, 0, 0, 0)
    return r


def montar(nome, anims, vel_extra):
    anims = {a: [reduzir(f) for f in frames] for a, frames in anims.items()}
    W, H = next(iter(anims.values()))[0].size
    pasta = os.path.join(ART, nome)
    os.makedirs(pasta, exist_ok=True)
    quadros = []
    for anim, frames in anims.items():
        for f in frames:
            assert f.size == (W, H)
            quadros.append((anim, f))
    folha = Image.new("RGBA", (W * len(quadros), H), (0, 0, 0, 0))
    for i, (_a, f) in enumerate(quadros):
        folha.paste(f, (i * W, 0))
    folha.save(os.path.join(pasta, f"{nome}_folha.png"))
    # SpriteFrames
    res_folha = f"res://entrega_arte/caverna/inimigos/{nome}/{nome}_folha.png"
    sub, anims_txt, k = [], [], 0
    for anim, frames in anims.items():
        ids = []
        for _f in frames:
            sub.append(f'[sub_resource type="AtlasTexture" id="A_{k}"]\natlas = ExtResource("1_folha")\n'
                       f'region = Rect2({k * W}, 0, {W}, {H})\n')
            ids.append(f"A_{k}")
            k += 1
        vel, loop = vel_extra.get(anim, VEL.get(anim, (9.0, False)))
        fr = ", ".join('{"duration": 1.0, "texture": SubResource("%s")}' % i for i in ids)
        anims_txt.append('{"frames": [%s], "loop": %s, "name": &"%s", "speed": %s}' % (fr, "true" if loop else "false", anim, vel))
    txt = (f'[gd_resource type="SpriteFrames" load_steps={len(sub) + 2} format=3]\n\n'
           f'[ext_resource type="Texture2D" path="{res_folha}" id="1_folha"]\n\n' + "\n".join(sub) +
           "\n[resource]\nanimations = [" + ", ".join(anims_txt) + "]\n")
    destino = os.path.join(ENT, nome)
    os.makedirs(destino, exist_ok=True)
    with open(os.path.join(destino, f"{nome}_frames.tres"), "w", encoding="utf-8", newline="\n") as f:
        f.write(txt)
    # prévia: uma linha por animação, ampliada
    esc = 3
    linhas = list(anims.items())
    prev = Image.new("RGBA", (W * 6 * esc, H * len(linhas) * esc), (92, 64, 44, 255))
    for r, (_a, frames) in enumerate(linhas):
        for c, f in enumerate(frames):
            prev.alpha_composite(f.resize((W * esc, H * esc), Image.NEAREST), (c * W * esc, r * H * esc))
    prev.save(os.path.join(PREV, f"prev_{nome}.png"))
    return (W, H)


tam = {}
tam["goblin"] = montar("goblin", goblin_anims(), {"golpe": (10.0, False), "avanco": (9.0, False), "recuo": (9.0, False)})
tam["aranha"] = montar("aranha", aranha_anims(), {"salto": (9.0, False), "tiro": (9.0, False), "golpe": (10.0, False)})
tam["centopeia"] = montar("centopeia", centopeia_anims(), {"golpe": (10.0, False), "avanco": (9.0, False), "recuo": (9.0, False)})

# projétil de veneno da aranha (8x8)
im, d = novo(8, 8)
d.ellipse([1, 1, 6, 6], fill=S_VENENO)
d.rectangle([3, 2, 4, 3], fill=(210, 255, 190))
os.makedirs(os.path.join(ART, "aranha"), exist_ok=True)
acabar(im, {(210, 255, 190)}).save(os.path.join(ART, "aranha", "veneno.png"))
print(tam)
