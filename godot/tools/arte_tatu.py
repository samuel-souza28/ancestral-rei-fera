#!/usr/bin/env python3
"""Tatu das cavernas (7 folhas do Samuel: rugindo, andando, se fechando, levando golpe/caindo, bola, garrada, golpe duplo). Na 4a linha ele olha para NO.
Saída assets/mon/tatu_r0..r6.png (5 linhas: N NE L SE S; SO O NO são espelho no jogo) e a folha em data/mon_sheets.json"""
import cv2, json, sys, numpy as np
from scipy import ndimage as nd
C = 288; LIN = {4: (0, 0), 3: (1, 0), 2: (2, 0), 7: (3, 0), 0: (4, 0), 5: (1, 1), 6: (2, 1), 1: (3, 1)}; src = open('tools/arte_morcego.py').read(); exec(src[src.index('def chave'):src.index('for n, f in')])
for n, f in enumerate(('ruge', None, 'fecha', 'cai', 'bola', 'garra', 'golpe')):
    if f is None: continue          # a caminhada vem do vídeo, abaixo
    o = chave(cv2.imread('tools/grutas/tatu_%s.jpg' % f)); lb, k = nd.label(o[..., 3] > 60); sz = nd.sum(o[..., 3] > 60, lb, range(1, k + 1)); g = [i for i in range(k) if sz[i] > 900]; cm = nd.center_of_mass(o[..., 3] > 60, lb, range(1, k + 1)); assert len(g) == 20, (f, len(g))
    P = {(int(cm[i][0] // (864 / 5)), int(cm[i][1] // C)): i for i in g}; assert len(P) == 20; out = np.zeros((8 * C, 4 * C, 4), np.float32)
    for L, (r, esp) in LIN.items():
        for q in range(4):          # o desenho já vem alinhado na casa; os quadros não pulam
            m = nd.binary_dilation(lb == P[r, q] + 1, iterations=2)[..., None]; ys, xs = np.where(m[..., 0]); y0 = int(r * 864 / 5); x0 = q * C; t = np.zeros((C, C, 4), np.float32); a, b, c0, c1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; e = max(0, x0 - a); d = max(0, b - x0 - C)
            t[c0 - y0 + 57:c1 - y0 + 57, a + e - x0:b - d - x0] = (o[c0:c1, a + e:b - d] * m[c0:c1, a + e:b - d]); out[L * C:(L + 1) * C, q * C:(q + 1) * C] = t[:, ::-1] if esp else t
            if e + d: print(f, r, q, 'passou', e, d)
    s = out[:5 * C].clip(0, 255).round().astype(np.uint8); v = s[..., 3] > 8; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite('assets/mon/tatu_r%d.png' % n, s)
# caminhada: vídeo do Samuel (30/12, /home/claude/tatu_anda.mp4), ciclo de 27 quadros; cada vista é posta por cima da pose antiga (mesmo tamanho, lugar e cor)
sys.path.insert(0, '/home/claude/sr'); import sr; from scipy.signal import fftconvolve
def fundo(i): i = i.astype(np.float32); b = np.median(i[:30].reshape(-1, 3), 0); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; k = np.clip(m / (min(b[0], b[2]) - b[1]), 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - b), 0, 255)
def lab(o): return cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32)
s_ = sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); V = cv2.VideoCapture('/home/claude/tatu_anda.mp4'); Qd = range(115, 142, 3); out = np.zeros((5 * C, len(Qd) * C, 4), np.float32); velha = chave(cv2.imread('tools/grutas/tatu_anda.jpg')); E = .955; Pq = {}
for q, k in enumerate(Qd):
    V.set(cv2.CAP_PROP_POS_FRAMES, k); ok, i = V.read(); g = sr.x4(s_, i[270:490]); o = chave(fundo(cv2.resize(g, None, fx=E / 4, fy=E / 4, interpolation=cv2.INTER_AREA))); o[o[..., 3] < 14] = 0
    for L, xa, xb in ((4, 0, 238), (3, 231, 482), (2, 482, 782), (1, 782, 1052), (0, 1052, 1280)):
        t = o[:, int(xa * E):int(xb * E)].copy(); lb, n = nd.label(t[..., 3] > 60); z = nd.sum(t[..., 3] > 60, lb, range(1, n + 1)); m = nd.binary_dilation(lb == int(np.argmax(z)) + 1, iterations=2); t[~m] = 0; Pq[L, q] = t
for L in range(5):
    r, esp = LIN[L]; y0 = int(r * 864 / 5); v = np.zeros((C, C, 4), np.float32); p = velha[max(0, y0):y0 + 173, :C]; v[57:57 + len(p)] = p; v = v[:, ::-1] if esp else v; lv = lab(v)[v[..., 3] > 240]
    me = np.mean([Pq[L, q][..., 3] for q in range(len(Qd))], 0) / 255; c = fftconvolve(v[..., 3] / 255 - .3, me[::-1, ::-1]); dy, dx = np.unravel_index(c.argmax(), c.shape); dy -= me.shape[0] - 1; dx -= me.shape[1] - 1; ln = np.concatenate([lab(Pq[L, q])[Pq[L, q][..., 3] > 240] for q in range(len(Qd))])
    for q in range(len(Qd)):
        t = Pq[L, q]; l = (lab(t) - ln.mean(0)) * np.clip(lv.std(0) / ln.std(0), .85, 1.2) + lv.mean(0); t = np.dstack([cv2.cvtColor(l.clip(0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR).astype(np.float32), t[..., 3]]); ys, xs = np.where(t[..., 3] > 0); a, b, c0, c1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; a = max(a, -dx); b = min(b, C - dx)
        out[L * C + c0 + dy:L * C + c1 + dy, q * C + a + dx:q * C + b + dx] = t[c0:c1, a:b]
s = out.clip(0, 255).round().astype(np.uint8); v = s[..., 3] > 8; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite('assets/mon/tatu_r1.png', s)
A = lambda row, seq, fps: dict(row=row, n=len(seq), seq=seq, fps=fps)
D = json.load(open('data/mon_sheets.json')); D['tatu'] = dict(cell=C, esp=True, ground=218, cx=C // 2, anims=dict(Idle=A(1, [0], 4), Walk=A(1, list(range(9)), 7), Run=A(1, list(range(9)), 13), Roar=A(0, [0, 1, 2, 2, 2, 2, 1, 0], 8), Curl=A(2, [0, 1, 2, 3], 10), Open=A(2, [3, 2, 1, 0], 8), Dizzy=A(3, [2, 3, 3, 2], 4), Ball=A(4, [0, 1, 2, 3], 10), Claw=A(5, [0, 1, 1, 2, 2, 3], 10), Slam=A(6, [0, 1, 1, 1, 2, 2, 2, 3], 10), Hurt=A(3, [0, 1], 9), Fall=A(3, [0, 1, 2, 3, 3, 3, 3], 7))); json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':'))
