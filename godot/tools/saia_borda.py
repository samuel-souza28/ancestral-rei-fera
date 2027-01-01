#!/usr/bin/env python3
"""Dá espessura de laje às pedras de borda de um andar inteiro (Samuel, 31/12), por cima dos blocos já pintados. uso: saia_borda.py N
Parte sempre dos blocos sem espessura guardados em /home/claude/gruta_base/aN (cópia do que o gerar_gruta.py e o cantos_mirante.py pintaram)."""
import sys, os, glob, pickle, shutil
import cv2, numpy as np
sys.path.insert(0, 'tools'); N = sys.argv[1]; BASE = '/home/claude/gruta_base/a' + N; sys.argv = ['gerar_gruta.py', N]; BL = 512; M = 64
import gruta_rocha as GR
PED, F_, LAT, H_, SEM_ = pickle.load(open('/home/claude/gruta_base/par_%s.pkl' % N, 'rb'))
S = GR.Ardosia.__new__(GR.Ardosia); S.PED, S.F, S.LAT, S.H, S.sem = PED, F_.astype(np.float32), LAT, H_, SEM_; S.pxy = np.array([b[14] for b in PED])
if not os.path.isdir(BASE): shutil.copytree('assets/cavernas/a' + N, BASE, ignore=shutil.ignore_patterns('*.import'))
L = {tuple(int(v) for v in os.path.basename(f)[2:-5].split('_')): f for f in glob.glob(BASE + '/b_*.webp')}; w, h = max(k[0] for k in L) + BL, max(k[1] for k in L) + BL
T = np.zeros((h + 2 * M, w + 2 * M, 4), np.uint8); import json; liso = {tuple(b) for b in json.load(open('data/gruta_%s.json' % N)).get('liso', [])}
T[:] = (8, 5, 5, 255)
for x, y in liso: T[y + M:y + M + BL, x + M:x + M + BL] = 0
for (x, y), f in L.items():
    b = cv2.imread(f, -1); T[y + M:y + M + BL, x + M:x + M + BL] = b if b.shape[2] == 4 else np.dstack([b, np.full((BL, BL), 255, np.uint8)])
n = 0
for (x, y), f in sorted(L.items()):
    b = T[y:y + BL + 2 * M, x:x + BL + 2 * M].astype(np.float32); C, A = S.saia(b[..., 2::-1].copy(), b[..., 3] / 255, x - M, y - M); o = np.dstack([C[..., ::-1], A * 255]).clip(0, 255).round().astype(np.uint8)[M:-M, M:-M]
    cv2.imwrite('assets/cavernas/a%s/b_%d_%d.webp' % (N, x, y), o, [cv2.IMWRITE_WEBP_QUALITY, 90]); n += 1
    if n % 40 == 0: print(n, 'de', len(L), flush=True)
print('ANDAR', N, 'pronto', n)
