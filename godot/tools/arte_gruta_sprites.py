#!/usr/bin/env python3
"""Artes do Samuel (Gemini, fundo magenta) para a caverna: folhas 1d (âmbar do chão), 1e (veios de âmbar da parede), 1f (pedras com musgo) e as fachadas de dentro e de fora.
uso: arte_gruta_sprites.py  (fontes em tools/grutas/; ampliação com /home/claude/sr)"""
import cv2, json, sys, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr')
def recorta(im, escala=1.):
    """magenta -> transparente, sem rosa na beira"""
    im = im.astype(np.float32); b, g, r = (im[..., i] for i in range(3)); m = np.minimum(r, b) - g; a = 1 - np.clip((m - 30) / 150, 0, 1); a[a < .08] = 0; c = np.clip((im - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .06), 0, 255)
    sp = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]; viz = nd.binary_dilation(a < .6, iterations=int(5 * escala)); k = np.where(viz, np.maximum(0, sp - 10), 0); c[..., 0] -= k; c[..., 2] -= k; return np.dstack([c, np.clip((a - .10) / .84, 0, 1) * 255])
def grava(f, o, q=101):
    o = o.clip(0, 255).round().astype(np.uint8); m = o[..., 3] > 8; idx = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); o[..., :3] = o[..., :3][tuple(idx)]; cv2.imwrite(f, o, [cv2.IMWRITE_WEBP_QUALITY, q]); print(f, o.shape)
def menor(o, w, h): k = o[..., 3:] / 255; q = cv2.resize(np.dstack([o[..., :3] * k, k]).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA); return np.dstack([q[..., :3] / np.maximum(q[..., 3:], 1e-3), q[..., 3] * 255])
def folha(l, nomes, e):
    """e: px do mundo por px da folha original"""
    import sr, os; f = 'tools/grutas/pecas_%s_x2.png' % l
    if not os.path.exists(f): im = cv2.imread('tools/grutas/pecas_%s.jpg' % l); s = sr.sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth'); g = sr.x4(s, im); cv2.imwrite(f, cv2.resize(g, (im.shape[1] * 2, im.shape[0] * 2), interpolation=cv2.INTER_AREA))
    o = recorta(cv2.imread(f), 2); lb, n = nd.label(o[..., 3] > 60); sz = nd.sum(o[..., 3] > 60, lb, range(1, n + 1)); cm = np.array(nd.center_of_mass(o[..., 3] > 60, lb, range(1, n + 1))); g = np.argsort(-sz)[:8]; g = sorted(g, key=lambda i: (cm[i][0] > o.shape[0] / 2, cm[i][1])); G = [[] for _ in g]; ob = nd.find_objects(lb)
    for i in range(n):
        if sz[i] > 30: G[int(np.argmin([np.hypot(*(cm[i] - cm[j])) for j in g])) if i not in g else g.index(i)].append(i)
    P = []
    for nome, q in zip(nomes, G):
        y0, y1, x0, x1 = min(ob[i][0].start for i in q) - 3, max(ob[i][0].stop for i in q) + 3, min(ob[i][1].start for i in q) - 3, max(ob[i][1].stop for i in q) + 3; y0, x0 = max(0, y0), max(0, x0); p = o[y0:y1, x0:x1].copy(); p[~np.isin(nd.binary_dilation(np.isin(lb, [i + 1 for i in q]), iterations=3)[y0:y1, x0:x1], [True])] = 0; P.append((nome, p))
    T, x, y, al, L = {}, 0, 0, 0, 1800; pos = []
    for nome, p in sorted(P, key=lambda q: -q[1].shape[0]):
        h, w = p.shape[:2]
        if x + w + 4 > L: x, y, al = 0, y + al + 4, 0
        pos.append((x, y, p)); T[nome] = [x, y, w, h]; x += w + 4; al = max(al, h)
    out = np.zeros((y + al, L, 4), np.float32)
    for x, y, p in pos: out[y:y + p.shape[0], x:x + p.shape[1]] = p
    T['_e'] = e / 2; grava('assets/cavernas/pecas_%s.webp' % l, out); json.dump(T, open('data/gruta_pecas_%s.json' % l, 'w')); print({k: [round(v[2] * e / 2), round(v[3] * e / 2)] for k, v in T.items() if k != '_e'})
# fachada de fora: 320 x 314 px do mundo; pedra no tom do paredão e a terra se desfaz na grama
def fora():
    o = recorta(cv2.imread('tools/grutas/fachada_fora.jpg')); B, G, R = o[..., 0], o[..., 1], o[..., 2]; sat = o[..., :3].max(-1) - o[..., :3].min(-1); k = np.clip(1 - (sat - 22) / 26, 0, 1); k = cv2.GaussianBlur(k * (G < R + 14), (0, 0), 1.2)[..., None]; o[..., :3] = o[..., :3] * (1 - k) + o[..., :3] * np.float32([.96, .955, 1.07]) * k
    v = nd.binary_dilation(o[..., 3] < 150, iterations=5) & (B < G * .8); o[..., 2] = np.where(v, np.minimum(R, G * .92), R)
    o = np.vstack([o, np.zeros((60, o.shape[1], 4), np.float32)]); Y, X = np.mgrid[0:o.shape[0], 0:o.shape[1]].astype(np.float32); r = np.random.default_rng(5); q = cv2.GaussianBlur(r.normal(0, 1, o.shape[:2]).astype(np.float32), (0, 0), 9); q /= q.std(); q2 = cv2.GaussianBlur(r.normal(0, 1, o.shape[:2]).astype(np.float32), (0, 0), 3); q2 /= q2.std()
    lim = 878 + 34 * np.sqrt(np.clip(1 - ((X - 517) / 215) ** 2, 0, 1)) + 6 * q; a = np.clip((lim - Y) / 9, 0, 1) * (np.abs(X - 517) < 215) * (Y > 838); base = np.median(o[835:850, 440:600, :3].reshape(-1, 3), 0); print('terra', base); t = np.float32(base) * (1 + .05 * q + .04 * q2)[..., None] * (1 - .30 * np.clip((Y - 880) / 40, 0, 1))[..., None]; k = (a * np.clip((Y - 850) / 14, 0, 1))[..., None]; al = o[..., 3:] / 255; meio = np.clip((188 - np.abs(X - 510)) / 8, 0, 1); livre = np.maximum(1 - al[..., 0], meio)[..., None] * k
    n_ = livre + al * (1 - livre); o[..., :3] = (t * livre + o[..., :3] * al * (1 - livre)) / np.maximum(n_, 1e-3); o[..., 3:] = n_ * 255
    for _ in range(130):                          # capim da beirada subindo na terra
        x = r.uniform(305, 730); y = 881 + 34 * np.sqrt(max(0, 1 - ((x - 517) / 215) ** 2)) + r.uniform(-3, 7); h = r.uniform(9, 20); c = [(34, 78, 40), (38, 98, 50), (26, 60, 32)][r.integers(3)]; m = np.zeros(o.shape[:2], np.uint8); cv2.line(m, (int(x), int(y)), (int(x + r.normal(0, 4)), int(y - h)), 255, 2, cv2.LINE_AA); m = m[..., None] / 255.; n_ = m + o[..., 3:] / 255 * (1 - m); o[..., :3] = (np.float32(c) * m + o[..., :3] * o[..., 3:] / 255 * (1 - m)) / np.maximum(n_, 1e-3); o[..., 3:] = n_ * 255
    grava('assets/cavernas/boca_fora.webp', o, 95)
fora()
if 'fora' in sys.argv: sys.exit()
folha('1d', ['ambarG3', 'ambarM3', 'ambarG4', 'ambarP4', 'ambarM4', 'ambarG5', 'ambarP5', 'ambarM5'], .88)
folha('1e', ['veio%d' % i for i in range(1, 9)], .56)
folha('1f', ['rocha%d' % i for i in range(1, 9)], .47)
# fachada de dentro: 560 x 700 px do mundo, em 2x
o = recorta(cv2.imread('tools/grutas/fachada_dentro.png'), 2); H, W = o.shape[:2]; s = W / 1725; m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.int32(np.array([(383, 1897), (1354, 1897), (1382, 1960), (350, 1960)]) * s)], 255, cv2.LINE_AA); o[..., 3] *= 1 - m / 255.; grava('assets/cavernas/a1_fachada.webp', menor(o, 1120, 1400), 95)
# feixes de sol que descem a escada: macios, sem borda reta; 420 x 460 px do mundo, em 1/2
h, w = 230, 210; Y, X = np.mgrid[0:h, 0:w].astype(np.float32); t = Y / h; u = (X - w / 2) / (44 + 52 * t); r = np.random.default_rng(3); f = np.exp(-(np.abs(u) / .86) ** 5) * (.42 + .58 * sum(a * np.exp(-((u - c) / l) ** 2) for a, c, l in ((.9, -.62, .13), (.6, -.25, .10), (1., .08, .15), (.7, .44, .10), (.8, .72, .09)))); f = f * np.clip(t / .12, 0, 1) ** 1.4 * np.clip((1 - t) / .85, 0, 1) ** 1.5; f = cv2.GaussianBlur(f, (0, 0), 3.2); f[:2] = f[-2:] = 0; f[:, :2] = f[:, -2:] = 0
cv2.imwrite('assets/cavernas/a1_feixe.webp', np.dstack([np.full((h, w, 3), 255, np.uint8), np.uint8(np.clip(f / f.max(), 0, 1) * 255)]), [cv2.IMWRITE_WEBP_QUALITY, 101])
