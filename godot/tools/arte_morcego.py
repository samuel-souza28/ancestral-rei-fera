#!/usr/bin/env python3
"""Morcego das cavernas (5 folhas do Samuel: voando, mordendo, pendurado, levando golpe, se soltando; 5 vistas x 4 quadros). As outras 3 direções são o espelho.
Saída assets/mon/morcego_r0/r1/r2.png (5 linhas: N NE L SE S; SO O NO são espelho no jogo) e a folha em data/mon_sheets.json"""
import cv2, json, numpy as np
from scipy import ndimage as nd
C = 288; LIN = {4: (0, 0), 3: (1, 0), 2: (2, 0), 1: (3, 0), 0: (4, 0), 5: (1, 1), 6: (2, 1), 7: (3, 1)}
def chave(im):
    im = im.astype(np.float32); b, g, r = (im[..., i] for i in range(3)); m = np.minimum(r, b) - g; a = 1 - np.clip((m - 40) / 120, 0, 1); a[a < .1] = 0; c = np.clip((im - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .06), 0, 255)
    sp = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]; k = np.where(nd.binary_dilation(a < .6, iterations=3), np.maximum(0, sp - 6), 0); c[..., 0] -= k; c[..., 2] -= k; return np.dstack([c, np.clip((a - .12) / .8, 0, 1) * 255])
for n, f in enumerate(('voa', 'morde', 'pendura', 'dano', 'solta')):
    o = chave(cv2.imread('tools/grutas/morcego_%s.jpg' % f)); lb, k = nd.label(o[..., 3] > 60); sz = nd.sum(o[..., 3] > 60, lb, range(1, k + 1)); g = [i for i in range(k) if sz[i] > 900]; cm = nd.center_of_mass(o[..., 3] > 60, lb, range(1, k + 1)); assert len(g) == 20, len(g)
    P = {}
    for i in g: P[int(cm[i][0] // (864 / 5)), int(cm[i][1] // C)] = i
    out = np.zeros((8 * C, 4 * C, 4), np.float32)
    for L, (r, esp) in LIN.items():
        cxs = [cm[P[r, q]][1] - q * C for q in range(4)]; ax = float(np.median(cxs))          # o corpo no meio da casa, igual em todos os quadros
        for q in range(4):
            m = nd.binary_dilation(lb == P[r, q] + 1, iterations=2)[..., None]; ys, xs = np.where(m[..., 0]); y0 = int(r * 864 / 5); x0 = int(round(q * C + ax - C / 2)); t = np.zeros((C, C, 4), np.float32)
            a, b, c0, c1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; t[c0 - y0 + 57:c1 - y0 + 57, a - x0:b - x0] = (o[c0:c1, a:b] * m[c0:c1, a:b])
            out[L * C:(L + 1) * C, q * C:(q + 1) * C] = t[:, ::-1] if esp else t
    s = out[:5 * C].clip(0, 255).round().astype(np.uint8); v = s[..., 3] > 8; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite('assets/mon/morcego_r%d.png' % n, s)
D = json.load(open('data/mon_sheets.json')); D['morcego'] = dict(cell=C, esp=True, ground=208, cx=C // 2, anims=dict(Fly=dict(row=0, n=4, seq=[0, 1, 2, 1], fps=11), Dive=dict(row=0, n=4, seq=[0, 1, 2, 1], fps=16), Bite=dict(row=1, n=5, seq=[0, 1, 2, 2, 3], fps=10), Hang=dict(row=2, n=10, seq=[0, 0, 1, 2, 1, 0, 3, 3, 1, 0], fps=2.2, ground=218), Fall=dict(row=3, n=5, seq=[1, 1, 2, 2, 2], fps=8), Hurt=dict(row=3, n=4, fps=9), Wake=dict(row=4, n=4, fps=7))); json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':'))
