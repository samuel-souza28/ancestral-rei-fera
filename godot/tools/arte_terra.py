#!/usr/bin/env python3
"""Chão batido do acampamento (terra e poeira por cima das pedras, com beirada irregular) e a roda de pedras da fogueira, feitas com as pedras do Samuel."""
import json, cv2, numpy as np
W, H = 1180, 830; r = np.random.default_rng(11)          # 1 ponto = 2 px do jogo
def ru(e, s, oit=4):
    q = np.random.default_rng(s); o = np.zeros((H, W), np.float32); a = 1.; t = 0
    for i in range(oit): g = (max(2, int(W / e * 2 ** i)) + 3, max(2, int(H / e * 2 ** i)) + 3); o += a * cv2.resize(q.uniform(-1, 1, (g[1], g[0])).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC); t += a; a *= .5
    return o / t * 1.7
Y, X = np.mgrid[0:H, 0:W].astype(np.float32); d = np.hypot((X - W / 2) / (W * .46), (Y - H / 2) / (H * .46)); n1, n2, n3 = ru(230, 1), ru(60, 2), ru(14, 3, 3)
m = np.clip((1.0 - d + n1 * .20 + n2 * .10) / .30, 0, 1); m = m * m * (3 - 2 * m)
ju = cv2.imread('assets/cavernas/a4_chao.webp').astype(np.float32); g = cv2.resize(ju, (768, 768), interpolation=cv2.INTER_AREA); g = np.tile(g, (2, 2, 1))[:H, :W]          # nas juntas das pedras a terra é mais funda
lum = cv2.GaussianBlur(g.mean(2), (0, 0), .8); junta = np.clip((cv2.blur(lum, (41, 41)) - lum) / 16, 0, 1); k_ = m * 1.02 + .42 * junta - .26 * (1 - junta) * np.clip(.5 - n1, 0, 1) + .22 * n2 + .10 * n3 - .52; a = np.clip(k_ / .20, 0, 1); a = a * a * (3 - 2 * a) * .90 * np.clip(m * 3, 0, 1); beira = np.clip(1 - np.abs(k_ - .05) / .10, 0, 1) * (a > .05)
c = np.float32([60, 82, 104]) * (1 + .16 * n2 + .10 * n3)[..., None] + np.float32([5, 8, 11]) * n1[..., None]; c *= (1 - .22 * beira)[..., None]
for _ in range(1100):          # pedrinhas e ciscos
    x, y = r.uniform(0, W), r.uniform(0, H); i = (int(y), int(x))
    if a[i] < .7: continue
    e = r.uniform(.8, 2.4); t = r.uniform(.55, 1.25); cv2.ellipse(c, (int(x), int(y) + 1), (int(e * 1.5) + 1, int(e) + 1), 0, 0, 360, (c[i] * .55).tolist(), -1, cv2.LINE_AA); cv2.ellipse(c, (int(x), int(y)), (int(e * 1.3), int(e * .8) or 1), 0, 0, 360, (np.float32([88, 100, 112]) * t).tolist(), -1, cv2.LINE_AA)
o = np.dstack([c, a * 255]).clip(0, 255).astype(np.uint8); cv2.imwrite('assets/pequebite/terra.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 90])
# roda de pedras
J = json.load(open('data/acampamento.json')); q = json.load(open('data/gruta_pecas_1.json')); FO = {}
import glob
for f in sorted(glob.glob('data/gruta_pecas_1*.json')):
    l = f[19:-5]; t = cv2.imread('assets/cavernas/pecas_1%s.webp' % f.split('pecas_1')[1][:-5], -1)
    for n, v in json.load(open(f)).items():
        if n.startswith('rocha'): FO[n] = t[v[1]:v[1] + v[3], v[0]:v[0] + v[2]].astype(np.float32)
w, h = 300, 190; F = np.zeros((h, w, 4), np.float32)
def poe(im, cx, by, larg, tom=1.):
    e = larg / im.shape[1]; p = im.copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.resize(p, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); hh, ww = p.shape[:2]; x, y = int(cx - ww / 2), int(by - hh); s = F[y:y + hh, x:x + ww]; p = p[:s.shape[0], :s.shape[1]]; al = p[..., 3:] / 255; s[..., :3] = p[..., :3] * tom + s[..., :3] * (1 - al); s[..., 3:] = 255 * (al + s[..., 3:] / 255 * (1 - al))
cinza = np.zeros((h, w), np.float32); cv2.ellipse(cinza, (150, 112), (92, 42), 0, 0, 360, 1, -1); cinza = cv2.GaussianBlur(cinza, (0, 0), 7); F[..., :3] = np.float32([16, 18, 24]) * cinza[..., None]; F[..., 3] = cinza * 235
K = sorted(FO); P = []
for k in range(13): a_ = k * 2 * np.pi / 13 + .2; P.append((112 + np.sin(a_) * 45 + 16, 150 + np.cos(a_) * 104, K[k % len(K)], r.uniform(44, 56)))
fundo = [p for p in P if p[0] < 124]; frente = [p for p in P if p[0] >= 124]
for y, x, n, l_ in sorted(fundo): poe(FO[n], x, y, l_, .72)
for (x0, y0, x1, y1), t in (((88, 118, 206, 92), .9), ((212, 122, 96, 88), 1.), ((112, 134, 176, 74), 1.1)):          # três toras cruzadas
    for dy, cor, g_ in ((3, (14, 18, 26), 19), (0, (34, 52, 82), 16), (-3, (52, 80, 118), 8), (-5, (76, 112, 152), 2)):
        z = np.zeros((h, w), np.uint8); cv2.line(z, (x0, y0 + dy), (x1, y1 + dy), 255, g_, cv2.LINE_AA); z = z[..., None] / 255.; F[..., :3] = F[..., :3] * (1 - z) + np.float32(cor) * t * z; F[..., 3:] = np.maximum(F[..., 3:], z * 255)
    for (x, y) in ((x0, y0), (x1, y1)): cv2.ellipse(F, (x, y), (6, 8), 0, 0, 360, (70 * t, 118 * t, 168 * t, 255), -1, cv2.LINE_AA); cv2.ellipse(F, (x, y), (3, 4), 0, 0, 360, (46 * t, 80 * t, 120 * t, 255), -1, cv2.LINE_AA)
for y, x, n, l_ in sorted(frente): poe(FO[n], x, y, l_, .92)
F[..., :3] = F[..., :3] / np.maximum(F[..., 3:] / 255, .02); cv2.imwrite('assets/pequebite/fogueira0.webp', F.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
if 'camp' not in str(J['pecas'].get('fogueira', '')): J['pecas']['fogueira'] = ['fogueira0', 0, 0, w, h, .5]
J['pecas']['terra'] = ['terra', 0, 0, W, H, 2.0]; json.dump(J, open('data/acampamento.json', 'w'), separators=(',', ':'))
