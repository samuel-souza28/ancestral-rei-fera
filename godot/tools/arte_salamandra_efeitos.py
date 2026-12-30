#!/usr/bin/env python3
"""Efeitos da Salamandra, desenhados por código no traço do jogo (três tons e contorno): saliva, poça, fumaça roxa, explosão e coluna d'água.
Saída assets/boss/salamandra/efeitos.webp e data/salamandra_efeitos.json: nome -> [x, y, w, h, quadros por linha]"""
import cv2, json, numpy as np
S = 4; liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def tela(w, h): return np.mgrid[0:h * S, 0:w * S][::-1].astype(np.float32) / S
def massa(w, h, bol, cores, traco, tr=2.2, luz=(-.5, -.8), faixas=(.30, .62), ordem=True):
    """bolas que se juntam numa nuvem: cada uma com tom claro em cima, meio e sombra; contorno em volta do conjunto"""
    X, Y = tela(w, h); C = np.zeros(X.shape + (3,), np.float32); A = np.zeros(X.shape, np.float32); fora = np.full(X.shape, 99., np.float32)
    for x, y, r, k in bol:
        if r <= .4: continue
        d = np.hypot(X - x, (Y - y) / k); fora = np.minimum(fora, d - r)
    for x, y, r, k in (sorted(bol, key=lambda q: q[1]) if ordem else bol):
        if r <= .4: continue
        d = np.hypot(X - x, (Y - y) / k); m = d < r; l = 1 - np.hypot(X - x - luz[0] * r * .55, (Y - y) / k - luz[1] * r * .55) / (1.7 * r); c = np.where((l > faixas[1])[..., None], cores[0], np.where((l > faixas[0])[..., None], cores[1], cores[2])); C = np.where(m[..., None], c, C); A[m] = 1
    b = (fora >= 0) & (fora < tr); C = np.where(b[..., None], traco, C); A[b] = 1; return C, A
def fecha(C, A): p = np.dstack([C * A[..., None], A]); p = cv2.resize(p, None, fx=1 / S, fy=1 / S, interpolation=cv2.INTER_AREA); return np.dstack([(p[..., :3] / np.maximum(p[..., 3:], 1e-3))[..., ::-1], p[..., 3] * 255]).clip(0, 255).round().astype(np.uint8)
c3 = lambda *q: [np.float32(v) for v in q]
VD = c3((226, 255, 128), (142, 226, 52), (66, 150, 36)); VT = np.float32((22, 54, 20)); RX = c3((226, 186, 255), (160, 96, 214), (96, 48, 150)); RT = np.float32((40, 16, 66)); AZ = c3((236, 252, 255), (150, 220, 238), (72, 150, 190)); AT = np.float32((18, 54, 84))
r = np.random.default_rng(12); F = {}
# saliva: bola com rabicho (voa para a direita)
F['saliva'] = []
for i in range(6):
    a = i / 6 * 6.283; bol = [(74, 32, 19 + 1.2 * np.sin(a), 1), (56 + 2 * np.sin(a), 32 + 2.5 * np.sin(a + 1), 13, .95), (41, 32 + 4 * np.sin(a + 2), 8.5, .95), (28, 32 + 5 * np.sin(a + 3), 5.5, 1), (17, 32 + 5 * np.sin(a + 4), 3.2, 1), (84 + 6 * np.cos(a), 32 + 20 * np.sin(a), 3, 1), (60 + 5 * np.sin(a), 11 + 3 * np.cos(a), 2.6, 1)]; F['saliva'].append(fecha(*massa(104, 64, bol, VD, VT)))
# poça ácida (chata) e poça d'água
def poca(sem, cores, tr, w=190, h=112):
    q = np.random.default_rng(sem); X, Y = tela(w, h); an = np.arctan2((Y - h / 2) / .56, X - w / 2); ra = np.hypot(X - w / 2, (Y - h / 2) / .56); f = q.uniform(0, 6.28, 4); b = (w / 2 - 14) * (.86 + .09 * np.sin(3 * an + f[0]) + .05 * np.sin(5 * an + f[1]) + .04 * np.sin(8 * an + f[2])); d = b - ra
    C = np.where((d > 13)[..., None], cores[1], cores[2]); brilho = (d > 20) & (np.sin(X * .07 + f[3] + 1.6 * np.sin(Y * .11)) + .6 * np.sin(Y * .23 + X * .03) > 1.12); C = np.where(brilho[..., None], cores[0], C); C = np.where(((d > 4) & (d < 7) & (Y < h * .52))[..., None], cores[0], C); A = (d > 0).astype(np.float32); t = (d <= 0) & (d > -2.4); C = np.where(t[..., None], tr, C); A[t] = 1
    for _ in range(6):
        a = q.uniform(0, 6.28); R = (w / 2 - 8) * q.uniform(.98, 1.06); x, y, z = w / 2 + np.cos(a) * R, h / 2 + np.sin(a) * R * .56, q.uniform(2, 4.4); e = np.hypot(X - x, (Y - y) / .6); C = np.where((e < z)[..., None], cores[1], np.where(((e < z + 1.8) & (d < 0))[..., None], tr, C)); A[e < z + 1.8] = 1
    return fecha(C, A)
F['poca'] = [poca(k, VD, VT) for k in range(3)]; F['agua'] = [poca(20 + k, c3((210, 244, 250), (58, 122, 150), (38, 92, 122)), np.float32((16, 44, 66))) for k in range(3)]
# bolha que estoura na poça
F['bolha'] = [fecha(*massa(28, 28, [(14, 18, z, .9)], VD, VT, 1.6)) if i < 4 else fecha(*massa(28, 28, [(14 + 9 * np.cos(a), 14 + 7 * np.sin(a), 1.8, 1) for a in np.linspace(0, 6.28, 7)[:-1]], VD, VT, 1.2)) for i, z in enumerate((2.5, 4.5, 6.5, 8, 0))]
# fumaça roxa que respira
bs = [(r.uniform(-34, 34), r.uniform(-20, 14), r.uniform(15, 25), r.uniform(0, 6.28)) for _ in range(9)] + [(0, 0, 30, 0)]; bs.sort(key=lambda q: q[1])
F['fumaca'] = [fecha(*massa(150, 120, [(75 + x + 3 * np.sin(a + f), 64 + y + 2.5 * np.cos(a + f), z * (1 + .07 * np.sin(a + f)), .92) for x, y, z, f in bs], RX, RT, 2.6, ordem=False)) for a in np.arange(6) / 6 * 6.283]
# explosão
F['estoura'] = []
for i in range(9):
    u = i / 8; bol = []; q = np.random.default_rng(5)
    for k in range(18): a = k / 18 * 6.283 + q.uniform(-.2, .2); d = 78 * (1 - (1 - u) ** 2.6) * q.uniform(.55, 1.1); z = q.uniform(15, 27) * (1 - liso(.35, 1, u)) * (.55 + .45 * liso(0, .2, u)); bol.append((110 + np.cos(a) * d, 100 + np.sin(a) * d * .72 - 26 * u, z, .95))
    if u < .5: bol.append((110, 98, 58 * liso(-.2, .25, u) * (1 - liso(.25, .5, u)), .9))
    co = [RX[0] * (1 - w_) + np.float32((255, 250, 255)) * w_ for w_ in [1 - liso(0, .45, u)]] + [RX[1] * (1 - w_) + np.float32((255, 170, 250)) * w_ for w_ in [1 - liso(0, .5, u)]] + [RX[2]]; F['estoura'].append(fecha(*massa(220, 200, bol, co, RT, 2.6)))
# coluna d'água que sobe e cai em coroa
F['coluna'] = []
for i in range(9):
    u = i / 8; h_ = 122 * np.sin(np.pi * min(1, .08 + u * .92)) ** .8; X, Y = tela(120, 170); q = np.random.default_rng(9); C = np.zeros(X.shape + (3,), np.float32); A = np.zeros(X.shape, np.float32); fora = np.full(X.shape, 99., np.float32); afina = 1 - .85 * liso(.45, 1, u)
    for j, (alt, abre, gr) in enumerate(((.60, -30, 9), (.58, 31, 9), (.82, -15, 12), (.86, 14, 12), (1., 0, 15))):          # jatos lisos que se abrem em leque
        al = h_ * alt; v = np.clip((148 - Y) / max(al, 1), 0, 1.15); cx = 60 + abre * (.25 + .95 * np.clip(v, 0, 1.1) ** 1.4) * (.8 + .5 * u) + 3 * np.sin(v * 6 + j * 2 + u * 5); l = gr * afina * np.sqrt(np.clip(1.0 - v, 0, 1)) * (1 - .35 * v); d = np.where(148 - Y > al, 99, np.abs(X - cx) - l); d = np.where(Y > 148, np.hypot(X - 60 - abre * .25, (Y - 148) * 1.6) - gr * afina, d); m = d < 0; t = (X - cx) / np.maximum(l, 1); fora = np.minimum(fora, d)
        c = np.where((t < -.15)[..., None], AZ[0], np.where((t < .5)[..., None], AZ[1], AZ[2])); c = np.where((d > -1.1)[..., None], AZ[2] * .8, c); C = np.where(m[..., None], c, C); A[m] = 1
    for k in range(14):          # gotas em coroa
        an = k / 14 * 6.283; dd = 14 + 42 * u; x, y, z = 60 + np.cos(an) * dd, 146 + np.sin(an) * dd * .30 - 60 * np.sin(np.pi * u) * q.uniform(.3, 1.1), q.uniform(2.4, 4.6) * (1 - liso(.6, 1, u)); d = np.hypot(X - x, Y - y) - z
        if z > .5: m = d < 0; C = np.where(m[..., None], np.where(((X - x) + (Y - y) < 0)[..., None], AZ[0], AZ[1]), C); A[m] = 1; fora = np.minimum(fora, d)
    b = (fora >= 0) & (fora < 1.8); C = np.where(b[..., None], AT, C); A[b] = 1; F['coluna'].append(fecha(C, A))
F['gota'] = [fecha(*massa(16, 24, [(8, 15, 4.6, 1), (8, 10, 2.8, 1.2), (8, 6, 1.5, 1.2)], AZ, AT, 1.4))]
W = 1408; o = np.zeros((2200, W, 4), np.uint8); D = {}; y = 0
for n, l in F.items():
    h, w = l[0].shape[:2]; x = 0; D[n] = [0, y, w, h, len(l)]
    assert w * len(l) <= W * 2, n
    if (w + 2) * len(l) > W: D[n][4] = W // (w + 2)
    por = D[n][4]
    for i, q in enumerate(l): a, b = i % por, i // por; o[y + b * (h + 2):y + b * (h + 2) + h, a * (w + 2):a * (w + 2) + w] = q
    D[n].append(len(l)); y += (h + 2) * (-(-len(l) // por))
o = o[:y]; from scipy import ndimage as nd
j = nd.distance_transform_edt(o[..., 3] < 8, return_distances=False, return_indices=True); o[..., :3] = o[..., :3][tuple(j)]; cv2.imwrite('assets/boss/salamandra/efeitos.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 95]); json.dump(D, open('data/salamandra_efeitos.json', 'w')); print(o.shape, D)
a = o[..., 3:] / 255.; cv2.imwrite('/tmp/ef.jpg', (o[..., :3] * a + np.float32([60, 52, 50]) * (1 - a)).astype(np.uint8))
