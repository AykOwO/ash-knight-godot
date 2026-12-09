"""Gera os efeitos sonoros do Ash Knight por síntese (numpy/scipy). Feito pela IA (Claude Code).
Cada som é uma 'receita': ruído filtrado, ondas, envelopes. Nada é gravado nem baixado.
Uso: python gerar_sons.py <pasta entrega_som>"""
import os, sys, zlib
import numpy as np
from scipy.signal import butter, sosfilt, sosfilt_zi
from scipy.io import wavfile

SR = 44100
SAIDA = sys.argv[1]
LISTA = []  # (pasta, nome, duração, pico)


def T(d):
    return np.arange(int(d * SR)) / SR


def rg(nome):
    return np.random.default_rng(zlib.crc32(nome.encode()))


# ------------------------------------------------------------ blocos básicos
def ruido(d, g, cor="branco"):
    x = g.standard_normal(int(d * SR))
    if cor == "marrom":
        x = np.cumsum(x)
        x = hp(x, 25)
        x /= np.max(np.abs(x)) + 1e-9
    elif cor == "rosa":
        X = np.fft.rfft(x)
        f = np.maximum(np.arange(len(X)), 1)
        x = np.fft.irfft(X / np.sqrt(f), len(x))
        x /= np.max(np.abs(x)) + 1e-9
    return x


def _sos(tipo, fc, ordem=2):
    fc = np.clip(fc, 20, SR / 2 * 0.95)
    return butter(ordem, fc, btype=tipo, fs=SR, output="sos")


def lp(x, fc, o=2):
    return sosfilt(_sos("lowpass", fc, o), x)


def hp(x, fc, o=2):
    return sosfilt(_sos("highpass", fc, o), x)


def bp(x, lo, hi, o=2):
    lo = max(lo, 20)
    hi = min(max(hi, lo * 1.05), SR / 2 * 0.95)
    return sosfilt(butter(o, [lo, hi], btype="bandpass", fs=SR, output="sos"), x)


def bp_sweep(x, f0, f1, larg=1.5, bloco=512):
    """Passa-faixa cuja frequência central vai de f0 a f1 (larg = razão entre as bordas)."""
    n = len(x)
    y = np.zeros(n)
    zi = None
    for i in range(0, n, bloco):
        fc = f0 * (f1 / f0) ** (i / max(n, 1))
        lo, hi = fc / np.sqrt(larg), min(fc * np.sqrt(larg), SR / 2 * 0.95)
        sos = butter(2, [max(lo, 20), hi], btype="bandpass", fs=SR, output="sos")
        if zi is None:
            zi = sosfilt_zi(sos) * 0
        elif zi.shape != (sos.shape[0], 2):
            zi = np.zeros((sos.shape[0], 2))
        y[i:i + bloco], zi = sosfilt(sos, x[i:i + bloco], zi=zi)
    return y


def lp_sweep(x, f0, f1, bloco=512):
    n = len(x)
    y = np.zeros(n)
    zi = None
    for i in range(0, n, bloco):
        fc = f0 * (f1 / f0) ** (i / max(n, 1))
        sos = _sos("lowpass", fc)
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        y[i:i + bloco], zi = sosfilt(sos, x[i:i + bloco], zi=zi)
    return y


def freq_exp(f0, f1, n):
    return f0 * (f1 / f0) ** np.linspace(0, 1, n)


def osc(freq, tipo="seno"):
    fase = np.cumsum(2 * np.pi * freq / SR)
    if tipo == "seno":
        return np.sin(fase)
    u = (fase / (2 * np.pi)) % 1
    if tipo == "serra":
        return 2 * u - 1
    if tipo == "quadrada":
        return np.where(u < 0.5, 1.0, -1.0)
    if tipo == "triangulo":
        return 4 * np.abs(u - 0.5) - 1
    raise ValueError(tipo)


def decai(d, tau, ataque=0.002):
    t = T(d)
    e = np.exp(-t / tau)
    a = int(ataque * SR)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    return e


def inchar(n, pico=0.4, p=1.5):
    """Sobe até 'pico' (fração) e desce: envelope de whoosh."""
    u = np.linspace(0, 1, n)
    return np.where(u < pico, (u / pico) ** p, ((1 - u) / (1 - pico)) ** 1.2)


def sobe(n, p=2.0):
    return np.linspace(0, 1, n) ** p


def batida(f0, f1, d, tau, g=1.0):
    n = int(d * SR)
    return osc(freq_exp(f0, f1, n)) * decai(d, tau) * g


def tique(d, fc, tau, g, cor="alto"):
    x = ruido(d, g_)
    x = hp(x, fc) if cor == "alto" else lp(x, fc)
    return x * decai(d, tau, 0.0005)


def anel(parciais, d, g_amp=1.0):
    """Metal: soma de senoides com decaimento próprio. parciais = [(freq, amp, tau)]"""
    t = T(d)
    y = np.zeros_like(t)
    for f, a, tau in parciais:
        y += a * np.sin(2 * np.pi * f * t) * np.exp(-t / tau)
    return y * g_amp


def voz(d, f0a, f0b, formantes, g, sopro=0.15, vib=0.0, env=None, aspereza=0.0):
    n = int(d * SR)
    f0 = freq_exp(f0a, f0b, n)
    f0 = f0 * (1 + vib * np.sin(2 * np.pi * 6 * T(d)) + 0.01 * lp(g.standard_normal(n), 30))
    fonte = osc(f0, "serra")
    if aspereza:
        fonte = fonte * (1 - aspereza * (0.5 + 0.5 * np.sin(2 * np.pi * 45 * T(d))))
    y = np.zeros(n)
    for f, bw, a in formantes:
        y += a * bp(fonte, max(f - bw / 2, 30), f + bw / 2)
    y += sopro * bp(ruido(d, g), 500, 3500)
    e = env if env is not None else inchar(n, 0.2, 1.0)
    return y * e


def pos(canvas, sinal, t0, ganho=1.0):
    i = int(t0 * SR)
    if i < 0:
        sinal = sinal[-i:]
        i = 0
    fim = min(len(canvas), i + len(sinal))
    canvas[i:fim] += ganho * sinal[:fim - i]
    return canvas


def junta(a, b, gb=1.0):
    c = tela(max(len(a), len(b)) / SR)
    c[:len(a)] += a
    c[:len(b)] += gb * b
    return c


def tela(d):
    return np.zeros(int(d * SR))


def eco(x, mistura=0.3, tamanho=1.0, cauda=0.4):
    """Reverb simples (combs + allpass) para dar corpo em impactos."""
    atrasos = np.array([0.0297, 0.0371, 0.0411, 0.0437]) * tamanho
    y = np.concatenate([x, np.zeros(int(cauda * SR))])
    saida = np.zeros_like(y)
    for a in atrasos:
        k = int(a * SR)
        buf = y.copy()
        fb = 0.62
        for i in range(k, len(buf)):
            buf[i] += fb * buf[i - k]
        saida += buf
    saida = lp(saida / len(atrasos), 4500)
    return (1 - mistura) * y + mistura * saida * 1.8


def satura(x, drive=3.0):
    return np.tanh(x * drive) / np.tanh(drive)


def cliques(d, taxa, fc_lo, fc_hi, tau, g, aleatoriedade=1.0, ganho_var=0.6):
    """Estalos esparsos (fritura, ossos, gotas). taxa = estalos por segundo."""
    y = tela(d)
    n_est = max(1, int(d * taxa))
    for _ in range(n_est):
        t0 = g.uniform(0, max(d - 0.03, 0.001))
        fc = g.uniform(fc_lo, fc_hi)
        dur = min(0.03, d - t0)
        k = np.exp(-T(dur) / tau) * np.sin(2 * np.pi * fc * T(dur) + g.uniform(0, 6))
        pos(y, k, t0, 1 - ganho_var * g.uniform(0, 1))
    return y


def finalizar(x, pico=0.8, fade_in=0.0015, fade_out=0.012):
    x = np.nan_to_num(x)
    x = x - np.mean(x)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * pico
    a, b = int(fade_in * SR), int(fade_out * SR)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def salvar(pasta, nome, x, pico=0.8, **kw):
    x = finalizar(x, pico, **kw)
    os.makedirs(os.path.join(SAIDA, pasta), exist_ok=True)
    wavfile.write(os.path.join(SAIDA, pasta, nome + ".wav"), SR, (x * 32767).astype(np.int16))
    LISTA.append((pasta, nome, len(x) / SR, pico))
    return x


def emenda_loop(x, cruz=0.15):
    c = int(cruz * SR)
    fi = np.linspace(0, 1, c)
    y = x[:-c].copy()
    y[:c] = x[:c] * fi + x[-c:] * (1 - fi)
    return y


# ============================================================ MAGIAS
def magias():
    p = "magias"
    g = rg("garra")
    # rumor grave subindo (0,3 s) + rasgo + impacto grave no chão
    c = tela(1.3)
    n = int(0.32 * SR)
    rum = (lp(ruido(0.32, g, "marrom"), 220) * 3 + 0.8 * osc(freq_exp(38, 120, n))) * sobe(n, 1.4)
    pos(c, rum, 0.0, 0.9)
    r = ruido(0.38, g)
    r = bp(r, 1200, 7000) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 55 * T(0.38) + 5 * lp(g.standard_normal(int(0.38 * SR)), 40))))
    r = r * inchar(len(r), 0.25, 1.0)
    pos(c, r, 0.30, 0.8)
    pos(c, lp(ruido(0.3, g), 900) * decai(0.3, 0.08), 0.32, 0.6)
    imp = batida(95, 32, 0.6, 0.14) + 0.5 * lp(ruido(0.6, g), 350) * decai(0.6, 0.12)
    pos(c, imp, 0.66, 1.0)
    salvar(p, "magia_garra_invocar", eco(c, 0.25, 1.2, 0.5), 0.92)

    g = rg("mandibula")
    # (1) boca abrindo: rangido úmido de couro/osso
    n = int(0.55 * SR)
    f = freq_exp(62, 135, n) * (1 + 0.04 * lp(g.standard_normal(n), 25))
    ran = lp(osc(f, "serra"), 700) * (0.6 + 0.4 * lp(g.standard_normal(n), 18))
    umido = cliques(0.55, 70, 700, 2200, 0.004, g, ganho_var=0.5)
    abre = (ran + 0.7 * umido + 0.25 * bp(ruido(0.55, g), 300, 900)) * inchar(n, 0.7, 1.0)
    s1 = salvar(p, "magia_mandibula_abre", abre, 0.8)
    # (2) o 'nheque': estalo seco + craque de osso
    c = tela(0.4)
    pos(c, hp(ruido(0.03, g), 1500) * decai(0.03, 0.006, 0.0003), 0.0, 1.0)
    pos(c, batida(180, 70, 0.18, 0.04), 0.0, 1.0)
    for t0, fc in ((0.03, 3400), (0.05, 4600), (0.085, 2700)):
        pos(c, np.sin(2 * np.pi * fc * T(0.02)) * decai(0.02, 0.004, 0.0003), t0, 0.7)
    pos(c, bp(ruido(0.25, g), 500, 2500) * decai(0.25, 0.04), 0.0, 0.35)
    s2 = salvar(p, "magia_mandibula_morde", eco(c, 0.15, 0.8, 0.2), 0.95)
    # as duas partes juntas
    jun = np.concatenate([finalizar(abre, 0.8), finalizar(eco(c, 0.15, 0.8, 0.2), 0.95)])
    salvar(p, "magia_mandibula", jun, 0.95)

    g = rg("fogo")
    # inspirar (sopro de ar sugando)
    n = int(0.42 * SR)
    insp = bp_sweep(ruido(0.42, g), 500, 3200, 2.2) * sobe(n, 1.6)
    salvar(p, "magia_fogo_inspira", insp, 0.7)
    # jato contínuo (repete sem pular)
    d = 2.0
    base = lp(ruido(d, g, "rosa"), 1800) * 1.0 + 0.8 * lp(ruido(d, g, "marrom"), 260) * 2
    crac = cliques(d, 55, 1500, 5000, 0.003, g)
    turb = 0.75 + 0.25 * lp(g.standard_normal(int(d * SR)), 14)
    jato = (base + 0.35 * crac + 0.25 * hp(ruido(d, g), 3500)) * turb
    salvar(p, "magia_fogo_jato", emenda_loop(jato, 0.2), 0.85, fade_in=0.0, fade_out=0.0)

    # sopro de fogo do cavaleiro (v2): rugido de chama, sem o chiado agudo da v1
    g = rg("sopro_v2")
    n = int(0.5 * SR)
    c = tela(0.6)
    pos(c, bp_sweep(ruido(0.5, g, "rosa"), 140, 900, 2.0) * sobe(n, 1.8) * 1.4, 0.0, 0.8)
    pos(c, batida(110, 46, 0.35, 0.09), 0.34, 1.0)  # o "fum" da ignição
    pos(c, lp(ruido(0.2, g), 1800) * decai(0.2, 0.05, 0.002), 0.34, 0.6)
    salvar(p, "sopro_fogo_inicio", eco(c, 0.15, 0.7, 0.25), 0.8)
    d = 2.0
    n = int(d * SR)
    t = T(d)
    voo = 0.62 + 0.38 * lp(g.standard_normal(n), 11)  # a chama pulsa
    rugido = bp(ruido(d, g, "rosa"), 120, 1300) * 1.5 + 1.2 * lp(ruido(d, g, "marrom"), 200)
    rugido *= 0.8 + 0.2 * np.sin(2 * np.pi * 17 * t)
    crac = lp(cliques(d, 42, 500, 2600, 0.004, g), 3200) * 0.45
    sopro_fogo = (rugido + crac) * voo
    salvar(p, "sopro_fogo_loop", emenda_loop(sopro_fogo, 0.2), 0.8, fade_in=0.0, fade_out=0.0)

    g = rg("semmana")
    c = tela(0.14)
    pos(c, lp(ruido(0.03, g), 1000) * decai(0.03, 0.007, 0.0003), 0.0, 1.0)
    pos(c, batida(190, 120, 0.1, 0.02), 0.0, 0.8)
    salvar(p, "magia_sem_mana", c, 0.55)

    t = T(0.3)
    ting = (np.sin(2 * np.pi * 2637 * t) + 0.5 * np.sin(2 * np.pi * 3951 * t) + 0.25 * np.sin(2 * np.pi * 5274 * t)) * np.exp(-t / 0.07)
    ting += 0.5 * osc(freq_exp(1800, 3600, len(t))) * np.exp(-t / 0.02)
    salvar(p, "magia_trocar", ting, 0.55)


# ============================================================ COMBATE
def combate():
    p = "combate"
    g = rg("espada")
    n = int(0.28 * SR)
    sw = bp_sweep(ruido(0.28, g), 1400, 5200, 2.0) * inchar(n, 0.45, 1.3)
    salvar(p, "espada_golpe_ar", sw, 0.6)

    c = tela(0.25)
    pos(c, lp(ruido(0.12, g), 1800) * decai(0.12, 0.03, 0.0004), 0, 1.0)
    pos(c, batida(150, 55, 0.15, 0.04), 0, 0.9)
    pos(c, bp(ruido(0.2, g), 400, 1400) * decai(0.2, 0.05), 0.01, 0.4)
    salvar(p, "espada_acerta_carne", c, 0.85)

    c = tela(0.5)
    pos(c, hp(ruido(0.05, g), 2500) * decai(0.05, 0.01, 0.0004), 0, 0.9)
    pos(c, anel([(1750, 1, 0.12), (2610, 0.7, 0.09), (3980, 0.5, 0.07), (5300, 0.3, 0.05)], 0.5), 0, 0.5)
    pos(c, batida(130, 60, 0.1, 0.03), 0, 0.8)
    salvar(p, "espada_acerta_metal", c, 0.85)

    # defender: clang abafado, grave, curto
    c = tela(0.3)
    pos(c, lp(anel([(420, 1, 0.07), (690, 0.7, 0.06), (1130, 0.4, 0.04)], 0.3), 1500), 0, 1.0)
    pos(c, batida(110, 60, 0.15, 0.04), 0, 0.9)
    pos(c, lp(ruido(0.06, g), 900) * decai(0.06, 0.015, 0.0004), 0, 0.5)
    salvar(p, "defender", c, 0.8)

    # parry: clang agudo, brilhante, longo e satisfatório
    c = tela(0.9)
    pos(c, anel([(2200, 1, 0.45), (3300, 0.8, 0.35), (4950, 0.6, 0.28), (6600, 0.45, 0.2), (8800, 0.25, 0.12)], 0.9), 0, 0.7)
    pos(c, hp(ruido(0.04, g), 4000) * decai(0.04, 0.008, 0.0003), 0, 0.9)
    pos(c, osc(freq_exp(3000, 9000, int(0.12 * SR))) * decai(0.12, 0.04, 0.0003), 0.0, 0.45)
    pos(c, batida(300, 140, 0.06, 0.015), 0, 0.5)
    salvar(p, "parry", eco(c, 0.2, 0.7, 0.3), 0.9)

    # rolagem: pano e armadura no chão
    d = 0.5
    n = int(d * SR)
    am = 0.55 + 0.45 * np.abs(np.sin(2 * np.pi * 11 * T(d) + 0.7))
    ro = bp_sweep(ruido(d, g, "rosa"), 350, 1300, 3.0) * am * inchar(n, 0.35, 1.0)
    c = ro * 0.9
    for t0 in (0.06, 0.17, 0.29):
        pos(c, bp(ruido(0.04, g), 2500, 6000) * decai(0.04, 0.008, 0.0003), t0, 0.35)
    pos(c, batida(95, 55, 0.12, 0.03), 0.4, 0.5)
    salvar(p, "rolagem", c, 0.7)

    # levar dano: grunhido curto + impacto
    gv = rg("dano")
    v = voz(0.26, 165, 95, [(650, 140, 1.0), (1050, 180, 0.6), (2500, 300, 0.2)], gv, sopro=0.2, env=decai(0.26, 0.11, 0.003))
    c = tela(0.3)
    pos(c, v, 0.02, 0.8)
    pos(c, batida(140, 60, 0.12, 0.04), 0, 0.9)
    pos(c, lp(ruido(0.1, gv), 1500) * decai(0.1, 0.03, 0.0004), 0, 0.6)
    salvar(p, "dano_jogador", c, 0.85)

    # morrer: gemido descendente + queda de armadura
    gv = rg("morte")
    n = int(0.9 * SR)
    v = voz(0.9, 150, 52, [(600, 150, 1.0), (900, 200, 0.6), (2200, 300, 0.15)], gv, sopro=0.25, vib=0.02,
            env=inchar(n, 0.15, 1.0))
    c = tela(1.5)
    pos(c, v, 0.0, 0.8)
    pos(c, batida(120, 40, 0.5, 0.13), 0.75, 1.0)
    for t0 in (0.8, 0.9, 1.02, 1.15):
        pos(c, hp(ruido(0.08, gv), 1800) * decai(0.08, 0.02, 0.0004) + 0.5 * anel([(1400, 1, 0.05), (2300, 0.6, 0.04)], 0.08), t0, 0.4)
    salvar(p, "morte_jogador", eco(c, 0.2, 1.0, 0.4), 0.9)

    # poção: golinhos
    gv = rg("pocao")
    c = tela(0.75)
    for t0 in (0.02, 0.24, 0.45):
        n = int(0.14 * SR)
        glug = osc(freq_exp(260, 130, n)) * np.hanning(n) + 0.5 * osc(freq_exp(520, 260, n)) * np.hanning(n)
        pos(c, glug, t0, 0.7)
        pos(c, cliques(0.14, 120, 500, 1800, 0.005, gv), t0, 0.3)
    pos(c, bp(ruido(0.7, gv), 800, 3000) * 0.04, 0, 1.0)
    salvar(p, "pocao_beber", c, 0.6)

    c = tela(0.16)
    pos(c, lp(ruido(0.025, gv), 2500) * decai(0.025, 0.005, 0.0003), 0.0, 1.0)
    pos(c, lp(ruido(0.025, gv), 2500) * decai(0.025, 0.005, 0.0003), 0.075, 0.6)
    pos(c, batida(260, 170, 0.06, 0.012), 0.0, 0.4)
    salvar(p, "pocao_vazia", c, 0.5)

    # passos (variações): pedra e cascalho
    for i in (1, 2, 3):
        gs = rg(f"pedra{i}")
        c = tela(0.2)
        pos(c, batida(95 + 12 * i, 55, 0.12, 0.03), 0, 1.0)
        pos(c, bp(ruido(0.05, gs), 1200, 3500) * decai(0.05, 0.01, 0.0003), 0, 0.5)
        pos(c, anel([(2400 + 300 * i, 1, 0.03), (3700, 0.5, 0.025)], 0.08), 0.005, 0.18)
        salvar(p, f"passo_pedra_{i}", c, 0.5)
        gs = rg(f"cascalho{i}")
        c = tela(0.24)
        pos(c, cliques(0.2, 150, 1200, 5000, 0.004, gs, ganho_var=0.8) * inchar(int(0.2 * SR), 0.2, 1.0), 0.0, 0.6)
        pos(c, batida(85 + 10 * i, 50, 0.12, 0.03), 0, 0.8)
        pos(c, bp(ruido(0.12, gs), 600, 2500) * decai(0.12, 0.04), 0, 0.3)
        salvar(p, f"passo_cascalho_{i}", c, 0.5)


# ============================================================ CHEFES, DRAGÃO E INIMIGOS
def chefes():
    p = "chefes_e_inimigos"
    g = rg("aviso")
    # alerta curto: 'tsk-ding' que combina com o laranja de aviso
    c = tela(0.3)
    n = int(0.09 * SR)
    pos(c, osc(freq_exp(700, 1250, n), "triangulo") * decai(0.09, 0.05, 0.001), 0.0, 0.8)
    pos(c, hp(ruido(0.02, g), 3000) * decai(0.02, 0.004, 0.0003), 0.0, 0.4)
    t = T(0.2)
    pos(c, (np.sin(2 * np.pi * 1760 * t) + 0.4 * np.sin(2 * np.pi * 2640 * t)) * np.exp(-t / 0.05), 0.07, 0.6)
    salvar(p, "aviso_ataque", c, 0.6)

    # minichefe derrotado: pesado e dramático
    g = rg("derrotado")
    c = tela(3.4)
    pos(c, batida(70, 26, 2.2, 0.55), 0.0, 1.0)
    pos(c, lp(ruido(1.6, g, "marrom"), 160) * 3 * decai(1.6, 0.5), 0.0, 0.9)
    for k, f in enumerate((110, 82.4, 65.4)):
        nn = int(2.4 * SR)
        acorde = lp(osc(freq_exp(f * 1.06, f * 0.82, nn), "serra"), 500) * inchar(nn, 0.12, 1.0)
        pos(c, acorde, 0.05, 0.3)
    pos(c, hp(ruido(0.3, g), 1800) * decai(0.3, 0.06, 0.001), 0.0, 0.5)
    for t0 in (0.9, 1.35, 1.8):
        pos(c, batida(60, 30, 0.8, 0.2), t0, 0.35)
    salvar(p, "minichefe_derrotado", eco(c, 0.4, 1.8, 1.2), 0.95)

    # ---- Dragão
    g = rg("dragao")
    d = 2.6
    n = int(d * SR)
    f0 = freq_exp(58, 38, n) * (1 + 0.06 * lp(g.standard_normal(n), 20))
    fonte = osc(f0, "serra") + 0.5 * osc(f0 * 2.01, "serra")
    fonte *= (0.7 + 0.3 * np.sin(2 * np.pi * 28 * T(d)))
    formante = bp_sweep(fonte, 320, 900, 2.2)
    rug = satura(formante * 3 + 0.5 * bp(ruido(d, g), 200, 2500) * 0.6, 2.5)
    env = np.where(T(d) < 0.35, (T(d) / 0.35) ** 1.2, np.where(T(d) < 1.7, 1.0, np.exp(-(T(d) - 1.7) / 0.35)))
    salvar(p, "dragao_rugido", eco(rug * env, 0.3, 1.4, 0.8), 0.98)

    c = tela(1.2)
    pos(c, batida(60, 28, 0.8, 0.18), 0, 1.0)
    pos(c, lp(ruido(0.5, g), 2200) * decai(0.5, 0.09, 0.0005) * 0.9, 0.0, 0.9)
    pos(c, cliques(0.5, 90, 800, 4000, 0.006, g), 0.05, 0.4)
    pos(c, bp_sweep(ruido(0.4, g), 3000, 900, 2.0) * inchar(int(0.4 * SR), 0.15, 1.0), 0.1, 0.3)
    salvar(p, "dragao_garra_chao", eco(c, 0.3, 1.2, 0.5), 0.97)

    c = tela(1.1)
    n = int(0.45 * SR)
    pos(c, bp_sweep(ruido(0.45, g), 180, 900, 2.5) * inchar(n, 0.7, 1.4), 0.0, 0.8)
    pos(c, batida(70, 30, 0.7, 0.14), 0.4, 1.0)
    pos(c, lp(ruido(0.3, g), 600) * decai(0.3, 0.07), 0.4, 0.6)
    salvar(p, "dragao_cauda", eco(c, 0.25, 1.1, 0.4), 0.95)

    # fogo do Dragão: grave e rugido de garganta, sem o chiado agudo do sopro do cavaleiro
    g = rg("dragao_fogo")
    d = 1.5
    n = int(d * SR)
    t = T(d)
    turb = 0.7 + 0.3 * lp(g.standard_normal(n), 9)
    corpo = lp(ruido(d, g, "rosa"), 1300) + 1.3 * lp(ruido(d, g, "marrom"), 220)
    corpo = bp_sweep(corpo, 1000, 380, 3.0) * 1.6 + 0.6 * lp(ruido(d, g, "marrom"), 180)
    f0 = freq_exp(66, 44, n) * (1 + 0.05 * lp(g.standard_normal(n), 18))
    garganta = lp(satura(osc(f0, "serra"), 2.0), 420) * (0.75 + 0.25 * np.sin(2 * np.pi * 23 * t))
    crac = lp(cliques(d, 38, 700, 2800, 0.004, g), 3000) * 0.5
    env = np.where(t < 0.05, t / 0.05, np.where(t < 0.85, 1.0, np.exp(-(t - 0.85) / 0.22)))
    c = tela(d + 0.3)
    pos(c, (corpo * 0.9 + garganta * 1.1 + crac) * turb * env, 0.0, 1.0)
    pos(c, batida(120, 42, 0.5, 0.12), 0.0, 1.0)  # a pancada da ignição
    pos(c, lp(ruido(0.25, g), 2200) * decai(0.25, 0.05, 0.001), 0.0, 0.6)
    salvar(p, "dragao_cuspe", eco(c, 0.2, 1.1, 0.35), 0.9, fade_out=0.05)

    # aviso: ar quente e grave sendo puxado
    n = int(0.9 * SR)
    aviso = bp_sweep(ruido(0.9, g), 140, 650, 2.5) * sobe(n, 1.8)
    aviso += 0.8 * lp(osc(freq_exp(40, 78, n), "serra"), 300) * sobe(n, 2.2)
    salvar(p, "dragao_cuspe_aviso", aviso, 0.7, fade_out=0.04)

    # fogo que cai do olho: pancada surda + labareda curta
    d = 0.9
    c = tela(d)
    pos(c, batida(100, 38, 0.6, 0.14), 0.0, 1.0)
    pos(c, lp(ruido(0.6, g, "rosa"), 1500) * decai(0.6, 0.16, 0.003), 0.0, 1.0)
    pos(c, lp(ruido(0.8, g, "marrom"), 200) * 2 * decai(0.8, 0.25, 0.01), 0.0, 0.8)
    pos(c, lp(cliques(0.6, 45, 700, 2600, 0.004, g), 3000) * decai(0.6, 0.3), 0.1, 0.4)
    salvar(p, "dragao_fogo_olho", eco(c, 0.2, 1.0, 0.3), 0.9, fade_out=0.05)

    c = tela(1.3)
    pos(c, bp_sweep(ruido(0.22, g), 4200, 1200, 2.0) * inchar(int(0.22 * SR), 0.3, 1.0), 0.0, 0.8)
    pos(c, lp(ruido(0.15, g), 2500) * decai(0.15, 0.035, 0.0005), 0.18, 1.0)
    pos(c, batida(120, 45, 0.3, 0.06), 0.18, 0.9)
    jorro = bp(ruido(0.9, g), 700, 2800) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 14 * T(0.9)))) * decai(0.9, 0.3)
    pos(c, jorro, 0.22, 0.6)
    pos(c, cliques(0.8, 60, 600, 1800, 0.006, g), 0.3, 0.3)
    salvar(p, "dragao_cabeca_cortada", eco(c, 0.2, 1.0, 0.5), 0.95)

    # cabeça nascendo de novo: carne úmida crescendo
    d = 1.5
    n = int(d * SR)
    fm = 1 + 0.5 * np.sin(2 * np.pi * 9 * T(d) + 3 * lp(g.standard_normal(n), 30))
    corpo = lp(osc(freq_exp(70, 190, n) * fm, "serra"), 600)
    c = corpo * sobe(n, 1.2) * 0.8
    c += cliques(d, 55, 400, 1500, 0.01, g) * sobe(n, 1.0) * 1.3
    c += bp(ruido(d, g), 300, 1400) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 6 * T(d)))) * sobe(n, 1.5) * 0.4
    estala = tela(d)
    for t0 in (0.5, 0.85, 1.15):
        pos(estala, batida(160, 60, 0.15, 0.03), t0, 0.6)
    salvar(p, "dragao_cabeca_nasce", eco(c * (1 - 0.0 * sobe(n)) + estala, 0.2, 0.9, 0.3), 0.85, fade_out=0.05)

    # cauterizar: chiado de fogo queimando carne
    d = 1.3
    n = int(d * SR)
    c = hp(ruido(d, g), 3500) * 0.6 * decai(d, 0.6, 0.01)
    c += cliques(d, 200, 2000, 7000, 0.002, g, ganho_var=0.9) * decai(d, 0.8) * 1.2
    c += lp(ruido(0.35, g, "rosa"), 1600).tolist() + [0] * (n - int(0.35 * SR)) if False else 0
    base = tela(d)
    pos(base, lp(ruido(0.35, g, "rosa"), 1500) * inchar(int(0.35 * SR), 0.3, 1.0), 0.0, 0.7)
    salvar(p, "dragao_cauterizar", c + base, 0.8)

    # ---- inimigos comuns (genéricos)
    g = rg("gen")
    c = tela(0.4)
    pos(c, bp_sweep(ruido(0.25, g), 1500, 3500, 2.0) * inchar(int(0.25 * SR), 0.4, 1.0), 0, 0.7)
    pos(c, voz(0.22, 130, 90, [(500, 150, 1), (900, 200, 0.5)], g, sopro=0.3, env=decai(0.22, 0.09, 0.005)), 0.0, 0.6)
    salvar(p, "inimigo_ataque", c, 0.7)
    salvar(p, "inimigo_dano", junta(voz(0.2, 260, 180, [(900, 180, 1), (1800, 250, 0.4)], g, sopro=0.25, env=decai(0.2, 0.08, 0.002)), batida(150, 70, 0.1, 0.03), 0.6), 0.7)
    c = tela(0.7)
    pos(c, voz(0.5, 200, 70, [(700, 150, 1), (1200, 200, 0.4)], g, sopro=0.3, env=inchar(int(0.5 * SR), 0.1, 1.0)), 0, 0.8)
    pos(c, batida(100, 40, 0.3, 0.07), 0.3, 0.9)
    salvar(p, "inimigo_morte", c, 0.75)

    # ---- Goblin
    gg = rg("goblin")
    c = tela(0.55)
    n = int(0.3 * SR)
    pos(c, bp_sweep(ruido(0.3, gg), 300, 1400, 2.5) * inchar(n, 0.6, 1.3), 0.0, 0.7)
    pos(c, voz(0.18, 240, 200, [(700, 150, 1), (1200, 220, 0.7)], gg, sopro=0.25, env=decai(0.18, 0.08, 0.004), aspereza=0.3), 0.05, 0.6)
    pos(c, junta(batida(180, 90, 0.12, 0.03), lp(ruido(0.08, gg), 900) * decai(0.08, 0.02)), 0.28, 0.7)
    salvar(p, "goblin_golpe", c, 0.75)
    salvar(p, "goblin_avanco", voz(0.38, 230, 330, [(750, 160, 1), (1250, 240, 0.8)], gg, sopro=0.2, env=inchar(int(0.38 * SR), 0.4, 1.0), aspereza=0.5, vib=0.03) + 0.4 * bp_sweep(ruido(0.38, gg), 400, 1800, 2.5) * inchar(int(0.38 * SR), 0.6, 1.2), 0.75)
    c = tela(0.3)
    pos(c, hp(lp(ruido(0.2, gg), 3000), 600) * inchar(int(0.2 * SR), 0.35, 1.0), 0, 0.5)
    pos(c, batida(120, 70, 0.08, 0.02), 0.17, 0.5)
    salvar(p, "goblin_recuo", c, 0.55)
    salvar(p, "goblin_dano", junta(voz(0.22, 420, 260, [(900, 160, 1), (2100, 300, 0.5)], gg, sopro=0.2, env=decai(0.22, 0.08, 0.002)), batida(150, 70, 0.1, 0.03), 0.5), 0.7)
    c = tela(0.7)
    pos(c, voz(0.5, 380, 110, [(800, 160, 1), (1900, 300, 0.4)], gg, sopro=0.2, env=inchar(int(0.5 * SR), 0.1, 1.0), vib=0.02), 0, 0.8)
    pos(c, batida(100, 45, 0.25, 0.06), 0.42, 0.9)
    salvar(p, "goblin_morte", c, 0.75)

    # ---- Aranha
    ga = rg("aranha")
    c = tela(0.3)
    pos(c, cliques(0.1, 160, 2500, 6000, 0.002, ga, ganho_var=0.3), 0, 1.0)
    pos(c, hp(ruido(0.04, ga), 2000) * decai(0.04, 0.008, 0.0003), 0, 0.9)
    pos(c, bp(ruido(0.22, ga), 3000, 9000) * decai(0.22, 0.06) * 0.4, 0.02, 1.0)  # chiado
    salvar(p, "aranha_mordida", c, 0.7)
    c = tela(0.5)
    pos(c, cliques(0.25, 120, 2500, 6500, 0.003, ga) * inchar(int(0.25 * SR), 0.5, 1.0), 0.0, 0.6)
    pos(c, bp_sweep(ruido(0.35, ga), 500, 2800, 2.2) * inchar(int(0.35 * SR), 0.5, 1.2), 0.18, 0.6)
    pos(c, junta(batida(100, 45, 0.15, 0.04), bp(ruido(0.08, ga), 800, 3000) * decai(0.08, 0.02)), 0.38, 0.8)
    salvar(p, "aranha_salto", c, 0.7)
    c = tela(0.4)
    n = int(0.18 * SR)
    pos(c, osc(freq_exp(1100, 280, n)) * decai(0.18, 0.05, 0.001), 0.0, 0.5)
    pos(c, bp(ruido(0.12, ga), 700, 3500) * decai(0.12, 0.03, 0.001), 0.0, 0.8)
    pos(c, cliques(0.3, 90, 500, 1800, 0.006, ga), 0.02, 0.3)
    salvar(p, "aranha_tiro", c, 0.7)
    t = T(0.22)
    chiado = bp(ruido(0.22, ga), 3500, 8500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 38 * t))) * decai(0.22, 0.09, 0.002)
    salvar(p, "aranha_dano", chiado + 0.4 * osc(freq_exp(2600, 1700, len(t))) * decai(0.22, 0.07), 0.6)
    t = T(0.8)
    ch = bp(ruido(0.8, ga), 3000, 8000) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * t * (1 - 0.4 * t)))) * decai(0.8, 0.3, 0.002)
    ch += cliques(0.8, 40, 1500, 5000, 0.004, ga) * decai(0.8, 0.4)
    salvar(p, "aranha_morte", ch, 0.65)

    # ---- Centopeia
    gc = rg("centopeia")
    c = tela(0.35)
    pos(c, hp(ruido(0.03, gc), 1800) * decai(0.03, 0.006, 0.0003), 0.0, 1.0)
    pos(c, hp(ruido(0.03, gc), 1800) * decai(0.03, 0.006, 0.0003), 0.06, 0.8)
    pos(c, batida(210, 90, 0.1, 0.02), 0.0, 0.6)
    pos(c, bp(ruido(0.25, gc), 2500, 7500) * decai(0.25, 0.07) * 0.35, 0.05, 1.0)
    salvar(p, "centopeia_mordida", c, 0.7)
    d = 0.45
    n = int(d * SR)
    pernas = cliques(d, 220, 2000, 6000, 0.0025, gc, ganho_var=0.5) * inchar(n, 0.55, 1.0)
    pernas += 0.25 * bp_sweep(ruido(d, gc), 1500, 4500, 2.5) * inchar(n, 0.6, 1.0)
    salvar(p, "centopeia_avanco", pernas, 0.7)
    d = 0.35
    n = int(d * SR)
    salvar(p, "centopeia_recuo", cliques(d, 160, 1800, 5000, 0.0025, gc, ganho_var=0.5) * decai(d, 0.2, 0.003) + 0.2 * bp(ruido(d, gc), 1500, 4000) * decai(d, 0.15), 0.55)
    t = T(0.3)
    gri = bp(ruido(0.3, gc), 2500, 7000) * (0.4 + 0.6 * np.sign(np.sin(2 * np.pi * 55 * t))) * decai(0.3, 0.12, 0.002) + 0.35 * osc(freq_exp(3200, 1900, len(t)), "quadrada") * decai(0.3, 0.07)
    salvar(p, "centopeia_dano", gri, 0.6)
    d = 0.9
    salvar(p, "centopeia_morte", cliques(d, 120, 1500, 5000, 0.003, gc, ganho_var=0.5) * decai(d, 0.4, 0.003) + 0.3 * bp(ruido(d, gc), 2500, 7000) * decai(d, 0.2), 0.6)

    # ---- Morcego Ancião (minichefe das ruínas)
    gm = rg("morcego")

    def grito(d, a, b, g_):
        n = int(d * SR)
        f = freq_exp(a, b, n) * (1 + 0.03 * np.sin(2 * np.pi * 40 * T(d)))
        return (osc(f, "triangulo") + 0.5 * osc(f * 2, "seno")) * decai(d, d * 0.45, 0.004)

    c = tela(0.5)
    pos(c, bp_sweep(ruido(0.22, gm), 1800, 6500, 2.2) * inchar(int(0.22 * SR), 0.4, 1.0), 0.0, 0.8)
    pos(c, grito(0.16, 3800, 5600, gm), 0.04, 0.45)
    pos(c, hp(ruido(0.03, gm), 2500) * decai(0.03, 0.006, 0.0003), 0.2, 0.5)
    salvar(p, "morcego_corte", c, 0.75)
    c = tela(0.8)
    pos(c, lp(ruido(0.3, gm, "rosa"), 1400) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 9 * T(0.3)))) * inchar(int(0.3 * SR), 0.5, 1.0), 0.0, 0.7)
    pos(c, grito(0.28, 2300, 4800, gm), 0.1, 0.6)
    pos(c, junta(hp(ruido(0.03, gm), 1500) * decai(0.03, 0.007, 0.0003), batida(170, 80, 0.1, 0.025)), 0.5, 0.9)
    salvar(p, "morcego_mordida", c, 0.8)
    d = 1.0
    n = int(d * SR)
    vento = bp_sweep(ruido(d, gm, "rosa"), 350, 2200, 2.8) * sobe(n, 1.0) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * T(d)))
    vento += 0.8 * lp(ruido(d, gm, "marrom"), 200) * 3 * inchar(n, 0.55, 1.0)
    c = vento * inchar(n, 0.55, 1.0)
    pos(c, grito(0.22, 5200, 3000, gm), 0.0, 0.25)
    salvar(p, "morcego_rajada", c, 0.9)
    salvar(p, "morcego_dano", grito(0.25, 6200, 3300, gm) * 0.9 + 0.5 * bp(ruido(0.25, gm), 2500, 8000) * decai(0.25, 0.05), 0.65)

    # ---- Guardião da Caverna (minichefe da caverna)
    gb = rg("guardiao")
    d = 0.85
    n = int(d * SR)
    carga = osc(freq_exp(180, 1250, n), "serra") * (0.6 + 0.4 * np.sin(2 * np.pi * 22 * T(d)))
    carga = lp(carga, 2500) * 0.7 + 0.5 * osc(freq_exp(90, 620, n)) + 0.3 * hp(ruido(d, gb), 3000) * sobe(n, 2.0)
    salvar(p, "guardiao_raio_carga", carga * sobe(n, 1.6), 0.7)
    c = tela(0.6)
    pos(c, bp_sweep(ruido(0.4, gb), 4000, 300, 2.0) * decai(0.4, 0.1, 0.0005), 0, 0.9)
    pos(c, osc(freq_exp(2400, 160, int(0.35 * SR)), "quadrada") * decai(0.35, 0.08, 0.0005), 0, 0.35)
    pos(c, batida(130, 50, 0.3, 0.07), 0, 0.7)
    salvar(p, "guardiao_raio_disparo", eco(c, 0.25, 0.9, 0.3), 0.9)
    c = tela(0.5)
    for t0 in (0.0, 0.07, 0.14):
        pos(c, bp_sweep(ruido(0.14, gb), 1200, 6500, 2.0) * inchar(int(0.14 * SR), 0.25, 1.0), t0, 0.8)
    pos(c, cliques(0.3, 70, 800, 2500, 0.01, gb), 0.12, 0.3)
    salvar(p, "guardiao_teia", c, 0.7)
    d = 0.6
    n = int(d * SR)
    c = bp_sweep(ruido(d, gb), 150, 1100, 2.5) * inchar(n, 0.4, 1.3) * 0.9
    c += 0.9 * lp(ruido(d, gb, "marrom"), 180) * 3 * inchar(n, 0.4, 1.0)
    pos(c, cliques(0.3, 60, 1500, 4500, 0.003, gb), 0.1, 0.3)
    pos(c, batida(75, 35, 0.3, 0.07), 0.45, 0.8)
    salvar(p, "guardiao_investida", c, 0.9)
    c = tela(1.0)
    n = int(0.9 * SR)
    pos(c, (bp_sweep(ruido(0.9, gb), 200, 1800, 2.5) * 0.7 + 0.6 * osc(freq_exp(45, 150, n))) * sobe(n, 1.8) * 0.9, 0, 0.7)
    salvar(p, "guardiao_pancada_carga", c, 0.7)
    c = tela(1.6)
    pos(c, batida(70, 26, 1.0, 0.2), 0, 1.0)
    pos(c, lp(ruido(0.6, gb), 1800) * decai(0.6, 0.11, 0.0005), 0, 0.9)
    pos(c, cliques(0.5, 80, 800, 3500, 0.006, gb), 0.05, 0.4)
    pos(c, anel([(180, 1, 0.3), (270, 0.5, 0.25)], 0.5), 0, 0.2)
    salvar(p, "guardiao_pancada", eco(c, 0.35, 1.3, 0.7), 0.97)
    c = tela(0.45)
    n = int(0.4 * SR)
    c = bp_sweep(ruido(0.45, gb, "rosa"), 1800, 350, 2.5) * inchar(int(0.45 * SR), 0.35, 1.0)
    salvar(p, "guardiao_recuo", c, 0.55)
    c = tela(0.4)
    pos(c, anel([(520, 1, 0.12), (1180, 0.6, 0.09), (1990, 0.4, 0.06)], 0.4), 0, 0.6)
    pos(c, bp(ruido(0.1, gb), 300, 2200) * decai(0.1, 0.025, 0.0005), 0, 0.7)
    pos(c, batida(110, 55, 0.15, 0.04), 0, 0.8)
    salvar(p, "guardiao_dano", c, 0.75)


# ============================================================ MUNDO E INTERFACE
def mundo():
    p = "mundo_e_interface"
    g = rg("mundo")

    def nota(f, d, tau, g_=1.0):
        t = T(d)
        return (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t)) * np.exp(-t / tau) * g_

    c = tela(0.5)
    for k, (t0, f) in enumerate(((0.0, 880), (0.07, 1109), (0.14, 1319), (0.21, 1760))):
        pos(c, nota(f, 0.3, 0.09), t0, 0.8)
    salvar(p, "item_pegar", c, 0.6)

    c = tela(0.9)
    pos(c, anel([(2100, 1, 0.25), (3150, 0.7, 0.2), (4700, 0.5, 0.15), (6300, 0.3, 0.1)], 0.9), 0, 0.4)
    for t0, f in ((0.0, 988), (0.08, 1319), (0.17, 1976)):
        pos(c, nota(f, 0.5, 0.15), t0, 0.7)
    pos(c, hp(ruido(0.03, g), 3500) * decai(0.03, 0.006, 0.0003), 0.0, 0.5)
    salvar(p, "chave_pegar", c, 0.65)

    # passagem/porta: pedra deslizando + sopro de ar
    d = 0.7
    n = int(d * SR)
    c = lp(ruido(d, g, "marrom"), 300) * 3 * inchar(n, 0.4, 1.0) + 0.5 * bp_sweep(ruido(d, g, "rosa"), 500, 1400, 2.5) * inchar(n, 0.45, 1.0)
    pos(c, batida(70, 40, 0.25, 0.06), 0.45, 0.8)
    salvar(p, "porta_trocar_sala", c, 0.6)

    # acender a fogueira: 'whomp' + estalos + tom calmo
    d = 1.3
    n = int(d * SR)
    c = tela(d)
    pos(c, lp_sweep(ruido(0.5, g, "rosa"), 400, 3000) * inchar(int(0.5 * SR), 0.2, 1.0), 0, 0.8)
    pos(c, batida(90, 50, 0.3, 0.08), 0.02, 0.6)
    pos(c, cliques(1.2, 45, 1200, 5500, 0.003, g) * decai(1.2, 0.7), 0.1, 0.7)
    pos(c, nota(392, 1.0, 0.4) * 0.4 + nota(523, 1.0, 0.35) * 0.3, 0.1, 0.5)
    salvar(p, "fogueira_acender", c, 0.75)

    # descansar: acorde calmo e estalos suaves
    d = 2.4
    c = tela(d)
    for f, a in ((261.6, 0.6), (329.6, 0.45), (392.0, 0.5), (523.3, 0.35)):
        t = T(d)
        sw = (1 - np.exp(-t / 0.25)) * np.exp(-t / 1.1)
        pos(c, np.sin(2 * np.pi * f * t) * sw * a, 0, 1.0)
    pos(c, cliques(2.0, 22, 1200, 4500, 0.003, g) * decai(2.0, 1.2), 0.0, 0.25)
    pos(c, lp(ruido(d, g, "rosa"), 700) * 0.05 * decai(d, 1.0), 0, 1.0)
    salvar(p, "fogueira_descansar", c, 0.6, fade_out=0.15)

    t = T(0.07)
    salvar(p, "menu_mover", (np.sin(2 * np.pi * 1500 * t) * np.exp(-t / 0.012)) + 0.3 * hp(ruido(0.07, g), 3000) * np.exp(-t / 0.004), 0.4)
    c = tela(0.2)
    pos(c, nota(880, 0.1, 0.03), 0.0, 0.8)
    pos(c, nota(1320, 0.15, 0.05), 0.06, 0.8)
    pos(c, hp(ruido(0.02, g), 3500) * decai(0.02, 0.004, 0.0003), 0, 0.3)
    salvar(p, "menu_confirmar", c, 0.5)


def sino():
    """Sino do Sineiro (castelo): três badaladas de bronze, com eco de salão."""
    p = "chefes_e_inimigos"
    g = rg("sino")
    c = tela(2.2)
    for i, t0 in enumerate((0.0, 0.45, 0.9)):
        f = 620.0 * (1.0 if i != 1 else 0.94)
        b = anel([(f, 1.0, 0.9), (f * 2.0, 0.5, 0.5), (f * 2.76, 0.35, 0.3), (f * 4.07, 0.2, 0.15), (f * 0.5, 0.3, 1.2)], 1.3)
        pos(c, b + 0.2 * hp(ruido(1.3, g), 4000) * decai(1.3, 0.01, 0.0005), t0, 0.8)
    salvar(p, "sino_alarme", eco(c, 0.3, 1.2, 0.5), 0.7, fade_out=0.2)


if __name__ == "__main__":
    g_ = rg("tique")
    magias()
    combate()
    chefes()
    mundo()
    sino()
    with open(os.path.join(SAIDA, "_lista.tsv"), "w", encoding="utf-8") as f:
        for pasta, nome, d, pico in LISTA:
            f.write(f"{pasta}\t{nome}\t{d:.2f}\n")
    print(len(LISTA), "sons")
