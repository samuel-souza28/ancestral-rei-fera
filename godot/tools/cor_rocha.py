"""Rocha das artes do Samuel no mesmo tom da rocha feita por código (1/1: "a cor da rocha do sprite não casa com a cor da nossa arte por código").
Só o cinza da pedra muda: musgo, raízes, âmbar e brilhos ficam como ele desenhou. O contraste e as pinceladas são os da arte."""
import cv2, numpy as np
TOM = ([10, 20, 30, 40, 52, 75], [1.6, 1.9, 2.1, 2.7, 2.8, 2.9], [-3.6, -4.9, -6.1, -7.3, -8.4, -8.6])          # ardósia medida no jogo (Lab): a e b por luminosidade
def ardosia(im, clareia=0., forca=1., sobra=.45):
    """im: BGRA 0..255; clareia: soma na luminosidade da rocha; sobra: quanto da variação de cor da arte continua"""
    c = im[..., :3].astype(np.float32); K = cv2.cvtColor(c / 255, cv2.COLOR_BGR2LAB); L, a, b = K[..., 0], K[..., 1], K[..., 2]; d = np.sqrt(((a - 3.6) / 5.6) ** 2 + ((b + .2) / 9.) ** 2); t = np.clip((d - 1.) / .85, 0, 1); w = 1 - t * t * (3 - 2 * t); w = cv2.GaussianBlur(w.astype(np.float32), (0, 0), 1.3) * forca
    r = (im[..., 3] > 240) & (w > .8); fx = np.array([4, 14, 22, 30, 38, 48, 62, 90.]); m = np.array([[np.median(q[r & (L >= u) & (L < v)]) if (r & (L >= u) & (L < v)).sum() > 400 else np.nan for u, v in zip(fx, fx[1:])] for q in (a, b)]); xs = (fx[1:] + fx[:-1]) / 2; fa, fb = (np.interp(L, xs[~np.isnan(q)], q[~np.isnan(q)]) for q in m)
    L2 = L + clareia * np.clip(L / 18, 0, 1); ta, tb = np.interp(L2, TOM[0], TOM[1]), np.interp(L2, TOM[0], TOM[2]); K2 = np.dstack([L2, ta + (a - fa) * sobra, tb + (b - fb) * sobra]).astype(np.float32); K = K * (1 - w[..., None]) + K2 * w[..., None]; o = im.copy(); o[..., :3] = (cv2.cvtColor(K.astype(np.float32), cv2.COLOR_LAB2BGR) * 255).clip(0, 255); return o
