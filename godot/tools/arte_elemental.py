#!/usr/bin/env python3
"""Ícones da Árvore Elemental (folhas do Samuel, tools/elemental/*.jpg, 30/12): esferas de vidro em fundo magenta. As que vieram ovaladas voltam a ser redondas.
Saída assets/hud/elemental.png: 11 colunas (10 habilidades + Ancestral) por 5 linhas (fogo, água, raio, terra, vento), 192 px cada."""
import cv2, numpy as np
E = ['fogo', 'agua', 'raio', 'terra', 'vento']; T = 192; K = 4; F = np.zeros((5 * T, 11 * T, 4), np.uint8)
def esferas(nome, n):
    a = cv2.imread('tools/elemental/%s.jpg' % nome).astype(np.float32); m = ((np.minimum(a[..., 0], a[..., 2]) - a[..., 1]) < 90).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((9, 9), np.uint8)); r = []
    d = cv2.distanceTransform(m, cv2.DIST_L2, 5); w = a.shape[1] / 5; nl = n // 5; h = a.shape[0] / nl
    for i in range(n):          # cada célula: a elipse que cobre a esfera
        y0, x0 = int(i // 5 * h), int(i % 5 * w); c = np.zeros_like(m); c[y0:int(y0 + h), x0:int(x0 + w)] = m[y0:int(y0 + h), x0:int(x0 + w)]; k = cv2.connectedComponentsWithStats(c); j = 1 + np.argmax(k[2][1:, 4]); q = (k[1] == j).astype(np.uint8); p = max(cv2.findContours(q, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len); p = cv2.convexHull(p); x, y, ww, hh = cv2.boundingRect(p); r.append((x, y, ww, hh))
    return a, r
def poe(a, cx, l, c):
    x, y, w, h = cx; f = 1.012; X, Y = x + w / 2 - .5, y + h / 2 - .5; g = (np.arange(T * K) + .5) / (T * K) * 2 - 1; gx, gy = np.meshgrid(g, g); mx, my = (X + gx * w / 2 * f).astype(np.float32), (Y + gy * h / 2 * f).astype(np.float32)
    ray = np.hypot(gx, gy); s = np.minimum(1, .972 / np.maximum(ray, 1e-6)); mx, my = (X + gx * s * w / 2 * f).astype(np.float32), (Y + gy * s * h / 2 * f).astype(np.float32); im = cv2.remap(a, mx, my, cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)          # a beirinha repete a cor de dentro: sem rosa
    al = np.clip((.985 - ray) * T * K / 2, 0, 1); p = cv2.resize(np.dstack([im * al[..., None], al]).astype(np.float32), (T, T), interpolation=cv2.INTER_AREA); F[l * T:l * T + T, c * T:c * T + T] = np.dstack([p[..., :3] / np.maximum(p[..., 3:], 1e-3), p[..., 3] * 255]).clip(0, 255).round()
for l, e in enumerate(E):
    a, r = esferas(e, 10); print(e, [q[2:] for q in r][:3])
    for c, q in enumerate(r): poe(a, q, l, c)
a, r = esferas('ancestrais', 5); [poe(a, q, l, 10) for l, q in enumerate(r)]; cv2.imwrite('assets/hud/elemental.png', F)
al = F[..., 3:] / 255.; cv2.imwrite('/tmp/el.jpg', cv2.resize((F[..., :3] * al + np.array([30, 34, 26]) * (1 - al)).astype(np.uint8), None, fx=.8, fy=.8, interpolation=cv2.INTER_AREA))
