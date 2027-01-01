#!/usr/bin/env python3
"""Colunas do 4o andar das cavernas (arte do Samuel, 31/12): recorta do magenta, acerta o tom da rocha com o das paredes, restaura, some no escuro do teto e casa o pé com o chão.
saída: assets/cavernas/pecas_1g.webp e data/gruta_pecas_1g.json (coluna1..coluna4)"""
import json, sys
import cv2, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr'); import sr
ALTO, DOBRO = 640., 1.5          # altura no jogo; pontos da folha por ponto do jogo
I = cv2.imread('/home/claude/pequebites/colunas.jpg'); sess = sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
G = np.vstack([np.hstack([sr.x4(sess, I[max(0, y - 16):y + 378 + 16, max(0, x - 16):x + 336 + 16])[(y - max(0, y - 16)) * 4:, (x - max(0, x - 16)) * 4:][:378 * 4, :336 * 4] for x in range(0, 1344, 336)]) for y in range(0, 756, 378)]).astype(np.float32)
bg = np.median(np.r_[G[:80].reshape(-1, 3), G[-40:].reshape(-1, 3)], 0); mg = np.minimum(G[..., 0], G[..., 2]) - G[..., 1]; al = 1 - np.clip((mg - 22) / (.72 * (min(bg[0], bg[2]) - bg[1]) - 22), 0, 1); cor = (G - bg * (1 - al[..., None])) / np.maximum(al[..., None], .2)
lim = cor[..., 1] * 1.06 + 10; bei = cv2.erode((al > .97).astype(np.uint8), np.ones((13, 13), np.uint8)) == 0
for c in (0, 2): cor[..., c] = np.where(bei, np.minimum(cor[..., c], lim), cor[..., c])
lb, n = nd.label(cv2.resize((al > .5).astype(np.uint8), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)); z = nd.sum(lb > 0, lb, range(1, n + 1)); bx = nd.find_objects(lb); g = sorted(np.argsort(-z)[:4], key=lambda i: bx[i][1].start)
L = []; r = np.random.default_rng(5)
for i in g:
    s = bx[i]; x0, x1, y0, y1 = s[1].start * 4 - 24, s[1].stop * 4 + 24, s[0].start * 4, s[0].stop * 4 + 24; x0 = max(x0, 0); c = cor[y0:y1, x0:x1].clip(0, 255); a = al[y0:y1, x0:x1].copy(); a[a < .04] = 0
    e = ALTO * DOBRO / (y1 - y0 - 24); p = np.dstack([c * a[..., None], a]); p = cv2.resize(p, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); h, w = p.shape[:2]; mx, mb = 60, 46; o = np.zeros((h + mb, w + 2 * mx, 4), np.float32); o[:h, mx:mx + w] = p; H, W = o.shape[:2]; Y = np.arange(H)[:, None]; A = o[..., 3]
    pe = h - 24 * e; sub = np.clip((pe - Y) / pe, 0, 1)
    o[..., :3] *= (1 - .74 * np.clip((sub - .42) / .50, 0, 1) ** 1.15)[..., None]; some = np.clip((1 - sub) / .26, 0, 1); some = some * some * (3 - 2 * some); o *= some[..., None]; A = o[..., 3]          # o alto escurece e some no teto
    o[..., :3] *= (1 - .22 * np.exp(-np.clip(pe - Y, 0, 999) / 30))[..., None]
    pes = ((A > .5) & (Y > pe - 120 * DOBRO)).astype(np.float32); q = np.zeros((H, W), np.float32)          # sombra: larga e fraca, curta e forte, só junto do pé
    for f_, k_, dy, dx in ((.50, 17, 9, 7), (.70, 6, 4, 2)): t = cv2.GaussianBlur(np.roll(np.roll(pes, dy, 0), dx, 1), (0, 0), k_) * f_; q = 1 - (1 - q) * (1 - t)
    q *= np.clip((Y - (pe - 105 * DOBRO)) / 60, 0, 1); n = A + q * (1 - A); c = (o[..., :3] + np.float32([16, 9, 11]) * (q * (1 - A))[..., None]) / np.maximum(n, 1e-3)[..., None]; o = np.dstack([c, n * 255]).clip(0, 255)
    ys, xs = np.where((A > .5) & (Y > pe - 60)); cx = int((xs.min() + xs.max()) / 2); me = max(cx, W - cx); t = np.zeros((H, me * 2, 4), np.float32); t[:, me - cx:me - cx + W] = o; L.append(t.astype(np.uint8)); print('coluna', len(L), t.shape, 'pé', round(pe), 'largura do pé', xs.max() - xs.min())
H = max(i.shape[0] for i in L) + 8; W = sum(i.shape[1] + 8 for i in L); o = np.zeros((H, W, 4), np.uint8); J = dict(_e=round(1 / DOBRO, 5)); x = 4
for k, i in enumerate(L): o[4:4 + i.shape[0], x:x + i.shape[1]] = i; J['coluna%d' % (k + 1)] = [x, 4, i.shape[1], i.shape[0]]; x += i.shape[1] + 8
sys.path.insert(0, 'tools'); import cor_rocha; o = cor_rocha.ardosia(o.astype(np.float32), 1.).clip(0, 255).round().astype(np.uint8)          # mesma ardósia das paredes (1/1); raízes e âmbar não mudam
j = nd.distance_transform_edt(o[..., 3] < 6, return_distances=False, return_indices=True); o[..., :3] = o[..., :3][tuple(j)]
cv2.imwrite('assets/cavernas/pecas_1g.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 92]); json.dump(J, open('data/gruta_pecas_1g.json', 'w')); print(J)
