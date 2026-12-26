#!/usr/bin/env python3
"""Planta da muralha com as vagas numeradas e o molde de cada vaga (trecho inteiro: torre, muro e encontro), para o Samuel redesenhar.
uso: reino_trechos.py <pasta>   (depois de reino_mapa.py)   encaixe em tools/reino_nobre/trechos.json: px por px de mundo e origem da folha"""
import cv2, json, os, sys, numpy as np
D = sys.argv[1]; os.makedirs(D, exist_ok=True); C = json.load(open('data/reino_cidade.json')); P = [p for p in C['pecas'] if p[0].startswith(('muralha_', 'norte_'))]; INFO = {}; TX = {}; T0 = json.load(open('data/reino_pecas.json'))
A = lambda n: cv2.imread(next(d + n + '.webp' for d in ('assets/reino/', 'tools/reino_nobre/pecas/') if os.path.exists(d + n + '.webp')), -1).astype(np.float32)
V = [(8000 + 7300 * np.cos((i + .5) * np.pi / 8), 6200 + 5000 * np.sin((i + .5) * np.pi / 8)) for i in range(16)]
def ordem(p): return p[6] if p[4] == 'b' else (p[2] - 40 if abs(p[7]) < .02 else p[2] - abs(p[7]) * p[5] * (T0[p[0]][0] / 2 - 1) + 45 * p[5] if p[7] < 0 else p[2] + 45 * p[5]) if p[4] == 'a' else p[2] + 285 * p[6] + p[7] if p[4] == 't' else p[2]
def molde(n, L, x0, x1, y0, y1, W, H, cx0=None, muro=None, fim=None):
    k = min(W * .94 / (x1 - x0), H * .94 / (y1 - y0)); ox = (W - k * (x1 - x0)) / 2 - k * x0; oy = (H - k * (y1 - y0)) / 2 - k * y0; im = np.zeros((H, W, 4), np.float32)
    for p in sorted(L, key=ordem):
        q = TX.get((p[0], k))
        if q is None: q = A(p[0]); q[..., :3] *= q[..., 3:] / 255; f = min(1, k / 2 * 1.02); q = TX[(p[0], k)] = (cv2.resize(q, None, fx=f, fy=f, interpolation=cv2.INTER_AREA), f)
        q, f = q; h, w = q.shape[:2]; t = p[4]; e = .5 / f * (p[5] if t in 'amb' else p[6] if t == 't' else 1); g = -1 if p[3] else 1
        if t == 'a': M = [[g * e * p[6], 0, p[1]], [e * p[7], e, p[2] - e * h]]
        elif t in 'tb': q = q[int(10 * f):int(10 * f) + int(p[5] / e) + 2] if t == 't' else q; M = [[g * e, 0, p[1] - g * e * w / 2], [0, e, p[2]]]
        else: M = [[g * e, 0, p[1] - g * e * w / 2], [0, e, p[2] - e * h]]
        M = np.float32(M) * k; M[:, 2] += (ox, oy); z = np.clip(cv2.warpAffine(q, M, (W, H), flags=cv2.INTER_LINEAR), 0, 255)
        if muro and t == 'a': z[:, :int(ox + k * muro[0])] = 0; z[:, int(ox + k * muro[1]):] = 0
        im = z + im * (1 - z[..., 3:] / 255)
    if cx0: im[:, :int(ox + k * cx0)] = 0
    if fim: im[int(oy + k * fim):] = 0
    if im[0].any() or im[-1].any() or im[:, 0].any() or im[:, -1].any(): print('ENCOSTA NA BORDA', n)
    o = im[..., :3] + np.float32([255, 0, 255]) * (1 - im[..., 3:] / 255); cv2.imwrite('%s/trecho-%s.png' % (D, n), np.clip(np.rint(o), 0, 255).astype(np.uint8)); INFO[n] = [round(float(v), 4) for v in (k, ox, oy)]; print(n, '%.2f px por px de mundo' % k)
na = lambda x0, x1, y0, y1: [p for p in P if x0 <= p[1] <= x1 and y0 <= p[2] <= y1]
def lado(i, a, b, extra=()):
    """muros do lado i entre as frações a e b, mais as torres das pontas"""
    p, q = V[i], V[i + 1]; r = lambda t: (p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t); (xa, ya), (xb, yb) = r(a), r(b)
    m = [v for v in P if v[4] == 'a' and v[5] == 1 and xa - 3 <= v[1] < xb - 3 and abs(v[2] - (ya + (yb - ya) * (v[1] - xa) / (xb - xa)) - 30) < 40]
    for t in extra: x, y = r(t); m += [v for v in P if 'torre' in v[0] and abs(v[1] - x) < 5 and abs(v[2] - y - 43) < 8 or 'topo' in v[0] and abs(v[1] - x) < 5 and abs(v[2] + 616 - y - 43) < 8 or t > 0 and 'junta' in v[0] and abs(v[1] - x) < 5 and abs(v[2] + 570 - y) < 8]
    return m, xa, ya, xb, yb
R, T = (1449, 2576), (2576, 1449)
x, y1 = V[7]; y0 = V[8][1]; q = next(p for p in P if p[0] == 'norte_porta' and p[1] < 8000); G = q[2]
molde('1-norte', [p for p in P if abs(p[1] - x) < 5 and ((p[4] == 't' or 'ponta' in p[0]) and y0 - 400 < p[2] < G - 200 or p[0] == 'norte_porta' or ('torre' in p[0] and abs(p[2] - y0 - 46) < 5) or ('topo' in p[0] and abs(p[2] + 616 - y0 - 46) < 5))], x - 130, x + 130, y0 - 575, G + 5, *R, fim=G)
m, xa, ya, xb, yb = lado(8, 0, .5, (0, .5)); molde('2-diagonal-59', m, xa - 110, xb + 110, yb - 580, ya + 52, *R, muro=(xa + 40, xb))
m, xa, ya, xb, yb = lado(9, 0, .5, (0, .5)); molde('3-diagonal-34', m, xa - 110, xb + 110, yb - 580, ya + 52, *T, muro=(xa + 40, xb))
m, xa, ya, xb, yb = lado(10, .5, 1, (1,)); molde('4-inclinada-16', m, xa, xb + 110, yb - 580, ya + 10, *T, cx0=xa + 200, muro=(xa, xb))
m = [p for p in P if abs(p[1] - 8000) < 1400 and 3500 < p[2] + (616 * .8 if 'topo' in p[0] or 'junta' in p[0] else 0) < 4800 and (p[5] == .8 or p[4] == 't' and p[6] == .8)]
molde('5-castelo', m, 8000 - 1300, 8000 + 1300, 4190 - 425 - 470, 4190 + 425 + 60, *T)
json.dump(INFO, open('tools/reino_nobre/trechos.json', 'w'), indent=0)
# ------------------------------------------------------------------ planta
from PIL import Image, ImageDraw, ImageFont
import io
from fontTools.ttLib import TTFont
f = TTFont('assets/menu/gaia.woff2'); f.flavor = None; b = io.BytesIO(); f.save(b); F = lambda t: ImageFont.truetype(io.BytesIO(b.getvalue()), t)
g = cv2.imread('/tmp/planta.png'); s = .14; g = cv2.resize(g, (int(16000 * s), int(12800 * s)), interpolation=cv2.INTER_AREA); g = (g * .5).astype(np.uint8)
I = Image.fromarray(g[..., ::-1]).convert('RGB'); d = ImageDraw.Draw(I); COR = {1: '#ff5a5a', 2: '#ffb02e', 3: '#ffe95c', 4: '#5ee06a', 5: '#7fb8ff', 0: '#e8e8e8'}
qual = {7: 1, 15: 1, 0: 2, 6: 2, 8: 2, 14: 2, 1: 3, 5: 3, 9: 3, 13: 3, 2: 4, 4: 4, 10: 4, 12: 4, 3: 0, 11: 0}
VC = [(8000 + 1235 * np.cos((i + .5) * np.pi / 6), 4190 + 425 * np.sin((i + .5) * np.pi / 6)) for i in range(12)]; z = lambda p: (p[0] * s, (p[1] - 150) * s)
d.line([z(p) for p in VC + VC[:1]], fill=COR[5], width=16, joint='curve')
for i, n in qual.items(): d.line([z(V[i]), z(V[(i + 1) % 16])], fill=COR[n], width=22)
for p in V: q = z(p); d.ellipse([q[0] - 17, q[1] - 17, q[0] + 17, q[1] + 17], fill='#2b2b33', outline='white', width=4)
def bola(p, n, r=44): d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=COR[n], outline='#1a1a20', width=6); d.text(p, str(n) if n else '✓', font=F(58), fill='#1a1a20', anchor='mm')
for i, n in qual.items():
    a, c = V[i], V[(i + 1) % 16]; q = z(((a[0] + c[0]) / 2, (a[1] + c[1]) / 2))
    if n: bola(q, n)
    else:
        t = 'portão e reto: prontos' if i == 3 else 'reto: pronto'; L = d.textlength(t, font=F(46)); d.rounded_rectangle([q[0] - L / 2 - 24, q[1] - 40, q[0] + L / 2 + 24, q[1] + 40], 20, fill=COR[0]); d.text(q, t, font=F(46), fill='#1a1a20', anchor='mm')
bola(z((8000, 4190 + 425)), 5); I.save(D + '/planta-da-muralha.png')
