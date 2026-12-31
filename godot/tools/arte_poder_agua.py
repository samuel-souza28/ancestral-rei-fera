#!/usr/bin/env python3
"""Peças dos poderes de Água e Gelo, tiradas dos ícones do Samuel (tools/elemental/agua.jpg): lâmina, onda, fios de névoa, cristais, bloco de gelo, redemoinho e rajada de neve.
Saída assets/elem/agua_*.png"""
import cv2, numpy as np
A = cv2.imread('tools/elemental/agua.jpg'); W = A.shape[1] / 5; H = A.shape[0] / 2
def cel(i): x, y = int(i % 5 * W), int(i // 5 * H); return cv2.resize(A[y:y + int(H), x:x + int(W)], (1000, 1000), interpolation=cv2.INTER_CUBIC)
def pol(ps, b=0): m = np.zeros((1000, 1000), np.float32); [cv2.fillPoly(m, [np.int32(p)], 1) for p in ps]; return cv2.GaussianBlur(m, (0, 0), b) if b else m
def pre(a): return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
def des(a): return np.dstack([a[..., :3] * 255 / np.maximum(a[..., 3:], 1), a[..., 3]]).clip(0, 255)
def assenta(f, m, folga=7):
    m = m.astype(np.uint8); k = np.ones((3, 3), np.uint8); d = cv2.dilate(m, k, iterations=folga); e = cv2.erode(m, k, iterations=folga); g = np.zeros(m.shape, np.uint8); g[d > 0] = 2; g[m > 0] = 3; g[e > 0] = 1
    cv2.grabCut(f, g, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK); r = ((g == 1) | (g == 3)).astype(np.uint8); r = cv2.morphologyEx(r, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); return cv2.GaussianBlur(r.astype(np.float32), (0, 0), 1.4)
def grava(n, f, k, e, gira=None):
    a = pre(np.dstack([f.astype(np.float32), np.clip(k, 0, 1) * 255]).astype(np.float32))
    if gira: a = cv2.warpAffine(a, cv2.getRotationMatrix2D(gira[:2], gira[2], 1), (1000, 1000), flags=cv2.INTER_CUBIC).clip(0, 255)
    ys, xs = np.nonzero(a[..., 3] > 5); y0, x0 = max(ys.min() - 3, 0), max(xs.min() - 3, 0); a = a[y0:ys.max() + 4, x0:xs.max() + 4]
    a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); cv2.imwrite(f'assets/elem/agua_{n}.png', des(a).round().astype(np.uint8)); print(n, a.shape[1::-1], 'origem', x0, y0)
def luz(f, a, b): return np.clip((f.astype(np.float32).max(2) - a) / b, 0, 1)
def limpa(f, k, T, fundo, onde=None):        # descasca o fundo escuro que ficou preso entre as pontas: entra de fora para dentro e para no contorno claro do desenho
    mx = cv2.GaussianBlur(f, (0, 0), 1.0).max(2); m = k > .35; dist = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5); r = m & (mx < T) & (dist < fundo); fora = ~m
    if onde is not None: fora &= onde > .5; r &= onde > .5
    n, lb = cv2.connectedComponents((r | fora).astype(np.uint8)); toca = np.unique(lb[fora]); ruim = r & np.isin(lb, toca[toca > 0]); m = m & ~cv2.dilate(ruim.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)
    m = m.astype(np.uint8); e = cv2.morphologyEx(m, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))); n, lb, st, _ = cv2.connectedComponentsWithStats(e); g = (lb == 1 + np.argmax(st[1:, 4])).astype(np.uint8); g = m & cv2.dilate(g, np.ones((5, 5), np.uint8))
    h = 1 - g; n, lb, st, _ = cv2.connectedComponentsWithStats(h, connectivity=4); g = 1 - np.isin(lb, [i for i in range(1, n) if st[i, 4] > 900]).astype(np.uint8); return cv2.GaussianBlur((cv2.GaussianBlur(g.astype(np.float32), (0, 0), 1.6) > .5).astype(np.float32), (0, 0), 1.2)
yy, xx = np.mgrid[:1000, :1000].astype(np.float32)
# lâmina: deitada, ponta para a direita
f = cel(1); k = luz(f, 92, 70); m = pol([[(745, 160), (775, 300), (800, 360), (760, 470), (735, 560), (700, 610), (620, 590), (540, 600), (510, 700), (500, 740), (420, 800), (340, 820), (250, 840), (205, 840), (205, 750), (215, 640), (260, 640), (270, 560), (320, 520), (400, 480), (380, 390), (440, 320), (540, 270), (600, 240), (680, 220)]], 4)
cheio = assenta(f, pol([[(745, 168), (768, 300), (740, 420), (640, 510), (540, 600), (450, 650), (500, 700), (440, 735), (380, 690), (330, 740), (285, 800), (215, 830), (215, 770), (290, 700), (345, 650), (290, 600), (310, 540), (390, 600), (470, 490), (560, 420), (580, 330), (690, 250)]]), 6)
grava('lamina', f, np.maximum(k, cheio * .95) * m, .42, (500, 500, -50.5))
# onda
f = cel(2); O = [(75, 440), (130, 385), (215, 285), (310, 215), (420, 185), (540, 172), (640, 185), (710, 275), (770, 320), (785, 430), (745, 505), (690, 505), (655, 445), (600, 398), (545, 412), (506, 470), (505, 540), (545, 620), (620, 682), (740, 712), (760, 760), (600, 790), (300, 790), (110, 760), (70, 600)]
k = limpa(f, assenta(f, pol([O]), 9), 150, 60, pol([[(60, 440), (120, 100), (900, 100), (900, 520), (690, 520), (650, 440), (600, 330), (420, 250), (300, 290), (140, 420)]])) * np.clip((xx - 70) / 150, 0, 1) * np.clip((790 - yy) / 110, 0, 1) * np.clip((800 - xx) / 120, 0, 1); k = np.maximum(k, luz(f, 185, 40) * pol([[(300, 120), (840, 120), (840, 500), (690, 520), (600, 380)]], 8) * np.clip((820 - xx) / 60, 0, 1)); grava('onda', f, k, .42)
# névoa: três fios
f = cel(3)
for n, p in {'nevoa1': [(720, 130), (790, 160), (770, 260), (660, 260), (700, 330), (690, 420), (590, 470), (600, 560), (440, 590), (410, 450), (440, 380), (560, 380), (600, 340), (500, 300), (530, 190)], 'nevoa2': [(90, 640), (260, 610), (270, 690), (420, 690), (560, 740), (680, 640), (820, 610), (840, 720), (640, 790), (420, 800), (180, 770)], 'nevoa3': [(90, 440), (330, 420), (440, 520), (560, 560), (740, 500), (860, 440), (930, 560), (800, 610), (130, 610)]}.items():
    fb = cv2.GaussianBlur(f, (0, 0), 1); g = fb.astype(np.float32)[..., 1]; grava(n, np.full_like(f, (232, 236, 206)), np.clip((g - (88 if n != 'nevoa3' else 100)) / 130, 0, 1) * pol([p], 16), .5)
# cristais
f = cel(4); C = {'cristais': [(510, 178), (578, 345), (575, 450), (632, 392), (640, 440), (762, 345), (755, 440), (690, 540), (765, 535), (820, 560), (770, 640), (780, 690), (700, 740), (600, 790), (410, 790), (330, 760), (215, 690), (270, 660), (175, 555), (260, 580), (240, 500), (320, 540), (262, 340), (350, 395), (385, 385), (430, 440), (440, 330)]}
for n, p in C.items(): b = 752; grava(n, f, limpa(f, assenta(f, pol([p]), 6), 172, 46) * np.clip((b - 26 * ((xx - 500) / 280) ** 2 - yy) / 48, 0, 1), .38)
grava('lasca', f, assenta(f, pol([[(697, 212), (697, 275), (650, 325), (657, 262)]]), 4), .5)
# bloco de gelo, sem o bicho dentro: o miolo é refeito e fica transparente, as arestas do desenho continuam
f = cel(5); B = [(478, 148), (605, 178), (785, 262), (800, 380), (805, 430), (792, 500), (805, 600), (800, 745), (680, 800), (530, 862), (375, 805), (210, 760), (200, 640), (195, 580), (210, 500), (200, 370), (245, 270), (400, 180)]
bicho = pol([[(320, 300), (380, 320), (470, 260), (560, 270), (650, 330), (700, 430), (750, 440), (760, 500), (740, 640), (700, 700), (710, 770), (600, 775), (540, 690), (440, 720), (420, 790), (350, 780), (360, 700), (330, 690), (330, 710), (250, 700), (255, 560), (290, 420)]]); bicho = cv2.dilate(bicho, np.ones((25, 25))).astype(np.uint8)
g = cv2.inpaint(cv2.resize(f, (500, 500)), cv2.resize(bicho, (500, 500), interpolation=cv2.INTER_NEAREST), 9, cv2.INPAINT_TELEA); g = cv2.resize(cv2.GaussianBlur(g, (0, 0), 5), (1000, 1000)); s = cv2.GaussianBlur(bicho.astype(np.float32), (0, 0), 6)[..., None]; g = f * (1 - s) + g * s
L = np.zeros((1000, 1000), np.float32)
for p in ([(255, 285), (400, 290), (545, 400), (690, 290), (785, 265)], [(545, 400), (545, 600), (538, 860)], [(400, 290), (478, 150)], [(215, 380), (300, 500), (290, 640), (215, 750)], [(690, 290), (660, 430), (760, 560), (795, 740)], [(300, 500), (420, 610), (545, 600), (660, 430)], [(290, 640), (375, 800), (420, 610)], [(660, 640), (680, 795)], [(545, 600), (660, 640), (760, 560)]): cv2.polylines(L, [np.int32(p)], False, 1, 4, cv2.LINE_AA)
L = np.maximum(cv2.GaussianBlur(L, (0, 0), 1.6), .55 * cv2.GaussianBlur(L, (0, 0), 7)); g = g + (np.float32([255, 250, 235]) - g) * np.clip(L, 0, 1)[..., None] * .85
m = assenta(f, pol([B]), 5); beira = np.clip(1 - cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) / 70, 0, 1); k = m * np.clip(.20 + .55 * beira + .60 * np.clip((g.max(2) - 170) / 80, 0, 1), 0, .96); grava('bloco', g.clip(0, 255), k, .36)
# redemoinho aberto em volta do olho (ângulo x raio)
f = cel(6); T = 512; an = np.linspace(0, 2 * np.pi, T, endpoint=False)[None, :]; ra = np.linspace(.02, 1, 192)[:, None]; mx = (505 + 335 * ra * np.cos(an)).astype(np.float32); my = (558 + (-58 + 0) * ra * 0 + 335 * ra * np.sin(an)).astype(np.float32); cv2.imwrite('assets/elem/agua_giro.png', cv2.remap(f, mx, my, cv2.INTER_CUBIC))
# rajada de neve
f = cel(8); g = cv2.GaussianBlur(f, (0, 0), 1).astype(np.float32).max(2)
for n, p in {'rajada1': [(270, 330), (560, 340), (620, 180), (780, 170), (790, 300), (640, 440), (400, 510), (250, 490)], 'rajada2': [(150, 640), (300, 620), (380, 740), (700, 720), (800, 600), (690, 560), (760, 480), (870, 540), (830, 720), (600, 830), (300, 810), (170, 740)]}.items(): grava(n, np.full_like(f, (255, 250, 240)), np.clip((g - 118) / 110, 0, 1) * pol([p], 18), .5)
