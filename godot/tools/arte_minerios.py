"""Minérios das cavernas (1/1): folha 1 (no chão) e folha 2 (pedaços para guardar). Uso: arte_minerios.py SAIDA"""
import cv2, json, sys, numpy as np
from scipy import ndimage as nd
D = '/home/claude/pequebites/minerios/'; S = sys.argv[1] if len(sys.argv) > 1 else '.'
K = ['pedra', 'carvao', 'cobre', 'ferro', 'prata', 'ouro', 'ambar', 'gelo', 'fogo', 'estelar']
def mag(G):
    """tira o magenta e o que ele tingiu na borda"""
    G = G.astype(np.float32); b, g, r = G[..., 0], G[..., 1], G[..., 2]; m = np.minimum(b, r) - g; a = 1 - np.clip((m - 26) / (205 - 26), 0, 1); a = np.where(a > .96, 1, a); fundo = np.float32([255, 0, 255])
    c = (G - fundo * (1 - a[..., None])) / np.maximum(a[..., None], .12); s = np.maximum(np.minimum(c[..., 0], c[..., 2]) - c[..., 1] - 6, 0); bo = nd.binary_dilation(a < .5, iterations=3); c[..., 0] -= s * bo; c[..., 2] -= s * bo
    d = nd.distance_transform_edt(a > .5); dentro = d > 3.2; i = nd.distance_transform_edt(~dentro, return_distances=False, return_indices=True); v = c[i[0], i[1]]; w = np.clip((3.6 - d) / 1.6, 0, 1)[..., None]; c = c * (1 - w) + v * np.float32([.40, .38, .42]) * w          # o contorno: a cor de dentro, escura, sem o tom do fundo
    return np.dstack([c.clip(0, 255), a * 255])
def sangra(p):
    m = p[..., 3] > 150; i = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); q = p.copy(); fora = p[..., 3] < 150; q[fora, :3] = p[i[0], i[1]][fora][:, :3]; return q
def corta(I, n):
    H, W = I.shape[:2]; I = cv2.copyMakeBorder(I, 8, 8, 8, 8, cv2.BORDER_CONSTANT, value=(255, 0, 255)); xc = 8 + int((152 + 260 * (n % 5)) * W / 1344); m_ = int(131 * W / 1344); c = mag(I[8 + (n // 5) * H // 2:8 + (n // 5 + 1) * H // 2, max(0, xc - m_):xc + m_]); l, q = nd.label(nd.binary_dilation(c[..., 3] > 90, iterations=5)); z = nd.sum(c[..., 3] > 90, l, range(1, q + 1)); c[..., 3] *= np.isin(l, [i + 1 for i in range(q) if z[i] > 60]); c[c[..., 3] < 14] = 0
    ys, xs = np.where(c[..., 3] > 40); return sangra(c)[max(0, ys.min() - 2):ys.max() + 3, max(0, xs.min() - 2):xs.max() + 3]
def red(p, e):
    q = p.copy(); q[..., :3] *= q[..., 3:] / 255; q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC).clip(0, 255); q[..., :3] /= np.maximum(q[..., 3:] / 255, .02); return sangra(q.clip(0, 255))
A, B = cv2.imread(D + 'chao.jpg'), cv2.imread(D + 'pedacos.jpg'); L = [corta(A, i) for i in range(10)]; W = max(p.shape[1] for p in L); J = {}; x = y = alt = 0; T = np.zeros((900, 1240, 4), np.float32)
for k, p in zip(K, L):
    p = red(p, 1.0); h, w = p.shape[:2]
    if x + w > 1240: x, y, alt = 0, y + alt + 4, 0
    T[y:y + h, x:x + w] = p; J[k] = [x, y, w, h]; x += w + 4; alt = max(alt, h)
T = T[:y + alt]; cv2.imwrite(S + '/minerios.webp', T.astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95]); o = []
for i, k in enumerate(K):
    p = corta(B, i); s = max(p.shape[:2]) + 6; q = np.zeros((s, s, 4), np.float32); a, b = (s - p.shape[0]) // 2, (s - p.shape[1]) // 2; q[a:a + p.shape[0], b:b + p.shape[1]] = p; q = red(q, 128 / s); cv2.imwrite(S + '/it_mn_%s.png' % k, q.astype(np.uint8)); o.append(q)
json.dump(J, open(S + '/minerios.json', 'w')); print(T.shape, J)
v = lambda p, f: p[..., :3] * p[..., 3:] / 255 + np.float32(f) * (1 - p[..., 3:] / 255)
Z = v(T, [44, 46, 52]); P = np.hstack([v(q, [24, 30, 28]) for q in o]); P = cv2.resize(P, (Z.shape[1], int(P.shape[0] * Z.shape[1] / P.shape[1]))); cv2.imwrite('/tmp/zz.jpg', cv2.resize(np.vstack([Z, P]), None, fx=1.4, fy=1.4))
