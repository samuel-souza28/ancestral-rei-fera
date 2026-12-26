#!/usr/bin/env python3
"""Arte dos prédios (predio_NN.jpg, do Samuel em cima dos guias) -> assets/reino/<prédio>.webp, 2 px por px de mundo (castelo 1,3), e /tmp/vidro/<prédio>.png (vidros e fogos do modelo, para a luz).
uso: reino_predios_arte.py <pasta dos guias> [NN ...]   (depois de reino_predios.py, que grava predios.json e /tmp/marca_pNN.png)"""
import cv2, json, os, sys, numpy as np
G = sys.argv[1]; SO = sys.argv[2:]; sys.path.insert(0, 'tools'); sys.path.insert(0, '/home/claude/sr')
from arte_reino_pecas import recorte
from reino_encaixa import alvo
from reino_predios import RGB
from sr import sessao, x4
ENC = json.load(open('tools/reino_nobre/predios.json')); J = 'data/reino_pecas.json'; T = json.load(open(J)); S = None; O = 'assets/reino/'; os.makedirs('/tmp/vidro', exist_ok=True)
FAT = {'08': .84, '11': .95, '12': .88, '13': .95, '16': .82, '17': .86}      # iguala a altura das portas entre as folhas (perto de 1,3 Jin)
for arq in sorted({v['folha'] for v in ENC.values()}):
    nn = arq[:2]
    if SO and nn not in SO: continue
    a = cv2.imread('tools/reino_nobre/predio_%s.jpg' % nn); g = cv2.imread('%s/guia-%s.png' % (G, arq)); H, W = g.shape[:2]; k = 1300 / max(H, W); w, h = int(W * k), int(H * k)
    p, q = alvo(cv2.resize(g, (w, h), interpolation=cv2.INTER_AREA)), alvo(cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)); M = np.eye(2, 3, dtype=np.float32)
    for s in (15, 9, 5): c, M = cv2.findTransformECC(p, q, M, cv2.MOTION_AFFINE, (3, 300, 1e-7), None, s)
    so = '/tmp/sr_predio_%s.png' % nn
    if not os.path.exists(so): S = S or sessao('/home/claude/sr/realesr-animevideov3.pth'); cv2.imwrite(so, np.clip(np.rint(x4(S, a, t=378)), 0, 255).astype(np.uint8) if max(a.shape) < 2000 else a)
    b = cv2.imread(so); C, al = recorte(b, 'predio'); P = np.dstack([C * al[..., None], al * 255]).astype(np.float32); bh, bw = b.shape[:2]; mk = cv2.imread('/tmp/marca_p%s.png' % nn, 0)
    _, lab = cv2.distanceTransformWithLabels((mk == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); vals = np.zeros(lab.max() + 1, np.uint8); vals[lab[mk > 0]] = mk[mk > 0]; mk = vals[lab]
    M0 = M.copy(); print(nn, a.shape, 'cc %.3f' % c, M.round(4).tolist(), flush=True)
    for n, e in ENC.items():
        if e['folha'] != arq: continue
        # alinhamento próprio de cada prédio; na saída vale a proporção da arte (o Gemini fez as casas mais altas), com a largura do modelo
        x0, x1, y0, y1 = e['caixa']; r_ = lambda v, l: int(np.clip(v, 0, l)); X0, X1, Y0, Y1 = r_((e['x'] + e['k'] * x0) * k - 14, w), r_((e['x'] + e['k'] * x1) * k + 14, w), r_((e['y'] + e['k'] * y0) * k - 14, h), r_((e['y'] + e['k'] * y1) * k + 14, h); M = M0.copy(); M[:, 2] = M0[:, :2] @ (X0, Y0) + M0[:, 2]
        try:
            for s in (9, 5): c, M = cv2.findTransformECC(p[Y0:Y1, X0:X1], q, M, cv2.MOTION_AFFINE, (3, 200, 1e-7), None, s)
        except cv2.error: print('ECC', n)
        M[:, 2] -= M[:, :2] @ np.float32((X0, Y0)); rr = float(M[0, 0] / M[1, 1])
        fa = FAT.get(nn, 1.); z = (1.3 if n.startswith('castelo') else 2.) * fa; y0, y1 = y0 / rr - 40, y1 / rr + 14; x0 -= 12; x1 += 12; tw, th = int(round((x1 - x0) * z)), int(round((y1 - y0) * z)); yy, xx = np.mgrid[0:th, 0:tw].astype(np.float32)
        gx = e['x'] + e['k'] * (x0 + xx / z); gy = e['y'] + e['k'] * (y0 + yy / z) * rr; u, v = gx * k, gy * k; ax = (M[0, 0] * u + M[0, 1] * v + M[0, 2]) * bw / w; ay = (M[1, 0] * u + M[1, 1] * v + M[1, 2]) * bh / h; r = bw / w * k * e['k'] * float(M[0, 0]) / z
        Q = cv2.GaussianBlur(P, (0, 0), .32 * r) if r > 1.3 else P; o = cv2.remap(Q, ax, ay, cv2.INTER_CUBIC, borderMode=cv2.BORDER_CONSTANT); m = (cv2.remap(mk, gx, gy, cv2.INTER_NEAREST, borderMode=cv2.BORDER_REPLICATE) == e['marca']).astype(np.uint8); o *= m[..., None]; o = np.clip(o, 0, 255)
        nl, lb, st, _ = cv2.connectedComponentsWithStats((o[..., 3] > 60).astype(np.uint8), connectivity=8); ok = np.zeros(nl, np.float32); ok[1:] = st[1:, 4] > 400; o *= cv2.dilate(ok[lb], np.ones((3, 3)))[..., None]      # sujeira solta
        A = o[..., 3:]; c3 = np.where(A > 1, o[..., :3] * 255 / np.maximum(A, 1), 0); o = np.clip(np.rint(np.dstack([c3, A])), 0, 255).astype(np.uint8); ys = np.where((o[..., 3] > 40).any(1))[0]; xs = np.where((o[..., 3] > 40).any(0))[0]
        # o centro do modelo fica no meio da largura e o pé (Y = 0 do modelo) em 'pe': corta simétrico
        cx = -x0 * z; mw = int(np.ceil(max(cx - xs[0], xs[-1] + 1 - cx))) + 3; o = cv2.copyMakeBorder(o, 0, 0, 200, 200, cv2.BORDER_CONSTANT)[max(0, ys[0] - 3):ys[-1] + 4, int(cx) + 200 - mw:int(cx) + 200 + mw]
        gg = cv2.remap(g, gx, gy, cv2.INTER_LINEAR).astype(np.float32); perto = lambda cor, t: (np.abs(gg - RGB[cor]).max(2) < t); vi = np.zeros((th, tw), np.uint8); vi[perto('vidro', 16) & (m > 0)] = 1; vi[perto('fogo', 18) & (m > 0)] = 2; vi[perto('porta', 12) & (m > 0)] = 3; vi[perto('escuro', 7) & (m > 0)] = 4; vi[(perto('azul', 12) | perto('vermelho', 12) | perto('ouro', 12)) & (m > 0)] = 5; vi[perto('fresta', 6) & (m > 0)] = 6; vi = cv2.copyMakeBorder(vi, 0, 0, 200, 200, cv2.BORDER_CONSTANT)[max(0, ys[0] - 3):ys[-1] + 4, int(cx) + 200 - mw:int(cx) + 200 + mw]
        cv2.imwrite('/tmp/vidro/%s.png' % n, vi); cv2.imwrite(O + n + '.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 92]); T[n] = [o.shape[1], o.shape[0]]; T.setdefault('_pe', {}); T['_pe'][n] = round(((ys[-1] + 1) / z + y0) * fa, 1); print('  ', n, T[n], 'cc %.3f escala %.3f altura/largura %.3f' % (c, M[0, 0], 1 / rr), 'pé', T['_pe'][n], 'vidros', cv2.connectedComponents((vi == 1).astype(np.uint8))[0] - 1, 'fogos', cv2.connectedComponents((vi == 2).astype(np.uint8))[0] - 1)
json.dump(T.pop('_pe', {}), open('tools/reino_nobre/predios_pe.json', 'w')) ; json.dump(T, open(J, 'w'), indent=0, sort_keys=True)
