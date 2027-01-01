#!/usr/bin/env python3
"""Terra batida e barro nos andares das cavernas (Samuel, 31/12: "o chão do acampamento ficou perfeito, replique"). Mesma receita do tools/arte_terra.py, mas ladrilhada:
assets/cavernas/terra.webp (cor; alfa = ruído fino), e por andar data -> assets/cavernas/aN_terra.webp (1 ponto = 16 px; verde = terra, vermelho = barro perto da água). Quem mistura é scripts/gruta_chao.gdshader."""
import json, sys, cv2, numpy as np
n = 1024; r = np.random.default_rng(11)
def ru(e, s, oit=4, w=n, h=n, volta=True):
    q = np.random.default_rng(s); o = np.zeros((h, w), np.float32); a = 1.; t = 0
    for i in range(oit):
        gx, gy = max(3, int(round(w / e * 2 ** i))), max(3, int(round(h / e * 2 ** i))); g = q.uniform(-1, 1, (gy, gx)).astype(np.float32); g = np.pad(g, 3, mode='wrap'); k = cv2.resize(g, ((gx + 6) * max(1, w // gx), (gy + 6) * max(1, h // gy)), interpolation=cv2.INTER_CUBIC); mx, my = 3 * max(1, w // gx), 3 * max(1, h // gy); k = cv2.resize(k[my:my + gy * max(1, h // gy), mx:mx + gx * max(1, w // gx)], (w, h), interpolation=cv2.INTER_LINEAR); o += a * k; t += a; a *= .5
    return o / t * 1.7
n2, n3 = ru(64, 2), ru(16, 3, 3); c = np.float32([60, 82, 104]) * (1 + .16 * n2 + .10 * n3)[..., None]
def pinta(x, y, rx, ry, cor):
    for dx in (-n, 0, n):
        for dy in (-n, 0, n):
            if -9 < x + dx < n + 9 and -9 < y + dy < n + 9: cv2.ellipse(c, (int(x + dx), int(y + dy)), (rx, ry), 0, 0, 360, cor, -1, cv2.LINE_AA)
for _ in range(620):          # pedrinhas e ciscos
    x, y = r.uniform(0, n, 2); b = c[int(y), int(x)].copy(); e = r.uniform(.8, 2.4); t = r.uniform(.55, 1.25); pinta(x, y + 1, int(e * 1.5) + 1, int(e) + 1, (b * .55).tolist()); pinta(x, y, int(e * 1.3), int(e * .8) or 1, (np.float32([88, 100, 112]) * t).tolist())
m2 = np.clip(.5 + .5 * (.69 * n2 + .31 * n3), 0, 1); cv2.imwrite('assets/cavernas/terra.webp', np.dstack([c, 30 + 225 * m2]).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
for N in sys.argv[1:] or '12345':
    d = json.load(open('data/gruta_%s.json' % N)); w, h = d['w'] // 16, d['h'] // 16; S = 70 + int(N); g1, g2, g3 = ru(40, S, 3, w, h), ru(16, S + 10, 3, w, h), ru(46, S + 20, 2, w, h); Y, X = np.mgrid[0:h, 0:w].astype(np.float32) * 16 + 8; T = np.full((h, w), -9., np.float32); q = np.random.default_rng(S)
    for i, s in enumerate(d['salas']):          # manchas dentro das salas, desencontradas do centro
        if N == '4' and s[0] == 'campo': continue
        for _ in range(1 + (s[3] > 420)):
            x, y = s[1] + q.uniform(-.34, .34) * s[3], s[2] + q.uniform(-.25, .30) * s[4]; rx, ry = s[3] * q.uniform(.70, 1.15), s[4] * q.uniform(.75, 1.15); T = np.maximum(T, 1.25 * (1 - np.hypot((X - x) / rx, (Y - y) / ry)))
    T = np.maximum(T, .95 * g3 - .04)          # e trilhas soltas pelos túneis
    if N == '5':          # nos Salões de Cristal o mapa diz onde o chão é de cristal polido: o meio de cada salão e trilhas pelos túneis
        for s in d['salas']: T = np.maximum(T, 1.55 * (1 - np.hypot((X - s[1]) / (s[3] * 1.02), (Y - s[2] - 20) / (s[4] * 1.02)) ** 2))
    t = np.clip(T + .42 * g1 + .26 * g2, 0, 1); B = np.zeros((h, w), np.float32)
    for l in d['lagoas']:          # barro em volta da água
        p = np.float32(l).reshape(-1, 2) / 16; z = np.ones((h, w), np.uint8); cv2.fillPoly(z, [np.int32(p)], 0); k = cv2.distanceTransform(z, cv2.DIST_L2, 5) * 16; B = np.maximum(B, np.clip(1.15 - k / (150 + 70 * g2), 0, 1))
    for ri in d.get('rios', []):
        p = np.float32(ri['p']).reshape(-1, 2) / 16; z = np.ones((h, w), np.uint8); cv2.polylines(z, [np.int32(p)], False, 0, 5); k = cv2.distanceTransform(z, cv2.DIST_L2, 5) * 16; B = np.maximum(B, np.clip(.95 - k / (105 + 50 * g2), 0, 1))
    B *= np.clip(.85 + .9 * g1, 0, 1); t = np.maximum(t, B)
    if N == '4':          # o acampamento já tem o chão dele
        x, y = d['campo']; f = np.hypot((X - x) / 1050, (Y - y - 30) / 740); t *= np.clip((f - 1) / .25, 0, 1); B *= np.clip((f - 1) / .25, 0, 1)
        x, y = d['mirante']; t = np.maximum(t, np.clip(1.3 - np.hypot((X - x) / 820, (Y - y - 150) / 190) + .3 * g1, 0, 1))
    o = np.dstack([np.zeros_like(t), t, B]); cv2.imwrite('assets/cavernas/a%s_terra.webp' % N, (cv2.GaussianBlur(o, (0, 0), 1.1) * 255).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 101]); print(N, 'terra %.0f%%' % (100 * (t > .45).mean()))
