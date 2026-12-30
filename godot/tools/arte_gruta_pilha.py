#!/usr/bin/env python3
"""Pedras empilhadas embaixo do pé do arco (desenho do Samuel, 29/12): blocos da própria fachada moldados em outro formato.
Rodar depois de arte_gruta_ardosia.py. Entrada a1_fachada.webp; saída a1_pilha.webp (mesmo quadro, fica atrás das pedras com musgo e da mureta) e a1_borda.webp (sombra da mureta sobre as pedras)."""
import cv2, numpy as np
from scipy.interpolate import RBFInterpolator
F = cv2.imread('assets/cavernas/a1_fachada.webp', -1).astype(np.float32); H, W = F.shape[:2]
e = lambda p: [(180 + x / 2, 200 + y / 2) for x, y in p]; d = lambda p: [(500 + x / 2, 200 + y / 2) for x, y in p]          # blocos medidos no recorte ampliado
S = dict(a=e([(35, 725), (75, 672), (210, 700), (222, 720), (222, 865), (205, 882), (60, 880), (38, 850)]), b=d([(668, 565), (700, 530), (775, 525), (800, 545), (850, 605), (845, 640), (795, 708), (670, 700)]),
    c=d([(660, 882), (805, 878), (858, 920), (858, 965), (838, 1080), (815, 1098), (662, 1096)]), f=e([(52, 605), (65, 535), (130, 498), (245, 510), (242, 690), (105, 692), (75, 650)]))
# (bloco, espelha, cor, contorno novo); de trás para a frente
P = [('a', 0, .90, [(126, 884), (176, 876), (200, 846), (220, 850), (212, 892), (226, 926), (206, 1010), (104, 1010)]),
     ('b', 0, .84, [(212, 846), (234, 842), (262, 872), (262, 930), (236, 1010), (204, 1010), (220, 926), (204, 890)]),
     ('c', 1, .92, [(208, 778), (284, 776), (276, 872), (246, 874), (232, 850), (212, 852)]),
     ('f', 0, .98, [(138, 846), (164, 784), (190, 798), (214, 780), (220, 852), (200, 852), (178, 882), (124, 892)]),
     ('a', 1, .96, [(160, 790), (176, 760), (206, 726), (290, 726), (284, 786), (238, 782), (206, 786), (188, 800)]),
     ('c', 0, .84, [(868, 826), (926, 850), (950, 892), (942, 970), (946, 1060), (890, 1060), (868, 920)]),
     ('b', 1, .92, [(840, 726), (922, 730), (930, 812), (925, 854), (878, 834), (848, 826)]),
     ('a', 0, .96, [(914, 734), (938, 742), (968, 792), (996, 862), (1000, 980), (942, 980), (950, 894), (922, 850), (930, 812)])]
def anda(p, n=72):
    p = np.float32(p); q = np.vstack([p, p[:1]]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; t = np.linspace(0, s[-1], n, endpoint=False); return np.stack([np.interp(t, s, q[:, i]) for i in (0, 1)], 1)
def alinha(o, p):
    """a volta da origem começa no ponto que mais combina com a do destino"""
    a = (o - o.mean(0)) / o.std(0); b = (p - p.mean(0)) / p.std(0); return np.roll(o, -min(range(len(o)), key=lambda k: ((np.roll(a, -k, 0) - b) ** 2).sum()), 0)
def horario(p): return p if np.sum(p[:, 0] * np.roll(p[:, 1], -1) - p[:, 1] * np.roll(p[:, 0], -1)) > 0 else p[::-1]
O = np.zeros((H, W, 4), np.float32); r = np.random.default_rng(5)
for n, vira, luz, p in P:
    o = anda(S[n])
    if vira: o = o * [-1, 1]
    o = horario(o); p = horario(anda(p)); o = alinha(o, p)
    if vira: o = o * [-1, 1]
    x0, y0 = np.int32(p.min(0) - 4); x1, y1 = np.int32(p.max(0) + 5); Y, X = np.mgrid[y0:y1:.5, x0:x1:.5]; m = RBFInterpolator(p, o, smoothing=30., kernel='thin_plate_spline')(np.stack([X.ravel(), Y.ravel()], 1)).reshape(*X.shape, 2).astype(np.float32)
    c = cv2.remap(F[..., :3], m[..., 0], m[..., 1], cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); k = np.zeros(X.shape, np.uint8); q = np.int32((p - [x0, y0]) * 32); cv2.fillPoly(k, [q], 255, cv2.LINE_AA, 4); k = cv2.GaussianBlur(k, (0, 0), 2.) / 255.; k = np.clip((k - .5) * 4 + .5, 0, 1).astype(np.float32)          # cantos arredondados
    t = np.zeros(X.shape, np.uint8); ct, _ = cv2.findContours((k > .5).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(t, ct, -1, 255, 9, cv2.LINE_AA); t = cv2.GaussianBlur(t, (0, 0), .8)[..., None] / 255.; c = c * luz * 1.22 * (1 - t) + np.float32([17, 12, 13]) * t
    z = np.dstack([c * k[..., None], k]); z = cv2.resize(z, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA); D = O[y0:y1, x0:x1]; D[:] = z + D * (1 - z[..., 3:])
a = O[..., 3:]; C = O[..., :3] / np.maximum(a, 1e-3); y = np.arange(H, dtype=np.float32)[:, None]
pe = (F[..., 3] > 128).astype(np.float32); pe[:600] = 0; s = np.maximum(cv2.GaussianBlur(np.roll(pe, 22, 0), (0, 0), 11), cv2.GaussianBlur(pe, (0, 0), 7) * .9); C = C * (1 - .50 * np.clip(s, 0, 1))[..., None]          # o pé do arco e a mureta escurecem as pedras
t = np.clip((y - 860) / 160, 0, 1)[..., None]; C = C * (1 - t * np.float32([.24, .15, .08])) * (1 - .10 * t)          # embaixo puxa para o tom do chão
h = cv2.GaussianBlur(a[..., 0], (0, 0), 13)[..., None] * .75; n = a + h * (1 - a); C = (C * a + np.float32([15, 7, 8]) * h * (1 - a)) / np.maximum(n, 1e-3); o = np.dstack([C, n * 255]).clip(0, 255).round().astype(np.uint8); cv2.imwrite('assets/cavernas/a1_pilha.webp', o, [cv2.IMWRITE_WEBP_QUALITY, 95])
lado = pe.copy(); lado[:760] = 0; b = cv2.GaussianBlur(lado, (0, 0), 9); X = np.arange(W); fora = np.zeros((H, W), np.float32)
for j in range(760, 1262):
    q = np.where(lado[j] > 0)[0]
    if len(q): fora[j, :q[0] + 3] = 1; fora[j, q[-1] - 2:] = 1
b = b * fora * np.clip((1250 - y) / 60, 0, 1) * .95; cv2.imwrite('assets/cavernas/a1_borda.webp', np.dstack([np.full((H, W), v, np.float32) for v in (15, 7, 8)] + [b * 255]).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
