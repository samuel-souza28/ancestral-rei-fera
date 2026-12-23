#!/usr/bin/env python3
"""Mapas vistos de cima (tipo satélite) na nossa arte -> assets/hud/mapas/*.webp, usados pelo mapa do medalhão (scripts/mapa_lugar.gd).
Tudo sai dos dados do jogo, no lugar exato: chão (`godot -- --chaofoto=/tmp/chao`), árvores, rio, paredões, trilha. Uso: python3 tools/mapa_de_cima.py bosque|torre|catarata"""
import os, sys, json, gzip, re, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; O = R + "assets/hud/mapas/"; os.makedirs(O, exist_ok=True)
el = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n)); rg = np.random.default_rng(71931)
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def ruido(h, w, c, s=1.):                                     # ruído suave 0..1, manchas de c px
    a = rg.random((int(h / c) + 3, int(w / (c * s)) + 3)).astype(np.float32); return np.clip(cv2.resize(a, (w, h), interpolation=cv2.INTER_CUBIC), 0, 1)
def colcha(src, h, w, c):                                     # textura sem fim: pedaços sorteados da nossa arte, com a emenda desfeita
    f = np.zeros((h + 2 * c, w + 2 * c, 3), np.uint8); H, W = src.shape[:2]; yy, xx = np.mgrid[0:2 * c, 0:2 * c] / c - 1; d = np.hypot(xx, yy)
    for y in range(0, h + c, int(c * .72)):
        for x in range(0, w + c, int(c * .72)):
            i, j = rg.integers(0, max(1, H - 2 * c)), rg.integers(0, max(1, W - 2 * c)); q = src[i:i + 2 * c, j:j + 2 * c]; m = 1 - liso(.62, .98, d + (ruido(2 * c, 2 * c, c * .22) - .5) * .30); m = m[:q.shape[0], :q.shape[1]]; X, Y = x + int(rg.integers(-c // 6, c // 6 + 1)), y + int(rg.integers(-c // 6, c // 6 + 1)); X, Y = max(X, 0), max(Y, 0); z = f[Y:Y + q.shape[0], X:X + q.shape[1]]; q, m = q[:z.shape[0], :z.shape[1]], m[:z.shape[0], :z.shape[1], None]
            if y == 0 or x == 0 or not z.any(): m = np.maximum(m, (z.sum(2, keepdims=True) == 0))
            z[:] = np.uint8(z * (1 - m) + q * m)
    return f[c // 2:c // 2 + h, c // 2:c // 2 + w]
def facetas(h, w, c):                                         # pedra em blocos: cada faceta com a sua inclinação, fendas escuras entre elas
    m = np.ones((h, w), np.uint8); ys, xs = np.mgrid[c // 2:h + c:c, c // 2:w + c:c]; ys = np.clip(ys + rg.integers(-c // 2, c // 2 + 1, ys.shape), 0, h - 1); xs = np.clip(xs + rg.integers(-c // 2, c // 2 + 1, xs.shape), 0, w - 1); m[ys, xs] = 0; d, l = cv2.distanceTransformWithLabels(m, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); n = l.max() + 1
    gx, gy, b = rg.normal(0, 1, n), rg.normal(0, 1, n), rg.uniform(.80, 1.12, n); yy, xx = np.mgrid[0:h, 0:w]; inv = np.zeros((n, 2), np.float32); pos = np.argwhere(m == 0); inv[l[pos[:, 0], pos[:, 1]]] = pos; L = b[l] + ((xx - inv[l][..., 1]) * gx[l] + (yy - inv[l][..., 0]) * gy[l]) / c * .20; e = (l != np.roll(l, 1, 0)) | (l != np.roll(l, 1, 1)); e = cv2.GaussianBlur(e.astype(np.float32), (0, 0), .8); return np.float32(np.clip(L, .5, 1.4) * (1 - .62 * np.clip(e * 1.5, 0, 1)))
def cola(f, q, x, y):                                         # q BGRA (uint8) por cima de f, canto em x, y
    x, y = int(round(x)), int(round(y)); X0, Y0, X1, Y1 = max(x, 0), max(y, 0), min(x + q.shape[1], f.shape[1]), min(y + q.shape[0], f.shape[0])
    if X1 <= X0 or Y1 <= Y0: return
    q = q[Y0 - y:Y1 - y, X0 - x:X1 - x]; k = q[..., 3:].astype(np.float32) / 255; w = f[Y0:Y1, X0:X1]; w[:] = (w * (1 - k) + q[..., :3] * k).astype(np.uint8)
def escurece(f, m, x, y, forca):
    x, y = int(round(x)), int(round(y)); X0, Y0, X1, Y1 = max(x, 0), max(y, 0), min(x + m.shape[1], f.shape[1]), min(y + m.shape[0], f.shape[0])
    if X1 <= X0 or Y1 <= Y0: return
    k = m[Y0 - y:Y1 - y, X0 - x:X1 - x][..., None].astype(np.float32) * forca; w = f[Y0:Y1, X0:X1]; w[:] = (w * (1 - k) + np.float32([22, 16, 8]) * k).astype(np.uint8)
# ---------------------------------------------------------------- copas
le = lambda p: cv2.imread(R + "assets/" + p, -1)
def tufos(p, alto=.62, n=16):                                 # os tufos de folha de uma árvore nossa: cada um com a luz em cima e a sombra embaixo
    a = le(p); h, w = a.shape[:2]; hs = cv2.cvtColor(a[..., :3], cv2.COLOR_BGR2HSV); fo = (a[..., 3] > 200) & (hs[..., 1] > 90) & ~((hs[..., 0] < 16) & (hs[..., 2] < 205)); g = cv2.GaussianBlur(np.where(fo, hs[..., 2], 0).astype(np.float32), (0, 0), w * .022); g[int(h * alto):] = 0; r = []; k = int(w * .105)
    while len(r) < n and g.max() > 90:
        y, x = np.unravel_index(g.argmax(), g.shape); cv2.circle(g, (int(x), int(y)), k, 0, -1); y0, y1, x0, x1 = y - int(k * .62), y + int(k * .85), x - k, x + k
        if y0 < 0 or x0 < 0 or x1 > w or y1 > h: continue
        q = a[y0:y1, x0:x1].copy(); q = cv2.resize(q, (2 * k, int(q.shape[0] * 1.22)), interpolation=cv2.INTER_CUBIC); H, W = q.shape[:2]; yy, xx = np.mgrid[0:H, 0:W]; d = np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2)) + (ruido(H, W, 5) - .5) * .42
        q[..., 3] = np.uint8(q[..., 3] * (1 - liso(.80, .94, d))); q[..., 3][~cv2.resize(fo[y0:y1, x0:x1].astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST).astype(bool)] = 0
        if (q[..., 3] > 128).mean() > .36: r.append(q)
    return r
def gira(q, g, e):
    h, w = q.shape[:2]; d = int(np.hypot(h, w) * e) + 4; M = cv2.getRotationMatrix2D((w / 2, h / 2), g, e); M[:, 2] += (d / 2 - w / 2, d / 2 - h / 2); return cv2.warpAffine(q, M, (d, d), flags=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC)
def luz(c, forca=.42):                                        # sol no alto à esquerda, como no jogo
    n = c.shape[0]; yy, xx = (np.mgrid[0:n, 0:n] - n / 2) / (n / 2); l = 1 - forca * liso(-.55, 1.15, xx * .62 + yy * .78) + .12 * np.exp(-((xx + .28) ** 2 + (yy + .32) ** 2) / .16); c[..., :3] = np.uint8(np.clip(c[..., :3] * l[..., None], 0, 255)); return c
def copa(tf, D, fundo):                                       # copa redonda: camadas de tufos, de fora para dentro
    n = int(D * 1.16); c = np.zeros((n, n, 4), np.uint8); an = np.linspace(0, 2 * np.pi, 48, endpoint=False); f = 1 + np.interp(an, np.linspace(0, 2 * np.pi, 11), np.r_[(z := rg.uniform(-.10, .10, 10)), z[0]]); P = np.int32(np.c_[n / 2 + np.cos(an) * D * .42 * f, n / 2 + np.sin(an) * D * .42 * f] * 16)
    cv2.fillPoly(c, [P], (*fundo, 255), cv2.LINE_AA, 4); lt = tf[0].shape[1]
    for r, q, e in ((.40, 13, .30), (.30, 10, .30), (.185, 7, .28), (.06, 3, .27)):
        g0 = rg.uniform(0, 6.28); ps = sorted(((np.cos(g0 + 6.283 * i / q) * D * r * np.interp((g0 + 6.283 * i / q) % 6.283, an, f), np.sin(g0 + 6.283 * i / q) * D * r * np.interp((g0 + 6.283 * i / q) % 6.283, an, f)) for i in range(q)), key=lambda p: p[1])
        for x, y in ps:
            t = tf[rg.integers(len(tf))]; t = t[:, ::-1] if rg.random() < .5 else t; t = gira(t, rg.uniform(-16, 16), D * e * rg.uniform(.9, 1.15) / lt); T = c[..., 3].copy(); k = t[..., 3]; X, Y = int(n / 2 + x + rg.normal(0, D * .012) - t.shape[1] / 2), int(n / 2 + y - t.shape[0] / 2)
            escurece(c[..., :3], cv2.GaussianBlur(k, (0, 0), max(D * .012, .6)).astype(np.float32) / 255, X + D * .018, Y + D * .03, .55); cola(c[..., :3], t, X, Y); a = np.zeros((n, n, 3), np.uint8); cola(a, np.dstack([np.full(t.shape[:2] + (3,), 255, np.uint8), k]), X, Y); c[..., 3] = np.maximum(T, a[..., 0])
    return luz(c)
copa_redonda = copa
def copa(tf, D, fundo):                                       # copa de mata: ramadas de tamanhos diferentes, sem formato de bola
    if D < 60: return copa_redonda(tf, D, fundo)
    n = int(D * 1.3); c = np.zeros((n, n, 4), np.uint8); q = rg.integers(4, 7); g0 = rg.uniform(0, 6.28); L_ = [(0, 0, .66)] + [(np.cos(g0 + i * 6.283 / q + rg.uniform(-.3, .3)) * D * (r_ := rg.uniform(.20, .31)), np.sin(g0 + i * 6.283 / q) * D * r_, rg.uniform(.38, .60)) for i in range(q)]
    for x, y, e in sorted(L_, key=lambda t: -t[2]):
        t = copa_redonda(tf, D * e, fundo); X, Y = int(n / 2 + x - t.shape[1] / 2), int(n / 2 + y - t.shape[0] / 2); T = c[..., 3].copy(); escurece(c[..., :3], cv2.GaussianBlur(t[..., 3], (0, 0), D * .018).astype(np.float32) / 255, X + D * .03, Y + D * .04, .5); cola(c[..., :3], t, X, Y); a = np.zeros((n, n, 3), np.uint8); cola(a, np.dstack([np.full(t.shape[:2] + (3,), 255, np.uint8), t[..., 3]]), X, Y); c[..., 3] = np.maximum(T, a[..., 0])
    return luz(c, .30)
def conifera(p, D, seg, y0, y1):                              # pinheiro e salgueiro: os galhos do desenho abrem em roda a partir da ponta
    a = le(p); h, w = a.shape[:2]; n = int(D * 1.06); yy, xx = (np.mgrid[0:n, 0:n] - n / 2 + .5).astype(np.float32); r = np.hypot(xx, yy) / (D / 2); th = np.arctan2(yy, xx) + rg.uniform(0, 6.28); s = th / (2 * np.pi) * seg; i = np.floor(s); f = s - i; r = r * (1 + (ruido(n, n, max(4., n * .11)) - .5) * .30); f = np.where(i % 2 > 0, 1 - f, f); j = np.random.default_rng(5).uniform(-.13, .13, seg * 4)[(i.astype(int) % seg)]
    sy = h * (y0 + (y1 - y0) * np.clip(r * (1 + j), 0, 1.02)); sx = w / 2 + (f - .5) * w * np.clip(r * 1.0, .04, 1) * .62; q = cv2.remap(a, np.float32(sx), np.float32(sy), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT); q[..., 3] = np.where(r > 1.0, 0, q[..., 3]); m = (r < .82) & (q[..., 3] < 200); q[m] = (26, 48, 14, 255); return luz(q, .5)
def cristal(D):                                               # aglomerado de cristal visto de cima: lascas em roda
    n = int(D * 1.2) + 2; S = 4; c = np.zeros((n * S, n * S, 4), np.uint8); o = n * S / 2
    for r, q, l in ((.50, 9, .15), (.36, 7, .15), (.20, 5, .13)):
        g0 = rg.uniform(0, 6.28)
        for i in range(q):
            g = g0 + 6.283 * i / q + rg.uniform(-.12, .12); u = np.array([np.cos(g), np.sin(g)]); v = np.array([-u[1], u[0]]); L = D * r * S * rg.uniform(.85, 1.1); W = D * l * S * .6; p = lambda a, b: np.int32((o, o) + u * a + v * b); sol = np.clip(-(u @ (.62, .78)), -1, 1)
            for lado, k in ((1, .10), (-1, -.16)): b = np.clip(.62 + .30 * sol + k, .2, 1.1); cv2.fillPoly(c, [np.array([p(0, 0), p(L * .62, W * lado), p(L, 0)])], (min(255, 255 * (b + .28)), min(255, 205 * b), min(255, 120 * b), 255), cv2.LINE_AA)
            cv2.polylines(c, [np.array([p(0, 0), p(L * .62, W), p(L, 0), p(L * .62, -W)])], True, (110, 58, 26, 255), 3, cv2.LINE_AA)
    return cv2.resize(c, (n, n), interpolation=cv2.INTER_AREA)
def brilho(f, x, y, r, cor, k):
    r = int(r); yy, xx = np.mgrid[-r:r, -r:r] / r; m = np.clip(1 - np.hypot(xx, yy), 0, 1) ** 2 * k; X, Y = int(x) - r, int(y) - r; a, b, c, d = max(X, 0), max(Y, 0), min(X + 2 * r, f.shape[1]), min(Y + 2 * r, f.shape[0])
    if c > a and d > b: w = f[b:d, a:c]; w[:] = np.uint8(np.clip(w + np.float32(cor) * m[b - Y:d - Y, a - X:c - X][..., None], 0, 255))
# ---------------------------------------------------------------- pedra, água
def rocha(par, topo):                                         # encosta vista de cima: estrias que descem, clara em cima e escura no pé
    h, w = par.shape; cima = cv2.distanceTransform((1 - topo).astype(np.uint8), cv2.DIST_L2, 5); baixo = cv2.distanceTransform(par.astype(np.uint8), cv2.DIST_L2, 5); t = np.clip(np.minimum(cima, 1e5) / (np.minimum(cima, 1e5) + baixo + 1e-3), 0, 1); H = cv2.GaussianBlur(np.where(par > 0, 1 - t, topo).astype(np.float32), (0, 0), 2.2) * 26 + ruido(h, w, 9) * 7 + ruido(h, w, 4) * 3.2
    a, b = facetas(h, w, 26), facetas(h, w, 12); k = cv2.GaussianBlur((ruido(h, w, 40) > .5).astype(np.float32), (0, 0), 3); l = a * (1 - k) + b * (.35 * a + .65) * k; q = ruido(h, w, 60); cor = np.float32([112, 108, 108]) * (1 - q[..., None]) + np.float32([132, 142, 148]) * q[..., None]; musgo = np.clip((ruido(h, w, 46) - .70) * 5, 0, 1)[..., None] * .5; cor = cor * (1 - musgo) + np.float32([44, 92, 58]) * musgo
    return np.clip(cor * (l * (1.16 - .56 * t))[..., None], 0, 255)
rocha_lisa = rocha
def rocha(par, topo, K=1.):                                   # encosta vista de cima de verdade: nada de parede de frente; um declive de pedras soltas, com capim entre elas
    h, w = par.shape; fr = rocha_lisa(par, topo) * .50; g = np.float32([34, 74, 44]) * (.7 + .7 * ruido(h, w, 4) * ruido(h, w, 14))[..., None]; k = liso(.42, .58, ruido(h, w, 54 * K) * .7 + ruido(h, w, 16 * K) * .3)[..., None]; f = np.uint8(np.clip(fr * (1 - k) + g * k, 0, 255))
    bd = globals().setdefault("_banco", [pedra(D) for D in np.linspace(9, 44, 60)]); m = par > 0; rg2 = np.random.default_rng(5); d = cv2.distanceTransform(par.astype(np.uint8), cv2.DIST_L2, 5); cr = cv2.distanceTransform((1 - topo).astype(np.uint8), cv2.DIST_L2, 5); L_ = []
    for ps, a, b in ((30 * K, 26, 44), (17 * K, 14, 26), (10 * K, 9, 15)):
        ys, xs = np.mgrid[0:h:ps, 0:w:ps]; ys = (ys + rg2.uniform(0, ps, ys.shape)).ravel(); xs = (xs + rg2.uniform(0, ps, xs.shape)).ravel(); q = (ys < h) & (xs < w); ys, xs = ys[q], xs[q]; q = m[ys.astype(int), xs.astype(int)]; ys, xs = ys[q], xs[q]; D = rg2.uniform(a, b, len(ys)); n = ruido(h, w, 60 * K)[ys.astype(int), xs.astype(int)]; q = (d[ys.astype(int), xs.astype(int)] > D * K * .30) & (rg2.random(len(ys)) < .22 + n * .85); L_ += [(cr[int(y), int(x)] < 12 * K, y, x, e) for y, x, e in zip(ys[q], xs[q], D[q])]
    L_.sort(key=lambda t: t[3] + rg2.uniform(-8, 8))
    for _, y, x, e in L_:
        c = bd[int(np.clip((e - 9) / 35 * 59, 0, 59))]; c = np.rot90(c, 0) if rg2.random() < .5 else c[:, ::-1] if False else c; c = c if K == 1 else cv2.resize(c, None, fx=K, fy=K, interpolation=cv2.INTER_AREA); v = rg2.uniform(.66, .98); c = np.dstack([np.uint8(c[..., :3] * np.float32([.92, .97, 1.]) * v), c[..., 3]]); a_ = cv2.GaussianBlur(c[..., 3], (0, 0), 2.).astype(np.float32) / 255; escurece(f, a_, x - c.shape[1] / 2 + e * K * .16, y - c.shape[0] / 2 + e * K * .20, .6); cola(f, c, x - c.shape[1] / 2, y - c.shape[0] / 2)
    return f.astype(np.float32)
def niveis(f, X0, Y0, E, nomes, arte=True, tapa=None):                   # paredões: topo com a própria arte, encosta de cima, sombra projetada
    D = {d["name"]: d for a in ("mountains", "torre_montanha", "outeiro") for d in json.load(open(R + f"data/{a}.json"))}; h, w = f.shape[:2]; L = np.zeros((h, w), np.uint8)
    for n in nomes:
        d = D[n]; v = np.frombuffer(gzip.open(R + f"data/mtn_{n}.bin").read(), np.uint8).reshape(int(d["h"]), int(d["w"])).copy(); s = d["s"] * E
        if tapa: v[tapa[1]:tapa[3], tapa[0]:tapa[2]][v[tapa[1]:tapa[3], tapa[0]:tapa[2]] == 13] = 3
        v = cv2.resize(v, None, fx=s, fy=s, interpolation=cv2.INTER_NEAREST); x, y = round((d["x"] - X0) * E), round((d["y"] - Y0) * E); a, b, c, e = max(x, 0), max(y, 0), min(x + v.shape[1], w), min(y + v.shape[0], h)
        if c > a and e > b: z = L[b:e, a:c]; np.copyto(z, v[b - y:e - y, a - x:c - x], where=v[b - y:e - y, a - x:c - x] > 0)
    par = ((L >= 11) & (L <= 19)).astype(np.uint8); par = cv2.medianBlur(par, 5); topo = ((L > 0) & (par == 0)).astype(np.uint8); alto = np.where(par > 0, L - 10, np.where(L < 10, L, 0)).astype(np.float32); alto = cv2.dilate(alto, el(5)); m = np.zeros((h, w), np.float32)
    for i in range(1, 9): z = (alto >= i).astype(np.uint8); d_ = int(9 + 5 * min(i, 3)); m = np.maximum(m, np.roll(np.roll(z, d_, 0), int(d_ * .8), 1) * (alto < i))
    if arte:
        for g in os.listdir(R + "assets/mountains"):
            q = re.fullmatch(r"b_(-?\d+)_(-?\d+)\.png", g)
            if not q: continue
            bx, by = (int(q[1]) - X0) * E, (int(q[2]) - Y0) * E
            if bx > w or by > h or bx + 512 * E < 0 or by + 512 * E < 0: continue
            b_ = cv2.imread(R + "assets/mountains/" + g, -1); n_ = int(np.ceil(512 * E)) + 1; b_ = cv2.resize(b_, (n_, n_), interpolation=cv2.INTER_AREA); cola(f, b_, bx, by)
    k = cv2.GaussianBlur(par.astype(np.float32), (0, 0), 1.1)[..., None]; r = rocha(par, topo); f[:] = np.uint8(f * (1 - k) + r * k); bo = cv2.morphologyEx(topo, cv2.MORPH_GRADIENT, el(3)) & np.roll(par, -5, 0); f[bo > 0] = np.uint8(f[bo > 0] * .45 + np.array([150, 176, 186]) * .55)
    k = cv2.GaussianBlur(m, (0, 0), 3)[..., None] * .52; f[:] = np.uint8(f * (1 - k) + np.float32([24, 16, 10]) * k); return L
def agua(f, prof, raso=(168, 160, 92), fundo=(116, 74, 26)):   # prof 0 (margem) .. 1; -1 seco
    h, w = prof.shape; m = (prof >= 0).astype(np.float32); m = cv2.GaussianBlur(m, (0, 0), 1.6); p = cv2.GaussianBlur(np.maximum(prof, 0), (0, 0), 7) / np.maximum(cv2.GaussianBlur((prof >= 0).astype(np.float32), (0, 0), 7), .05); cor = np.float32(raso) * (1 - liso(0, 1, p))[..., None] + np.float32(fundo) * liso(0, 1, p)[..., None]
    o = ruido(h, w, 5, 3.6) * .6 + ruido(h, w, 11, 3.2) * .5; cor *= (.88 + .24 * ruido(h, w, 34))[..., None]; cor += (np.clip(o - .70, 0, 1) * 330)[..., None] * np.float32([.92, .86, .62]); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); e = np.exp(-((d - 3.5 - 3 * ruido(h, w, 14)) / 1.6) ** 2) * (m > .5); cor = cor * (1 - .5 * e[..., None]) + np.float32([232, 232, 204]) * .5 * e[..., None]
    es = cv2.GaussianBlur((prof >= 0).astype(np.float32), (0, 0), 6) * (1 - m); f[:] = np.uint8(f * (1 - .42 * es[..., None])); k = np.clip(m, 0, 1)[..., None] * .95; f[:] = np.uint8(np.clip(f * (1 - k) + cor * k, 0, 255))
def planta(f, L_, X0, Y0, E):                                  # plantinhas do chão, nos lugares do jogo
    fl, co = le("deco/flora.webp"), le("deco/cover.webp")
    for p in L_:
        x, y, t, c = p[:4]; W, H, col, im = (48, 24, 8, co) if int(c) else (48, 32, 4, fl); i, j = int(t) % col, int(t) // col; q = im[j * H:j * H + H, i * W:i * W + W]
        if q.size == 0: continue
        q = cv2.resize(q, None, fx=E * p[4] * 1.1, fy=E * p[4] * 1.25, interpolation=cv2.INTER_AREA); cola(f, q, (x - X0) * E - q.shape[1] / 2, (y - Y0) * E - q.shape[0] * .8)
def poe_copa(f, c, x, y, alto):                               # copa centrada no pé da árvore, com a sombra no chão
    cola(f, c, x - c.shape[1] / 2, y - c.shape[0] / 2)
def sombra(f, c, x, y, alto):
    m = cv2.GaussianBlur(c[..., 3], (0, 0), max(1., alto * .10)).astype(np.float32) / 255; escurece(f, m, x - c.shape[1] / 2 + alto * .62, y - c.shape[0] / 2 + alto * .78, .56)
def final(f, nome, larg):
    f = cv2.resize(f, (larg, round(f.shape[0] * larg / f.shape[1])), interpolation=cv2.INTER_AREA); b = cv2.GaussianBlur(f, (0, 0), 1.1); f = cv2.addWeighted(f, 1.32, b, -.32, 0); cv2.imwrite(O + nome + ".webp", f, [cv2.IMWRITE_WEBP_QUALITY, 92]); cv2.imwrite(O + nome + "_p.webp", cv2.resize(f, (640, round(f.shape[0] * 640 / f.shape[1])), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 88]); print(nome, f.shape, os.path.getsize(O + nome + ".webp") // 1024, "KB"); return f
def madeira(comp, larg, cor=(58, 92, 138)):                   # casca ou tábua vista de cima, ao longo do comprimento, com volta de tronco quando pedida
    n = np.clip(ruido(larg, comp, 3, 9) * .55 + ruido(larg, comp, 6, 14) * .5, 0, 1.1); return np.float32(cor) * (.62 + .62 * n)[..., None]
def tronco(comp, larg, ang):                                  # tronco caído visto de cima
    f = madeira(comp, larg, (52, 82, 122)); v = (np.arange(larg) / larg - .42) / .58; f *= np.sqrt(np.clip(1 - v * v, .04, 1))[:, None, None] * 1.12; mu = np.clip((ruido(larg, comp, 12) - .55) * 6, 0, 1)[..., None] * .75; f = f * (1 - mu) + np.float32([40, 118, 88]) * (.6 + .5 * ruido(larg, comp, 3))[..., None] * mu
    n = int(np.hypot(comp, larg)) + 8; q = np.zeros((n, n, 4), np.uint8); a = np.zeros((larg, comp), np.uint8); cv2.rectangle(a, (larg // 4, 1), (comp - larg // 4, larg - 2), 255, -1)
    for x in (larg // 4, comp - larg // 4): cv2.ellipse(a, (x, larg // 2), (larg // 5, larg // 2 - 1), 0, 0, 360, 255, -1)
    y, x = (n - larg) // 2, (n - comp) // 2; q[y:y + larg, x:x + comp, :3] = np.clip(f, 0, 255); q[y:y + larg, x:x + comp, 3] = a
    for a_, s in ((.34, -1), (.66, 1)): X = x + int(comp * a_); [cv2.line(q, (X, n // 2 + s * larg // 3), (X + int(larg * .7), n // 2 + s * int(larg * .92)), (*c_, 255), e_, cv2.LINE_AA) for c_, e_ in (((26, 40, 62), larg // 4), ((52, 84, 122), larg // 7))]
    return cv2.warpAffine(q, cv2.getRotationMatrix2D((n / 2, n / 2), ang, 1), (n, n), flags=cv2.INTER_AREA)
def samambaia(D):                                             # samambaia vista de cima: frondes em roda
    S = 4; n = int(D * 1.1) * S; q = np.zeros((n, n, 4), np.uint8); o = np.array([n / 2, n / 2]); N = 11
    for i in rg.permutation(N):
        a = i * 6.283 / N + rg.uniform(-.2, .2); u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]]); R_ = D * S * .5 * rg.uniform(.78, 1.); l = .82 - .30 * (u @ (.62, .78)); cor = np.array([42, 128, 84]) * l * rg.uniform(.9, 1.15)
        for j in range(3, 17): t = j / 17; p = o + u * R_ * t + v * R_ * .10 * t * t; e = R_ * .30 * np.sin(np.pi * min(1, t * .9 + .12)); [cv2.fillPoly(q, [np.int32([p - u * R_ * .028, p + s_ * v * e + u * e * .45, p + u * R_ * .03])], tuple(int(c) for c in np.clip(cor * (1.12 if s_ > 0 else .84), 0, 255)) + (255,), cv2.LINE_AA) for s_ in (-1, 1)]
        cv2.line(q, tuple(np.int32(o)), tuple(np.int32(o + u * R_ * .95 + v * R_ * .09)), (60, 150, 130, 255), max(2, int(D * S * .012)), cv2.LINE_AA)
    return cv2.resize(q, (n // S, n // S), interpolation=cv2.INTER_AREA)
def ponte(f, A_, B_, larg):                                   # ponte de tábuas vista de cima, com a sombra na água
    A_, B_ = np.float32(A_), np.float32(B_); L = int(np.hypot(*(B_ - A_))); lg = int(larg); q = np.zeros((lg + 12, L, 4), np.uint8); x = 0
    while x < L - 4:
        t = min(int(L / 15 * rg.uniform(.85, 1.15)), L - x); y0, y1 = 6 + rg.integers(-4, 5), lg + 6 + rg.integers(-4, 5); m = np.transpose(madeira(y1 - y0, t, np.array([66, 104, 152]) * rg.uniform(.84, 1.12)), (1, 0, 2)); m[:, :2] *= 1.25; m[:, -3:] *= .45; q[y0:y1, x:x + t, :3] = np.clip(m, 0, 255); q[y0:y1, x:x + t - 1, 3] = 255
        for y in (y0 + lg // 7, y1 - lg // 7): cv2.circle(q, (x + t // 2, int(y)), 2, (40, 48, 58, 255), -1, cv2.LINE_AA)
        x += t
    M = cv2.getAffineTransform(np.float32([[0, 6 + lg / 2], [L, 6 + lg / 2], [0, 6 + lg]]), np.float32([A_, B_, A_ + np.array([-(B_ - A_)[1], (B_ - A_)[0]]) / L * lg / 2])); c = cv2.warpAffine(q, M, (f.shape[1], f.shape[0]), flags=cv2.INTER_LINEAR); escurece(f, cv2.GaussianBlur(c[..., 3], (0, 0), 5).astype(np.float32) / 255, 13, 17, .6); cola(f, c, 0, 0)
GRUTAS = [(4062, -388, 82), (5908, -320, 82), (190, 202, 79), (1831, 275, 79), (3092, 298, 73)]   # bocas de gruta nos paredões: meio, pé, largura
def gruta(f, x, y, D):                                        # de cima só se vê o vão escuro no pé da encosta, com pedras em volta
    c = np.zeros((int(D * 1.3), int(D * 1.5)), np.float32); cv2.ellipse(c, (int(D * .75), int(D * .66)), (int(D * .46), int(D * .52)), 0, 0, 360, 1., -1); c = cv2.GaussianBlur(c, (0, 0), D * .05); escurece(f, c, x - D * .75, y - D * .95, .97)
    for i in range(9): g = np.pi + i * np.pi / 8; p = pedra(D * rg.uniform(.24, .34)); a_ = cv2.GaussianBlur(p[..., 3], (0, 0), 2.).astype(np.float32) / 255; X, Y = x + np.cos(g) * D * .56 - p.shape[1] / 2, y - D * .28 + np.sin(g) * D * .60 - p.shape[0] / 2; escurece(f, a_, X + 3, Y + 4, .6); cola(f, p, X, Y)
def bosque():
    X0, Y0, X1, Y1, E = 0, -960, 9300, 4600, .5; f = cv2.imread("/tmp/chao/chao.png")[32:32 + 2780, :4650].copy(); h, w = f.shape[:2]; W = json.load(open(R + "data/world.json"))
    z = np.frombuffer(gzip.open(R + "data/river_zones.bin").read(), np.uint8).reshape(4600, 7835); z = cv2.resize(z, None, fx=E, fy=E, interpolation=cv2.INTER_NEAREST); p = np.full((h, w), -1, np.float32); q = p[480:480 + z.shape[0], :z.shape[1]]; q[:] = np.where(z <= 3, 1 - z / 3.4, -1); agua(f, p)
    g = json.load(open(R + "data/river_walk.json"))
    niveis(f, X0, Y0, E, ("norte", "nordeste", "leste", "outeiro"))
    for l in g["LOGS"]: t = cv2.resize(le(f"river/log_{l['img']}.png"), None, fx=E, fy=E, interpolation=cv2.INTER_AREA); cola(f, t, (l["x"] - l["ox"]) * E, (l["y"] - l["oy"] - Y0) * E)
    hl = json.load(open(R + "data/hill.json")); hh = np.zeros((hl["h"], hl["w"], 4), np.uint8); cz = np.zeros(hh.shape[:2], np.uint8)
    for n in ("grass", "base"): t = le(f"hill/{n}.png")[:hl["h"], :hl["w"]]; cola(hh[..., :3], t, 0, 0) if False else None; k = t[..., 3:] / 255.; hh[:t.shape[0], :t.shape[1], :3] = np.uint8(hh[:t.shape[0], :t.shape[1], :3] * (1 - k) + t[..., :3] * k); hh[:t.shape[0], :t.shape[1], 3] = np.maximum(hh[:t.shape[0], :t.shape[1], 3], t[..., 3])
    hh = cv2.resize(hh, None, fx=E, fy=E, interpolation=cv2.INTER_AREA); hs = cv2.cvtColor(hh[..., :3], cv2.COLOR_BGR2HSV); a_ = (hh[..., 3] > 127).astype(np.uint8); vd = ((hs[..., 0] > 32) & (hs[..., 0] < 82) & (hs[..., 1] > 70)).astype(np.uint8); vd = cv2.morphologyEx(cv2.morphologyEx(vd, cv2.MORPH_CLOSE, el(9)), cv2.MORPH_OPEN, el(15)) & a_; pr = a_ & (1 - vd); x, y = int(hl["ox"] * E), int((hl["oy"] - Y0) * E); w_ = f[y:y + a_.shape[0], x:x + a_.shape[1]]
    so = cv2.GaussianBlur(np.roll(np.roll(a_, 16, 0), 13, 1).astype(np.float32), (0, 0), 4) * (1 - a_); escurece(f, so, x, y, .5); q = np.dstack([hh[..., :3], a_ * 255]); cola(f, q, x, y); k = cv2.GaussianBlur(pr.astype(np.float32), (0, 0), 1)[..., None]; w_[:] = np.uint8(w_ * (1 - k) + rocha(pr, vd) * k); bo = cv2.morphologyEx(vd, cv2.MORPH_GRADIENT, el(3)); w_[bo > 0] = np.uint8(w_[bo > 0] * .45 + np.array([150, 176, 186]) * .55); so = cv2.GaussianBlur((np.roll(np.roll(pr, 7, 0), 6, 1) & vd).astype(np.float32), (0, 0), 2); w_[:] = np.uint8(w_ * (1 - .45 * so[..., None]))
    for v in hl["stairs"].values():
        for P in v:                                           # degraus da colina, vistos de cima
            P = (np.float32(P) + (hl["ox"], hl["oy"] - Y0)) * E; m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.int32(P)], 1); m = cv2.dilate(m, el(7)); n_ = 15; yy = np.arange(h)[:, None]; k = ((yy - P[0][1]) / (P[2][1] - P[0][1]) * n_) % 1; c = np.float32([124, 134, 142]) * (np.where(k < .22, .42, 1.08 - .3 * k) * (.86 + .28 * ruido(h, w, 5)))[..., None]; ks = cv2.GaussianBlur(m.astype(np.float32), (0, 0), .8)[..., None]; f[:] = np.uint8(np.clip(f * (1 - ks) + c * ks, 0, 255))
    for x, y, D in GRUTAS: gruta(f, x * E, (y - Y0) * E, D * E * 1.15)
    TG = json.load(open(R + "data/tallgrass.json"))["tufts"]; fl = le("deco/flora.webp")[:32, 144:192]
    for t in TG:
        if t[0] < 9300: q = cv2.resize(fl, None, fx=.62, fy=.62, interpolation=cv2.INTER_AREA); q = np.dstack([np.uint8(np.clip(q[..., :3] * np.float32([1.1, 1.05, .62]), 0, 255)), np.uint8(q[..., 3] * .62)]); cola(f, q, t[0] * E - 15, (t[1] - Y0) * E - 14)
    planta(f, [q for q in W["plants"] if q[0] < 9300], X0, Y0, E)
    am = [tufos(f"arvores/ambar{i + 1}_copa.png") for i in range(3)]; ve = {5: tufos("arvores/carvalho_copa.png", .7), 7: tufos("arvores/carvalho_copa.png", .75), 6: tufos("arvores/torta_copa.png", .75), 3: tufos("arvores/ambar1_copa.png", .72)}; print([len(a) for a in am], {k: len(v) for k, v in ve.items()}); A = []
    for t in W["trees"]:
        v = int(t["v"]); D = t["w"] * E * (.98 if v >= 8 or v in ve else .80)
        c = copa(am[v - 8], D, (10, 62, 130)) if v >= 8 else (copa(ve[v], D, (12, 58, 120) if v == 3 else (14, 50, 20)) if v in ve else conifera("arvores/" + {0: "pinheiro", 1: "pinheiro", 2: "pinheiro_fino", 4: "salgueiro"}[v] + "_copa.png", D, 14 if v != 4 else 38, .015, .80 if v != 4 else .90)); A.append((D, c, t["x"] * E, (t["y"] - Y0) * E))
    for t in json.load(open(R + "data/fruit.json"))["trees"]:
        if t["x"] > 9300 or np.hypot((t["x"] - 5604) / 1000, (t["y"] - 3088) / 900) < 1: continue
        D = 82; c = copa(ve[7], D, (14, 50, 20)); n_ = c.shape[0]; cf = ((40, 46, 214), (36, 128, 240), (150, 60, 170))[int(t["kind"]) % 3]
        for _ in range(9): g, r_ = rg.uniform(0, 6.28), rg.uniform(4, D * .40); q = (int(n_ / 2 + np.cos(g) * r_), int(n_ / 2 + np.sin(g) * r_)); cv2.circle(c, q, 3, (*(int(v_ * .55) for v_ in cf), 255), -1, cv2.LINE_AA); cv2.circle(c, (q[0] - 1, q[1] - 1), 2, (*cf, 255), -1, cv2.LINE_AA)
        A.append((D, c, t["x"] * E, (t["y"] - Y0) * E - 8))
    for b in W["bushes"]: A.append((34, copa(ve[5], 34, (14, 50, 20)), b["x"] * E, (b["y"] - Y0) * E))
    gi = W["giant"]; A.append((gi["w"] * E * 1.02, copa(tufos("giant/leaf.png", .5, 26), gi["w"] * E * 1.02, (16, 44, 14)), gi["x"] * E, (gi["y"] - Y0) * E - 20)); A.sort(key=lambda a: a[0])
    for D, c, x, y in A: sombra(f, c, x, y, D * .22)
    s = open(R + "scripts/catarata.gd").read(); s = s[s.index("const TRILHA"):]; s = s[:s.index("\n")]
    for x, y, e in re.findall(r"Vector2\((\d+), (\d+)\), ([\d.]+)", s): x, y, D = float(x) * E, (float(y) - Y0) * E, 230 * float(e) * E * 1.15; c = cristal(D); escurece(f, c[..., 3].astype(np.float32) / 255, x - D * .6 + 5, y - D * .6 + 6, .5); brilho(f, x, y, D * 1.5, (150, 90, 20), .8); cola(f, c, x - c.shape[1] / 2, y - c.shape[0] / 2)
    for D, c, x, y in A: poe_copa(f, c, x, y, 0)
    px, py = 7480 * E, (-724 - Y0) * E
    for r, k, l in ((64, .55, 3), (52, .9, 2), (30, .8, 2)): o = f.copy(); cv2.ellipse(o, (int(px), int(py)), (r, r), 0, 0, 360, (255, 224, 160), l, cv2.LINE_AA); f[:] = cv2.addWeighted(o, k, f, 1 - k, 0)
    brilho(f, px, py, 110, (190, 120, 40), .9); return final(f, "bosque", 4096)
def pedra(D):                                                 # pedra solta vista de cima
    n = int(D * 1.3) + 4; an = np.linspace(0, 6.283, 9, endpoint=False) + rg.uniform(-.15, .15, 9); P = np.c_[n / 2 + np.cos(an) * D * rg.uniform(.40, .54, 9), n / 2 + np.sin(an) * D * rg.uniform(.34, .47, 9)]; c = np.zeros((n * 4, n * 4, 4), np.uint8); o = P.mean(0) + (-D * .06, -D * .07)
    for i in range(9):
        a, b = P[i], P[(i + 1) % 9]; m = (a + b) / 2 - o; m /= np.hypot(*m) + 1e-6; l = .66 - .34 * (m @ (.62, .78)); cv2.fillPoly(c, [np.int32(np.array([o, a, b]) * 4)], (int(150 * l), int(158 * l), int(162 * l), 255), cv2.LINE_AA)
    cv2.fillPoly(c, [np.int32((o + (P - o) * .5) * 4)], (150, 160, 166, 255), cv2.LINE_AA); cv2.polylines(c, [np.int32(P * 4)], True, (44, 46, 52, 255), 5, cv2.LINE_AA); return cv2.resize(c, (n, n), interpolation=cv2.INTER_AREA)
def nuvens(h, w):                                             # mar de nuvens
    a = le("torre/nuvens_0.png")[110:520, :, :3]; f = colcha(a, h, w, 170); k = cv2.GaussianBlur(ruido(h, w, 300), (0, 0), 40)[..., None]; return np.uint8(np.clip(f * (.78 + .32 * k), 0, 255))
def neve(h, w):
    a = np.zeros((1024, 1024, 3), np.uint8)
    for i in range(2):
        for j in range(2): q = le(f"mountains/b_{52736 + 512 * j}_{1536 + 512 * i}.png"); a[i * 512:i * 512 + 512, j * 512:j * 512 + 512] = q[..., :3]
    return colcha(a[2130 - 1536:2330 - 1536, 1720 - 1536 + 0:2060 - 1536], h, w, 64)
def torre_de_cima(D):                                         # a Torre vista de cima: contrafortes, ameias, adarve e a cúpula de vidro
    n = int(D * 1.25); S = 3; c = np.zeros((n * S, n * S, 4), np.uint8); o = n * S / 2; U = D * S / 2; ci = lambda r, cor, e=-1: cv2.circle(c, (int(o), int(o)), int(U * r), (*cor, 255), e, cv2.LINE_AA)
    for r, b in ((1.0, 74), (.96, 104), (.84, 66), (.80, 122)): ci(r, (b, b, b + 7))
    for r, q, b in ((.96, 40, 146), (.80, 30, 158)):
        for i in range(q):
            if i % 2: continue
            g0, g1 = i / q * 360, (i + 1) / q * 360; k = b * (.86 - .22 * np.cos(np.radians((g0 + g1) / 2 - 51))); cv2.ellipse(c, (int(o), int(o)), (int(U * (r - .03)),) * 2, 0, g0, g1, (int(k), int(k), int(k + 7), 255), int(U * .085))
    ci(.72, (96, 98, 106)); ci(.70, (138, 140, 148)); ci(.63, (30, 58, 98)); ci(.60, (188, 168, 128)); yy, xx = (np.mgrid[0:n * S, 0:n * S] - o) / U; d = np.hypot(xx, yy); g = d < .595; lz = np.clip(.62 + .55 * np.exp(-((xx + .2) ** 2 + (yy + .24) ** 2) / .06) - .32 * (xx * .62 + yy * .78), .2, 1.45); c[..., :3][g] = np.uint8(np.clip(np.float32([206, 184, 142])[None] * lz[g][:, None], 0, 255))
    for i in range(12): a = i * .5236; cv2.line(c, (int(o), int(o)), (int(o + np.cos(a) * U * .6), int(o + np.sin(a) * U * .6)), (52, 104, 172, 255), int(U * .016), cv2.LINE_AA)
    for r in (.22, .42, .60): ci(r, (52, 108, 178), int(U * .018))
    ci(.10, (40, 86, 150)); ci(.07, (110, 190, 240)); c = cv2.resize(c, (n, n), interpolation=cv2.INTER_AREA); yy, xx = np.mgrid[0:n, 0:n] - n / 2; d = np.hypot(xx, yy) / (D / 2); an = (np.arctan2(yy, xx) / 6.283 * 64) % 1; k = (d > .64) & (d < 1.0); jt = np.minimum(an, 1 - an) * 64 ** 0; t = .90 + .20 * ruido(n, n, 5); t = np.where(jt < .07, t * .72, t); c[..., :3][k] = np.uint8(np.clip(c[..., :3][k] * t[k][:, None], 0, 255)); q = np.zeros((int(n * 1.3),) * 2 + (4,), np.uint8); o_ = q.shape[0] / 2
    for i in range(46): g = i * .1366 + rg.uniform(-.05, .05); p_ = pedra(D * rg.uniform(.10, .19)); u = D * rg.uniform(.485, .565); x, y = o_ + np.cos(g) * u - p_.shape[1] / 2, o_ + np.sin(g) * u - p_.shape[0] / 2; m_ = np.zeros(q.shape[:2] + (3,), np.uint8); cola(q[..., :3], p_, x, y); cola(m_, np.dstack([np.full(p_.shape[:2] + (3,), 255, np.uint8), p_[..., 3]]), x, y); q[..., 3] = np.maximum(q[..., 3], m_[..., 0])
    x = int(o_ - n / 2); m_ = np.zeros(q.shape[:2] + (3,), np.uint8); cola(q[..., :3], c, x, x); cola(m_, np.dstack([np.full(c.shape[:2] + (3,), 255, np.uint8), c[..., 3]]), x, x); q[..., 3] = np.maximum(q[..., 3], m_[..., 0]); return luz(q, .20)
def torre():
    X0, Y0, W_, H_, E = 51200 + 380, 1000, 3500, 2960, 1.; f = nuvens(int(H_ * E), int(W_ * E)); q = le("mountains/b_52736_2048.png"); D = json.load(open(R + "data/torre_montanha.json"))[0]; v = np.frombuffer(gzip.open(R + "data/mtn_torre.bin").read(), np.uint8).reshape(2048, 2048); cp = np.ones((H_, W_), np.float32)
    v2 = cv2.resize(v, None, fx=2, fy=2, interpolation=cv2.INTER_NEAREST)[Y0:Y0 + H_, 380:380 + W_]; mo = cv2.morphologyEx((v2 > 0).astype(np.uint8), cv2.MORPH_CLOSE, el(41)); escurece(f, cv2.GaussianBlur(np.roll(np.roll(mo, 46, 0), 36, 1).astype(np.float32), (0, 0), 26), 0, 0, .30); g = f.copy(); niveis(g, X0, Y0, E, ("torre",), tapa=(1020, 760, 1560, 1055)); k = cv2.GaussianBlur(cv2.dilate(mo, el(7)).astype(np.float32), (0, 0), 3)[..., None]; f = np.uint8(f * (1 - k) + g * k)
    nz = ruido(H_, W_, 90) * .7 + ruido(H_, W_, 34) * .4; d = cv2.distanceTransform(mo, cv2.DIST_L2, 5); k = np.clip(1.15 - d / 210 - (nz - .5) * 1.6, 0, 1) * (np.arange(H_)[:, None] > 0); k = cv2.GaussianBlur(np.float32(k * k * (3 - 2 * k)), (0, 0), 5)[..., None] * np.clip(1 - d / 330, 0, 1)[..., None] * .9; f = np.uint8(f * (1 - k) + nuvens(H_, W_) * k)                        # nuvens que sobem na encosta
    ne = le("mountains/b_52224_1536.png"); x, y = 2560 - 380, 1800 - Y0; r_ = 640; yy, xx = np.mgrid[0:H_, 0:W_].astype(np.float32); m = np.clip(1 - (np.hypot(xx - x, (yy - y) * 1.25) - 420) / 130, 0, 1) * (cv2.erode((v2 > 0).astype(np.uint8) | mo, el(31)) > 0); sn = neve(H_, W_); k = cv2.GaussianBlur(np.float32(m), (0, 0), 12)[..., None]; f = np.uint8(f * (1 - k) + sn * k)      # neve no lugar da sombra pintada
    t = torre_de_cima(620); sombra(f, t, x, y, 170); poe_copa(f, t, x, y, 0); cola(f, cv2.resize(le("torre/chao_pico.png"), None, fx=.0 + 1, fy=1), -9999, 0)
    px, py = 1840 - 380, 3190 - Y0
    for r, k, l in ((128, .6, 6), (104, .9, 4), (60, .85, 4)): o = f.copy(); cv2.circle(o, (px, py), r, (255, 226, 164), l, cv2.LINE_AA); f[:] = cv2.addWeighted(o, k, f, 1 - k, 0)
    brilho(f, px, py, 230, (190, 120, 40), .8); return final(f, "torre", 2400)
def nevada(c):                                                # pinheiro com neve nos galhos
    q = c.copy(); g = cv2.cvtColor(c[..., :3], cv2.COLOR_BGR2GRAY).astype(np.float32); n = c.shape[0]; k = np.clip((g - np.percentile(g[c[..., 3] > 0], 52)) / 38, 0, 1)[..., None] * .92 * np.clip((ruido(n, n, max(5., n * .16)) - .22) * 3.4, 0, 1)[..., None]; q[..., :3] = np.uint8(q[..., :3] * (1 - k) + np.clip(np.float32([252, 240, 226]) * (.72 + g[..., None] / 400), 0, 255) * k); return q
def catarata():
    K = 1.2; w, h = round(2576 * K), round(1449 * K); J = json.load(open(R + "data/catarata_arte.json"))["catarata"]; P = lambda L_: np.int32(np.float32(L_) * K); xx, yy = np.meshgrid(np.arange(w) / K, np.arange(h) / K)
    ch = le("catarata/catarata_chao.png"); ch = cv2.resize(ch, (w, h), interpolation=cv2.INTER_LINEAR); a = le("catarata/catarata_agua.png")[..., 3]; al = np.zeros((1449, 2576), np.uint8); al[:, 552:552 + 1551] = a; al = cv2.resize(al, (w, h)); chao = (ch[..., 3] > 110)
    pe = np.interp(xx[0], [0, 240, 400, 560, 720, 800, 960, 1000, 1640, 1700, 1880, 2080, 2330, 2576], [700, 688, 664, 640, 622, 618, 640, 668, 668, 640, 622, 646, 690, 742]) + (ruido(1, w, 60)[0] - .5) * 16; to = np.interp(xx[0], [0, 300, 700, 960, 1000, 1640, 1700, 2100, 2576], [430, 400, 380, 420, 560, 560, 420, 390, 450]) + (ruido(1, w, 90)[0] - .5) * 60 + (ruido(1, w, 26)[0] - .5) * 22      # pé e beira do paredão
    f = neve(h, w)
    par = ((yy > to) & (yy < pe) & ~((xx > 966) & (xx < 1648))).astype(np.uint8); cima = (yy <= to).astype(np.uint8); d = cv2.distanceTransform(1 - cv2.morphologyEx(cima, cv2.MORPH_GRADIENT, el(3)), cv2.DIST_L2, 5)
    pl = np.uint8(np.where(ruido(h, w, 120) * .7 + ruido(h, w, 40) * .4 > .64, 1, 0)); pl &= cima; f2 = np.float32([128, 126, 128]) * (facetas(h, w, 30) * (.84 + .24 * ruido(h, w, 30)))[..., None]; f2 = np.clip(f2, 0, 255); k = cv2.GaussianBlur(pl.astype(np.float32), (0, 0), 3)[..., None]; f = np.uint8(f * (1 - k) + f2 * k)
    k = cv2.GaussianBlur((yy > pe - 4).astype(np.float32), (0, 0), 2)[..., None]; f = np.uint8(f * (1 - k) + rocha(np.ones((h, w), np.uint8), (yy < pe).astype(np.uint8), 1.25) * k)                       # tudo o que não é grama nem água, embaixo, é pedra da margem
    lago = ((al > 100) & (yy > 690)).astype(np.uint8); lago |= cv2.fillPoly(np.zeros((h, w), np.uint8), [P([(820, 725), (900, 690), (985, 660), (1650, 660), (1760, 700), (1720, 760), (900, 770)])], 1); lago = cv2.morphologyEx(lago, cv2.MORPH_CLOSE, el(41)); lago &= (~chao).astype(np.uint8); d = cv2.distanceTransform(lago, cv2.DIST_L2, 5); agua(f, np.where(lago > 0, np.clip(d / 190, 0, 1), -1).astype(np.float32), (176, 172, 96), (128, 98, 34))
    rio = (np.abs(xx - 1318 - 46 * np.sin(yy / 120.)) < 150 + yy * .33) & (yy < 600); agua(f, np.where(rio, np.clip(cv2.distanceTransform(rio.astype(np.uint8), cv2.DIST_L2, 5) / 150, 0, 1), -1).astype(np.float32), (188, 182, 112), (138, 108, 44))
    k = cv2.GaussianBlur(par.astype(np.float32), (0, 0), 1.1)[..., None]; f = np.uint8(f * (1 - k) + rocha(par, cima, 1.5) * k); bo = cv2.morphologyEx(cima, cv2.MORPH_GRADIENT, el(5)) & (1 - rio.astype(np.uint8)); f[bo > 0] = np.uint8(f[bo > 0] * .4 + np.array([244, 236, 228]) * .6)
    rg2 = catregato = None; import importlib.util as iu; sp = iu.spec_from_file_location("chao_", R + "tools/arte_catarata_chao.py"); mo = iu.module_from_spec(sp); sp.loader.exec_module(mo); k = cv2.resize(ch, (w, h))[..., 3:].astype(np.float32) / 255; f = np.uint8(f * (1 - k) + ch[..., :3] * k)
    so = cv2.GaussianBlur(np.roll(np.roll(par, 26, 0), 16, 1).astype(np.float32), (0, 0), 9) * (yy > pe); f = np.uint8(f * (1 - .50 * so[..., None]))                                                                                                   # sombra do paredão
    # a queda vista de cima: a água vira na beira e bate no lago em espuma
    qd = (xx > 962) & (xx < 1652) & (yy > 548) & (yy < 700); fi = np.clip(ruido(h, w, 22, .34) * .7 + ruido(h, w, 26, .2) * .6 - .30, 0, 1); bd = (ruido(h, w, 22) - .5) * 26 + (ruido(h, w, 70) - .5) * 40; ar = 34 * ((xx - 1307) / 345) ** 2; k = liso(486, 640, yy + ar * 1.6 + bd * 1.5 + (fi - .3) * 60) * (1 - liso(672, 706, yy - bd * .5)) * liso(0, 26, 338 - np.abs(xx - 1307) + bd); k = cv2.GaussianBlur(k.astype(np.float32), (0, 0), 1.6)[..., None]; cq = np.float32([206, 190, 128]) + (fi * 170)[..., None] * np.float32([.6, .7, .95]); f = np.uint8(np.clip(f * (1 - k) + cq * k, 0, 255))
    e = np.exp(-((yy - 706 + ar * .5 - 12 * np.sin(xx / 60)) / 50) ** 2) * np.clip((370 - np.abs(xx - 1307)) / 40, 0, 1); e = np.clip(e * (.55 + 1.1 * ruido(h, w, 20) * ruido(h, w, 9)), 0, 1); an = np.hypot((xx - 1305) / 1.25, yy - 690); on = np.clip(np.sin(an / 11 + ruido(h, w, 50) * 5) - .62, 0, 1) * np.clip(1 - an / 420, 0, 1) * lago * .35; k = np.clip(np.maximum(e, on), 0, 1)[..., None]; f = np.uint8(f * (1 - k) + np.float32([252, 250, 240]) * k)
    PB = []
    for _ in range(420):                                      # corredeira: as pedras furam a água e fazem espuma
        x, y = rg.uniform(985, 1630), rg.uniform(540, 700); D = rg.uniform(18, 70)
        if all(np.hypot(x - a, (y - b) * 1.2) > (D + c_) * .62 for a, b, c_ in PB) and len(PB) < 9 and (x < 1075 or x > 1545): PB.append((x, y, D))
    es = np.zeros((h, w), np.float32)
    for x, y, D in PB: cv2.ellipse(es, (int(x * K), int((y + D * .18) * K)), (int(D * .72 * K), int(D * .80 * K)), 0, 0, 360, 1., -1)
    es = np.clip(cv2.GaussianBlur(es, (0, 0), 7) * (.4 + 1.3 * ruido(h, w, 7)), 0, 1)[..., None] * .85; f = np.uint8(f * (1 - es) + np.float32([254, 250, 240]) * es)
    for x, y, D in PB: c = pedra(D * K); c = np.dstack([np.uint8(c[..., :3] * np.float32([.66, .60, .54])), c[..., 3]]); cola(f, c, x * K - c.shape[1] / 2, y * K - c.shape[0] / 2)
    m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [P(mo.REGATO)], 1); agua(f, np.where(m > 0, .25, -1).astype(np.float32), (206, 200, 140), (170, 150, 80)); gruta(f, 850 * K, 628 * K, 118 * K); k = (np.exp(-(((xx - 850) / 46) ** 2 + ((yy - 634) / 13) ** 2)) * (.6 + .8 * ruido(h, w, 7)))[..., None]; k = np.clip(k, 0, .9); f = np.uint8(f * (1 - k) + np.float32([250, 248, 236]) * k)                 # boca da caverna com a cortina
    lt = le("catarata/catarata_leito.png"); lt[..., 3] = np.uint8(cv2.GaussianBlur(lt[..., 3], (0, 0), 9) * .55); cola(f, cv2.resize(lt, None, fx=K / 1.5, fy=K / 1.5, interpolation=cv2.INTER_AREA), J["leito"][0] * K, J["leito"][1] * K); ponte(f, (1596 * K, 1293 * K), (1972 * K, 1240 * K), 84 * K)
    C = json.load(open(R + "data/catarata_capim.json")); E = .88 / K; planta(f, [[(p[0] - 76000), p[1], *p[2:]] for p in C["plantas"]], 0, 0, K / .88)
    fl = le("deco/flora.webp"); gr = fl[:32, 144:192]
    for x, y, v, _, e in C["tufts"]: q = cv2.resize(gr, None, fx=e * 1.25, fy=e * 1.35, interpolation=cv2.INTER_AREA); cola(f, q, (x - 76000) / .88 * K - q.shape[1] / 2, y / .88 * K - q.shape[0] * .7)
    A = []; src = open(R + "scripts/catarata.gd").read(); ve = tufos("arvores/carvalho_copa.png", .7); az = [tufos("arvores/carvalho_copa.png", .75)]
    for x, y, rx, ry in J["cristais"]:
        by = y + ry
        for i in range(9): g = i * .7 + rg.uniform(-.2, .2); c = pedra(rx * K * rg.uniform(.7, 1.05)); A.append((by, c, (x + np.cos(g) * rx * .82) * K, (by + 4 + np.sin(g) * rx * .52) * K, 5))
        A.append((by + 1, cristal(rx * 2.15 * K), x * K, by * K, 16)); brilho(f, x * K, by * K, rx * 3.2 * K, (120, 72, 16), .7)
    for n, i in J["pedras"].items(): im = le(f"catarata/catarata_{n}.png"); A.append((i["base"][1], pedra(im.shape[1] / 1.5 * K * .95), i["base"][0] * K, (i["base"][1] - im.shape[0] / 1.5 * .25) * K, 6))
    for n, x, y, e in re.findall(r'\["(\w+)", Vector2\((\d+), (\d+)\), ([\d.]+), [\d.]+, [\d.]+, true', src[src.index("const PECAS"):src.index('"caverna": [["rocha')]):
        x, y, e = float(x), float(y), float(e)
        if "pinheiro" in n: c = conifera("arvores/pinheiro_copa.png", 250 * e * K * 1.15, 14, .015, .80); A.append((y + 999, nevada(c) if "neve" in n else c, x * K, y * K, 24))
        elif n == "moita":
            c = copa(ve, 400 * e * K, (14, 50, 20))
            for _ in range(26): g, r_ = rg.uniform(0, 6.28), rg.uniform(0, 175 * e * K); cv2.circle(c, (int(c.shape[1] / 2 + np.cos(g) * r_), int(c.shape[0] / 2 + np.sin(g) * r_)), 2, ((250, 244, 240, 255), (236, 160, 110, 255))[rg.integers(2)], -1, cv2.LINE_AA)
            A.append((y + 5, c, x * K, (y - 20) * K, 9))
        else: A.append((y, samambaia(560 * e * K), x * K, (y - 16) * K, 7))
    for n, i in J["pedacos"].items():
        if n.startswith("pinho"): c = conifera("arvores/pinheiro_copa.png", {"pinho_e": 210, "pinho_b": 190, "pinho_d": 170, "pinho_e2": 210}[n] * K, 14, .015, .80); A.append((i["base"][1] + 999, c, i["base"][0] * K, i["base"][1] * K, 26))
    A.append((1400, tronco(int(205 * K), int(52 * K), 27), 1160 * K, 1372 * K, 12))
    for _ in range(46):                                       # pinheiros nevados no alto do paredão
        x = rg.uniform(20, 2556); y = rg.uniform(10, np.interp(x, xx[0], to) - 46)
        if abs(x - 1318) < 330: continue
        A.append((y - 3000, nevada(conifera("arvores/pinheiro_copa.png", rg.uniform(84, 150) * K, 14, .015, .80)), x * K, y * K, 24))
    A.sort(key=lambda q: q[0])
    for _, c, x, y, s_ in A: sombra(f, c, x, y, s_ * K)
    for _, c, x, y, s_ in A: poe_copa(f, c, x, y, 0)
    return final(f, "catarata", 2576)
if __name__ == "__main__":
    f = globals()[sys.argv[1]](); cv2.imwrite("/tmp/mapa.png", f)
