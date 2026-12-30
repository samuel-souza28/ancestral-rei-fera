#!/usr/bin/env python3
"""Musgo verde escuro e capim no pé da escada e da mureta (pedido do Samuel, 29/12): some a linha reta entre a pedra e o chão. Saída a1_musgo.webp, no quadro da fachada."""
import cv2, numpy as np
H, W, K = 1400, 1120, 2; r = np.random.default_rng(12); L = np.float32([(140, 1262), (238, 1262), (248, 1232), (880, 1232), (890, 1262), (984, 1262)])
Y, X = np.mgrid[0:260 * K, 0:W * K].astype(np.float32) / K; Y += 1140
def ru(sx, sy, s): q = np.random.default_rng(s).normal(size=(int(260 / sy) + 4, int(W / sx) + 4)).astype(np.float32); return cv2.resize(q, (W * K, 260 * K), interpolation=cv2.INTER_CUBIC)
base = np.interp(X[0], L[:, 0], L[:, 1])[None]; v = Y - base          # <0 sobe na pedra, >0 desce no chão
g = ru(46, 400, 1); f = ru(15, 400, 2); fi = ru(5, 7, 3); den = ru(95, 400, 4)
al = 10 + 11 * g + 5 * f + 1.6 * fi + 7 * den; ba = 21 + 17 * ru(52, 400, 5) + 6 * ru(15, 400, 6) + 2 * fi + 10 * den; al, ba = np.clip(al, 3, 40), np.clip(ba, 6, 62); lado = np.minimum(X - 140, 984 - X); s = np.where(v < 0, 1 + v / al, 1 - v / ba); s = np.where(lado < 14, s - (14 - lado) / 14, s); m = np.clip(s * np.where(v < 0, al, ba) * 1.1 + .5, 0, 1)
t = v / np.where(v < 0, al, ba) + .30 * ru(9, 7, 7) + .20 * ru(4, 4, 8); C = np.where((t < -.25)[..., None], np.float32([84, 118, 56]), np.where((t < .25)[..., None], np.float32([60, 92, 46]), np.where((t < .72)[..., None], np.float32([44, 70, 40]), np.float32([33, 53, 34]))))
d = np.minimum(s * np.where(v < 0, al, ba), 99); C = np.where(((d < 2.0) & (v < 4))[..., None], np.float32([16, 24, 18]), C); C = C * (1 + .05 * ru(3, 3, 9))[..., None]
a = m * np.where(v > 0, np.clip((1 - v / ba) * 2.6, 0, 1), 1)          # no chão o verde se desfaz
pl = np.clip((ru(20, 13, 10) - .55) * 3, 0, 1) * np.clip(1 - np.abs(v - 34) / 44, 0, 1) * np.clip(lado / 20, 0, 1) * .62; C = np.where((a < .02)[..., None], np.float32([40, 62, 38]), C); a = np.maximum(a, pl)          # manchas soltas
so = np.where(v > -2, np.exp(-np.maximum(v, 0) / 17), 0) * .62 * np.clip(lado / 16, 0, 1); n = a + so * (1 - a); C = (C * a[..., None] + np.float32([9, 8, 12]) * (so * (1 - a))[..., None]) / np.maximum(n, 1e-3)[..., None]; O = np.dstack([C * n[..., None], n]).astype(np.float32)
for _ in range(70):
    x = r.uniform(150, 974); y = float(np.interp(x, L[:, 0], L[:, 1])) + r.uniform(1, 15); l = r.uniform(9, 21); i = r.normal(0, .4); p = np.array([[x - 2, y], [x + i * l * .5 - 1.2, y - l * .6], [x + i * l, y - l], [x + i * l * .5 + 1.2, y - l * .6], [x + 2, y]]); c = np.float32([(50, 82, 42), (66, 100, 48), (38, 62, 36)][r.integers(3)])
    for e, k in ((1.28, .40), (1, 1.)):
        z = np.zeros(O.shape[:2], np.uint8); q = p.mean(0) + (p - p.mean(0)) * e; cv2.fillPoly(z, [np.int32((q - [0, 1140]) * K * 16)], 255, cv2.LINE_AA, 4); x0, x1 = max(0, int(x - 40) * K), int(x + 40) * K; w = z[:, x0:x1, None] / 255.; O[:, x0:x1] = np.dstack([c * k * w, w]) + O[:, x0:x1] * (1 - w)
O = cv2.resize(O, (W, 260), interpolation=cv2.INTER_AREA); o = np.zeros((H, W, 4), np.float32); o[1140:, :, :3] = (O[..., :3] / np.maximum(O[..., 3:], 1e-3))[..., ::-1]; o[1140:, :, 3] = O[..., 3] * 255; cv2.imwrite('assets/cavernas/a1_musgo.webp', o.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
