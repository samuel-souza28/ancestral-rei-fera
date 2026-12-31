#!/usr/bin/env python3
"""Rei Cogumelo (arte do Samuel, 31/12): recorta, restaura o contorno e separa os veios de luz.
assets/boss/rei/rei.webp (corpo) e rei_veios.png (R veio, G caminho da luz das raízes até a borda do chapéu, B halo). Tudo o que mexe é no rei_cogumelo.gdshader."""
import sys, json, cv2, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, 'tools'); sys.path.insert(0, '/home/claude/sr'); import sr
s = open('tools/arte_cogumelos.py').read(); exec(s[:s.index("if __name__ ==")])
ses = sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); W, H, m = 914, 889, 40          # todas as vistas na mesma casa e no mesmo tamanho
def vista(im, nome, mostra):
    g = sr.x4(ses, im); e = 1.12 if im.shape[0] < 800 else 1.18; o = chave(cv2.resize(g, None, fx=e / 4, fy=e / 4, interpolation=cv2.INTER_AREA)); o = limpa(o); lb, n = nd.label(o[..., 3] > 60); z = nd.sum(o[..., 3] > 60, lb, range(1, n + 1))
    o[~nd.binary_dilation(np.isin(lb, [k + 1 for k in range(n) if z[k] > 40]), iterations=2)] = 0; ys, xs = np.nonzero(o[..., 3] > 60); y0, y1 = ys.min(), ys.max()
    f = (H - 2 * m) / (y1 - y0); base = np.nonzero((o[y0 + int(.62 * (y1 - y0)):y0 + int(.72 * (y1 - y0)), :, 3] > 60).any(0))[0]; cx = (base.min() + base.max()) / 2       # o meio é o tronco
    p = o.copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.warpAffine(p, np.float32([[f, 0, W / 2 - cx * f], [0, f, m - y0 * f]]), (W, H), flags=cv2.INTER_CUBIC); a = p[..., 3:].clip(0, 255); p = np.dstack([(p[..., :3] / np.maximum(a / 255, .03)).clip(0, 255), a]); a = p[..., 3]
    print(nome, 'escala %.2f' % f, 'largura', np.ptp(np.nonzero((a > 60).any(0))[0]))
    b, gr, r = (p[..., k] for k in range(3)); v = np.clip((np.minimum(gr, b) - r - 26) / 55, 0, 1) * (a > 120); lv, nv = nd.label(v > .3); zv = nd.sum(v > .3, lv, range(1, nv + 1)); v *= nd.binary_dilation(np.isin(lv, [k + 1 for k in range(nv) if zv[k] > 30]), iterations=2)
    # caminho: distância andando por dentro do desenho, a partir da base
    q = 4; M = cv2.resize((a > 60).astype(np.uint8), (W // q, H // q), interpolation=cv2.INTER_AREA); D = np.full(M.shape, 1e9); L = np.zeros(M.shape, np.uint8); c = W // q // 2; base = (H - m) // q
    L[base - 16:base - 6, c - 60:c + 60] = 1; L &= M; K = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)); D[L > 0] = 0; k = 0
    while k < 900:
        d = cv2.dilate(L, K) & M; k += 2
        if (d == L).all(): break
        D[(d > 0) & (L == 0)] = k; L = d
    j = nd.distance_transform_edt(D > 1e8, return_distances=False, return_indices=True); D = D[tuple(j)]; D = cv2.GaussianBlur(cv2.resize(np.float32(D / D[M > 0].max()), (W, H), interpolation=cv2.INTER_LINEAR), (0, 0), 6)
    t = p.clip(0, 255).round().astype(np.uint8); vv = t[..., 3] > 8; j = nd.distance_transform_edt(~vv, return_distances=False, return_indices=True); t[..., :3] = t[..., :3][tuple(j)]; cv2.imwrite('assets/boss/rei/rei_%s.webp' % nome, t, [cv2.IMWRITE_WEBP_QUALITY, 101])
    hal = cv2.GaussianBlur(np.float32(v), (0, 0), 13); hal /= hal.max(); cv2.imwrite('assets/boss/rei/veios_%s.png' % nome, (np.dstack([hal, D, v]) * 255).clip(0, 255).astype(np.uint8))
    x = t.astype(np.float32); aa = x[..., 3:] / 255; mostra.append((x[..., :3] * aa + np.float32([62, 70, 48]) * (1 - aa)).astype(np.uint8))
MO = []; vista(fundo(cv2.imread('/home/claude/cogu_artes/rei.jpg')).clip(0, 255).astype(np.uint8), 'frente', MO)
V = fundo(cv2.imread('/home/claude/cogu_artes/rei_vistas.jpg')).clip(0, 255).astype(np.uint8)           # a 2a vista da folha saiu igual à frente: a diagonal usa a 3a
for nome, (x0, x1, y0, y1) in dict(lado=(1790, 2500, 40, 712), dcostas=(520, 1190, 765, 1430), costas=(1370, 2070, 765, 1430)).items(): vista(V[y0:y1, x0:x1], nome, MO)
json.dump(dict(w=W, h=H, pe=H - m - 34, m=m), open('data/chefe_rei.json', 'w')); cv2.imwrite('/tmp/rei.jpg', np.hstack(MO))
# nuvem de esporos: três novelos macios com pó dentro
rg = np.random.default_rng(5); N = 224
for k in range(3):
    n = sum(cv2.resize(rg.random((q, q)).astype(np.float32), (N, N), interpolation=cv2.INTER_CUBIC) * w for q, w in ((4, .42), (8, .30), (17, .18), (36, .10))); Y, X = np.mgrid[0:N, 0:N] - (N - 1) / 2; R = np.hypot(X, Y) / (N / 2)
    a = np.clip((n - .26 - .58 * np.clip(R, 0, 2) ** 2.2) / .30, 0, 1); a = a * a * (3 - 2 * a) * np.clip((1 - R) / .12, 0, 1); lu = cv2.GaussianBlur(n, (0, 0), 5) - cv2.GaussianBlur(np.roll(n, (9, 7), (0, 1)), (0, 0), 5); cor = np.clip(.74 + 1.9 * lu, .45, 1)
    gr = (rg.random((N, N)) > .9965).astype(np.float32); gr = np.clip(cv2.GaussianBlur(gr, (0, 0), 1.0) * 7, 0, 1) * (a > .12); al = np.clip(a * .80 + gr * .5, 0, 1); cv2.imwrite('assets/boss/rei/nuvem%d.png' % (k + 1), (np.dstack([np.clip(cor + gr, 0, 1)] * 3 + [al]) * 255).astype(np.uint8))
# esporo que voa: bolinha peluda com luz por dentro
N = 96; Y, X = np.mgrid[0:N, 0:N] - (N - 1) / 2; R = np.hypot(X, Y); T = np.arctan2(Y, X); borda = 30 + 3.2 * np.sin(T * 11) + 2 * np.sin(T * 17 + 1); a = np.clip(borda - R, 0, 1.5) / 1.5
lz = np.clip(1 - np.hypot(X + 8, Y + 9) / 36, 0, 1); co = np.float32([70, 92, 40]) * (1 - lz[..., None]) + np.float32([215, 250, 170]) * lz[..., None]; esc = np.clip((borda - R) / 3.2, 0, 1)[..., None]; co = co * esc + np.float32([30, 40, 22]) * (1 - esc)
for (x, y, rr) in ((14, 10, 5), (-12, 16, 4), (4, -20, 3.4), (-20, -4, 3.6), (18, -8, 3)): f = np.clip(rr - np.hypot(X - x, Y - y), 0, 1)[..., None]; co = co * (1 - f * .55) + np.float32([40, 58, 28]) * f * .55
cv2.imwrite('assets/boss/rei/esporo.png', np.dstack([co, a * 255]).clip(0, 255).astype(np.uint8))
