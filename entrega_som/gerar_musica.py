"""Gera a música ambiente (loop de ~58 s): batidas escuras e lentas + trompetes, em ré menor.
Feito pela IA (Claude Code) por síntese, junto com gerar_sons.py (usa as funções dele).
Uso: python gerar_musica.py <pasta entrega_som/musica>"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
saida = sys.argv[1]
sys.argv = [sys.argv[0], saida]
import numpy as np
from scipy.signal import fftconvolve
from scipy.io import wavfile
import gerar_sons as gs

SR = gs.SR
BPM = 66
BEAT = 60 / BPM
BAR = 4 * BEAT
BARS = 16
TOTAL = BARS * BAR
N = int(TOTAL * SR)
g = gs.rg("musica")
T = gs.T


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def pos(c, x, t0, ganho=1.0):
    """Coloca x em c a partir de t0 (segundos); o que passa do fim volta para o começo (loop sem corte)."""
    i = int(t0 * SR)
    x = x * ganho
    n = len(c)
    i %= n
    fim = i + len(x)
    if fim <= n:
        c[i:fim] += x
    else:
        c[i:] += x[:n - i]
        resto = x[n - i:]
        c[:len(resto)] += resto[:n]


# ----------------------------------------------------------- instrumentos
def taiko(forca=1.0):
    d = 1.1
    t = T(d)
    n = len(t)
    corpo = gs.osc(gs.freq_exp(88, 36, n)) * np.exp(-t / 0.32)
    pele = gs.bp(gs.ruido(d, g), 90, 600) * np.exp(-t / 0.07) * 0.9
    bate = gs.hp(gs.ruido(d, g), 1800) * np.exp(-t / 0.006) * 0.25
    return (corpo * 1.1 + pele + bate) * forca


def bumbo(forca=1.0):
    d = 0.6
    t = T(d)
    n = len(t)
    corpo = gs.osc(gs.freq_exp(120, 46, n)) * np.exp(-t / 0.14)
    bate = gs.hp(gs.ruido(d, g), 1500) * np.exp(-t / 0.005) * 0.2
    return (corpo + bate) * forca


def tom(f0=150, forca=1.0):
    d = 0.55
    t = T(d)
    n = len(t)
    corpo = gs.osc(gs.freq_exp(f0, f0 * 0.62, n)) * np.exp(-t / 0.2)
    pele = gs.bp(gs.ruido(d, g), 150, 900) * np.exp(-t / 0.05) * 0.5
    return (corpo + pele) * forca


def chocalho(forca=1.0):
    d = 0.09
    x = gs.bp(gs.ruido(d, g), 5000, 9500) * np.exp(-T(d) / 0.025)
    return x * forca


def sino(f=146.8, d=5.0):
    t = T(d)
    y = np.zeros_like(t)
    for r, a, tau in ((0.5, 0.7, 4.0), (1.0, 1.0, 3.2), (1.19, 0.6, 2.6), (1.56, 0.45, 2.0), (2.0, 0.35, 1.5),
                      (2.74, 0.25, 1.1), (3.0, 0.2, 0.8)):
        y += a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / tau)
    y *= np.minimum(t / 0.004, 1)
    return y


def trompete(midi, dur, vel=1.0, vib=1.0):
    """Trompete sintetizado: serra com harmônicos, 'escorregada' de afinação no ataque, vibrato que entra devagar,
    brilho que cresce com o volume e um sopro no começo."""
    f = hz(midi)
    d = dur + 0.4
    t = T(d)
    n = len(t)
    scoop = 1 - 0.035 * np.exp(-t / 0.05)
    vibrato = 1 + vib * 0.007 * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - 0.28) / 0.5, 0, 1)
    fase = np.cumsum(2 * np.pi * f * scoop * vibrato / SR)
    onda = np.zeros(n)
    for k in range(1, 13):
        onda += np.sin(k * fase) / (k ** 0.75)
    ataque = np.clip(t / 0.1, 0, 1) ** 1.4
    solta = np.where(t < dur, 1.0, np.exp(-(t - dur) / 0.11))
    env = ataque * solta
    escuro = gs.lp(onda, 1400)
    claro = gs.lp(onda, 5200)
    brilho = np.clip(env, 0, 1) ** 1.5
    som = escuro * (1 - brilho) + claro * brilho
    # ressonância de bocal (formantes de metal)
    som = som + 0.35 * gs.bp(onda, 1100, 1500) + 0.25 * gs.bp(onda, 2300, 3200)
    sopro = gs.bp(gs.ruido(d, g), 1800, 5000) * np.exp(-t / 0.07) * 0.18
    return (som * env + sopro) * vel


def baixo(midi, dur):
    f = hz(midi)
    d = dur + 0.3
    t = T(d)
    onda = gs.osc(np.full(len(t), f), "serra") * 0.6 + np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 0.5 * t)
    onda = gs.lp(onda, 220)
    env = np.minimum(t / 0.08, 1) * np.where(t < dur, 0.75 + 0.25 * np.exp(-t / 0.5), np.exp(-(t - dur) / 0.1))
    return onda * env


def pad(midi, dur):
    f = hz(midi)
    d = dur + 1.2
    t = T(d)
    onda = np.zeros(len(t))
    for det in (-0.004, 0.0, 0.004):
        onda += gs.osc(np.full(len(t), f * (1 + det)), "serra")
    onda = gs.lp(onda / 3, 900)
    env = np.clip(t / 0.9, 0, 1) * np.where(t < dur, 1.0, np.exp(-(t - dur) / 0.35))
    return onda * env


def reverb(x, mistura, tam=2.8, escuridao=3200, seed="rev"):
    gr = gs.rg(seed)
    n = int(tam * SR)
    t = np.arange(n) / SR
    ir = gs.lp(gr.standard_normal(n), escuridao) * np.exp(-t / (tam / 4.2))
    ir[: int(0.025 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    molhado = fftconvolve(x, ir)
    saida = np.zeros(len(x))
    saida += molhado[:len(x)]
    resto = molhado[len(x):]
    saida[:len(resto)] += resto[:len(x)]  # a cauda do fim cai no começo: o loop emenda
    return saida * mistura


# ----------------------------------------------------------- arranjo
ACORDES = [  # a cada compasso (repete de 4 em 4): baixo, notas do pad
    (38, (50, 53, 57)),  # Dm
    (34, (46, 50, 53)),  # Bb
    (36, (48, 52, 55)),  # C
    (33, (45, 48, 52)),  # Am
]

# frases do trompete: (nota midi, tempo em batidas dentro do compasso, duração em batidas) por compasso
FRASE_A = [[(69, 0, 3), (67, 3, 1)], [(65, 0, 2), (67, 2, 1), (69, 3, 1)], [(72, 0, 3), (70, 3, 1)], [(69, 0, 4)]]
FRASE_B = [[(62, 0, 2), (65, 2, 1), (64, 3, 1)], [(62, 0, 3), (60, 3, 1)], [(64, 0, 2), (67, 2, 2)], [(64, 0, 3)]]
FRASE_C = [[(74, 0, 3), (72, 3, 1)], [(70, 0, 2), (69, 2, 1), (70, 3, 1)], [(72, 0, 2), (74, 2, 1), (76, 3, 1)], [(69, 0, 3.4)]]

bateria = np.zeros(N)
grave = np.zeros(N)
camas = np.zeros(N)
sinos = np.zeros(N)
metais = np.zeros(N)

for b in range(BARS):
    t0 = b * BAR
    raiz, notas = ACORDES[b % 4]
    pos(grave, baixo(raiz, BAR * 0.98), t0, 0.62)
    for m in notas:
        pos(camas, pad(m, BAR * 0.98), t0, 0.11 if b >= 2 else 0.07)
    if b % 4 == 0:
        pos(sinos, sino(146.8 if b % 8 == 0 else 110.0), t0, 0.22)
    # bateria
    if b == 0 or b == 1:
        pos(bateria, taiko(), t0, 0.7)
    else:
        for tempo, tipo in ((0, "taiko"), (1.5, "tom"), (2, "bumbo"), (3.5, "tom")):
            ts = t0 + tempo * BEAT
            if tipo == "taiko":
                pos(bateria, taiko(), ts, 0.85)
            elif tipo == "bumbo":
                pos(bateria, bumbo(), ts, 0.6)
            else:
                pos(bateria, tom(150 if tempo < 3 else 128), ts, 0.38)
        if b % 4 == 3:  # virada no fim de cada ciclo
            for k, ft in enumerate((3.0, 3.25, 3.5, 3.75)):
                pos(bateria, tom(170 - 14 * k), t0 + ft * BEAT, 0.22 + 0.06 * k)
        for k in range(8):  # chocalho em colcheias, só do 3º compasso em diante
            acento = 1.0 if k % 2 == 0 else 0.55
            pos(bateria, chocalho(), t0 + k * 0.5 * BEAT, 0.07 * acento)


# trompete grave: uma nota curta (~1 s) no começo de cada compasso e depois silêncio;
# a cada 4 compassos, uma pequena frase com algumas notas juntas seguida de pausa.
GRAVES = [50, 46, 48, 45]  # Ré, Sib, Dó, Lá (uma oitava acima do baixo)
FRASES = {  # compasso -> notas (midi, tempo em batidas, duração em batidas)
    7: [(62, 2, 0.5), (65, 2.5, 0.5), (69, 3, 0.9)],
    11: [(65, 1.5, 0.5), (64, 2, 0.5), (62, 2.5, 0.5), (60, 3, 0.9)],
    15: [(57, 1.5, 0.5), (62, 2, 0.5), (65, 2.5, 0.5), (69, 3, 0.45), (67, 3.5, 0.45)],
}
for b in range(3, BARS):
    t0 = b * BAR
    if b in FRASES:
        pos(metais, trompete(GRAVES[b % 4], 1.0 * BEAT, 1.0), t0, 0.5)
        for midi, tempo, dur in FRASES[b]:
            pos(metais, trompete(midi, dur * BEAT, 0.9), t0 + tempo * BEAT, 0.34)
            pos(metais, trompete(midi - 5, dur * BEAT, 0.8, 0.8), t0 + tempo * BEAT + 0.03, 0.18)
    else:
        pos(metais, trompete(GRAVES[b % 4], 1.1 * BEAT, 1.0), t0, 0.5)
# chamado grave de trompa na introdução (lembra um aviso distante)
pos(metais, trompete(50, 2.2 * BEAT, 0.8, 0.6), 2 * BAR + 0.5 * BEAT, 0.3)
mix = (bateria * 0.9 + grave * 0.9 + camas * 0.9 + sinos + metais
       + reverb(bateria, 0.16, 2.0, 2600, "r1")
       + reverb(camas, 0.35, 3.0, 2800, "r2")
       + reverb(sinos, 0.4, 3.4, 3200, "r3")
       + reverb(metais, 0.45, 2.8, 3600, "r4"))
mix = mix - np.mean(mix)
mix = gs.hp(mix, 28)
mix = np.tanh(mix / (np.max(np.abs(mix)) + 1e-9) * 1.6) / np.tanh(1.6)  # cola o conjunto
mix = mix / np.max(np.abs(mix)) * 0.5
os.makedirs(saida, exist_ok=True)
wavfile.write(os.path.join(saida, "musica_ambiente.wav"), SR, (mix * 32767).astype(np.int16))
print("musica:", round(len(mix) / SR, 1), "s, pico", round(float(np.max(np.abs(mix))), 2))
