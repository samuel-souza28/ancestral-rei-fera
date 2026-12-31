#!/usr/bin/env python3
"""Peças dos poderes de Vento, tiradas dos ícones do Samuel (tools/elemental/vento.jpg): asa, flecha e falcão. O ar em si é feito no jogo (elem_ar, elem_tornado).
Saída assets/elem/vento_*.png"""
import cv2, numpy as np
A = cv2.imread('tools/elemental/vento.jpg'); W = A.shape[1] / 5; H = A.shape[0] / 2; K = 1000 / 700
def cel(i): x, y = int(i % 5 * W), int(i // 5 * H); return cv2.resize(A[y:y + int(H), x:x + int(W)], (1000, 1000), interpolation=cv2.INTER_CUBIC)
def pol(p, b=0): m = np.zeros((1000, 1000), np.float32); cv2.fillPoly(m, [np.int32(np.float32(p) * K)], 1); return cv2.GaussianBlur(m, (0, 0), b) if b else m
def pre(a): return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
def des(a): return np.dstack([a[..., :3] * 255 / np.maximum(a[..., 3:], 1), a[..., 3]]).clip(0, 255)
def assenta(f, m, folga=7):
    m = m.astype(np.uint8); k = np.ones((3, 3), np.uint8); d = cv2.dilate(m, k, iterations=folga); e = cv2.erode(m, k, iterations=folga); g = np.zeros(m.shape, np.uint8); g[d > 0] = 2; g[m > 0] = 3; g[e > 0] = 1
    cv2.grabCut(f, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); r = ((g == 1) | (g == 3)).astype(np.uint8); r = cv2.morphologyEx(r, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n, lb, st, _ = cv2.connectedComponentsWithStats(r); r = (lb == 1 + np.argmax(st[1:, 4])).astype(np.uint8); h = 1 - r; n, lb, st, _ = cv2.connectedComponentsWithStats(h, connectivity=4); r = 1 - np.isin(lb, [i for i in range(1, n) if st[i, 4] > 500]).astype(np.uint8)
    return cv2.GaussianBlur((cv2.GaussianBlur(r.astype(np.float32), (0, 0), 1.6) > .5).astype(np.float32), (0, 0), 1.2)
def descasca(k, ruim, fundo):                 # tira de fora para dentro o fundo que ficou preso entre as penas
    m = k > .4; dist = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5); r = m & ruim & (dist < fundo); fora = ~m; n, lb = cv2.connectedComponents((r | fora).astype(np.uint8)); toca = np.unique(lb[fora]); tira = r & np.isin(lb, toca[toca > 0])
    m = (m & ~cv2.dilate(tira.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); n, lb, st, _ = cv2.connectedComponentsWithStats(m); m = (lb == 1 + np.argmax(st[1:, 4])).astype(np.float32)
    return cv2.GaussianBlur((cv2.GaussianBlur(m, (0, 0), 1.6) > .5).astype(np.float32), (0, 0), 1.2)
def grava(n, f, k, e, gira=None):
    a = pre(np.dstack([f.astype(np.float32), np.clip(k, 0, 1) * 255]).astype(np.float32))
    if gira is not None: a = cv2.warpAffine(a, cv2.getRotationMatrix2D((500, 500), gira, 1), (1000, 1000), flags=cv2.INTER_CUBIC).clip(0, 255)
    ys, xs = np.nonzero(a[..., 3] > 5); y0, x0 = max(ys.min() - 3, 0), max(xs.min() - 3, 0); a = a[y0:ys.max() + 4, x0:xs.max() + 4]; a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'assets/elem/vento_{n}.png', des(a).round().astype(np.uint8)); print(n, a.shape[1::-1], 'origem', x0, y0)
f = cel(2); lum = f.astype(np.float32).max(2)
m = pol([(362, 420), (368, 398), (400, 372), (398, 345), (430, 305), (480, 275), (530, 225), (568, 165), (582, 200), (578, 232), (608, 222), (604, 268), (590, 295), (614, 300), (596, 345), (572, 362), (582, 372), (550, 402), (520, 415), (490, 442), (450, 468), (415, 482), (388, 470), (375, 442)]); k = descasca(assenta(f, m, 6), cv2.GaussianBlur(f, (0, 0), 1).max(2) < 138, 70); grava('asa', f, k, .5)
f = cel(5); lum = cv2.GaussianBlur(f, (0, 0), .8).astype(np.float32).max(2)
m = np.maximum(np.maximum(pol([(570, 170), (415, 226), (470, 244), (498, 304)], 3), pol([(478, 236), (492, 250), (300, 440), (285, 425)], 2)), pol([(300, 415), (175, 425), (100, 498), (145, 500), (125, 548), (185, 535), (195, 585), (285, 505), (305, 440)], 5))
grava('flecha', f, np.clip((lum - 112) / 70, 0, 1) * m, .5, -41.4)
# folhas que o vento leva (três formatos numa tira, em cinza para tingir)
S = 8; T = np.zeros((40, 180, 4), np.float32)
for i, (gord, dente) in enumerate(((.30, 0), (.40, .05), (.24, .02))):
    v, u = np.mgrid[-.5:.5:40 * S * 1j, -.5:.5:60 * S * 1j]; u2 = u * 2; v2 = v * 40 / 60 * 2 + .10 * u2 ** 2 - .04; b = gord * 1.25 * np.clip(1 - np.abs(u2 / .92) ** 1.9, 0, 1) ** .8 * (1 - .22 * u2) * (1 + dente * np.sin(u2 * 34)); dentro = (np.abs(v2) < b).astype(np.float32); cabo = ((np.abs(v2) < .022) & (u2 < -.80) & (u2 > -.99)).astype(np.float32)
    luzv = .74 + .30 * (v2 < 0) - .16 * np.clip(np.abs(v2) / np.maximum(b, 1e-3), 0, 1) ** 3; veio = np.exp(-(v2 / .018) ** 2) + .55 * np.exp(-((np.mod(u2 * 5.2 + np.abs(v2) * -4.5, 1) - .5) / .07) ** 2); c = np.clip(luzv - .22 * veio, 0, 1) * 255; a = np.maximum(dentro, cabo) * 255
    g = pre(np.dstack([c, c, c, a]).astype(np.float32)); T[:, i * 60:i * 60 + 60] = cv2.resize(g, (60, 40), interpolation=cv2.INTER_AREA)
cv2.imwrite('assets/elem/vento_folhas.png', des(T).round().astype(np.uint8))
