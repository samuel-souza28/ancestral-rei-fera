#!/usr/bin/env python3
"""Conserto (30/12): os blocos do 2o andar saíram com um véu escuro no meio dos riachos (gruta_agua.beirada media a distância ao contrário). Aqui a sombra fica só rente à pedra.
O gerador já está certo; isto evita pintar os 281 blocos de novo. uso: gruta_veu.py PASTA_DOS_BLOCOS_ORIGINAIS"""
import cv2, glob, json, re, sys, numpy as np
sys.path.insert(0, 'tools'); import gruta_agua as GA
D = json.load(open('data/gruta_2.json')); B = 512; n = 0
M = np.zeros((D['h'], D['w']), np.uint8)
for r in D['rios']:
    q = np.float64(r['p']).reshape(-1, 2); cv2.fillPoly(M, [np.int32(GA.tira(q, np.float64(r['l']) + 1))], 1)
F = np.zeros((D['h'], D['w']), np.uint8)          # fecho velho da margem, que sobrava dentro da água perto da lagoa
for r in json.load(open('data/gruta_rios_2.json')):
    q, l = np.float64(r['p']).reshape(-1, 2), np.float64(r['l']) - 1; t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; g = np.stack([-t[:, 1], t[:, 0]], 1)
    for z in (0, 1):
        if r['b'][z] >= 0: n_ = int(r['q'][z] / 7) + 8; k = slice(0, n_) if z == 0 else slice(-n_, None); cv2.fillPoly(F, [np.int32(np.concatenate([q[k] + g[k] * l[k, None], (q[k] - g[k] * l[k, None])[::-1]]))], 1)
LM = np.ones((D['h'], D['w']), np.uint8); [cv2.fillPoly(LM, [np.int32(np.float64(l).reshape(-1, 2))], 0) for l in D['lagoas']]; LD = np.clip(cv2.distanceTransform(LM, cv2.DIST_L2, 5) / 46, 0, 1) ** 1.3          # perto da lagoa a sombra some aos poucos: sem linha na borda
for f in glob.glob(sys.argv[1] + '/b_*_*.webp'):
    x, y = map(int, re.findall(r'b_(\d+)_(\d+)', f)[0]); m = M[y:y + B, x:x + B]
    fe = F[y:y + B, x:x + B] > 0
    if not m.any() and not fe.any(): continue
    a = cv2.imread(f, -1); al = a[..., 3].astype(np.float32) / 255; veu = (m > 0) & (al > .3) & (al < .85) & (a[..., :3].max(-1) < 42)
    d = cv2.distanceTransform(((m > 0) & (al < .85)).astype(np.uint8), cv2.DIST_L2, 5); a[..., 3] = np.where(veu, np.minimum(al, .55 * np.exp(-d / 7)) * LD[y:y + B, x:x + B] * 255, a[..., 3]); a[..., :3][veu] = (14, 9, 7); a[..., 3] = np.where(fe & ((al > .85) | ~veu), 0, a[..., 3]); cv2.imwrite('assets/cavernas/a2/' + f.split('/')[-1], a, [cv2.IMWRITE_WEBP_QUALITY, 95]); n += 1
print(n, 'blocos')
