#!/usr/bin/env python3
# Recorta peças soltas de uma folha do Gemini com fundo magenta (cada peça é uma "ilha" de pixels).
# As peças são lidas de cima para baixo e da esquerda para a direita, e recebem os nomes na ordem dada.
# Uso: python3 tools/recortar_pecas.py folha.jpg pasta_saida nome1 nome2 ...
import sys, os
import numpy as np
import cv2
from PIL import Image


def chave_magenta(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    # quanto o pixel se parece com magenta (R e B altos, G baixo)
    m = np.clip((np.minimum(r, b) - g - 60) / 60.0, 0, 1)
    return 1.0 - m                      # 1 = peça, 0 = fundo


def recortar(caminho, pasta, nomes, juntar=17, area_min=1500):
    img = Image.open(caminho).convert("RGB")
    a = np.asarray(img)
    alfa = chave_magenta(a)
    solido = (alfa > 0.5).astype(np.uint8)
    junto = cv2.morphologyEx(solido, cv2.MORPH_CLOSE, np.ones((juntar, juntar), np.uint8))
    junto = cv2.dilate(junto, np.ones((7, 7), np.uint8))
    n, rot, est, cen = cv2.connectedComponentsWithStats(junto, 8)
    pecas = [(est[i], cen[i], i) for i in range(1, n) if est[i][4] >= area_min]
    # ordena em linhas: agrupa por altura do centro
    pecas.sort(key=lambda p: p[1][1])
    linhas, atual = [], []
    for p in pecas:
        if atual and p[1][1] - np.mean([q[1][1] for q in atual]) > 90:
            linhas.append(atual)
            atual = []
        atual.append(p)
    if atual:
        linhas.append(atual)
    ordem = [p for linha in linhas for p in sorted(linha, key=lambda p: p[1][0])]
    os.makedirs(pasta, exist_ok=True)
    feitos = []
    for nome, (e, c, i) in zip(nomes, ordem):
        x, y, w, h = e[0], e[1], e[2], e[3]
        regiao = (rot[y:y + h, x:x + w] == i)
        al = alfa[y:y + h, x:x + w] * regiao
        # tira o tom magenta das bordas meio transparentes
        rgb = a[y:y + h, x:x + w].astype(np.float32)
        borda = (al > 0.02) & (al < 0.98)
        g = rgb[..., 1]
        rgb[..., 0] = np.where(borda, np.minimum(rgb[..., 0], g + 40), rgb[..., 0])
        rgb[..., 2] = np.where(borda, np.minimum(rgb[..., 2], g + 40), rgb[..., 2])
        al = np.where(al < 0.15, 0, al)
        # pixels ainda arroxeados na beirada (franja do JPEG) ficam transparentes
        rr, gg, bb = a[y:y + h, x:x + w, 0].astype(int), a[y:y + h, x:x + w, 1].astype(int), a[y:y + h, x:x + w, 2].astype(int)
        franja = (rr - gg > 45) & (bb - gg > 45)
        perto_borda = cv2.dilate((al < 0.5).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(bool)
        al = np.where(franja & perto_borda, 0, al)
        # tira o anel de 2 px da beirada, onde o JPEG mistura a cor da peça com o magenta
        al = np.minimum(al, cv2.erode((al > 0.5).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32))
        rgba = np.dstack([rgb, al * 255]).clip(0, 255).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(os.path.join(pasta, nome + ".png"))
        feitos.append((nome, w, h))
    if len(ordem) != len(nomes):
        print("ATENÇÃO: %d peças encontradas para %d nomes" % (len(ordem), len(nomes)))
    return feitos


if __name__ == "__main__":
    for f in recortar(sys.argv[1], sys.argv[2], sys.argv[3:]):
        print(*f)
