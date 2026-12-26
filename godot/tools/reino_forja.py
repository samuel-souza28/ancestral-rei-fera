#!/usr/bin/env python3
"""Fogo vivo da forja: tira a chama pintada (ficam a boca da fornalha e as brasas) e grava 24 quadros de chama simulada, em volta fechada.
rodar depois de reino_predios_arte.py e antes de reino_luz.py. saída: oficinas_ferreiro_frente.webp sem a chama e assets/reino/forja_fogo.webp (8 x 3 quadros)"""
import cv2, os, shutil, sys, numpy as np
sys.path.insert(0, 'tools'); import fogo_real as F
A = 'assets/reino/oficinas_ferreiro_frente.webp'; orig = '/tmp/ferreiro_pintado.webp'
if '--de-novo' in sys.argv or not os.path.exists(orig): shutil.copy(A, orig)
q = cv2.imread(orig, -1); X0, Y0, X1, Y1 = 424, 1076, 566, 1172; c = q[Y0:Y1, X0:X1, :3].astype(np.float32); h, w = c.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
b, g, r = cv2.split(c); carvao = ((r < 158) & (yy > 47) & (np.abs(xx - 72) < 64) & (yy < 90)).astype(np.float32); carvao = cv2.GaussianBlur(cv2.morphologyEx(carvao, cv2.MORPH_CLOSE, np.ones((3, 3))), (0, 0), .7)
# fundo da boca: a parede lisa de cima escorre para baixo, com o clarão do fogo; some aos poucos nas beiradas, sem quadrado
mm = np.clip(1.25 - np.maximum(np.abs(xx - 72) / 58, np.abs(yy - 38) / 34) ** 3, 0, 1); mm = cv2.GaussianBlur(mm, (0, 0), 3) * (1 - np.clip((yy - 58) / 12, 0, 1)); bri = np.exp(-(((xx - 72) / 50) ** 2 + ((yy - 66) / 44) ** 2))
fundo = np.float32([24, 44, 74])[None, None] * np.ones((h, w, 1), np.float32) * .75 + np.float32([16, 72, 150]) * bri[..., None]
novo = c * (1 - mm[..., None]) + fundo * mm[..., None]; ap = (np.clip((yy - 44) / 8, 0, 1) * np.clip((r - 200) / 50, 0, 1) * (1 - np.clip((yy - 74) / 8, 0, 1)))[..., None]; novo = novo * (1 - .35 * ap)
o = q.copy(); o[Y0:Y1, X0:X1, :3] = np.clip(novo, 0, 255); cv2.imwrite(A, o, [cv2.IMWRITE_WEBP_QUALITY, 93])
# ---------------------------------------------------------------- chama: partículas quentes com turbulência, nascendo nas brasas
N, EX = 24, 10; W, H = 160, 128; e = 2; rs = np.random.RandomState(4); T1, T2 = F.Turb(256, 8, 3), F.Turb(256, 3, 7); P = np.zeros((0, 6), np.float32); dt = 1 / 15 / 4; Q = []; t = 0.; G = F.G
fontes = np.float32([(80, 1., 1.42), (62, .8, 1.08), (99, .8, 1.10), (42, .5, .72), (119, .5, .72), (71, .7, 1.22), (90, .7, 1.22), (52, .5, .9), (109, .5, .9)])
for k in range(60 + N + EX):
    for _ in range(4):
        t += dt; n = 330; i = rs.choice(len(fontes), n, p=fontes[:, 1] / fontes[:, 1].sum()); fo = fontes[i]; sop = 1 + .22 * np.sin(t * 5.3 + fo[:, 0]) + .14 * np.sin(t * 11.9 + fo[:, 0] * .7)
        P = np.vstack([P, np.column_stack([fo[:, 0] + rs.randn(n) * 6.5, 108 - rs.rand(n) * 9, rs.randn(n) * 9, -rs.uniform(30, 75, n) * sop, np.zeros(n), rs.gamma(5, .085, n) * fo[:, 2] * sop + .10]).astype(np.float32)])
        a, b_ = T1(P[:, 0], P[:, 1] + t * 60, .55, t * .5), T2(P[:, 0], P[:, 1] + t * 95, .5, t * .8); kk = P[:, 4] / P[:, 5]; P[:, 2] += (a[0] * 330 + b_[0] * 200 - (P[:, 0] - 80) * 3.4 * (.3 + kk)) * dt; P[:, 3] += (a[1] * 150 + b_[1] * 110 - 235) * dt; P[:, 2:4] *= np.exp(-1.5 * dt); P[:, 0] += P[:, 2] * dt; P[:, 1] += P[:, 3] * dt; P[:, 4] += dt; P = P[P[:, 4] < P[:, 5]]
    kk = P[:, 4] / P[:, 5]; D = np.zeros((H * e, W * e), np.float32); C = D.copy(); wt = (1 - kk) ** .6; te = 1.02 - .74 * kk ** 1.15 - np.abs(P[:, 0] - 80) * .0035
    for m in (0, .5, 1.):
        x, y = (P[:, 0] - P[:, 2] * dt * 3 * m) * e, (P[:, 1] - P[:, 3] * dt * 3 * m) * e; ok = (x > 1) & (y > 1) & (x < W * e - 2) & (y < H * e - 2); j = y[ok].astype(int) * W * e + x[ok].astype(int); D += np.bincount(j, wt[ok], D.size).reshape(D.shape).astype(np.float32); C += np.bincount(j, (wt * te)[ok], D.size).reshape(D.shape).astype(np.float32)
    d1, d2, d3 = G(D, 2.0), G(D, 4.), G(D, 9.); T = G(C, 2.4) / np.maximum(G(D, 2.4), 1e-3); d = .5 * d1 + .35 * d2 + .15 * d3; a = 1 - np.exp(-d * 1.5); v = np.clip(T * (.40 + .62 * a) * (.80 + .20 * np.clip(d1 / np.maximum(d3, .04), 0, 2)), 0, 1.02); al = F.s_(.20, .40, v * a ** .35); v = v * .78 + .22 * np.round(v * 5) / 5      # degraus leves de cor, como na pintura
    if k >= 60: rgb = F.cor(np.clip(v * 1.02, 0, .97)); Q.append(cv2.resize(np.dstack([rgb[..., ::-1] * al[..., None], al * 255]).astype(np.float32), (W, H), interpolation=cv2.INTER_AREA))
Q = [Q[i] * (i / EX) + Q[i + N] * (1 - i / EX) if i < EX else Q[i] for i in range(N)]; fo = np.zeros((3 * H, 8 * W, 4), np.float32); topo = np.clip((np.arange(H) - 34) / 14, 0, 1)[:, None, None]; cv_ = np.zeros((H, W), np.float32); cv_[32:, 8:8 + 142] = carvao[:96]; topo = topo * (1 - .80 * cv_ * np.clip((np.arange(H)[:, None] - 78) / 10, 0, 1))[..., None]      # as brasas ficam na frente da chama; não passa da boca da fornalha
for i, z in enumerate(Q): fo[i // 8 * H:(i // 8 + 1) * H, i % 8 * W:(i % 8 + 1) * W] = z * topo
al = fo[..., 3:]; cv2.imwrite('assets/reino/forja_fogo.webp', np.clip(np.dstack([np.where(al > 1, fo[..., :3] * 255 / np.maximum(al, 1), 0), al]), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
# amostra: quadro W x H centrado no meio da fornalha, com as brasas em y = 112
fx, fy = X0 + 72 - 80, Y0 + 80 - 112; print('canto do quadro na arte', fx, fy); L = []
for i in (0, 5, 11, 17): z = o[1040:1240, 380:610, :3].astype(np.float32); s = z[fy - 1040:fy - 1040 + H, fx - 380:fx - 380 + W]; s[:] = Q[i][..., :3] * topo + s * (1 - Q[i][..., 3:] * topo / 255); L.append(z)
L = [q[1040:1240, 380:610, :3].astype(np.float32)] + L; cv2.imwrite('/tmp/mz/fj.png', cv2.resize(np.hstack(L), None, fx=1.9, fy=1.9, interpolation=cv2.INTER_CUBIC))
