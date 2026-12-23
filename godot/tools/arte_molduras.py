#!/usr/bin/env python3
"""Molduras das cinco maestrias (Gemini, tools/arvore/molduras.jpg): recorta cada anel, entalha as runas do futhark antigo e grava
assets/hud/molduras.png (6 células de 640 px, a sexta é o aro simples do Jin, buraco com 160 px de raio) e assets/hud/molduras_runas.png (só as runas, acesas)."""
import os, math, cv2, numpy as np, cairocffi as C
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); K = 640; E = 160 / 205.; Q = 3
CEN = [(440, 403), (1288, 403), (2137, 403), (858, 1075), (1717, 1075)]
# runas em traços, caixa de 0..1 (largura) x 0..1 (altura, de cima para baixo)
RU = {"K": [[(.75, .12), (.2, .5), (.75, .88)]], "I": [[(.5, 0), (.5, 1)]], "G": [[(.08, .08), (.92, .92)], [(.92, .08), (.08, .92)]], "N": [[(.5, 0), (.5, 1)], [(.18, .34), (.82, .62)]],
      "S": [[(.72, 0), (.24, .34), (.76, .62), (.28, 1)]], "T": [[(.5, 0), (.5, 1)], [(.1, .32), (.5, 0), (.9, .32)]], "A": [[(.26, 0), (.26, 1)], [(.26, 0), (.84, .28)], [(.26, .32), (.84, .60)]],
      "U": [[(.18, 1), (.18, 0), (.82, .30), (.82, 1)]], "E": [[(.1, 1), (.1, 0), (.5, .36), (.9, 0), (.9, 1)]], "R": [[(.2, 1), (.2, 0), (.78, .24), (.2, .5), (.82, 1)]],
      "L": [[(.3, 1), (.3, 0), (.8, .34)]], "O": [[(.12, 1), (.86, .36), (.5, 0), (.14, .36), (.88, 1)]], "B": [[(.2, 1), (.2, 0), (.8, .25), (.2, .5), (.8, .75), (.2, 1)]],
      "J": [[(.44, -.04), (-.04, .27), (.38, .60)], [(.62, .40), (1.04, .73), (.56, 1.04)]],
      "F": [[(.26, 0), (.26, 1)], [(.26, .34), (.80, .04)], [(.26, .62), (.86, .28)]], ".": [[(.5, .47), (.5, .53)]]}


def runa(c, s, x, y, ang, h, w):         # em px da pintura, centro em (x, y), de pé para fora do anel
    c.save(); c.translate(x, y); c.rotate(ang); c.scale(h * .62, h); c.translate(-.5, -.5)
    for t in RU[s]:
        c.move_to(*t[0]); [c.line_to(*p) for p in t[1:]]
    c.restore(); c.set_line_width(w * (1.7 if s == "." else 1)); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_MITER); c.stroke()


def entalhe(i):
    """máscara das runas no quadro da célula"""
    s = C.ImageSurface(C.FORMAT_A8, K * Q, K * Q); c = C.Context(s); c.set_source_rgba(1, 1, 1, 1); c.scale(Q * E, Q * E); c.translate(K / 2 / E, K / 2 / E)
    roda = lambda s_, a, r, h, w: runa(c, s_, r * math.sin(a), -r * math.cos(a), a, h, w)
    if i == 0:                             # IGNIS entre as oito pontas; a tocha nas pontas de aço
        for k in range(8):
            for n, s_ in enumerate("IGNIS"): roda(s_, math.radians(22.5 + 45 * k + (n - 2) * 7.3), 225, 27, 5.0)
        for k in range(4): roda("K", math.radians(45 + 90 * k), 262, 30, 5.2)
    elif i == 5:                           # JIN em cada quarto, entre as pedras de âmbar
        for k in range(4):
            for n, s_ in enumerate(".JIN."): roda(s_, math.radians(45 + 90 * k + (n - 2) * 10.5), 226, 33 if s_ != "." else 28, 5.6)
    else:
        seq, rep = {1: ("U.TITA.", 5), 2: ("R.ETER.", 5), 3: ("T.LOBO.", 5), 4: ("S.REI.FERA.", 3)}[i]; tot = len(seq) * rep
        for n in range(tot): roda(seq[n % len(seq)], 2 * math.pi * n / tot, 225 if i > 1 else 226, 31 if i > 1 else 28, 5.4)
        if i == 1:                         # nos oito blocos grandes, a força e o nome
            for k, s_ in enumerate("UTUIUTUA"): roda(s_, math.radians(45 * k), 296, 52, 8.5)
    a = np.frombuffer(s.get_data(), np.uint8).reshape(K * Q, -1)[:, :K * Q]; return cv2.resize(a, (K, K), interpolation=cv2.INTER_AREA).astype(np.float32) / 255


im = cv2.imread(R + "/tools/arvore/molduras.jpg").astype(np.float32); M = np.zeros((K, K * 6, 4), np.uint8); L = np.zeros((K, K * 6, 4), np.uint8)
def aro(im):
    """o aro do Jin: a faixa de ouro da moldura do Rei Fera, sozinha, com quatro pedras de âmbar lapidadas"""
    h = np.float32; W = 2880; p = cv2.warpPolar(im, (330, W), (1717, 1074.5), 330, cv2.INTER_CUBIC)[:, :330]
    x0, x1 = int(W * (270 - 27) / 360), int(W * (270 + 27) / 360)          # debaixo da coroa: continua a faixa dos dois lados
    u = np.linspace(0, 1, x1 - x0)[:, None, None]; u = u * u * (3 - 2 * u); lado = p[x0 - (x1 - x0):x0][::-1] * (1 - u) + p[x1:x1 + (x1 - x0)][::-1] * u
    k = np.clip((np.arange(330) - 236) / 6., 0, 1)[None, :, None]; p[x0:x1] = p[x0:x1] * (1 - k) + lado * k
    yy, xx = np.mgrid[0:K, 0:K].astype(h); dx, dy = xx - K / 2, yy - K / 2; d = np.hypot(dx, dy) / E; ang = (np.arctan2(dy, dx) / (2 * np.pi)) % 1
    p = np.vstack([p, p[:8]]); c = cv2.remap(p.astype(h), np.clip(d, 0, 328).astype(h), (ang * W).astype(h), cv2.INTER_CUBIC)
    liso = lambda v: np.clip(v / 1.4 + .5, 0, 1)
    a = liso(d - 205.5) * liso(251.5 - d); fio = np.clip(1 - np.abs(d - 249.5) / 2.6, 0, 1) + np.clip(1 - np.abs(d - 206.5) / 2.6, 0, 1); c = c * (1 - np.clip(fio, 0, 1)[..., None]) + h([12, 26, 44]) * np.clip(fio, 0, 1)[..., None]
    s = C.ImageSurface(C.FORMAT_ARGB32, K * 2, K * 2); q = C.Context(s); q.scale(2 * E, 2 * E); q.translate(K / 2 / E, K / 2 / E); q.set_line_join(C.LINE_JOIN_ROUND)
    def poli(P, cor=None, w=0):
        q.move_to(*P[0]); [q.line_to(*v) for v in P[1:]]; q.close_path()
        q.set_source_rgb(*[v / 255 for v in cor]); (q.stroke if w else q.fill)()
    for kk in range(4):
        t = math.pi / 2 * kk; vira = lambda v: (v[0] * math.cos(t) - v[1] * math.sin(t), v[0] * math.sin(t) + v[1] * math.cos(t)); los = lambda A, B, o=0: [vira(v) for v in ((0, -227 - A - o), (B, -227), (0, -227 + A - o * 0), (-B, -227))]
        for A, B, cores in ((56, 38, ((201, 150, 62), (246, 208, 120), (120, 78, 30), (163, 112, 44))), (39, 25, None)):
            P = los(A, B); q.set_line_width(7 if cores else 5); poli(P, (44, 26, 12), 1)
            m0 = vira((0, -227))
            for j in range(4):
                v0, v1 = P[j], P[(j + 1) % 4]; nx, ny = (v0[0] + v1[0]) / 2 - m0[0], (v0[1] + v1[1]) / 2 - m0[1]; l = .5 + .5 * (-.45 * nx - .9 * ny) / math.hypot(nx, ny)
                esc, cla = ((104, 64, 24), (255, 222, 138)) if cores else ((176, 70, 8), (255, 190, 60))
                q.move_to(*v0); q.line_to(*v1); q.line_to(*m0); q.close_path(); g = C.LinearGradient(m0[0], m0[1], m0[0] + nx, m0[1] + ny); mix = lambda f: [(e_ + (z - e_) * f) / 255 for e_, z in zip(esc, cla)]
                g.add_color_stop_rgb(0, *mix(min(1, l + (.22 if not cores else 0)))); g.add_color_stop_rgb(1, *mix(l * .82)); q.set_source(g); q.fill()
        A, B = 17, 11; P = los(A, B); q.set_source_rgba(1, .93, .66, .85); q.move_to(*P[0]); [q.line_to(*v) for v in P[1:]]; q.close_path(); q.fill()
    b = np.frombuffer(s.get_data(), np.uint8).reshape(K * 2, K * 2, 4).astype(h); b = cv2.resize(b, (K, K), interpolation=cv2.INTER_AREA); ba = b[..., 3] / 255
    som = cv2.GaussianBlur(ba, (0, 0), 5)[..., None] * .5 * a[..., None]; c = c * (1 - som)
    al = ba + a * (1 - ba); c = (b[..., :3] + c * (a * (1 - ba))[..., None]) / np.maximum(al, .001)[..., None]
    return np.clip(c, 0, 255), al


for i, (cx, cy) in enumerate(CEN + [(0, 0)]):
    if i == 5:
        c, a = aro(im)
    else:
        b, g, r = im[..., 0], im[..., 1], im[..., 2]
        # centro exato pelo buraco
        h = ((np.minimum(r, b) - g) > 200).astype(np.uint8)[cy - 190:cy + 190, cx - 190:cx + 190]; yy, xx = np.mgrid[0:im.shape[0], 0:im.shape[1]]
        zona = (np.hypot(xx - cx, yy - cy) < 235) & ((np.minimum(r, b) - g) > 128); nn, l, st, ce = cv2.connectedComponentsWithStats(zona.astype(np.uint8)); q = l[cy, cx]; x0, y0, w, h_, _ = st[q]; CX, CY, rr = x0 + w / 2 - .5, y0 + h_ / 2 - .5, (w + h_) / 4
        print(i, round(CX, 1), round(CY, 1), "raio", rr)
        e = 160 / rr; p = cv2.warpAffine(im, np.float32([[e, 0, K / 2 - CX * e], [0, e, K / 2 - CY * e]]), (K, K), flags=cv2.INTER_AREA, borderValue=(255, 0, 255))
        b, g, r = p[..., 0], p[..., 1], p[..., 2]; d = np.hypot(*np.mgrid[-K // 2:K // 2, -K // 2:K // 2])
        a = 1 - np.clip(((b - g) - 10) / 238, 0, 1) if i == 0 else 1 - np.clip((np.minimum(r, b) - g - 34) / 180, 0, 1)
        A = a[..., None]; c = np.where(A > .02, (p - (1 - A) * np.float32([255, 0, 255])) / np.maximum(A, .02), 0); c = np.clip(c, 0, 255)
        borda = cv2.dilate((a < .97).astype(np.uint8), np.ones((7, 7))) > 0; mm = borda & (np.minimum(c[..., 0], c[..., 2]) > c[..., 1] + 4)
        if i == 0: c[..., 0] = np.where(borda, np.minimum(c[..., 0], c[..., 1] * 1.02 + 6), c[..., 0])
        else:
            for k in (0, 2): c[..., k] = np.where(mm, np.minimum(c[..., k], c[..., 1] * 1.08 + 4), c[..., k])
        if i == 0: a = np.where((d < 158), 0, a)
        a = np.where(a < .05, 0, a)
        # outra moldura que entrou na célula
        n2, l2, st2, _ = cv2.connectedComponentsWithStats((a > .5).astype(np.uint8)); fica = l2 == 1 + st2[1:, 4].argmax(); longe = cv2.dilate(fica.astype(np.uint8), np.ones((61, 61) if i == 0 else (7, 7))) == 0; a = np.where(longe, 0, a)
    m = entalhe(i); cor = cv2.GaussianBlur(c, (0, 0), 1.2)
    sob = np.roll(m, (-2, -1), (0, 1)); luz = np.clip(np.roll(m, (2, 1), (0, 1)) - m, 0, 1); som = np.clip(cv2.GaussianBlur(m, (0, 0), 1.6) - m, 0, 1)
    c = c * (1 - .35 * som[..., None]); c = c * (1 - m[..., None]) + cor * np.float32([.24, .22, .22]) * m[..., None]          # fundo do corte na sombra
    c = c + (np.minimum(cor * 1.5 + 40, 255) - c) * (luz * .75)[..., None]                                                     # lábio de baixo apanha a luz
    M[:, i * K:i * K + K] = np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255])
    halo = np.clip(cv2.GaussianBlur(m, (0, 0), 7) * 1.5 + cv2.GaussianBlur(m, (0, 0), 2.6) * .7, 0, 1) * .62; al = np.maximum(m, halo * (1 - m)); br = np.clip(m * 1.0 + .0, 0, 1)[..., None]
    L[:, i * K:i * K + K] = np.dstack([np.repeat(200 + 55 * br, 3, 2), al * 255])
cv2.imwrite(R + "/assets/hud/molduras.png", M); cv2.imwrite(R + "/assets/hud/molduras_runas.png", L)
