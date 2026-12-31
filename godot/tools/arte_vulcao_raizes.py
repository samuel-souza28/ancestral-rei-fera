#!/usr/bin/env python3
"""Vulcão e Raízes que Prendem (artes e vídeos do Samuel no Gemini, 31/12).
uso: python3 tools/arte_vulcao_raizes.py PASTA   (vulcao.jpg, vulcao.mp4, raizes.mp4)
Vulcão: assets/elem/vulcao_base.png (a rocha e os rios, da imagem), vulcao_fluxo.png (para onde a lava corre: rg direção, b onde tem lava), data/vulcao.bin/json (Filme: só o jato, sem a rocha; ini, meio que se repete, sai), lava_gotas.png, lava_respingo.webp, lava_poca.png/_fluxo.png e data/lava.json.
Raízes: assets/elem/raizes.webp e data/raizes_prendem.json (atras, frente e chao: do sumido ao inteiro; o sumiço do vídeo ao contrário, porque nele as pontas são afiadas)."""
import sys, json, io, heapq, cv2, numpy as np
from PIL import Image
P = sys.argv[1]; so = sys.argv[2] if len(sys.argv) > 2 else ''
def le(n):
    c = cv2.VideoCapture(f'{P}/{n}.mp4'); F = []
    while True:
        ok, f = c.read()
        if not ok: return F
        F.append(f)
def azul(I, d=40):
    f = I.astype(np.float32); bg = np.float32([235, 6, 1]); m = f[..., 0] - np.maximum(f[..., 1], f[..., 2]); a = 1 - np.clip((m - d) / 150, 0, 1); c = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .12); return c.clip(0, 255), a
def quente(c): c = c.copy(); c[..., 0] = np.minimum(c[..., 0], c[..., 1] * .85); return c
def magenta(I):
    f = I.astype(np.float32); bg = np.float32([226, 18, 247]); m = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]; a = 1 - np.clip((m - 16) / 140, 0, 1); c = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .12); ex = np.clip(np.minimum(c[..., 0], c[..., 2]) - c[..., 1], 0, None); c[..., 0] -= ex; c[..., 2] -= ex; return c.clip(0, 255), a
def limpa(a, mi, lim=.35): n, lb, st, _ = cv2.connectedComponentsWithStats((a > lim).astype(np.uint8)); ok = np.zeros(n, bool); ok[1:] = st[1:, 4] >= mi; return a * cv2.dilate(ok[lb].astype(np.uint8), np.ones((3, 3), np.uint8))
def pm(c, a): return np.dstack([c * a[..., None] / 255, a]).astype(np.float32)
def u8(q): q = q.copy(); q[..., :3] /= np.maximum(q[..., 3:], 1 / 255); return (q * 255).clip(0, 255).round().astype(np.uint8)
def red(q, e): q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); q[q[..., 3] < .02] = 0; return q
def webp(q, ql): b = io.BytesIO(); Image.fromarray(cv2.cvtColor(u8(q), cv2.COLOR_BGRA2RGBA)).save(b, 'WEBP', quality=ql, method=6, alpha_quality=90); return b.getvalue()
def caixa(q): ys, xs = np.nonzero(q[..., 3] > .03); return max(xs.min() - 2, 0), max(ys.min() - 2, 0), xs.max() + 3, ys.max() + 3
def atlas(L, W, n):
    x = y = h = 0; R = []
    for q in L:
        if x + q.shape[1] > W: x = 0; y += h + 4; h = 0
        R.append((x, y)); x += q.shape[1] + 4; h = max(h, q.shape[0])
    A = np.zeros((y + h, W, 4), np.float32)
    for (x, y), q in zip(R, L): A[y:y + q.shape[0], x:x + q.shape[1]] = q
    cv2.imwrite(n, u8(A), [cv2.IMWRITE_WEBP_QUALITY, 92]); print(n, A.shape); return R
def fluxo(lava, semente, nome, e):          # por onde a lava corre: a distância até a cratera, andando só por dentro da lava
    h, w = lava.shape; k = cv2.dilate((lava > .35).astype(np.uint8), np.ones((3, 3), np.uint8)); D = np.full((h, w), np.inf); fila = []
    n, lb, st, _ = cv2.connectedComponentsWithStats(k); topo = lb[semente[1], semente[0]]
    for q in range(1, n):
        if q == topo: y, x = semente[1], semente[0]
        else: ys, xs = np.nonzero(lb == q); y, x = ys[0], xs[0]
        D[y, x] = 0; heapq.heappush(fila, (0., y, x))
    while fila:
        d, y, x = heapq.heappop(fila)
        if d > D[y, x]: continue
        for dy, dx, c in ((1, 0, 1), (-1, 0, 1), (0, 1, 1), (0, -1, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414)):
            j, i = y + dy, x + dx
            if 0 <= j < h and 0 <= i < w and k[j, i] and d + c < D[j, i] - 1e-6: D[j, i] = d + c; heapq.heappush(fila, (d + c, j, i))
    m = np.isfinite(D).astype(np.float32); D[~np.isfinite(D)] = 0; s = 4.; Ds = cv2.GaussianBlur(D * m, (0, 0), s) / np.maximum(cv2.GaussianBlur(m, (0, 0), s), 1e-3)
    gx, gy = np.gradient(Ds, axis=1), np.gradient(Ds, axis=0); g = np.hypot(gx, gy) + 1e-4; gx, gy = [cv2.GaussianBlur((v / g * m).astype(np.float32), (0, 0), 3) / np.maximum(cv2.GaussianBlur(m, (0, 0), 3), 1e-2) for v in (gx, gy)]
    o = np.dstack([cv2.GaussianBlur(lava.astype(np.float32), (0, 0), .8), gy * .5 + .5, gx * .5 + .5]); o = cv2.resize(o, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); cv2.imwrite(nome, (o * 255).clip(0, 255).round().astype(np.uint8))
if so in ('', 'vulcao'):
    I = cv2.imread(f'{P}/vulcao.jpg'); I = cv2.resize(I, (1280, 720), interpolation=cv2.INTER_AREA); c, a = azul(I, 60); c[..., 0] = np.where(a < .97, np.minimum(c[..., 0], np.maximum(c[..., 1], c[..., 2])), c[..., 0]); a = limpa(a, 4000); q = pm(c, a); X0, Y0, X1, Y1 = caixa(q); q = q[Y0:Y1, X0:X1]; E = .72; cv2.imwrite('assets/elem/vulcao_base.png', u8(red(q, E)))
    lav = np.clip((c[..., 2] - c[..., 0] - 95) / 70, 0, 1) * np.clip((c[..., 2] - 150) / 50, 0, 1) * a; lav = limpa(lav, 12)[Y0:Y1, X0:X1]; sx, sy = 645 - X0, 285 - Y0; fluxo(lav, (sx, sy), 'assets/elem/vulcao_fluxo.png', E); print('base', q.shape, X0, Y0)
    V = le('vulcao'); B = V[0].astype(np.float32); _, A0 = azul(V[0], 60); lisa = lambda f: cv2.GaussianBlur(f.astype(np.float32), (0, 0), .8)
    cb = B; lb0 = np.clip((cb[..., 2] - cb[..., 0] - 95) / 70, 0, 1); boca = np.zeros((720, 1280), np.float32); cv2.ellipse(boca, (643, 272), (92, 50), 0, 0, 360, 1, -1)
    def jato(i, R=None, livre=False):
        R = B if R is None else R; c, a = azul(V[i]); d = np.abs(lisa(V[i]) - lisa(R)).sum(2); f = V[i].astype(np.float32); hot = np.clip((f[..., 2] - f[..., 0] - 70) / 50, 0, 1); q = np.clip((d - 80) / 90, 0, 1) * hot
        if not livre: q = q * np.where((lb0 > .3) & (boca < .5), np.clip((d - 200) / 80, 0, 1), 1)
        al = np.where(A0 > .6, q, a * np.maximum(hot, a > .9)); al = limpa(al, 22 if not livre else 10); return pm(quente(c), al)
    ims = []; fil = {}
    def poe(q):
        x0, y0, x1, y1 = caixa(q); ims.append(webp(red(q[y0:y1, x0:x1], .66), 84)); return [len(ims) - 1, int(x0) - X0, int(y0) - Y0, int(x1 - x0), int(y1 - y0)]
    J = {i: jato(i) for i in range(48, 189)}
    top = np.clip((np.arange(720) - 1) / 12, 0, 1)[:, None, None].astype(np.float32)
    for i in J: J[i] = J[i] * top if i < 122 else J[i]
    fil['ini'] = {'q': [poe(J[i]) for i in range(48, 96) if (J[i][..., 3] > .03).sum() > 60]}; u = [poe(J[i]) for i in range(96, 189)]; mist = [poe(J[126 + k] * (1 - (k + 1) / 11) + J[86 + k] * ((k + 1) / 11)) for k in range(10)]; fil['meio'] = {'q': u[:30] + mist}; fil['sai'] = {'q': u}
    b = b''; idx = []
    for w in ims: idx.append([len(b), len(w)]); b += w
    open('data/vulcao.bin', 'wb').write(b); info = {'img': idx, 'filmes': fil, 'base': [X1 - X0, Y1 - Y0], 'boca': [643 - X0, 262 - Y0]}; json.dump(info, open('data/vulcao.json', 'w'), separators=(',', ':'), default=lambda v: v.item()); print('jato', len(ims), round(len(b) / 1e6, 1), 'MB')
    # gotas: pingos inteiros, soltos no ar, com a cabeça para a frente
    G = []
    for i in (125, 150, 160, 172):
        q = J[i]; n, l, st, ce = cv2.connectedComponentsWithStats(((q[..., 3] > .3) & (A0 < .3)).astype(np.uint8))
        for k in range(1, n):
            x, y, w, h, ar = st[k]
            if not (260 < ar < 1100 and h > w * 1.5 and 4 < x and x + w < 1270 and y > 4): continue
            t = np.zeros_like(q); m = cv2.GaussianBlur((l == k).astype(np.float32), (0, 0), .9); m = np.clip((m - .25) / .5, 0, 1); t = pm(np.minimum(q[..., :3] / np.maximum(q[..., 3:], .2) * 255, 255), m); ys, xs = np.nonzero(l == k); p = np.float32([xs, ys]).T; me = p.mean(0); _, _, vt = np.linalg.svd(p - me, full_matrices=False); d = vt[0]; s = (p - me) @ d
            if (s ** 3).sum() > 0: d = -d          # a cabeça gorda fica do lado curto
            an = np.degrees(np.arctan2(d[1], d[0])); M = cv2.getRotationMatrix2D((float(me[0]), float(me[1])), an, 1); M[:, 2] += np.float32([70, 24]) - me; r = cv2.warpAffine(t, M, (140, 48), flags=cv2.INTER_LINEAR).clip(0, 1); G.append((ar, r))
    G = [r for _, r in sorted(G, key=lambda z: -z[0])][:16]; cv2.imwrite('/tmp/gotas.png', np.vstack([np.hstack([(g[..., :3] + np.float32([.24, .4, .2]) * (1 - g[..., 3:])) * 255 for g in G[k:k + 4]]) for k in range(0, len(G) // 4 * 4, 4)])); np.save('/tmp/fv/gotas.npy', np.array(G))

    # respingo: a coroa que cai na poça do vídeo (a diferença para o instante antes de cair)
    R0 = (V[68].astype(np.float32) + V[69]) / 2; L = []; yy, xx = np.mgrid[:720, :1280]
    for i in range(71, 99, 2):
        q = jato(i, R0, True); a = q[..., 3] * ((xx > 440) & (xx < 720) & (yy > 480) & (yy < 672)); k = (a > .3).astype(np.uint8); f = V[i].astype(np.float32)
        if i < 88: k2 = cv2.morphologyEx(k, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (17, 17))) * (yy > 560) * ((xx - 572) ** 2 / 72. ** 2 + (yy - 625) ** 2 / 62. ** 2 < 1); a = np.maximum(a, cv2.GaussianBlur(k2.astype(np.float32), (0, 0), 1.2) * np.clip((f[..., 2] - f[..., 0] - 90) / 60, 0, 1))
        n, lb, st, ce = cv2.connectedComponentsWithStats((a > .3).astype(np.uint8))          # risquinhos do rio de trás e do centro: só os soltos
        for q in range(1, n):
            cx, cy = ce[q]
            if st[q, 4] < 90 and ((cx > 604 and cy < 604 and (st[q, 2] > st[q, 3] * 1.3 or i < 77)) or (i >= 85 and abs(cx - 566) < 60 and 540 < cy < 626)): a = a * (1 - cv2.dilate((lb == q).astype(np.uint8), np.ones((3, 3), np.uint8)))
        if i < 88:          # a coroa é cheia: sem furos
            co, _ = cv2.findContours((a > .35).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); g = max(co, key=cv2.contourArea); m = np.zeros(a.shape, np.uint8); cv2.drawContours(m, [g], -1, 1, -1); m = cv2.erode(m, np.ones((3, 3), np.uint8)); fu = (m > 0) & (a < .9); f[fu] = f[fu] * .35 + np.float32([20, 92, 240]) * .65; a = np.where(m > 0, 1, a)
        L.append(red(pm(quente(f), limpa(a.astype(np.float32), 9))[478:674, 438:724], .62))
    r = atlas(L, 900, 'assets/elem/lava_respingo.webp'); h, w = L[0].shape[:2]; lj = {'respingo': [[x, y, w, h] for x, y in r], 'centro': [round((572 - 438) * .62), round((636 - 478) * .62)]}
    # poça: a lava da frente do vulcão, com beirada de crosta
    I2 = cv2.imread(f'{P}/vulcao.jpg').astype(np.float32); s = I2.shape[1] / 2576; z = I2[int(1235 * s):int(1362 * s), int(985 * s):int(1330 * s)]; z = cv2.resize(z, (200, 104), interpolation=cv2.INTER_AREA); z[..., 0] = np.minimum(z[..., 0], z[..., 1] * .85)
    Y, X = np.mgrid[:104, :200].astype(np.float32); an = np.arctan2((Y - 52) / 46, (X - 100) / 92); rr = np.hypot((X - 100) / 92, (Y - 52) / 46); lim = .90 + .035 * np.sin(an * 3 + 1) + .028 * np.sin(an * 5 + 2) + .012 * np.sin(an * 9); d = lim - rr
    a = np.clip(d / .03, 0, 1); cr = np.clip(1 - d / .13, 0, 1)[..., None]; z = z * (1 - cr) + (np.float32([24, 30, 52]) + z * .22) * cr; cv2.imwrite('assets/elem/lava_poca.png', u8(pm(z, a))); m = np.clip((d - .06) / .1, 0, 1); n = np.hypot(X - 100, (Y - 52) * 1.8) + 1; cv2.imwrite('assets/elem/lava_poca_fluxo.png', (np.dstack([m, (Y - 52) * 1.8 / n * .5 + .5, (X - 100) / n * .5 + .5]) * 255).clip(0, 255).astype(np.uint8))
    esc = [G[k] for k in (2, 3, 4, 9, 12)]; A = np.vstack(esc); cv2.imwrite('assets/elem/lava_gotas.png', u8(A)); lj['gotas'] = len(esc); json.dump(lj, open('data/lava.json', 'w'), separators=(',', ':'), default=lambda v: v.item())
if so in ('', 'raizes'):
    R = le('raizes'); CX = {'atras': (40, 40, 618, 460), 'frente': (670, 40, 1225, 500), 'chao': (220, 480, 1070, 710)}; E = .46; ordem = [190, 189, 188, 187, 186, 185, 184, 183, 182, 181, 180, 179, 178, 177, 176, 175, 174, 173, 172, 170, 168, 165]; L = []; onde = {k: [] for k in CX}; c0 = {'atras': (338, 408), 'frente': (950, 408), 'chao': (250, 592)}
    for k, (x0, y0, x1, y1) in CX.items():
        for i in ordem:
            c, a = magenta(R[i][y0:y1, x0:x1]); a = limpa(a, 700); lu = c.mean(2, keepdims=True); c = ((lu + (c - lu) * 1.22 - 70) * 1.14 + 74).clip(0, 255); q = red(pm(c, a), E); b0 = caixa(q); L.append(q[b0[1]:b0[3], b0[0]:b0[2]]); onde[k].append([round(b0[0] - (c0[k][0] - x0) * E, 1), round(b0[1] - (c0[k][1] - y0) * E, 1)])
    r = atlas(L, 2040, 'assets/elem/raizes.webp'); n = 0; inf = {'e': E, 'n': len(ordem)}
    for k in CX: inf[k] = [[*r[n + j], L[n + j].shape[1], L[n + j].shape[0], *onde[k][j]] for j in range(len(ordem))]; n += len(ordem)
    json.dump(inf, open('data/raizes_prendem.json', 'w'), separators=(',', ':'), default=lambda v: v.item())
