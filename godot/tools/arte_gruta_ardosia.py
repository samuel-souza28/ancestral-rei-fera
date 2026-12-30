#!/usr/bin/env python3
"""Pedras das folhas e das fachadas na mesma ardósia do paredão (LUZ_, BASE_, SOMBRA_ de gruta_rocha.py). Só a pedra muda: âmbar, musgo, madeira, planta e fogo ficam.
Rodar depois de arte_gruta_pecas.py 1, 1b, 1c e arte_gruta_sprites.py (parte sempre das folhas recém-feitas)."""
import cv2, json, sys, numpy as np
sys.path.insert(0, 'tools'); import gruta_rocha as GR
R = np.stack([[13, 12, 17], GR.SOMBRA_, GR.BASE_, GR.LUZ_, GR.LUZ_ * 1.34]).astype(np.float32); PED = ('ambar', 'musgo', 'pedra', 'cascalho', 'estal', 'rocha', 'veio')
CHAO = np.float32([[24, 21, 20], [62, 55, 50], [93, 84, 76], [122, 112, 102], [154, 142, 130]])          # a pedra do piso (a1_chao.webp)
def liso(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def ardosia(o, forca=1., alvo=None, piso=0.):
    """alvo: mediana de luz que a pedra deve ter (a do paredão); piso: 0 = cor da parede, 1 = cor das pedras do chão (número ou mapa)"""
    c = o[..., 2::-1].astype(np.float32); al = o[..., 3] > 120; q = cv2.GaussianBlur(c, (0, 0), 1.6); mx, mn = q.max(-1), q.min(-1); s = (mx - mn) / np.maximum(mx, 20); r, g, b = (q[..., i] for i in range(3)); quente = r - b; verde = g - np.maximum(r, b)
    m = (1 - liso(.24, .36, s)) * (1 - liso(3, 10, verde)) * (1 - liso(30, 48, quente)); m = np.where(mx < 34, np.minimum(1, m + .3), m) * forca; m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.0); l = c @ np.float32([.299, .587, .114]); k = al & (m > .7) & (l > 40)
    if k.sum() < 200: return o
    med = float(np.median(l[k])); a = alvo or 82.; e = l * a / med; x = np.array([13., 42.5, 71.5, 99.5, 133.]); n = np.stack([np.interp(e, x, R[:, i]) for i in range(3)], -1); p_ = np.stack([np.interp(e, x, CHAO[:, i]) for i in range(3)], -1); w = np.float32(piso)[..., None] if np.ndim(piso) else piso; n = n * (1 - w) + p_ * w; n = n * np.maximum(1, e / 133.)[..., None]; z = c * (1 - m[..., None]) + n * m[..., None]; o = o.copy(); o[..., 2::-1] = z.clip(0, 255).round().astype(np.uint8); return o
def assenta(o, sem):
    """pedra grande assentada no chão: a barriga redonda some na terra, o pé escurece e ganha capim"""
    h, w = o.shape[:2]; r = np.random.default_rng(sem); o = o.astype(np.float32); X = np.arange(w); Y = np.arange(h)[:, None]; al = o[..., 3] > 120; larg = al.sum(1); topo = np.argmax(al, 0); xs = np.where(al[int(h * .74)])[0]; a, b = xs.min(), xs.max(); u = (X - (a + b) / 2) / ((b - a) / 2)
    n = np.interp(X, np.arange(0, w + 14, 14), r.normal(0, 2.6, len(np.arange(0, w + 14, 14)))); lim = h * (.80 + .115 * np.sqrt(np.clip(1 - u * u, 0, 1))) + n; o[..., 3] *= np.clip((lim[None] - Y) / 2.2, 0, 1); som = np.clip(1 - (lim[None] - Y) / (h * .30), 0, 1) ** 1.5 * .62; o[..., :3] *= (1 - som)[..., None]          # quem está perto do chão recebe menos luz
    for _ in range(46):
        x = r.uniform(a - 4, b + 4); y = float(np.interp(x, X, lim)) + r.uniform(-2, 5); l = r.uniform(12, 30) * (1.25 if abs(x - (a + b) / 2) > (b - a) * .36 else .85); d = r.normal(0, .42); p = np.array([[x - 2.6, y], [x + d * l * .5 - 1.4, y - l * .6], [x + d * l, y - l], [x + d * l * .5 + 1.4, y - l * .6], [x + 2.6, y]]); c = np.float32([(38, 74, 50), (46, 92, 62), (30, 56, 40)][r.integers(3)]) * r.uniform(.85, 1.1)
        for g, k in ((1.5, .42), (0, 1.)):
            m = np.zeros((h, w), np.uint8); q = p.mean(0) + (p - p.mean(0)) * (1 + g * .12) + [0, 0]; cv2.fillPoly(m, [np.int32(q * 16)], 255, cv2.LINE_AA, 4); m = m[..., None] / 255.; n_ = m + o[..., 3:] / 255 * (1 - m); o[..., :3] = (c * k * m + o[..., :3] * o[..., 3:] / 255 * (1 - m)) / np.maximum(n_, 1e-3); o[..., 3:] = n_ * 255
    return o.clip(0, 255).round().astype(np.uint8)
def main():
    for l in ('1', '1b', '1c', '1d', '1e', '1f'):
        f = 'assets/cavernas/pecas_%s.webp' % l; o = cv2.imread(f, -1); T = json.load(open('data/gruta_pecas_%s.json' % l)); q = []
        for n, v in T.items():
            if n == '_e' or not n.startswith(PED): continue
            x, y, w, h = v; t = np.repeat(np.linspace(0, 1, h)[:, None], w, 1); piso = 0. if n.startswith('veio') else (.92 if n.startswith(('ambar', 'cascalho')) else .30 + .62 * liso(.25, .85, t)); o[y:y + h, x:x + w] = ardosia(o[y:y + h, x:x + w], 1., {'1': 58., '1b': 60., '1d': 72.}.get(l) if not n.startswith('estal') else 72., piso); q.append(n)          # o piso é mais escuro que a parede
            if n.startswith('rocha'): o[y:y + h, x:x + w] = assenta(o[y:y + h, x:x + w], int(n[5:]))
        cv2.imwrite(f, o, [cv2.IMWRITE_WEBP_QUALITY, 101]); print(l, q)
    f = 'assets/cavernas/a1_fachada.webp'; o = cv2.imread(f, -1); cv2.imwrite(f, ardosia(o, 1., 84.), [cv2.IMWRITE_WEBP_QUALITY, 95])
main()
