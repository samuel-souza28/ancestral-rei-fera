#!/usr/bin/env python3
"""Moldes da muralha para redesenhar em tamanho real: cada trecho sai com as medidas e o ângulo exatos do jogo (as contas de reino_mapa.py),
em fundo magenta, 2576 x 1449. Também grava data de encaixe em tools/reino_nobre/moldes.json: px por px de mundo e canto de cada um."""
import cv2, json, os, sys, numpy as np
A = lambda n: cv2.imread(next(d + n + '.webp' for d in ('assets/reino/', 'tools/reino_nobre/pecas/') if os.path.exists(d + n + '.webp')), -1).astype(np.float32)
W, H = 2576, 1449; D = sys.argv[1]; INFO = {}; RX, RY = 7300, 5000
V = [(RX * np.cos((i + .5) * np.pi / 8), RY * np.sin((i + .5) * np.pi / 8)) for i in range(4)]
def tela(ops, x0, x1, y0, y1, corta=False):
    """ops: [(peça, x-eixo, y-eixo, origem)] em mundo; a janela [x0,x1]x[y0,y1] fica no meio da folha. corta: pontas em linha reta"""
    k = min(W * .93 / (x1 - x0), H * .93 / (y1 - y0)); ox = (W - k * (x1 - x0)) / 2 - k * x0; oy = (H - k * (y1 - y0)) / 2 - k * y0; im = np.zeros((H, W, 4), np.float32)
    for n, ex, ey, o in ops:
        q = A(n) if isinstance(n, str) else n; q = q.copy(); q[..., :3] *= q[..., 3:] / 255; s = np.hypot(*ex) * k
        if s < .8: f = max(s, .3); q = cv2.resize(q, None, fx=f, fy=f, interpolation=cv2.INTER_AREA); ex = np.float32(ex) / f; ey = np.float32(ey) / f
        z = cv2.warpAffine(q, np.float32([[ex[0] * k, ey[0] * k, o[0] * k + ox], [ex[1] * k, ey[1] * k, o[1] * k + oy]]), (W, H), flags=cv2.INTER_CUBIC); z = np.clip(z, 0, 255); im = z + im * (1 - z[..., 3:] / 255)
    if corta: a, b = int(round(ox + k * x0)), int(round(ox + k * x1)); im[:, :a] = 0; im[:, b:] = 0
    return im, k, ox, oy
def grava(n, r):
    im, k, ox, oy = r; m = im[..., 3:] / 255; o = im[..., :3] + np.float32([255, 0, 255]) * (1 - m); f = '%s/molde-muralha-%s.png' % (D, n); cv2.imwrite(f, np.clip(np.rint(o), 0, 255).astype(np.uint8)); INFO[n] = [round(float(v), 4) for v in (k, ox, oy)]; print(n, '%.2f px por px de mundo' % k)
def frente(n, x, y, e=.5): q = A(n); h, w = q.shape[:2]; return (q, (e, 0), (0, e), (x - w * e / 2, y - h * e))
LR = A('muralha_reta').shape[1] / 2 - 1; S = lambda n: [v / 2 for v in A(n).shape[1::-1]]
w, h = S('muralha_portao'); grava('1-portao', tela([frente('muralha_portao', 0, 0)], -w / 2, w / 2, -h, 0))
w, h = S('muralha_torre'); grava('2-torre', tela([frente('muralha_torre', 0, 0)], -w / 2, w / 2, -h, 0))
hr = S('muralha_reta')[1]
def reta(b, l, n): q = A('muralha_reta'); kx = l / LR; return [(q, (.5 * kx * 1.006, .5 * b * kx * 1.006), (0, .5), (i * l - 1, b * (i * l - 1) - hr)) for i in range(n)]
grava('3-reta', tela(reta(0, LR, 2), 0, 2 * LR, -hr, 0, True))
def lado(i): a, b = V[i], V[i + 1]; return abs(b[0] - a[0]), abs(b[1] - a[1])
dx, dy = lado(2); n = round(dx / LR); l = dx / n; b = -dy / dx; grava('4-inclinada-16', tela(reta(b, l, 2), 0, 2 * l, -hr + b * 2 * l, 0, True))
for i, nome in ((1, '5-diagonal-34'), (0, '6-diagonal-59')):
    dx, dy = lado(i); n = round(np.hypot(dx, dy) / 262); vx, vy = dx / n, -dy / n; q = A('muralha_diagonal_meio'); hh = q.shape[0]; kx = vx / 186; c = (206 + vy) / 186; ops = []
    for k in range(5, -3, -1): ex = (.5 * kx, .5 * c); ey = (0, .5); ops.append((q, ex, ey, (k * vx - ex[0] * 58, k * vy - ex[1] * 58 - .5 * hh)))
    x0 = vx * .9; x1 = x0 + 2 * vx; base = lambda x: x * vy / vx; 
    r = tela(ops, x0, x1, base(x1) - 700, base(x0) + 400, True); ys = np.where((r[0][..., 3] > 128).any(1))[0]; grava(nome, tela(ops, x0, x1, (ys[0] - r[3]) / r[1], (ys[-1] - r[3]) / r[1], True))
q = A('norte_meio')[8:-8]; w, h = S('norte_porta'); hq = q.shape[0] / 2; grava('7-norte', tela([(q, (.5, 0), (0, .5), (-330, -hq)), frente('norte_porta', 60, 0)], -340, 60 + w / 2, -h, 0))
json.dump(INFO, open('tools/reino_nobre/moldes.json', 'w'), indent=0)
