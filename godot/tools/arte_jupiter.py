#!/usr/bin/env python3
"""Mago Júpiter novo (Gemini, tools/jupiter): recorta as 15 figuras, põe todas na mesma escala com os pés no mesmo ponto e grava
assets/jup/jupiter.png: 5 x 4 células de 306 px (102 px do mundo, 3x). As direções da esquerda são espelhadas no jogo (jupiter.gd)."""
import os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); K = 306; PE = 301
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def recorta(n):
    im = cv2.imread(R + "/tools/jupiter/%s.jpg" % n).astype(np.float32); im = cv2.resize(im, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
    b, g, r = im[..., 0], im[..., 1], im[..., 2]; m = np.minimum(r, b) - g; a = 1 - liso(35, 190, m); A = a[..., None]
    c = np.where(A > .02, (im - (1 - A) * np.float32([255, 0, 255])) / np.maximum(A, .02), 0)
    e2 = cv2.dilate((a < .98).astype(np.uint8), np.ones((9, 9))) > 0
    e = (cv2.dilate((a < .98).astype(np.uint8), np.ones((9, 9))) > 0) & (np.minimum(c[..., 2], c[..., 0]) > c[..., 1] + 3)      # tira o rosa do contorno
    for k in (0, 2): c[..., k] = np.where(e, np.minimum(c[..., k], c[..., 1] * (1.25 if k == 0 else 1.05) + 6), c[..., k])
    pele = e2 & (c[..., 2] > c[..., 1] * 1.12); c[..., 0] = np.where(pele, np.minimum(c[..., 0], c[..., 1] * .90 + 2), c[..., 0])     # ponta dos dedos
    a = liso(.30, .92, a); nn, l, st, _ = cv2.connectedComponentsWithStats((a > .4).astype(np.uint8)); f = []
    for i in range(1, nn):
        if st[i, 4] > 20000:
            x, y, w, h = st[i, :4]; s = np.s_[max(y - 3, 0):y + h + 3, max(x - 3, 0):x + w + 3]; mk = cv2.dilate((l[s] == i).astype(np.uint8), np.ones((5, 5))); f.append((x, y, np.dstack([np.clip(c[s], 0, 255), a[s] * 255 * mk])))
    return f


def celula(p, e, dx=0.):
    al = p[..., 3]; ys = np.where((al > 100).any(1))[0]; base = ys[-1]; h = ys[-1] - ys[0]; xs = np.where((al[base - int(h * .05):base] > 100).any(0))[0]; cx = (xs[0] + xs[-1]) / 2
    q = p.copy(); q[..., :3] *= al[..., None] / 255; e2 = e / 2; s = max(1, 1 / e2) * .42; q = cv2.GaussianBlur(q, (0, 0), s)
    o = cv2.warpAffine(q, np.float32([[e2, 0, K / 2 - cx * e2 + dx], [0, e2, PE - base * e2]]), (K, K), flags=cv2.INTER_CUBIC); A = np.clip(o[..., 3:], 0, 255); o[..., :3] = np.where(A > 1, o[..., :3] * 255 / np.maximum(A, 1), 0); return np.dstack([np.clip(o[..., :3], 0, 255), A])


par = sorted(recorta("parado"), key=lambda q: q[0]); fal = sorted(recorta("falando"), key=lambda q: (q[1] > 600, q[0])); cen = sorted(recorta("cenas"), key=lambda q: q[0]); print(len(par), len(fal), len(cen))
E = 282 / 462.
P = [celula(q[2], E) for q in par]


def alinha(p, e, ref):          # as falas ficam exatamente sobre a pose parada: só a boca e a mão mudam
    f = lambda c: c[int(K * .45):, :, :3].mean(2) * c[int(K * .45):, :, 3] / 255; b = min(((np.abs(f(celula(p, e * z, dx)) - f(ref)).mean(), z, dx) for z in np.arange(.97, 1.035, .01) for dx in np.arange(-14, 15, 2.)))
    b = min((np.abs(f(celula(p, e * b[1], dx)) - f(ref)).mean(), b[1], dx) for dx in np.arange(b[2] - 2, b[2] + 2.1, .5)); print("fala", [round(float(v), 3) for v in b]); return celula(p, e * b[1], b[2])


P += [alinha(q[2], E * 462 / 351., P[i // 3]) for i, q in enumerate(fal)] + [celula(q[2], E / 1.07) for q in cen]


def enxerta(base, de, c, r):    # troca só os olhos ou a boca: o resto do corpo não se mexe
    g = lambda q: (q[:, :, :3].mean(2) * q[..., 3] / 255); x, y = c; J = np.s_[20:135, 90:225]; m = min(((np.abs(np.roll(g(de), (dy, dx), (0, 1))[J] - g(base)[J]).mean(), dx, dy) for dx in range(-9, 10) for dy in range(-6, 7)))
    print("enxerto", [round(float(v), 2) for v in m]); d = np.roll(de, (m[2], m[1]), (0, 1)); yy, xx = np.mgrid[0:K, 0:K]; w = liso(1.0, .72, np.hypot((xx - x) / r[0], (yy - y) / r[1]))[..., None]
    return base * (1 - w) + d * w


OLHO3, BOCA3, BOCA0 = ((169, 101), (36, 17)), ((186, 128), (21, 13)), ((153, 128), (21, 12))
P += [enxerta(P[10], P[8], *OLHO3), enxerta(P[6], P[5], *BOCA0), enxerta(P[9], P[8], *BOCA3)]          # 15 parado 3/4, 16 e 17 gesto com a boca meio fechada
O = np.zeros((K * 4, K * 5, 4), np.float32)
for i, p in enumerate(P): O[i // 5 * K:i // 5 * K + K, i % 5 * K:i % 5 * K + K] = p
cv2.imwrite(R + "/assets/jup/jupiter.png", np.rint(O).astype(np.uint8))
if os.environ.get("VER"):
    f = O[..., :3] * O[..., 3:] / 255 + np.float32([70, 160, 120]) * (1 - O[..., 3:] / 255); cv2.imwrite("/tmp/v.png", f.astype(np.uint8))
