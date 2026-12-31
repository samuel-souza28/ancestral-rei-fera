#!/usr/bin/env python3
"""Peças dos poderes de Raio, tiradas dos ícones do Samuel (tools/elemental/raio.jpg): lança, nuvem, esfera de plasma e os três raios que caem da nuvem.
Saída assets/elem/raio_*.png"""
import cv2, numpy as np
A = cv2.imread('tools/elemental/raio.jpg').astype(np.float32); W = A.shape[1] / 5; H = A.shape[0] / 2
def cel(i): x, y = int(i % 5 * W), int(i // 5 * H); return cv2.resize(A[y:y + int(H), x:x + int(W)], (1000, 1000), interpolation=cv2.INTER_CUBIC).clip(0, 255)
def pol(p, b=0): m = np.zeros((1000, 1000), np.float32); cv2.fillPoly(m, [np.int32(p)], 1); return cv2.GaussianBlur(m, (0, 0), b) if b else m
def pre(a): return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
def des(a): return np.dstack([a[..., :3] * 255 / np.maximum(a[..., 3:], 1), a[..., 3]]).clip(0, 255)
def grava(n, f, k, e, gira=None):
    a = pre(np.dstack([f, np.clip(k, 0, 1) * 255]).astype(np.float32))
    if gira: a = cv2.warpAffine(a, cv2.getRotationMatrix2D(gira[:2], gira[2], 1), (1100, 1000), flags=cv2.INTER_CUBIC).clip(0, 255)
    ys, xs = np.nonzero(a[..., 3] > 5); a = a[max(ys.min() - 3, 0):ys.max() + 4, max(xs.min() - 3, 0):xs.max() + 4]
    a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); cv2.imwrite(f'assets/elem/raio_{n}.png', des(a).round().astype(np.uint8)); print(n, a.shape[1::-1])
def aceso(f, a, b): return np.clip((f.max(2) - a) / b, 0, 1)                      # o que brilha fica, o vidro escuro sai
yy, xx = np.mgrid[:1000, :1000].astype(np.float32)
# lança: só a faixa do eixo (os raios soltos são do jogo, vivos)
f = cel(2); ax = np.float32([800, 178]) - np.float32([205, 835]); L = np.hypot(*ax); ax /= L; s = (xx - 205) * ax[0] + (yy - 835) * ax[1]; d = np.abs((xx - 205) * -ax[1] + (yy - 835) * ax[0])
larg = np.interp(s, [0, 60, 540, 600, 640, L], [40, 46, 52, 104, 108, 10]); k = aceso(f, 78, 90) * np.clip((larg - d) / 12, 0, 1) * np.clip(s / 170, 0, 1) * np.clip((L + 12 - s) / 8, 0, 1)
grava('lanca', f, k, .55, (500, 500, -np.degrees(np.arctan2(-ax[1], ax[0]))))
# nuvem
f = cel(4); k = pol([(85, 455), (120, 418), (190, 400), (205, 345), (240, 318), (300, 316), (302, 262), (340, 230), (395, 232), (432, 240), (436, 200), (480, 168), (540, 158), (598, 178), (640, 218), (690, 226), (728, 262), (738, 312), (722, 350), (775, 372), (830, 392), (862, 420), (915, 440), (935, 470), (900, 502), (800, 522), (640, 552), (500, 560), (330, 548), (200, 524), (110, 500)], 5)
k *= np.clip((575 - yy) / 60, 0, 1); grava('nuvem', f, np.clip((k - .35) / .5, 0, 1), .5)
# os três raios que descem
am = np.clip((f[..., 2] - f[..., 0] + 40) / 60, 0, 1)
for n, p, y0 in (('cai1', [(455, 455), (545, 455), (560, 560), (640, 610), (700, 720), (630, 880), (520, 930), (450, 960), (370, 950), (320, 870), (330, 740), (370, 620), (440, 560)], 470), ('cai2', [(320, 505), (370, 505), (360, 560), (350, 730), (270, 840), (160, 800), (140, 650), (250, 590), (300, 560)], 515), ('cai3', [(640, 510), (690, 510), (720, 580), (850, 600), (870, 690), (820, 820), (760, 760), (640, 780), (640, 690), (690, 640), (650, 580)], 520)):
    grava(n, f, aceso(f, 128, 80) * pol(p, 6) * np.clip((yy - y0) / 30, 0, 1), .5)
# plasma: a esfera inteira, com o brilho da beirada; centro (500, 490)
f = cel(7); r = np.hypot(xx - 500, yy - 487); dentro = np.clip((302 - r) / 6, 0, 1); fora = np.clip((345 - r) / 20, 0, 1) * aceso(f, 150, 70) * np.clip((yy - xx * .0 - 190) / 20 + (xx > 420), 0, 1); k = np.maximum(dentro * np.clip(.42 + aceso(f, 70, 120), 0, 1), fora)
a = np.dstack([f, k * 255])[487 - 350:487 + 350, 150:850]; cv2.imwrite('assets/elem/raio_plasma.png', des(cv2.resize(pre(a.astype(np.float32)), (300, 300), interpolation=cv2.INTER_AREA)).round().astype(np.uint8))
# rolos soltos da nuvem, para ela girar de verdade: cinco pedaços redondos numa tira
f = cel(4); t = []
for i, (x, y, r) in enumerate(((345, 325, 118), (545, 270, 118), (675, 325, 112), (785, 455, 92), (215, 445, 92))):
    g = f[y - r:y + r, x - r:x + r]; v, u = np.mgrid[-1:1:2 * r * 1j, -1:1:2 * r * 1j]; an = np.arctan2(v, u); q = np.hypot(u, v) * (1 + .07 * np.sin(an * 5 + i) + .05 * np.sin(an * 9 + 2 * i)); fora = np.clip((f[y - r:y + r, x - r:x + r].max(2) - 48) / 30, 0, 1)
    t.append(cv2.resize(pre(np.dstack([g, np.clip((.96 - q) / .34, 0, 1) * fora * 255]).astype(np.float32)), (128, 128), interpolation=cv2.INTER_AREA))
cv2.imwrite('assets/elem/raio_rolos.png', des(np.hstack(t)).round().astype(np.uint8))
