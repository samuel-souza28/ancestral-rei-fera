"""Águas correntes das cavernas (2o andar em diante, pedido do Samuel, 30/12): riachos rasos que saem de quedas d'água na parede e correm até as lagoas ou por baixo da rocha.
A beirada é a mesma das lagoas (lajes e paredinha), só que rasa, e vai pintada nos blocos do andar; a água é uma malha no jogo (gruta.gd: _rio)."""
import cv2, numpy as np
from scipy.ndimage import gaussian_filter1d
import gruta_blocos as GB
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def fio(pts, r, passo=8., balanco=9., suave=6.):
    """linha do riacho: pontos a cada 8, com um serpentear leve que some nas pontas"""
    p = np.float64(pts); c = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = max(6, int(c[-1] / passo)); u = np.linspace(0, c[-1], n); q = np.stack([np.interp(u, c, p[:, i]) for i in (0, 1)], 1)
    k = np.pad(q, ((40, 40), (0, 0)), mode='reflect', reflect_type='odd'); q = np.stack([gaussian_filter1d(k[:, i], suave) for i in (0, 1)], 1)[40:-40]
    t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; z = np.sin(u / 74 + r.uniform(0, 6)) * .7 + np.sin(u / 41 + r.uniform(0, 6)) * .3; z *= np.minimum(1, np.minimum(u, u[-1] - u) / 90); return q + np.stack([-t[:, 1], t[:, 0]], 1) * (z * balanco)[:, None]
def tira(q, l):
    """contorno do riacho a partir da linha do meio e da meia largura"""
    t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; n = np.stack([-t[:, 1], t[:, 0]], 1); return np.concatenate([q + n * l[:, None], (q - n * l[:, None])[::-1]])
def beirada(P0, sem, DESCE=11., LAJE=17., S=1):
    """lajes em volta e paredinha rasa. devolve x0, y0 e RGBA (1 px por unidade, cor já multiplicada)"""
    Q = 3; r = np.random.default_rng(sem); x0, y0 = np.floor(P0.min(0) - 40); x1, y1 = np.ceil(P0.max(0) + 40); w, h = int(x1 - x0), int(y1 - y0); hh, ww = h * Q, w * Q; TR = np.float32([13, 12, 17])
    a = np.zeros((hh, ww), np.uint8); cv2.fillPoly(a, [np.int32((P0 - [x0, y0]) * Q)], 1); f = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.6 * Q); a = f > .5; so = np.full((hh, ww), 9., np.float32)
    for t in np.linspace(0, 1, 17):
        s = int(round(t * DESCE * Q)); v = np.ones_like(f); v[s:] = f[:hh - s] if s else f; k = (so > 8) & (v < .5); so[k] = t
    ag = a & (so > 1)
    def longe(m): d, lb = cv2.distanceTransformWithLabels((~m).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); yy, xx = np.where(m); lut = np.zeros(lb.max() + 1, np.int64); lut[lb[m]] = np.arange(len(yy)); j = lut[lb]; return d / Q, xx[j], yy[j]
    c = max(cv2.findContours(a.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]; u = np.r_[0, np.cumsum(np.hypot(*np.diff(c.astype(float), axis=0).T))] / Q; per = u[-1]; fi = np.zeros((hh, ww), bool); fi[c[:, 1], c[:, 0]] = True; arc = np.zeros((hh, ww), np.float32); arc[c[:, 1], c[:, 0]] = u
    d, ix, iy = longe(fi); U = arc[iy, ix]; da, _, _ = longe(ag); g = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 4 * Q); gy, gx = cv2.Sobel(g, cv2.CV_32F, 0, 1), cv2.Sobel(g, cv2.CV_32F, 1, 0); sul = np.clip(-gy / (np.hypot(gx, gy) + 1e-6), -1, 1)[iy, ix]
    cs = [0.]
    while cs[-1] < per - 30: cs.append(cs[-1] + r.uniform(27, 54))
    cs[-1] = per; cs = np.float32(cs); n = len(cs) - 1; i = np.clip(np.searchsorted(cs, U.ravel()).reshape(U.shape) - 1, 0, n - 1); po = U - cs[i]; cp = cs[i + 1] - cs[i]; jd = np.minimum(po, cp - po); v = r.random((n, 4)).astype(np.float32)[i]; z = cv2.resize(r.normal(size=(h // 5 + 2, w // 5 + 2)).astype(np.float32), (ww, hh), interpolation=cv2.INTER_CUBIC); uu = np.where(v[..., 2] < .5, po, cp - po) * 2
    tl = lambda q, m: np.where(q > 1 - m, np.array(GB.MUSGO)[(v[..., 1] * 97).astype(int) % 2], np.array(GB.LISO)[(v[..., 1] * 997).astype(int) % len(GB.LISO)]); C = np.zeros((hh, ww, 3), np.float32); A = np.zeros((hh, ww), np.float32)
    par = a & ~ag; q = np.clip(so, 0, 1); t = GB.pega(tl(v[..., 2], .2), uu, q * 40, cp * 2, np.full_like(q, 40), 20., 14., par); t = t * (.70 - .34 * q)[..., None] * np.float32([.94, 1., 1.05]); t = np.where((jd < 1.)[..., None], TR, t); t = np.where((da < 1.3)[..., None], TR * .8, t); C[par], A[par] = t[par], 1
    la = LAJE * (.80 + .40 * v[..., 0]) + .4 * z - np.maximum(0, 5 - jd) * .6; laj = ~a & (d < la); q = np.clip(d / np.maximum(la, 1), 0, 1); q = np.where(sul > 0, q, 1 - q); s = GB.pega(tl(v[..., 3], .30), uu, q * 56, cp * 2, np.full_like(q, 56), 20., 13., laj); s = s * (.96 - .10 * np.maximum(0, sul))[..., None] * np.float32([1., .99, .98]) * (.90 + .18 * v[..., 1:2]); s = np.where(((d < 1.8) & (sul < .3))[..., None], s * 1.22 + 6, s); s = np.where(((jd < 1.) | (d < .9) | (d > la - 1.4))[..., None], TR, s); C[laj], A[laj] = s[laj], 1
    sm = np.where(~a & ~laj, np.exp(-np.maximum(0, d - la) / 6.) * .5, 0) + np.where(ag, np.exp(-longe(~ag)[0] / 7.) * .6, 0); m = A < 1; C = np.where(m[..., None], np.float32([7, 9, 14]), C); A = np.where(m, sm, A); A[(~a) & (d > 34)] = 0
    p = np.dstack([C * A[..., None], A]); return int(x0), int(y0), cv2.resize(p, (w * S, h * S), interpolation=cv2.INTER_AREA)
