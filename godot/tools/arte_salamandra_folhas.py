#!/usr/bin/env python3
"""Monta as folhas da Salamandra (rodar depois de arte_salamandra.py w, arte_salamandra.py pcrb e arte_salamandra.py tsnj): apaga os olhos que o vídeo pôs, com a pálpebra fechada do próprio desenho, e empacota."""
import cv2, json, os, numpy as np
from scipy import ndimage as nd
R = {}
for a in ('w', 'pcrb', 'tsnj'):
    z = np.load('/home/claude/sala_v/R%s.npz' % a)
    for k in z.files: n, v = k.rsplit('_', 1); R[n, int(v)] = z[k].copy()
OLHO = {'c5': [484, 527, 567, 526], 'r0': [541, 450, 622, 449], 'r1': [541, 452, 622, 452], 'r2': [542, 446, 622, 445], 'r3': [539, 445, 620, 443], 'b0': [537, 448, 618, 447], 'b1': [557, 408, 637, 405], 'b2': [568, 402, 647, 397], 'b3': [561, 425, 641, 424], 't0': [491, 485, 573, 485], 't1': [484, 472, 566, 471], 's0': [476, 397, 565, 397], 's1': [476, 390, 565, 391], 's2': [477, 378, 565, 378], 's3': [478, 364, 565, 365], 'j3': [469, 355, 550, 355], 'j4': [466, 398, 551, 398], 'j5': [462, 472, 549, 473], 'j6': [463, 471, 550, 470], 'j7': [468, 433, 557, 433], 'j8': [474, 403, 562, 402]}
PALP = R['t2', 0].copy(); LID = ((481, 441), (566, 441))          # onde o desenho tem as pálpebras fechadas
for n, (xa, ya, xb, yb) in OLHO.items():
    q = R[n, 0]; j = nd.distance_transform_edt(q[..., 3] < 200, return_distances=False, return_indices=True); c = q[..., :3][tuple(j)].copy(); dentro = nd.binary_erosion(q[..., 3] > 200, iterations=4)
    for (x, y), (lx, ly) in zip(((xa, ya), (xb, yb)), LID):
        m = np.zeros(c.shape[:2], np.uint8); cv2.ellipse(m, (x, y), (15, 11) if n[0] != 'b' else (13, 8), 0, 0, 360, 255, -1)
        g = cv2.GaussianBlur(c, (0, 0), 1); viz = cv2.dilate(m, np.ones((9, 9), np.uint8)) - m; m[~dentro] = 0; c = cv2.inpaint(c, m, 5, cv2.INPAINT_TELEA)
        if n[0] != 'b':
            w = np.zeros((36, 52), np.uint8); cv2.ellipse(w, (26, 18), (19, 12), 0, 0, 360, 255, -1); c = cv2.seamlessClone(PALP[ly - 18:ly + 18, lx - 26:lx + 26, :3].copy(), c, w, (x, y), cv2.NORMAL_CLONE)
    q[..., :3] = np.where(q[..., 3:] > 200, c, q[..., :3])
T = 2048; Fo, pos = [], {}; cur = np.zeros((T, T, 4), np.uint8); x = y = h = 0; NN = 0; it = []
for (n, v), o in R.items():
    lb, k = nd.label(o[..., 3] > 30); z = nd.sum(o[..., 3] > 30, lb, range(1, k + 1)); o[np.isin(lb, [i + 1 for i in range(k) if z[i] < 60])] = 0; o[o[..., 3] < 10] = 0
    ys, xs = np.where(o[..., 3] > 8); b = (max(0, xs.min() - 1), xs.max() + 2, max(0, ys.min() - 1), ys.max() + 2)
    if b[0] == 0 or b[1] > 1040 or b[2] == 0 or b[3] > 720: print('ENCOSTA na tela', n, v, b)
    it.append((n, v, o[b[2]:b[3], b[0]:b[1]], 520 - b[0], 640 - b[2]))
it.sort(key=lambda q: (q[0][0] not in 'nj', -q[2].shape[0])); ant = 'n'
for n, v, o, ox, oy in it:
    hh, ww = o.shape[:2]
    if n[0] not in 'nj' and ant in 'nj': Fo.append(cur[:y + h + 2]); cur = np.zeros((T, T, 4), np.uint8); x = y = h = 0; NN = len(Fo)
    ant = n[0]
    if x + ww + 2 > T: x = 0; y += h + 2; h = 0
    if y + hh + 2 > T: Fo.append(cur); cur = np.zeros((T, T, 4), np.uint8); x = y = h = 0
    cur[y + 1:y + 1 + hh, x + 1:x + 1 + ww] = o; pos.setdefault(n, [None] * 5)[v] = [len(Fo), x + 1, y + 1, ww, hh, int(ox), int(oy)]; x += ww + 2; h = max(h, hh)
Fo.append(cur[:y + h + 2])
for f in os.listdir('assets/boss/salamandra'):
    if f.startswith('folha_') and f.endswith('.webp'): os.remove('assets/boss/salamandra/' + f)
for i, f in enumerate(Fo): j = nd.distance_transform_edt(f[..., 3] <= 8, return_distances=False, return_indices=True); f[..., :3] = f[..., :3][tuple(j)]; cv2.imwrite('assets/boss/salamandra/folha_%d.webp' % i, f, [cv2.IMWRITE_WEBP_QUALITY, 93])
json.dump(dict(alt=340, nasce=NN, f=pos), open('data/chefe_salamandra.json', 'w'), separators=(',', ':')); print(len(it), 'quadros', len(Fo), 'folhas', [f.shape[0] for f in Fo], 'entrada', NN); np.savez('/tmp/olhos_ok.npz', **{n: R[n, 0] for n in OLHO})
