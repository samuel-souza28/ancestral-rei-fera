#!/usr/bin/env python3
"""Peças dos poderes de Terra e Âmbar, tiradas dos ícones do Samuel (tools/elemental/terra.jpg): estacas, muralha, chão rachado, raízes, areia, punho e pedras.
O contorno é marcado à mão e o grabCut assenta na linha do desenho. Saída assets/elem/terra_*.png"""
import cv2, numpy as np
A = cv2.imread('tools/elemental/terra.jpg'); W = A.shape[1] / 5; H = A.shape[0] / 2
def cel(i): x, y = int(i % 5 * W), int(i // 5 * H); return cv2.resize(A[y:y + int(H), x:x + int(W)], (1000, 1000), interpolation=cv2.INTER_CUBIC)
def pol(ps): m = np.zeros((1000, 1000), np.uint8); [cv2.fillPoly(m, [np.int32(p)], 1) for p in ps]; return m
def pre(a): return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
def des(a): return np.dstack([a[..., :3] * 255 / np.maximum(a[..., 3:], 1), a[..., 3]]).clip(0, 255)
def assenta(f, m, folga=7):
    k = np.ones((3, 3), np.uint8); d = cv2.dilate(m, k, iterations=folga); e = cv2.erode(m, k, iterations=folga); g = np.full(m.shape, 0, np.uint8); g[d > 0] = 2; g[m > 0] = 3; g[e > 0] = 1
    cv2.grabCut(f, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK); r = ((g == 1) | (g == 3)).astype(np.uint8); r = cv2.morphologyEx(r, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); r = cv2.morphologyEx(r, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    return cv2.GaussianBlur(r.astype(np.float32), (0, 0), 1.6)
def grava(n, f, k, e, vira=False):
    a = pre(np.dstack([f.astype(np.float32), np.clip(k, 0, 1) * 255]).astype(np.float32))
    ys, xs = np.nonzero(a[..., 3] > 5); a = a[max(ys.min() - 3, 0):ys.max() + 4, max(xs.min() - 3, 0):xs.max() + 4]
    if vira: a = a[::-1]
    a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); cv2.imwrite(f'assets/elem/terra_{n}.png', des(a).round().astype(np.uint8)); print(n, a.shape[1::-1])
yy, xx = np.mgrid[:1000, :1000].astype(np.float32)
f = cel(1); E = [(235, 338), (262, 360), (350, 500), (392, 556), (432, 480), (448, 484), (455, 520), (548, 332), (600, 300), (640, 240), (686, 188), (690, 360), (672, 480), (668, 490), (655, 570), (760, 480), (852, 418), (842, 480), (770, 590), (782, 612), (735, 690), (690, 725), (600, 760), (440, 770), (340, 700), (240, 690), (212, 570), (240, 580), (270, 590), (262, 520), (238, 470)]
grava('estacas', f, assenta(f, pol([E])) * np.clip((765 - yy) / 90, 0, 1), .36)
G = [(686, 188), (690, 360), (672, 480), (655, 570), (640, 700), (480, 700), (470, 620), (450, 510), (548, 332), (600, 300), (640, 240)]; grava('estaca', f, assenta(f, pol([G])) * np.clip((700 - yy) / 90, 0, 1), .36)
f = cel(3); r = np.hypot((xx - 500) / 410, (yy - 545) / 345); rn = cv2.GaussianBlur(np.random.default_rng(3).random((1000, 1000)).astype(np.float32), (0, 0), 22); rn = (rn - rn.mean()) / rn.std(); grava('chao', f, np.clip((1.0 - r + rn.clip(-1.5, 1.2) * .05) / .22, 0, 1) * np.clip((yy - 235) / 60, 0, 1), .55)
f = cel(4); R = [[(330, 520), (345, 470), (340, 430), (375, 400), (395, 405), (360, 440), (380, 480), (440, 470), (500, 450), (560, 430), (620, 400), (650, 360), (655, 300), (685, 330), (690, 350), (760, 320), (800, 300), (810, 312), (760, 340), (700, 365), (800, 370), (815, 385), (760, 392), (700, 380), (650, 440), (590, 470), (540, 500), (480, 540), (430, 580), (405, 640), (410, 700), (430, 760), (440, 830), (425, 880), (410, 850), (385, 800), (360, 840), (345, 890), (330, 850), (250, 860), (300, 810), (345, 770), (340, 720), (290, 730), (230, 740), (180, 790), (110, 810), (180, 740), (200, 700), (300, 670), (310, 620), (220, 610), (150, 650), (115, 695), (110, 690), (170, 610), (240, 580), (300, 590), (330, 560)],
    [(590, 520), (620, 520), (655, 560), (650, 610), (600, 640), (555, 690), (530, 730), (560, 770), (640, 790), (720, 790), (750, 830), (700, 820), (650, 815), (690, 880), (650, 860), (610, 820), (575, 840), (570, 900), (550, 850), (530, 800), (500, 740), (500, 690), (540, 640), (590, 600), (600, 570)], [(640, 580), (700, 600), (760, 590), (800, 640), (850, 690), (790, 680), (750, 640), (700, 630), (650, 620)]]
k = assenta(f, pol(R), 5); fm = cv2.GaussianBlur(f, (0, 0), 3).astype(np.float32); k *= np.clip((fm[..., 2] - fm[..., 0] - 4) / 12, 0, 1)          # tira os restos azuis do fundo
n, lb, st, _ = cv2.connectedComponentsWithStats((k > .3).astype(np.uint8)); k *= cv2.GaussianBlur(cv2.dilate(np.isin(lb, [i for i in range(1, n) if st[i, 4] > 3000]).astype(np.float32), np.ones((5, 5))), (0, 0), 1)
grava('raizes', f, k, .30)
f = cel(6); P = [(262, 400), (268, 300), (300, 280), (340, 235), (380, 228), (410, 185), (500, 180), (520, 185), (540, 170), (640, 178), (652, 258), (700, 252), (730, 330), (742, 405), (700, 470), (660, 520), (640, 560), (640, 600), (645, 700), (590, 740), (480, 800), (400, 740), (350, 700), (345, 600), (335, 560), (290, 500)]
grava('punho', f, assenta(f, pol([P]), 6) * np.clip((760 - yy) / 170, 0, 1), .42, True)
f = cel(8); S = {'pedra1': [(368, 490), (408, 375), (470, 342), (510, 340), (597, 308), (648, 350), (682, 405), (690, 470), (660, 520), (600, 540), (590, 590), (530, 600), (440, 600), (388, 545)], 'pedra2': [(240, 665), (262, 612), (300, 605), (360, 625), (400, 680), (395, 740), (350, 742), (300, 745), (245, 700)], 'pedra3': [(305, 300), (340, 262), (385, 255), (395, 300), (370, 352), (318, 350)], 'pedra4': [(732, 345), (745, 310), (785, 295), (802, 335), (795, 380), (750, 388)]}
for n, p in S.items(): grava(n, f, assenta(f, pol([p]), 4), {'pedra1': .36, 'pedra2': .5}.get(n, .7))
# areia: um pedaço limpo do redemoinho (embaixo, à esquerda), aberto em volta do buraco e espelhado para fechar o círculo; quem gira é o shader
f = cel(5); T, Rr = 384, 192; an = np.radians(np.linspace(82, 196, T))[None, :]; ra = np.linspace(.04, 1, Rr)[:, None]
mx = (512 + 445 * ra * np.cos(an)).astype(np.float32); my = (600 + 300 * ra * np.sin(an) - 25 * ra * 0).astype(np.float32); a = cv2.remap(f, mx, my, cv2.INTER_CUBIC); q = 96
w = np.linspace(0, 1, q)[None, :, None]; a = a.astype(np.float32); a[:, -q:] = a[:, -q:] * (1 - w) + a[:, :q] * w; a = a[:, q:]; cv2.imwrite('assets/elem/terra_areia.png', cv2.resize(a, (256, 192)).clip(0, 255).astype(np.uint8))
# muralha vista de cima (folha do Gemini, 31/12): deitada, em pé e diagonal. python3 tools/arte_poder_terra.py FOLHA
import sys
if len(sys.argv) > 1:
    f = cv2.imread(sys.argv[1]).astype(np.float32); m = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]; al = 1 - np.clip((m - 12) / 200, 0, 1)
    bg = np.float32(f[:20, :20].reshape(-1, 3).mean(0)); c = (f - (1 - al[..., None]) * bg) / np.maximum(al[..., None], .05); c = c.clip(0, 255)
    c[..., 0] = np.minimum(c[..., 0], c[..., 1] * 1.02 + 6); bd = cv2.distanceTransform((al > .5).astype(np.uint8), cv2.DIST_L2, 5) < 16; c[..., 0] = np.where(bd, np.minimum(c[..., 0], c[..., 1] * .86), c[..., 0]); c[..., 2] = np.where(bd, np.minimum(c[..., 2], c[..., 1] * 1.34), c[..., 2]); al = np.clip((al - .35) / .5, 0, 1)                      # tira o rosa que sobra na beirada
    n, lb, st, _ = cv2.connectedComponentsWithStats((al > .4).astype(np.uint8))
    for nome, x0, x1 in (('deitada', 20, 560), ('empe', 570, 780), ('diagonal', 820, 1300)):
        a = al * np.isin(lb, [i for i in range(1, n) if st[i, 4] > 25 and st[i, 0] >= x0 and st[i, 0] + st[i, 2] <= x1]); ys, xs = np.nonzero(a > .02); y0, y1, xa, xb = ys.min() - 3, ys.max() + 4, xs.min() - 3, xs.max() + 4
        cv2.imwrite(f'assets/elem/terra_muro_{nome}.png', np.dstack([c, a * 255])[y0:y1, xa:xb].round().astype(np.uint8)); print(nome, 'origem', xa, y0, 'tam', xb - xa, y1 - y0)
