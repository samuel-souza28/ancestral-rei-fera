#!/usr/bin/env python3
"""Rua e estrada do Reino Nobre sem emenda e sem desenho que se repete à vista.
A folha da rua é um quadro de 512 repetido; aqui as fileiras de pedra são embaralhadas e deslocadas."""
import cv2, numpy as np
R = np.random.default_rng(7); D = 'tools/reino_nobre/'
I = cv2.imread(D + 'tex_rua.jpg').astype(np.float32)
P = I[256:768, 256:768].copy(); n = 20                     # um período, com a volta costurada
X = I[:, 256:768]
for k in range(n):
    t = .5 * (1 - k / n); P[k] = X[256 + k] * (1 - t) + X[768 + k] * t; P[-1 - k] = X[767 - k] * (1 - t) + X[255 - k] * t
Q = P.copy()
for k in range(n):
    t = .5 * (1 - k / n); Q[:, k] = P[:, k] * (1 - t) + P[:, -1 - k] * t; Q[:, -1 - k] = P[:, -1 - k] * (1 - t) + P[:, k] * t
P = Q; g = P.mean(2); L = g.mean(1); L = np.convolve(np.r_[L[-4:], L, L[:4]], np.ones(5) / 5, 'same')[4:-4]
c = []
for y in np.argsort(L):                                      # as juntas de massa entre as fileiras
    if all(min(abs(y - q), 512 - abs(y - q)) > 55 for q in c) and L[y] < L.mean() - 12: c.append(int(y))
c.sort(); print('juntas', c, [int(L[y]) for y in c]); alt = [(c[(i + 1) % len(c)] - y) % 512 for i, y in enumerate(c)]
F = 5; W = 1536; linhas = []; ult = -1
ordem = []
while len(ordem) < 3 * len(c):
    b = list(R.permutation(len(c)))
    if ordem and b[0] == ordem[-1]: continue
    ordem += b
H = sum(alt[i] for i in ordem); O = np.zeros((H, W, 3), np.float32); K = np.zeros((H, 1, 1), np.float32); y = 0
for i in ordem:
    h = alt[i]; f = np.take(P, np.arange(c[i] - F, c[i] + h + F), axis=0, mode='wrap'); f = np.tile(np.roll(f, int(R.integers(512)), 1), (1, W // 512, 1))
    if R.random() < .5: f = f[:, ::-1]
    f = f * (1 + R.uniform(-.03, .03)); w = np.minimum(1, (np.minimum(np.arange(h + 2 * F), np.arange(h + 2 * F)[::-1]) + .5) / (2 * F)).astype(np.float32)[:, None, None]
    ys = np.arange(y - F, y + h + F) % H; O[ys] += f * w; K[ys] += w; y += h
O /= K
# a folha guarda o calçamento em planta; quem vê (reino_rua.gdshader e gerar_reino_colina.py) gira 45 graus, achata e dá espessura
O = cv2.resize(O, (1440, 1440), interpolation=cv2.INTER_AREA); cv2.imwrite('assets/reino/rua.webp', np.clip(O, 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
T = cv2.imread(D + 'tex_terra.jpg').astype(np.float32); s = 1024; n = 96
def costura(T):
    M = T[:, n:].copy(); t = np.linspace(0, 1, n, dtype=np.float32)[None, :, None]; M[:, -n:] = T[:, -n:] * (1 - t) + T[:, :n] * t; return M
T = costura(T); T = costura(T.transpose(1, 0, 2)).transpose(1, 0, 2)
cv2.imwrite('assets/reino/terra.webp', cv2.resize(T, (1024, 640), interpolation=cv2.INTER_AREA).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
