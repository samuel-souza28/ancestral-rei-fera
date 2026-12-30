#!/usr/bin/env python3
"""Albi, a primeira companheira do Jin: filhote albina de slime de Âmbar (4 folhas do Samuel, 30/12, em tools/albi). Linhas = vistas S, SE, L, NE, N; as outras são espelho.
Saída assets/albi/albi.webp e data/albi.json: f[quadro][vista] = [x, y, w, h, ox, oy] (até o pé); p = pulo (6), a = ataque (6), m = some (6); brasa = o tiro."""
import cv2, json, numpy as np
from scipy import ndimage as nd
src = open('tools/arte_morcego.py').read(); exec(src[src.index('def chave'):src.index('for n, f in')])
E = .46; R = {}
def fundo(i): i = i.astype(np.float32); b = np.median(i[:12].reshape(-1, 3), 0); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; k = np.clip((m / (min(b[0], b[2]) - b[1]) - .20) / .80, 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - b), 0, 255)
def fundo_fixo(i): i = i.astype(np.float32); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; k = np.clip((m / 255. - .20) / .80, 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - i) * (k > .9), 0, 255)
def folha(nome, letra, ys, xs, xc, base, e):
    o = chave(fundo(cv2.imread('tools/albi/%s.jpg' % nome)))
    for v in range(5):
        for k in range(6):
            t = o[ys[v]:ys[v + 1], xs[k]:xs[k + 1]].copy(); lb, n = nd.label(t[..., 3] > 60); z = nd.sum(t[..., 3] > 60, lb, range(1, n + 1)); g = int(np.argmax(z)) + 1
            dour = lambda q: float(np.median((t[lb == q][:, 2] - t[lb == q][:, 0]))) > 70 if (lb == q).any() else False
            for q in range(1, n + 1):          # tira sujeira e as brasas já soltas (elas voam pelo código)
                if q == g: continue
                if letra == 'a' and k == 4 and v == 2 and z[q - 1] > 900 and dour(q) and 'brasa' not in R: m = nd.binary_dilation(lb == q, iterations=3); b = np.where(m[..., None], t, 0); yy, xx = np.where(m); R['brasa'] = (b[yy.min():yy.max() + 1, xx.min():xx.max() + 1], (xx.max() - xx.min()) * .72, (yy.max() - yy.min()) / 2, e)
                if z[q - 1] < 40 or dour(q) or letra != 'a': t[nd.binary_dilation(lb == q, iterations=4) & (lb != g)] = 0
            if letra == 'a' and k == 4: X = np.arange(t.shape[1])[None] + xs[k] - xc(k); l = (t[..., 2] - t[..., 0] > 60) & (t[..., 3] > 30) & (X > 84); t[nd.binary_dilation(l, iterations=4) & (X > 98)] = 0          # brasa encostada no pé
            t[(lb == 0) & ~nd.binary_dilation(lb == g, iterations=3)] = 0; yy, xx = np.where(t[..., 3] > 10); x0, y0 = xx.min(), yy.min(); R[letra + str(k), v] = (t[y0:yy.max() + 1, x0:xx.max() + 1], xc(k) - xs[k] - x0, base[v] - ys[v] - y0, e)
XS = [0, 425, 860, 1290, 1740, 2190, 2576]; xc = lambda k: 214 + 429.4 * k
folha('pula', 'p', [0, 292, 588, 866, 1160, 1449], XS, xc, [268, 556, 842, 1131, 1424], E)
folha('ataca', 'a', [0, 300, 588, 880, 1168, 1449], XS, xc, [270, 560, 850, 1140, 1428], E)
folha('some', 'm', [0, 153, 305, 453, 608, 756], [0, 224, 448, 672, 896, 1120, 1344], lambda k: 112 + 224 * k, [141, 292, 441, 595, 746], E * 1.72)
# folha de 12 passos do ataque: daqui vêm os passos que faltavam (agacha mais, espinhos nascendo, espinhos sumindo, volta). Cada uma sai inteira, pelo corpo, nunca por linha reta
import sys; sys.path.insert(0, '/home/claude/sr'); import sr
I = cv2.imread('tools/albi/ataca12.jpg'); O = chave(fundo(I)); LB, _n = nd.label(O[..., 3] > 60); se = None; bases = []; COR = {}
for v in range(5): y = [68, 196, 326, 454, 584][v]; bases.append(int(np.where(LB == LB[y, 62])[0].max()))
for v in range(5):
    y = [68, 196, 326, 454, 584][v]
    for nome, k in (('x2', 2), ('x3', 3), ('x8', 9), ('x9', 10)):
        c = int(62 + 124.45 * k); g = LB[y + 12, c]; assert g > 0; m = LB == g; yy, xx = np.where(m); assert xx.max() - xx.min() < 118, (nome, v, xx.min(), xx.max())
        x0, x1, y0, y1 = xx.min() - 6, xx.max() + 7, max(0, yy.min() - 6), min(I.shape[0], yy.max() + 7); se = se or sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); q = I[y0:y1, x0:x1].copy(); q[~nd.binary_dilation(m[y0:y1, x0:x1], iterations=4)] = (255, 0, 255)
        t = chave(fundo_fixo(sr.x4(se, q))); lb, n = nd.label(t[..., 3] > 60); z = nd.sum(t[..., 3] > 60, lb, range(1, n + 1)); g2 = int(np.argmax(z)) + 1; t[~nd.binary_dilation(lb == g2, iterations=3)] = 0; ALT_ = R['a0', v][0].shape[0] / float(np.ptp(np.where(LB == LB[y, 62])[0]) + 1)
        if v not in COR: b_ = np.where((LB == LB[y, 62])[max(0, y - 66):y + 60, 0:124, None], I[max(0, y - 66):y + 60, 0:124], np.uint8([255, 0, 255])); b_ = chave(fundo_fixo(sr.x4(se, b_))); COR[v] = [np.percentile(b_[b_[..., 3] > 240][:, :3], pc, 0) for pc in (8, 50, 92)], [np.percentile(R['a0', v][0][R['a0', v][0][..., 3] > 240][:, :3], pc, 0) for pc in (8, 50, 92)]          # a cor da folha pequena levada à da grande
        de_, pa_ = COR[v]; t[..., :3] = np.stack([np.interp(t[..., i], [0, de_[0][i], de_[1][i], max(de_[1][i] + 1, de_[2][i]), 256], [0, pa_[0][i], pa_[1][i], max(pa_[1][i] + 1, pa_[2][i]), 256]) for i in range(3)], -1)
        R[nome, v] = (t, (c - x0) * 4., (bases[v] - y0) * 4., E * ALT_ / 4)
A_ = {0: 'a0', 1: 'a1', 2: 'x2', 3: 'x3', 4: 'a2', 5: 'a3', 6: 'x8', 7: 'x9', 8: 'a5'}          # a ordem do golpe (o a4 da folha grande fica de fora: a brasa encosta no pé)
R_ = {k: v for k, v in R.items() if k == 'brasa' or k[0][0] not in 'ax'}
for n_, de in A_.items():
    for v in range(5): R_['a%d' % n_, v] = R[de, v]
R = R_
W = 1600; cur = np.zeros((2600, W, 4), np.uint8); x = y = h = 0; D = {}
for k in sorted(R, key=lambda q: -R[q][0].shape[0] * R[q][3]):
    o, ox, oy, e = R[k]; p = np.dstack([o[..., :3] * o[..., 3:] / 255, o[..., 3]]).astype(np.float32); p = cv2.resize(p, None, fx=e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC); a = np.clip(p[..., 3:], 0, 255); p = np.dstack([p[..., :3] * 255 / np.maximum(a, 1), a]).clip(0, 255).round().astype(np.uint8); hh, ww = p.shape[:2]
    if x + ww + 2 > W: x = 0; y += h + 2; h = 0
    cur[y + 1:y + 1 + hh, x + 1:x + 1 + ww] = p; r = [x + 1, y + 1, ww, hh, round(float(ox * e), 1), round(float(oy * e), 1)]; x += ww + 2; h = max(h, hh)
    if k == 'brasa': D['brasa'] = r
    else: D.setdefault('f', {}).setdefault(k[0], [None] * 5)[k[1]] = r
cur = cur[:y + h + 2]; j = nd.distance_transform_edt(cur[..., 3] < 8, return_distances=False, return_indices=True); cur[..., :3] = cur[..., :3][tuple(j)]; cv2.imwrite('assets/albi/albi.webp', cur, [cv2.IMWRITE_WEBP_QUALITY, 95]); json.dump(D, open('data/albi.json', 'w')); print(cur.shape, len(D['f']), D['brasa'])
tela = np.zeros((5 * 190, 22 * 170, 3), np.float32) + np.float32([70, 58, 56])
for i, n in enumerate(['p%d' % k for k in range(6)] + ['a%d' % k for k in range(9)] + ['m%d' % k for k in range(6)]):
    for v in range(5):
        r = D['f'][n][v]; q = cur[r[1]:r[1] + r[3], r[0]:r[0] + r[2]].astype(np.float32); X, Y = int(i * 170 + 85 - r[4]), int(v * 190 + 170 - r[5]); X = max(0, X); Y = max(0, Y); s = tela[Y:Y + r[3], X:X + r[2]]; q = q[:s.shape[0], :s.shape[1]]; s[:] = s * (1 - q[..., 3:] / 255) + q[..., :3] * q[..., 3:] / 255
cv2.imwrite('/tmp/albi.jpg', cv2.resize(tela.astype(np.uint8), None, fx=.62, fy=.62, interpolation=cv2.INTER_AREA))
