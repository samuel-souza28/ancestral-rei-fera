"""Volta do Cachecol desenhada em cima do pescoço do Jin, quadro a quadro: a beirada de cima entra debaixo do queixo e do cabelo e anda com a
cabeça; a de baixo assenta no ombro e no peito e anda com o tronco. As linhas foram traçadas à mão sobre o Jin parado (pontos do Jin, a partir do cordão da gola)."""
import cv2, numpy as np
from cachecol3d import RAMPA, EL, _suave
# Desenho do Samuel (24/12, 23h) sobre o Jin sem cachecol: volta justa, só no pescoço, acima do cordão. (beirada de cima, beirada de baixo), em pontos do Jin a partir do cordão.
VOLTA = {4: ([(-14, -19), (-8, -16), (0, -13.8), (8, -16), (14.5, -19)], [(-15.5, -12), (-9, -6), (0, -2.8), (9, -6), (16, -12)]),
    5: ([(-11, -18.8), (-7, -17.8), (-2, -17.2), (5, -19), (11, -22.6), (18.5, -26.5)], [(-13.5, -12.5), (-10, -7.2), (-4, -5), (3, -6.2), (10, -9.8), (18, -16)]),
    3: ([(-17.5, -25), (-11, -20.6), (-4, -17.6), (2, -16.5), (8, -17.8), (13, -20)], [(-17, -15.2), (-9, -9), (-2, -5.4), (5, -4.2), (11, -6.6), (14.5, -12.5)]),
    6: ([(-1, -23.6), (5, -23.8), (12, -25.8), (19, -28.8), (26, -31)], [(-4, -13.5), (1, -9.5), (8, -9.5), (17, -13), (27, -20)]),
    2: ([(-29, -24), (-22, -24), (-14, -20.6), (-7, -17.6), (-1, -16.4), (4.8, -17.6)], [(-30, -13.5), (-20, -8), (-11, -3.8), (-3, -2), (4, -4.4), (6.5, -10)]),
    0: ([(-15.5, -19.4), (-8, -17.6), (1, -17), (10, -17.6), (17.5, -19.4)], [(-16.5, -13), (-9.5, -9), (1, -7.3), (11.5, -9), (18.5, -13)]),
    1: ([(-19.5, -20), (-13, -21), (-5, -20), (2.5, -18.3), (11.5, -16.8)], [(-18.8, -13.8), (-14.5, -9.6), (-8, -8.2), (0, -8.6), (7, -9.6), (13, -10.6)]),
    7: ([(-9.4, -17), (0, -18.4), (8, -20), (15, -21), (21.5, -20.2)], [(-10.6, -10.6), (-4.6, -9.6), (2.4, -8.6), (10.4, -8.2), (17, -9.6), (21, -13.8)])}
PULO = {5: ([(-10, -15), (-5.3, -14.3), (-.3, -14.4), (5.5, -18), (13.8, -25)], [(-10.5, -10.8), (-7.8, -6.4), (-3.7, -5), (3, -7), (9.3, -12), (15, -21)]),
    6: ([(3, -20), (6, -23.2), (11.3, -26), (19.7, -29.8), (25, -30)], [(.3, -11), (4, -9.8), (9.5, -11), (17, -15), (26, -21)]),
    7: ([(3, -17.4), (9, -18.4), (14.7, -18.9), (21.3, -20.4), (28, -22.6), (32.5, -20.6)], [(4, -13), (10, -12.8), (15, -11.4), (20, -10.2), (26, -12), (31.5, -18)]),
    2: ([(-20, -24), (-14.5, -19.6), (-10.3, -17.5), (-6, -16.6), (-1.6, -14.4)], [(-21, -13), (-15.3, -9), (-11, -7.6), (-7, -9), (-3, -12.4)])}
CABECA = {1: ([(-18, -20), (-12.8, -22.4), (-7, -22), (0, -20.4), (8, -17.4), (15.5, -16)], [(-15.8, -16), (-12, -12), (-6, -10.6), (1.5, -11.6), (8.8, -12.8), (15, -13.4)])}      # coçando a cabeça
def linhas(n, d, t):
    if n == "jump" and d in PULO: return PULO[d]
    a = VOLTA[d]
    if n[:5] == "idle_" and n[5:].isdigit() and d in CABECA:
        k = float(_suave(28, 38, t) * (1 - _suave(76, 86, t))); b = CABECA[d]; f = lambda p, q: curva(p) * (1 - k) + curva(q) * k; return tuple(f(p, q)[np.linspace(0, NU - 1, 7).astype(int)] for p, q in zip(a, b))
    return a
NO = {0: (.5, -8.2), 1: (-12.4, -10.8), 7: (15.4, -11.4), 2: (-26, -17), 6: (23, -23), 3: (-15, -19), 5: (16, -20), 4: (12, -14)}
FASE = {4: 0., 5: 1.1, 6: 2.0, 7: 3.1, 0: 4.2, 1: 5.0, 2: .7, 3: 1.7}
NU, NV = 1000, 460
U, V = np.meshgrid(np.linspace(0, 1, NU, dtype=np.float32), np.linspace(0, 1, NV, dtype=np.float32), indexing="ij")
def curva(p):
    """spline natural pelos cinco pontos"""
    p = np.float32(p); x = np.linspace(0, 1, len(p)); n = len(p); h = x[1]; A = np.zeros((n, n)); b = np.zeros((n, 2)); A[0, 0] = A[-1, -1] = 1
    for i in range(1, n - 1): A[i, i - 1:i + 2] = 1, 4, 1; b[i] = 6 * (p[i - 1] - 2 * p[i] + p[i + 1]) / h ** 2
    M = np.linalg.solve(A, b); u = np.linspace(0, 1, NU); i = np.clip((u / h).astype(int), 0, n - 2); a = ((i + 1) * h - u)[:, None]; c = (u - i * h)[:, None]
    return ((M[i] * a ** 3 + M[i + 1] * c ** 3) / (6 * h) + (p[i] / h - M[i] * h / 6) * a + (p[i + 1] / h - M[i + 1] * h / 6) * c).astype(np.float32)
_T = {}
def pano(d):
    """o pano aberto (cores em U, V) e o quanto cada ponto estufa nas pontas"""
    if d in _T: return _T[d]
    f0 = FASE[d]; w = 2 * U - 1; s = .53 + .05 * np.sin(U * 4.2 + f0) + .05 * w;
    cima = V < s; c = np.where(cima, s * .5, (1 + s) * .5); h = np.where(cima, s * .5, (1 - s) * .5); r = np.clip((V - c) / h, -1, 1)      # duas voltas, uma por cima da outra
    red = np.sqrt(np.clip(1 - r * r, 0, 1)); f = 2.5 * r + 1.0 * np.sin(U * 5 + f0) + .5 * np.sin(U * 11 + 2 * f0) + np.where(cima, 0, 1.4); g = np.abs(np.sin(f)) ** .5; g2 = np.abs(np.sin(1.7 * r - 1.3 * np.sin(U * 4 - f0) + .8)) ** .6
    n = np.stack([w * .85, r * .80, np.sqrt(np.clip(1 - (w * .85) ** 2, .05, 1)) * (.35 + .65 * red)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); luz = np.float32([-.38, -.60, .70]); lam = (n * luz).sum(-1)
    t = .235 + .47 * lam - .30 * (1 - _suave(.06, .60, g)) - .15 * (1 - _suave(.05, .5, g2)) - .20 * np.abs(w) ** 4 - .34 * _suave(.20, .0, V); t -= .30 * _suave(.10, .0, np.where(cima, 9, V - s)); t = np.clip(t + .10, 0, 1)      # sombra do queixo em cima e da volta de cima na de baixo
    tt = t * (len(RAMPA) - 1); b = np.floor(tt); tt = b + _suave(.3, .7, tt - b); i = np.clip(b.astype(int), 0, len(RAMPA) - 2); q = (tt - i)[..., None]; cor = RAMPA[i] * (1 - q) + RAMPA[i + 1] * q
    m = np.zeros((NV, NU), np.uint8); rng = np.random.RandomState(20 + d)                      # veios de brasa, poucos e finos
    for k in range(5):
        x, y = (k + rng.uniform(.25, .75)) / 5 * NU, (.36 if k % 2 else .74) * NV + rng.uniform(-24, 24); p = [(x, y)]; dx = rng.choice([-1, 1])
        for j in range(3): p.append((p[-1][0] + dx * rng.uniform(34, 58), p[-1][1] + rng.uniform(-44, 44)))
        cv2.polylines(m, [np.int32(p)], False, 255, 9, cv2.LINE_AA); cv2.polylines(m, [np.int32([p[1], (p[1][0] + dx * 22, p[1][1] + rng.choice([-1, 1]) * 56)])], False, 190, 7, cv2.LINE_AA)
    ve = cv2.GaussianBlur(m, (0, 0), 3).T.astype(np.float32)[..., None] / 255; cor = cor * (1 - .8 * _suave(0, .6, ve)) + np.float32([214, 80, 28]) * .8 * _suave(0, .6, ve); nu = _suave(.55, 1, ve); cor = cor * (1 - nu) + np.float32([236, 126, 48]) * nu
    sulco = np.exp(-((V - s) / .022) ** 2)[..., None] * .85; cor = cor * (1 - sulco) + np.float32([34, 9, 11]) * sulco; _T[d] = (cor.astype(np.float32), np.sign(w) * np.abs(w) ** 5 * red, w); return _T[d]
def desenha(d, topo, base, G, H, W, ang=0., n=None, t=0, Z=6):
    """camada H x W pré-multiplicada; topo e base = onde caiu o cordão da gola para a cabeça e para o tronco"""
    cor, est, w = pano(d); a, b = [curva(p) for p in linhas(n, d, t)]; topo, base = np.float32(topo), np.float32(base); k = _suave(.0, .85, V)[..., None]
    P = a[:, None] * (1 - V[..., None]) + b[:, None] * V[..., None]; ar = np.float32([1.3, .2]) * est[..., None]; P = (P + ar) * G
    if ang: P = np.stack([P[..., 0] * np.cos(ang) - P[..., 1] * np.sin(ang), P[..., 0] * np.sin(ang) + P[..., 1] * np.cos(ang)], -1)
    P = P + topo * (1 - k) + base * k; x0, y0 = int(P[..., 0].min()) - 4, int(P[..., 1].min()) - 4; w_, h_ = int(P[..., 0].max()) + 5 - x0, int(P[..., 1].max()) + 5 - y0; X = ((P[..., 0] - x0) * Z).astype(int); Y = ((P[..., 1] - y0) * Z).astype(int); T = np.zeros((h_ * Z, w_ * Z, 3), np.float32); m = np.zeros((h_ * Z, w_ * Z), np.uint8); T[Y, X] = cor; m[Y, X] = 1
    ch = cv2.morphologyEx(m, cv2.MORPH_CLOSE, EL(5)); fal = np.uint8((ch > 0) & (m == 0))
    if fal.any(): T = cv2.inpaint(np.uint8(np.clip(T, 0, 255)), fal, 2, cv2.INPAINT_TELEA).astype(np.float32)
    if d in (0, 1, 7):                                                                         # nozinho da nuca, de onde saem as pontas
        q = np.float32(NO[d]) * G + base; c = (int((q[0] - x0) * Z), int((q[1] - y0) * Z)); e = lambda rx, ry, co: cv2.ellipse(T, c, (int(rx * G * Z), int(ry * G * Z)), 8 if d == 1 else (-8 if d == 7 else 0), 0, 360, co, -1, cv2.LINE_AA)
        e(2.6, 3.7, (44, 12, 13)); e(2.0, 3.1, (124, 28, 28))
        for sx, co in ((-1, (178, 46, 38)), (1, (150, 36, 32))): cv2.ellipse(T, (c[0] + int(sx * .85 * G * Z), c[1]), (int(.8 * G * Z), int(2.4 * G * Z)), -sx * 14, 0, 360, co, -1, cv2.LINE_AA)      # duas dobras do pano amarrado
    al = cv2.GaussianBlur(np.float32(cv2.dilate(ch, EL(int(1.7 * Z) | 1))), (0, 0), .8); mi = cv2.erode(ch, EL(3))[..., None]; T = np.where(mi > 0, T, np.float32([28, 8, 10])); o = cv2.resize(np.dstack([T * al[..., None], al * 255]), (w_, h_), interpolation=cv2.INTER_AREA)
    out = np.zeros((H, W, 4), np.float32); X0, Y0, X1, Y1 = max(x0, 0), max(y0, 0), min(x0 + w_, W), min(y0 + h_, H); out[Y0:Y1, X0:X1] = o[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]; no = np.float32(NO[d]) * G
    if ang: no = np.float32([no[0] * np.cos(ang) - no[1] * np.sin(ang), no[0] * np.sin(ang) + no[1] * np.cos(ang)])
    return out, no + base
def campo(d, topo, base, G, H, W, n=None, t=0, Z=4):
    """cachecol de fogo e luz: em vez de pano pintado, o caminho do fogo. Devolve (H, W, 3): u = ao longo do pescoço, h = altura no laço (0 embaixo, 1 em cima, passa de 1 nas línguas), força"""
    a, b = [curva(p) for p in linhas(n, d, t)]; topo, base = np.float32(topo), np.float32(base); vs = np.linspace(-.75, 1.35, 520, dtype=np.float32); a, b = a[::2], b[::2]; us = np.linspace(0, 1, len(a), dtype=np.float32)
    V_ = vs[None, :, None]; k = np.clip(V_, 0, 1); k = _suave(.0, .85, k); P = a[:, None] * (1 - V_) + b[:, None] * V_; P = np.where(V_ < 0, a[:, None] + np.float32([0, 13]) * V_, P)      # acima do laço a chama sobe reto
    P = P * G + topo * (1 - k) + base * k; X = np.round(P[..., 0] * Z).astype(int); Y = np.round(P[..., 1] * Z).astype(int); ok = (X >= 0) & (Y >= 0) & (X < W * Z) & (Y < H * Z)
    u = np.zeros((H * Z, W * Z), np.float32); h = u.copy(); m = np.zeros(u.shape, np.uint8); UU = np.broadcast_to(us[:, None], ok.shape); HH = np.broadcast_to(1 - vs[None], ok.shape); u[Y[ok], X[ok]] = UU[ok]; h[Y[ok], X[ok]] = HH[ok]; m[Y[ok], X[ok]] = 1
    for _ in range(4):                                                                        # fecha os vãos da malha
        w = cv2.blur(m.astype(np.float32), (3, 3)); v_ = (m == 0) & (w > .2)
        u = np.where(v_, cv2.blur(u * m, (3, 3)) / np.maximum(w, .01), u); h = np.where(v_, cv2.blur(h * m, (3, 3)) / np.maximum(w, .01), h); m = np.uint8((m > 0) | v_)
    q = lambda z: cv2.resize(z, (W, H), interpolation=cv2.INTER_AREA); mm = q(m.astype(np.float32)); u = q(u * m) / np.maximum(mm, .01); h = q(h * m) / np.maximum(mm, .01)
    f = np.clip(mm, 0, 1) * _suave(0, .07, u) * _suave(1, .93, u)
    return np.dstack([u, h, f]), np.float32(NO[d]) * G + base
