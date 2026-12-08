"""Recorta a folha do Dragão (original/folha_dragao.png) em quadros e mostra uma prévia.
Uso: python recortar.py <pasta_saida>"""
import sys
from PIL import Image
import os
AQUI = os.path.dirname(os.path.abspath(__file__))
FOLHA = Image.open(AQUI + '/original/folha_dragao.png').convert('RGB')

def lin(y0, y1, xs):
    return [(x0, y0, x1, y1) for x0, x1 in xs]

PAINEIS = {
    'idle':   lin(38, 242, [(22, 212), (226, 410), (420, 600), (606, 786)]),
    'mordida': lin(38, 242, [(810, 978), (993, 1150), (1162, 1332), (1350, 1516)]),
    'garra_e': lin(300, 478, [(22, 200), (208, 384), (395, 570), (577, 760)]),
    'garra_d': lin(300, 478, [(792, 968), (982, 1150), (1162, 1332), (1346, 1516)]),
    'asa':    lin(522, 710, [(22, 192), (203, 382), (393, 572), (580, 775)]),
    'cauda':  lin(518, 718, [(808, 980), (993, 1163), (1175, 1345), (1356, 1518)]),
    'furia':  lin(766, 994, [(16, 310), (325, 608), (620, 920), (932, 1190), (1200, 1516)]),
}
if __name__ == '__main__':
    out = sys.argv[1]
    for nome, caixas in PAINEIS.items():
        for i, c in enumerate(caixas):
            FOLHA.crop(c).save(f'{out}/{nome}_{i}.png')
