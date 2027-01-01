#!/usr/bin/env python3
"""4o andar (arte do Samuel, 31/12): cabana, interior, móveis, fenda do mirante, reino ao longe, coelhos e mariposas de âmbar.
saída: assets/pequebite/*.webp e data/acampamento.json {pecas: {nome: [folha, x, y, w, h, escala]}, coelho: [vista][quadro], mariposa: ...}"""
import json, os, sys
import cv2, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr'); import sr
S = sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); D = '/home/claude/pequebites/'; O = 'assets/pequebite/'; J = dict(pecas={}); WQ = [cv2.IMWRITE_WEBP_QUALITY, 93]
def x4(I, p=336, m=16):
    h, w = I.shape[:2]; o = np.zeros((h * 4, w * 4, 3), np.float32)
    for y in range(0, h, p):
        for x in range(0, w, p):
            y0, x0 = max(0, y - m), max(0, x - m); t = sr.x4(S, I[y0:y + p + m, x0:x + p + m].copy()); a, b = min(p, h - y) * 4, min(p, w - x) * 4; o[y * 4:y * 4 + a, x * 4:x * 4 + b] = t[(y - y0) * 4:(y - y0) * 4 + a, (x - x0) * 4:(x - x0) * 4 + b]
    return o
def mag(G):
    """tira o magenta: cor sem fundo e transparência"""
    G = G.astype(np.float32); bg = np.median(np.r_[G[:12].reshape(-1, 3), G[-12:].reshape(-1, 3)], 0); mg = np.minimum(G[..., 0], G[..., 2]) - G[..., 1]; al = 1 - np.clip((mg - 24) / (.72 * (min(bg[0], bg[2]) - bg[1]) - 24), 0, 1); c = (G - bg * (1 - al[..., None])) / np.maximum(al[..., None], .2); k = max(3, G.shape[0] // 300) | 1
    b = cv2.erode((al > .97).astype(np.uint8), np.ones((k * 2 + 1, k * 2 + 1), np.uint8)) == 0; lim = c[..., 1] * 1.06 + 10
    for i in (0, 2): c[..., i] = np.where(b, np.minimum(c[..., i], lim), c[..., i])
    al[al < .05] = 0; return np.dstack([c.clip(0, 255), al * 255])
def enc(im, e):
    p = im.astype(np.float32).copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, None, fx=e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC); p[..., :3] = p[..., :3] / np.maximum(p[..., 3:] / 255, .02); return p.clip(0, 255)
def sangra(o):
    o = o.clip(0, 255).round().astype(np.uint8); o[o[..., 3] < 6, 3] = 0; i = nd.distance_transform_edt(o[..., 3] < 6, return_distances=False, return_indices=True); o[..., :3] = o[..., :3][tuple(i)]; return o
def apara(o, m=4):
    ys, xs = np.where(o[..., 3] > 6); return o[max(0, ys.min() - m):ys.max() + m + 1, max(0, xs.min() - m):xs.max() + m + 1]
def folha(L, nome, LG=2040):
    """[(nome, imagem, escala no jogo)] -> uma folha"""
    x = y = h = 0; P = []
    for n, im, e in sorted(L, key=lambda q: -q[1].shape[0]):
        a, b = im.shape[:2]
        if x + b + 4 > LG: x = 0; y += h + 4; h = 0
        P.append((n, im, e, x, y)); x += b + 4; h = max(h, a)
    T = np.zeros((y + h + 4, LG, 4), np.float32)
    for n, im, e, x, y in P: T[y:y + im.shape[0], x:x + im.shape[1]] = im; J['pecas'][n] = [nome, x, y, im.shape[1], im.shape[0], e]
    cv2.imwrite(O + nome + '.webp', sangra(T), WQ); print(nome, T.shape, flush=True)
def grade(arq, col, lin, nomes, larg):
    """folha de peças em grade; larg: largura no jogo de cada uma"""
    I = cv2.imread(arq); I = I if I.shape[1] > 2000 else x4(I); M = mag(I); a = M[..., 3] > 60; H, W = a.shape; lb, n = nd.label(nd.binary_dilation(a[::4, ::4], iterations=3)); bx = nd.find_objects(lb); z = nd.sum(a[::4, ::4], lb, range(1, n + 1)); G = {}
    for i in range(n):
        if z[i] < 12: continue
        cy, cx = nd.center_of_mass(lb == i + 1); G.setdefault((min(lin - 1, int(cy * 4 / H * lin)), min(col - 1, int(cx * 4 / W * col))), []).append(i + 1)
    L = []
    for k, n_ in enumerate(nomes):
        ids = G[(k // col, k % col)]; m = cv2.resize(np.isin(lb, ids).astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST); o = M.copy(); o[m == 0] = 0; o = apara(o); e = larg[k] * 2 / o.shape[1]; L.append((n_, enc(o, e), .5))
    return L
quer = sys.argv[1:] or ['cabana', 'dentro', 'moveis', 'fenda', 'reino', 'bichos']; arq = 'data/acampamento.json'
if os.path.exists(arq): J = json.load(open(arq))
if 'cabana' in quer: o = apara(mag(x4(cv2.imread(D + 'cabana_fora.jpg')))); folha([('cabana', enc(o, 440 * 2 / o.shape[1]), .5)], 'cabana', 900)
if 'moveis' in quer: folha(grade(D + 'cabana_moveis.jpg', 4, 3, ['cama', 'estante', 'mesa', 'caldeirao', 'balanco', 'banquinho', 'bau', 'tapete', 'varal', 'cristal', 'cesto', 'lenha'], [210, 126, 150, 128, 122, 72, 132, 230, 150, 72, 108, 150]), 'moveis')
if 'obras' in quer:          # fornalha e altar (1/1): apagado e aceso têm de ter a mesma caixa, para um dissolver no outro
    M = mag(cv2.imread(D + 'fornalha_altar.jpg')); M2 = mag(cv2.imread(D + 'bigorna_magica.jpg')); L = []
    for n, y0, y1, larg, K, xa, xb, lg in (('fornalha', 30, 720, 250, M, 150, 1383, 1060), ('altar', 770, 1430, 330, M, 150, 1383, 1060), ('bigorna', 200, 1260, 190, M2, 20, 1277, 1258)):
        a, b = K[y0:y1, xa:xa + lg].copy(), K[y0:y1, xb:xb + lg].copy(); best = None
        for dx in range(-8, 9):
            for dy in range(-4, 5):
                q = np.abs(np.roll(b[..., 3], (dy, dx), (0, 1)) - a[..., 3]).mean()
                if best is None or q < best[0]: best = (q, dx, dy)
        b = np.roll(b, best[1:][::-1], (0, 1)); print(n, 'encaixe', best); u = np.maximum(a[..., 3], b[..., 3]); ys, xs = np.where(u > 60); q = np.s_[ys.min() - 6:ys.max() + 7, xs.min() - 6:xs.max() + 7]
        for s, t in (('', a), ('2', b)): t = t[q]; L.append((n + s, enc(t, larg * 2 / t.shape[1]), .5))
    folha(L, 'obras')
if 'camp' in quer: folha(grade(D + 'camp.jpg', 4, 3, ['barraca', 'barraca2', 'fogueira', 'estandarte', 'armas', 'bigorna_velha', 'mesamapa', 'banco', 'sacos', 'caixotes', 'poste', 'palicada'], [270, 290, 130, 84, 150, 100, 150, 170, 150, 140, 60, 210]), 'camp')
if 'dentro' in quer:          # interior: o fundo preto sai; a sala fica com 0,6 de escala no jogo e folha a 1,5
    I = cv2.imread(D + 'cabana_dentro.jpg').astype(np.float32); I = I[50:1430, 440:2130]; m = (I.max(2) > 26).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); lb, n = nd.label(m); m = lb == 1 + np.argmax(nd.sum(m, lb, range(1, n + 1))); m = nd.binary_fill_holes(m); a = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2) * 255
    lb, n = nd.label((I.min(2) > 178) & (I.max(2) - I.min(2) < 24) & (np.mgrid[0:I.shape[0], 0:I.shape[1]][0] < 480) & (abs(abs(np.mgrid[0:I.shape[0], 0:I.shape[1]][1] - 838) - 390) < 62)); z = nd.sum(lb > 0, lb, range(1, n + 1)); vi = nd.binary_dilation(np.isin(lb, [i + 1 for i in range(n) if z[i] > 300]), iterations=3); print('vidros', [int(q) for q in z if q > 300]); t = cv2.GaussianBlur(vi.astype(np.float32), (0, 0), 1.0)[..., None]          # as janelas dão para a caverna: penumbra e o clarão âmbar do acampamento, nunca céu
    yy = np.mgrid[0:I.shape[0], 0:I.shape[1]][0].astype(np.float32); ys = np.where(vi.any(1))[0]; k = np.clip((yy - ys.min()) / (ys.max() - ys.min() + 1), 0, 1)[..., None]; I = I * (1 - t) + (np.float32([46, 38, 44]) * (1 - k) + np.float32([62, 128, 196]) * k) * t
    o = enc(np.dstack([I, a]), .9); J['pecas']['dentro'] = ['dentro', 0, 0, o.shape[1], o.shape[0], round(.6 / .9, 4)]; cv2.imwrite(O + 'dentro.webp', sangra(o), WQ); print('dentro', o.shape, flush=True)
    # a mureta da frente e das laterais, recortada pelo contorno escuro: no jogo entra por cima do Jin e dos móveis
    E_ = [(85, 33), (95, 70), (108, 110), (145, 160), (156, 206), (187, 222), (190, 241), (240, 273), (254, 300), (275, 302), (342, 336), (356, 356), (424, 392), (500, 416), (528, 420), (590, 440), (614, 458), (640, 453), (720, 467), (738, 478), (783, 465), (830, 488), (832, 573), (840, 660), (832, 685)]
    D_ = [(1650, 36), (1640, 75), (1632, 122), (1590, 180), (1570, 218), (1538, 236), (1500, 275), (1497, 292), (1456, 305), (1425, 335), (1387, 346), (1322, 380), (1285, 392), (1221, 416), (1195, 425), (1118, 446), (1108, 462), (1080, 455), (996, 476), (982, 468), (931, 468), (898, 490), (903, 540), (893, 640), (905, 680)]
    oi = sangra(o); cz = cv2.GaussianBlur(cv2.cvtColor(oi[..., :3].copy(), cv2.COLOR_BGR2GRAY).astype(np.float32), (0, 0), .8); mf = np.zeros(oi.shape[:2], np.uint8); from skimage.graph import route_through_array as rota
    for lado, x0, P_ in ((0, 90, E_), (1, 860 - 870 / 1.5, D_)):
        q = []
        for x, y in P_:
            x, y = int(x / 1.5 + x0), int(y / 1.5 + 680); j = cz[y - 4:y + 5, x - 4:x + 5]; k = np.unravel_index(j.argmin(), j.shape); q.append((x - 4 + int(k[1]), y - 4 + int(k[0])))
        c = []
        for u, v in zip(q, q[1:]): c += [(b_, a_) for a_, b_ in rota(4 + cz, u[::-1], v[::-1], fully_connected=True, geometric=True)[0]]
        W_ = oi.shape[1]; fim = [(c[-1][0] - 22, 1146), (c[-1][0] - 30, 1162), (c[-1][0] - 30, 1230), (0, 1230), (0, c[0][1])] if not lado else [(c[-1][0] + 22, 1146), (c[-1][0] + 30, 1162), (c[-1][0] + 30, 1230), (W_, 1230), (W_, c[0][1])]
        cv2.fillPoly(mf, [np.int32(c + fim)], 255)
    fr = oi.astype(np.float32); fr[..., 3] *= cv2.GaussianBlur(mf, (0, 0), .7) / 255.; fr = fr[680:]; J['pecas']['dentro_frente'] = ['dentro_frente', 0, 680, fr.shape[1], fr.shape[0], round(.6 / .9, 4)]; cv2.imwrite(O + 'dentro_frente.webp', sangra(fr), WQ); print('frente', fr.shape, flush=True)
def costura(E, B, ov):
    """junta B à direita de E, com ov colunas em comum: o corte segue o caminho mais parecido, pelos contornos escuros das pedras"""
    a, b = E[:, -ov:], B[:, :ov]; f = lambda q: q[..., :3] * q[..., 3:] / 255; d = np.abs(f(a) - f(b)).sum(-1) + .55 * (f(a) + f(b)).sum(-1) / 2 + 2 * np.abs(a[..., 3] - b[..., 3]); d = cv2.GaussianBlur(d, (0, 0), 1.2); c = d.copy(); h = len(d)
    for y in range(1, h): c[y] += np.minimum(np.minimum(np.r_[1e9, c[y - 1, :-1]], c[y - 1]), np.r_[c[y - 1, 1:], 1e9])
    k = np.zeros(h, int); k[-1] = c[-1].argmin()
    for y in range(h - 2, -1, -1): l = max(0, k[y + 1] - 1); k[y] = l + c[y, l:k[y + 1] + 2].argmin()
    X = np.arange(ov)[None]; t = np.clip((X - k[:, None]) / 3 + .5, 0, 1)[..., None]; A = a[..., 3:] * (1 - t) + b[..., 3:] * t; m = (a[..., :3] * a[..., 3:] * (1 - t) + b[..., :3] * b[..., 3:] * t) / np.maximum(A, 1)
    m *= 1 - .62 * np.exp(-((X - k[:, None]) / 2.6) ** 2)[..., None]; return np.concatenate([E[:, :-ov], np.dstack([m, A]), B[:, ov:]], 1)          # a emenda vira uma fresta entre pedras
if 'fenda' in quer:          # a rocha do mirante segue até os dois cantos da sala; as pontas vêm para a frente (paredes em ângulo), sem corte reto
    I = cv2.imread(D + 'fenda.jpg'); M = enc(mag(I)[172:1312, 156:2420], .93)[:, 8:-8]; h, w = M.shape[:2]; EXT = 516; OV = 112; LG = 318; esq, dir_ = M[:, :LG], M[:, -LG:]; v = lambda q: q[:, ::-1]
    T = M
    for k, B in enumerate((esq, v(dir_), v(esq))): T = costura(T, B, OV)          # para a direita
    T = T[:, :w + EXT]; E = v(T)
    for B in (v(dir_), esq, dir_): E = costura(E, B, OV)          # e para a esquerda (espelhado)
    T = v(E[:, :T.shape[1] + EXT]); W = T.shape[1]; X = np.arange(W); u = np.maximum(0, np.maximum(EXT + 60 - X, X - (W - EXT - 60))).astype(np.float32); dy = .235 * u * u / (u + 90); H = h + int(dy.max()) + 44
    p = np.pad(T, ((0, H - h), (0, 0), (0, 0))); p[..., :3] *= p[..., 3:] / 255; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); p = cv2.remap(p, xx, yy - dy[None], cv2.INTER_CUBIC, borderValue=0).clip(0, 255); p[..., :3] = (p[..., :3] / np.maximum(p[..., 3:] / 255, .02)).clip(0, 255)
    # borda de fora: contorno de rocha quebrado, sumindo no breu; luz: as pontas e o alto mais escuros
    r = np.random.default_rng(7); q = np.arange(0, H + 90, 74); on = np.interp(np.arange(H), q, r.uniform(3, 24, len(q))).astype(np.float32)[:, None]; g = np.minimum(xx, W - 1 - xx) - on; p[..., 3] *= np.clip(g / 1.6, 0, 1); p[..., :3] *= (.10 + .90 * np.clip(g / 120, 0, 1) ** .8)[..., None]
    alto = np.clip((470 - (yy - dy[None])) / 470, 0, 1); p[..., :3] *= ((1 - .50 * alto) * (1 - .22 * np.clip(u / 480, 0, 1)[None]))[..., None]
    import cor_rocha; p[..., :3] *= np.float32([1.0, .99, .95]); p = cor_rocha.ardosia(p.astype(np.float32), 2.); a = p[..., 3:] / 255;          # mesma ardósia das paredes
    so = np.zeros((H, W), np.float32)          # sombra de contato no pé das rochas e da mureta, já na arte
    for sy, sg, f in ((16, 13, .62), (5, 4, .60)): so = 1 - (1 - so) * (1 - f * cv2.GaussianBlur(np.roll(a[..., 0], sy, 0), (0, 0), sg))
    so *= np.clip((yy - 860) / 30, 0, 1); so = so[..., None] * (1 - a); n = a + so; p = np.dstack([(p[..., :3] * a + np.float32([14, 9, 11]) * so) / np.maximum(n, 1e-3), n * 255])
    o = p; J['pecas']['fenda'] = ['fenda', 0, 0, W, H, round(.62 / .93, 4)]; cv2.imwrite(O + 'fenda.webp', sangra(o), WQ); print('fenda', o.shape, flush=True)
if 'reino' in quer:
    I = cv2.imread(D + 'reino_longe.jpg'); o = cv2.resize(I, None, fx=.72, fy=.72, interpolation=cv2.INTER_AREA); J['pecas']['reino'] = ['reino', 0, 0, o.shape[1], o.shape[0], round(1040 / o.shape[1], 4)]; cv2.imwrite(O + 'reino.webp', o, WQ); print('reino', o.shape, flush=True)
    g = o.astype(np.float32); luz = np.clip((g[..., 2] - 150) / 80, 0, 1) * np.clip((g[..., 2] - g[..., 0] * 1.7) / 60, 0, 1); luz = np.maximum(luz, cv2.GaussianBlur(luz, (0, 0), 3) * .8); q = g * luz[..., None]; cv2.imwrite(O + 'reino_luz.webp', q.clip(0, 255).astype(np.uint8), WQ)          # só o que brilha: janelas, lava, forja e o sol de âmbar
if 'bichos' in quer:
    def linhas(arq, lin, col, alt, vistas, pix):
        I = cv2.imread(arq, -1); I = I if I.shape[2] == 4 else np.dstack([I, 255 - np.uint8((I.min(2) > 246) * 255)]); a = I[..., 3:] / 255.; W = (I[..., :3] * a + np.float32([255, 0, 255]) * (1 - a)).astype(np.uint8)
        if pix: W = cv2.resize(W, None, fx=1 / pix, fy=1 / pix, interpolation=cv2.INTER_AREA)
        M = mag(x4(W)); H, L = M.shape[:2]; at = M[..., 3] > 90; lb, n = nd.label(at); z = nd.sum(at, lb, range(1, n + 1)); bx = nd.find_objects(lb); k = [i for i in range(n) if z[i] > .12 * np.sort(z)[-lin * col // 2]]; R = [[] for _ in range(lin)]
        for i in k: s = bx[i]; R[min(lin - 1, int((s[0].start + s[0].stop) / 2 / H * lin))].append(i)
        F = []
        for l in R:
            l.sort(key=lambda i: bx[i][1].start); print(arq[-16:], len(l)); q = []
            for i in l: s = bx[i]; o = M[max(0, s[0].start - 6):s[0].stop + 6, max(0, s[1].start - 6):s[1].stop + 6].copy(); m = lb[max(0, s[0].start - 6):s[0].stop + 6, max(0, s[1].start - 6):s[1].stop + 6]; o[nd.binary_dilation(m == i + 1, iterations=5) == 0] = 0; q.append((o, s[0].stop, (s[1].start + s[1].stop) / 2))
            F.append(q)
        return [F[v] for v in vistas]
    for nome, arq_, lin, col, vis, alt, pix in (('coelho', 'coelho_pulo.png', 5, 12, (2, 1, 0, 3, 4), 46, 5.), ('mariposa', 'mariposa.png', 5, 10, (0, 1, 2, 3, 4), 40, 0)):
        F = linhas('/home/claude/bichos_ambar/' + arq_, lin, col, alt, vis, pix); e = alt * 2 / F[0][0][0].shape[0]; T = []; J[nome] = []
        for v, q in enumerate(F):
            chao = np.median(sorted(x[1] for x in q)[-4:]); J[nome].append([])
            for k, (o, pe, _) in enumerate(q):
                if nome == 'coelho' and v == 3: o = o[:, ::-1]          # essa vista veio virada para a esquerda
                n_ = '%s_%d_%d' % (nome, v, k); T.append((n_, enc(o, e), .5)); J[nome][-1].append([n_, round(float((chao - pe) * e / 2), 1)])
        folha(T, nome, 1400)
json.dump(J, open(arq, 'w'), separators=(',', ':')); print('ok')
