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
def geada(o):
    """Salões de Cristal: o musgo e o capim viram geada, a pedra esfria um tom"""
    c = o[..., :3].clip(0, 255).astype(np.uint8); H = cv2.cvtColor(c, cv2.COLOR_BGR2HSV).astype(np.float32); l = c.max(2).astype(np.float32) / 255; u = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    g = (u(24, 32, H[..., 0]) * (1 - u(84, 94, H[..., 0])) * u(40, 80, H[..., 1]))[..., None]; fr = np.dstack([np.minimum(255, 70 + 330 * l), np.minimum(255, 44 + 330 * l), np.minimum(250, 12 + 300 * l)]) * np.clip(l * 2.2, .18, 1)[..., None]
    q = o[..., :3] * np.float32([1.13, 1.02, .86]); return np.dstack([q * (1 - g) + fr * g, o[..., 3]])
n = 0
for (x, y), f in sorted(L.items()):
    b = T[y:y + BL + 2 * M, x:x + BL + 2 * M].astype(np.float32); C, A = S.saia(b[..., 2::-1].copy(), b[..., 3] / 255, x - M, y - M); o = np.dstack([C[..., ::-1], A * 255]); o = (geada(o) if N == '5' else o).clip(0, 255).round().astype(np.uint8)[M:-M, M:-M]
    cv2.imwrite('assets/cavernas/a%s/b_%d_%d.webp' % (N, x, y), o, [cv2.IMWRITE_WEBP_QUALITY, 90]); n += 1
    if n % 40 == 0: print(n, 'de', len(L), flush=True)
print('ANDAR', N, 'pronto', n)
