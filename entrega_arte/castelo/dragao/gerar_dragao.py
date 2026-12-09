"""Gera a arte do Dragão para o jogo a partir de original/folha_dragao.png.
Cada quadro: recorte -> fundo removido (varinha a partir das bordas) -> 1/4 do tamanho
-> paleta única de poucas cores (sem pontilhado) -> contorno escuro.
No jogo os sprites são mostrados em escala 2, para ficarem bem pixelados.
Uso: python gerar_dragao.py [previa]"""
import os, sys, json
from collections import deque
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage
from recortar import PAINEIS, FOLHA

AQUI = os.path.dirname(os.path.abspath(__file__))
CORES = 28


def mascara(a, T=8):
    """Fundo = tudo que a varinha alcança a partir das bordas, andando em passos de cor pequenos."""
    h, w, _ = a.shape
    a = a.astype(int)
    fundo = np.zeros((h, w), bool)
    q = deque()
    for y, x in [(0, x) for x in range(w)] + [(h - 1, x) for x in range(w)] + \
                [(y, 0) for y in range(h)] + [(y, w - 1) for y in range(h)]:
        if a[y, x].sum() < 260 and not fundo[y, x]:
            fundo[y, x] = True
            q.append((y, x))
    while q:
        y, x = q.popleft()
        c = a[y, x]
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not fundo[ny, nx]:
                if np.abs(a[ny, nx] - c).sum() < T and a[ny, nx].sum() < 300:
                    fundo[ny, nx] = True
                    q.append((ny, nx))
    m = ndimage.binary_fill_holes(~fundo)
    m = ndimage.binary_opening(m, iterations=1)
    rot, n = ndimage.label(m)
    if n:
        tam = ndimage.sum(m, rot, range(1, n + 1))
        m = np.isin(rot, [i + 1 for i, t in enumerate(tam) if t >= 40])
    return m


def reduzir(img_rgb, fator, so_maior=False, T=8):
    """Recorte em tamanho cheio -> RGBA reduzido por 'fator', com fundo transparente, mais claro e nítido."""
    meio = img_rgb.resize((img_rgb.width // 2, img_rgb.height // 2), Image.BOX)
    m = mascara(np.asarray(meio), T)
    if so_maior:  # fica a peça principal e os rastros claros do golpe; somem pedaços de outras partes
        rot, n = ndimage.label(m)
        if n > 1:
            tam = ndimage.sum(m, rot, range(1, n + 1))
            luz = ndimage.mean(np.asarray(meio).sum(2), rot, range(1, n + 1))
            maior = int(np.argmax(tam)) + 1
            m = np.isin(rot, [i + 1 for i in range(n) if i + 1 == maior or luz[i] > 330])
    b = ImageEnhance.Brightness(meio).enhance(1.35)
    b = ImageEnhance.Color(b).enhance(1.2)
    b = ImageEnhance.Contrast(b).enhance(1.15)
    b = b.filter(ImageFilter.UnsharpMask(2, 180, 2))
    w, h = round(img_rgb.width / fator), round(img_rgb.height / fator)
    cor = b.resize((w, h), Image.LANCZOS)
    alfa = Image.fromarray(m.astype(np.uint8) * 255).resize((w, h), Image.BOX).point(lambda v: 255 if v >= 128 else 0)
    cor.putalpha(alfa)
    return cor


def quadros_reduzidos():
    q = {}
    for nome, caixas in PAINEIS.items():
        q[nome] = [reduzir(FOLHA.crop(c)) for c in caixas]
    return q


# --- cauda reta ----------------------------------------------------------------
# Linha central da cauda no quadro 1 da cauda, em pixels da metade do tamanho (escolhida à mão).
CAUDA_LINHA = [(3, 33), (20, 43), (40, 52), (60, 60), (72, 68), (78, 80), (81, 94)]


def cauda_reta(acima=26, abaixo=16):
    """Desentorta a cauda ao longo da linha central: devolve uma faixa RGBA (metade do tamanho)
    com a base à esquerda e a ponta à direita, espinhos para cima."""
    img = FOLHA.crop(PAINEIS['cauda'][1])
    meio = img.resize((img.width // 2, img.height // 2), Image.BOX)
    m = mascara(np.asarray(meio))
    rot, n = ndimage.label(m)
    tam = ndimage.sum(m, rot, range(1, n + 1))
    m = rot == int(np.argmax(tam)) + 1
    b = ImageEnhance.Brightness(meio).enhance(1.35)
    b = ImageEnhance.Color(b).enhance(1.2)
    b = np.asarray(ImageEnhance.Contrast(b).enhance(1.15)).astype(float)
    # pontos ao longo da linha, um por pixel
    p = np.array(CAUDA_LINHA, float)
    seg = np.diff(p, axis=0)
    comp = np.hypot(seg[:, 0], seg[:, 1])
    s_tot = comp.sum()
    ss = np.arange(0, s_tot, 1.0)
    acum = np.concatenate([[0], np.cumsum(comp)])
    xs = np.interp(ss, acum, p[:, 0])
    ys = np.interp(ss, acum, p[:, 1])
    # tangente suavizada e normal (para baixo = barriga)
    tx = np.gradient(ndimage.gaussian_filter1d(xs, 4))
    ty = np.gradient(ndimage.gaussian_filter1d(ys, 4))
    L = np.hypot(tx, ty)
    tx, ty = tx / L, ty / L
    nx, ny = -ty, tx
    offs = np.arange(-acima, abaixo + 1)
    X = xs[None, :] + offs[:, None] * nx[None, :]
    Y = ys[None, :] + offs[:, None] * ny[None, :]
    cor = np.stack([ndimage.map_coordinates(b[..., c], [Y, X], order=1, mode='constant') for c in range(3)], -1)
    alfa = ndimage.map_coordinates(m.astype(float), [Y, X], order=1, mode='constant') >= 0.5
    out = np.zeros(cor.shape[:2] + (4,), np.uint8)
    out[..., :3] = np.clip(cor, 0, 255)
    out[..., 3] = alfa * 255
    return Image.fromarray(out)


# --- montagem das folhas ---------------------------------------------------------
DESTINO = os.path.join(AQUI, '..', '..', '..', 'entities', 'bosses', 'dragao', 'arte')
RES = 'res://entities/bosses/dragao/arte/'


def elipse(img, cx, cy, rx, ry, manter=True):
    """Zera o alfa fora (manter=True) ou dentro (manter=False) da elipse."""
    a = np.asarray(img).copy()
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    dentro = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1
    a[..., 3] = np.where(dentro == manter, a[..., 3], 0)
    return Image.fromarray(a)


def cortar_vazio(img):
    caixa = img.getbbox()
    return img.crop(caixa) if caixa else img


def toco(cauterizado, w=14, h=12):
    """Pescoço cortado, desenhado à mão em pixels: tubo de escamas com o corte em cima."""
    a = np.zeros((h, w, 4), np.uint8)
    clara, media, escura = (150, 95, 120), (112, 66, 98), (72, 40, 72)
    carne = (60, 50, 56) if cauterizado else (205, 35, 45)
    meio_corte = (30, 26, 30) if cauterizado else (130, 14, 30)
    anel = (255, 150, 50) if cauterizado else (120, 10, 25)
    osso = (110, 100, 90) if cauterizado else (240, 220, 200)
    ry = max(2.0, h * 0.22)
    for y in range(h):
        for x in range(w):
            dx = (x - (w - 1) / 2) / ((w - 1) / 2)
            if y >= ry and abs(dx) <= 0.92:
                a[y, x] = (*(clara if dx < -0.35 else media if dx < 0.4 else escura), 255)
                if (y + (x // 3)) % 4 == 0:  # linhas das escamas
                    a[y, x] = (*escura, 255)
            ey = (y - ry) / ry
            r = dx * dx + ey * ey
            if r <= 1:
                a[y, x] = (*(anel if r >= 0.6 else carne if r >= 0.2 else meio_corte), 255)
    cx = w // 2
    a[int(ry) - 1:int(ry) + 1, cx - 1:cx + 1] = (*osso, 255)
    al = a[..., 3] > 0
    contorno = ndimage.binary_dilation(al) & ~al
    a[contorno] = (12, 6, 28, 255)
    return Image.fromarray(a)


def contornar(img, cor=(12, 6, 28)):
    a = np.asarray(img).copy()
    al = a[..., 3] > 0
    c = ndimage.binary_dilation(al) & ~al
    a[c] = (*cor, 255)
    return Image.fromarray(a)


def folha(nome, linhas, ancora, extra=None):
    """linhas = [(nome_anim, [imagens], fps, repete)]. Alinha cada quadro pelo pé (centro de baixo)."""
    cw = max(im.width for _, ims, _, _ in linhas for im in ims)
    ch = max(im.height for _, ims, _, _ in linhas for im in ims)
    cols = max(len(ims) for _, ims, _, _ in linhas)
    W = Image.new('RGBA', (cw * cols, ch * len(linhas)), (0, 0, 0, 0))
    anims = []
    for r, (an, ims, fps, rep) in enumerate(linhas):
        for c, im in enumerate(ims):
            W.alpha_composite(im, (c * cw + (cw - im.width) // 2, r * ch + ch - im.height))
        anims.append({'nome': an, 'quadros': len(ims), 'fps': fps, 'repete': rep})
    W.save(os.path.join(DESTINO, nome + '.png'))
    d = {'imagem': RES + nome + '.png', 'celula': [cw, ch],
         'ancora': ancora(cw, ch), 'olha_para_esquerda': False, 'animacoes': anims}
    if extra:
        d.update(extra)
    with open(os.path.join(DESTINO, nome + '.json'), 'w', encoding='utf-8') as f:
        json.dump(d, f, ensure_ascii=False, indent=1)
    return W


def paleta_unica(grupos):
    """Todas as imagens com a mesma paleta curta, sem pontilhado."""
    todas = [im for g in grupos.values() for im in g]
    px = np.concatenate([np.asarray(im)[np.asarray(im)[..., 3] > 0][:, :3] for im in todas])
    lado = int(np.ceil(np.sqrt(len(px))))
    amostra = np.zeros((lado * lado, 3), np.uint8)
    amostra[:len(px)] = px
    amostra[len(px):] = px[0]
    pal = Image.fromarray(amostra.reshape(lado, lado, 3)).quantize(CORES, method=Image.Quantize.MEDIANCUT,
                                                                     dither=Image.Dither.NONE)
    for g in grupos.values():
        for k, im in enumerate(g):
            al = im.getchannel('A')
            q = im.convert('RGB').quantize(palette=pal, dither=Image.Dither.NONE).convert('RGBA')
            q.putalpha(al)
            g[k] = q


def largura_cabeca(im):
    """Largura do contorno nas linhas de cima (os chifres): serve para casar a escala de dois quadros."""
    al = np.asarray(im)[..., 3] > 0
    topo = al[:max(4, int(al.shape[0] * 0.4))]
    cols = np.where(topo.any(0))[0]
    return cols.max() - cols.min() + 1


def gerar():
    """Os quadros da folha original são desenhos diferentes (cabeça e garras em lugares diferentes),
    então animar trocando de quadro treme. Usamos UM quadro limpo de cada peça (parado e boca aberta)
    e a animação (respirar, asas, bote) é feita por código no jogo."""
    os.makedirs(DESTINO, exist_ok=True)
    P = PAINEIS
    parado = reduzir(FOLHA.crop(P['idle'][1]), 3)
    aberto = reduzir(FOLHA.crop(P['mordida'][2]), 3)
    k = 0.8  # o quadro da mordida é uma cabeça mais de perto: encolhe para casar com a parada
    aberto = aberto.resize((round(aberto.width * k), round(aberto.height * k)), Image.NEAREST)
    # a cabeça de boca aberta vai por cima do corpo parado sem cabeça (mantém peito e garras embaixo)
    tela_ = elipse(parado, 34, 15, 17, 22, manter=False)
    tela_.alpha_composite(aberto, ((parado.width - aberto.width) // 2, 0))
    aberto = tela_
    corpo, mord = [parado], [aberto]
    asa = [cortar_vazio(reduzir(FOLHA.crop(P['asa'][2]), 3, True))]
    garra_e = [cortar_vazio(reduzir(FOLHA.crop(c), 6, True)) for c in P['garra_e']]
    garra_d = [cortar_vazio(reduzir(FOLHA.crop(c), 6, True)) for c in P['garra_d']]
    # cabeça das hidras: recorte da cabeça do quadro parado (elipse) em 1/5
    x0, y0, x1, y1 = P['idle'][1]
    im = reduzir(FOLHA.crop((x0 + 30, y0, x0 + 165, y0 + 140)), 5)
    cab = [cortar_vazio(elipse(im, im.width / 2, im.height * 0.42, im.width * 0.5, im.height * 0.62))]
    x0, y0, x1, y1 = P['mordida'][2]
    im = reduzir(FOLHA.crop((x0 + 15, y0, x1 - 15, y0 + 165)), 5.5)
    cab_m = [cortar_vazio(elipse(im, im.width / 2, im.height * 0.45, im.width * 0.52, im.height * 0.62))]
    sem = [elipse(corpo[0], 34, 15, 17, 22, manter=False)]
    reta = cauda_reta()
    reta = reta.resize((reta.width // 2, reta.height // 2), Image.LANCZOS)
    a = np.asarray(reta).copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    reta = Image.fromarray(a)
    grupos = {'corpo': corpo + mord + sem, 'asa': asa, 'garra': garra_e + garra_d,
              'cab': cab + cab_m, 'cauda': [reta]}
    paleta_unica(grupos)
    for g in grupos.values():
        for k, im in enumerate(g):
            g[k] = contornar(im)
    corpo, mord, sem = grupos['corpo'][:1], grupos['corpo'][1:2], grupos['corpo'][2:]
    for im in sem:  # o pescoço cortado (já cauterizado pelo próprio fogo) no lugar da cabeça
        im.alpha_composite(toco(True, 20, 18), (24, 22))
    folha('dragao_corpo', [('idle', corpo, 5, True), ('mordida', mord, 8, False), ('sem_cabeca', sem, 5, True)],
          lambda w, h: [w // 2, h - 1])
    folha('dragao_asa', [('voo', grupos['asa'], 6, True)], lambda w, h: [0, h - 1])
    folha('dragao_garra', [('esquerda', grupos['garra'][:4], 10, False), ('direita', grupos['garra'][4:], 10, False)],
          lambda w, h: [w // 2, h - 1])
    folha('dragao_cabeca', [('idle', grupos['cab'][:1], 5, True), ('mordida', grupos['cab'][1:], 10, False)],
          lambda w, h: [w // 2, h - 1])
    # cauda: um gomo (um espinho) que se repete, a ponta e os tocos, numa folha só
    reta = grupos['cauda'][0]
    gomo = reta.crop((14, 0, 23, reta.height))
    ponta = reta.crop((34, 0, reta.width, reta.height))
    pedacos = [('gomo', gomo), ('ponta', ponta), ('toco', toco(False)), ('toco_cauterizado', toco(True))]
    W = Image.new('RGBA', (sum(p.width for _, p in pedacos) + 2 * len(pedacos), max(p.height for _, p in pedacos)))
    reg, x = {}, 0
    for n, p in pedacos:
        W.alpha_composite(p, (x, 0))
        reg[n] = [x, 0, p.width, p.height]
        x += p.width + 2
    W.save(os.path.join(DESTINO, 'dragao_cauda.png'))
    with open(os.path.join(DESTINO, 'dragao_cauda.json'), 'w', encoding='utf-8') as f:
        json.dump({'imagem': RES + 'dragao_cauda.png', 'pedacos': reg}, f, indent=1)


def previa(saida):
    W = Image.new('RGBA', (1000, 760), (95, 95, 105, 255))
    x, y, alt = 4, 4, 0
    for n in ('dragao_corpo', 'dragao_asa', 'dragao_garra', 'dragao_cabeca', 'dragao_cauda'):
        im = Image.open(os.path.join(DESTINO, n + '.png'))
        im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        if x + im.width > 1000:
            x, y, alt = 4, y + alt + 6, 0
        W.alpha_composite(im, (x, y))
        x += im.width + 6
        alt = max(alt, im.height)
    W.save(saida)


if __name__ == '__main__':
    gerar()
    if len(sys.argv) > 1:
        previa(sys.argv[1])
