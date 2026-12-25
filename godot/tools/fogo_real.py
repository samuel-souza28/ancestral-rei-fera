"""Fogo de verdade para o sopro: lança-chamas de partículas com turbulência, guiado pelo jato do vídeo (boca, alvo e mancha de cada quadro).
simula(guia) devolve um fogo RGBA (pré-multiplicado, 0-255) por quadro, na escala EF da folha."""
import cv2, numpy as np
EF, OX, OY = .62, 130, 130; W, H = int((1280 + 2 * OX) * EF) + 1, int((720 + OY) * EF)     # a folha tem sobra dos lados e embaixo: o fogo se espalha e acaba sozinho, sem linha reta. x de trabalho = x do vídeo + OX
G = lambda z, s: cv2.GaussianBlur(z, (0, 0), s); s_ = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
RAMPA = np.float32([(0, 0, 0), (52, 6, 3), (128, 18, 4), (206, 50, 6), (246, 98, 14), (255, 152, 38), (255, 202, 92), (255, 236, 170), (255, 250, 226)])
def cor(v): z = np.clip(v, 0, .9999) * (len(RAMPA) - 1); i = z.astype(np.int32); w = (z - i)[..., None]; return RAMPA[i] * (1 - w) + RAMPA[i + 1] * w
class Turb:                                                 # ruído de rotacional que anda no tempo
    def __init__(s, n, sig, seed):
        r = np.random.RandomState(seed); s.n = n; s.c = []
        for _ in range(2): z = r.rand(n, n).astype(np.float32); z = np.tile(z, (3, 3)); z = G(z, sig)[n:2 * n, n:2 * n]; z = (z - z.mean()) / z.std(); s.c.append((np.roll(z, -1, 0) - np.roll(z, 1, 0), np.roll(z, 1, 1) - np.roll(z, -1, 1)))
        k = 1 / np.std(s.c[0][0]); s.c = [(a * k, b * k) for a, b in s.c]
    def __call__(s, x, y, esc, t):
        I = lambda z, d: (np.floor(z / esc + d).astype(np.int64)) & (s.n - 1); y1, x1, y2, x2 = I(y, t * 31), I(x, 0), I(y, -t * 23), I(x, 57)
        return .7 * (np.stack([z[y1, x1] for z in s.c[0]]) + np.stack([z[y2, x2] for z in s.c[1]]))
def simula(guia, chao=728., sub=3, dens=9500, seed=3):
    """guia: lista de (boca xy ou None, alvo xy, mancha HxW bool em EF ou None)"""
    r = np.random.RandomState(seed); T0, T1, T2 = Turb(256, 9, 5), Turb(256, 7, 1), Turb(256, 3, 2); P = np.zeros((0, 8), np.float32); dt = 1 / 24. / sub; out = []; t = 0.; ant = b0r = a0r = None      # x y vx vy idade vida calor tamanho
    for boca, alvo, man in guia:
        for u in range(sub):
            t += dt; N = []
            if boca is not None: b0r, a0r = boca, alvo
            if boca is not None:
                b0, a0 = ant if ant is not None else (np.float32(boca), np.float32(alvo)); k = (u + 1) / sub; b = b0 + (np.float32(boca) - b0) * k; a = a0 + (np.float32(alvo) - a0) * k; n = int(dens / sub * (.86 + .14 * np.sin(t * 41) + .1 * r.randn()))
                an = np.arctan2(a[1] - b[1], a[0] - b[0]); g = an + r.randn(n) * .078 + .035 * np.sin(t * 23) + .03 * np.sin(t * 57 + 1); vel = r.normal(1080, 150, n) * (.93 + .07 * np.sin(t * 67)); q = r.rand(n) * dt; w = r.randn(n) * 5.5
                N.append(np.column_stack([b[0] - np.sin(an) * w + np.cos(g) * vel * q, b[1] + np.cos(an) * w + np.sin(g) * vel * q, np.cos(g) * vel, np.sin(g) * vel, q, r.gamma(5, .155, n) + .20, 1.06 - np.abs(w) / 22, np.ones(n)]))
            if man is not None and u == 0 and man[:int(690 * EF)].any():                                     # a mancha do vídeo alimenta de leve: as labaredas nascem onde ele desenhou
                ys, xs = np.nonzero(man[:int(690 * EF)]); n = min(int(len(ys) * .215), 15000); i = r.randint(0, len(ys), n); x, y = (xs[i] + r.rand(n)) / EF, (ys[i] + r.rand(n)) / EF; dx, dy = (a0r[0] - b0r[0], a0r[1] - b0r[1]) if a0r is not None else (0, 1); l = max(np.hypot(dx, dy), 1); z = np.clip(((y - (b0r[1] if b0r is not None else 200)) / 460), 0, 1); vv = r.normal(560, 160, n) * (1 - .75 * z ** 3)
                N.append(np.column_stack([x, y, dx / l * vv + r.randn(n) * 70, dy / l * vv + r.randn(n) * 70, r.rand(n) * .05, r.gamma(4, .058, n) + .10, .98 - .34 * z + .1 * r.randn(n), np.full(n, .85)]))
            if N: P = np.vstack([P] + [z.astype(np.float32) for z in N])
            if len(P) == 0: continue
            k = P[:, 4] / P[:, 5]; f1 = T1(P[:, 0], P[:, 1], 2.2, t); f2 = T2(P[:, 0], P[:, 1], 1.5, t * 1.6); f0 = T0(P[:, 0], P[:, 1], 4.6, t * .8); amp = s_(0, .22, P[:, 4]); P[:, 2] += (f0[0] * 2300 + f1[0] * 2700 + f2[0] * 1500) * amp * dt; P[:, 3] += (f0[1] * 2300 + f1[1] * 2700 + f2[1] * 1500) * amp * dt - 480 * s_(.25, .9, k) * dt
            dr = np.exp(-(1.1 + 2.6 * s_(.2, .7, P[:, 4])) * dt); P[:, 2] *= dr; P[:, 3] *= dr; P[:, 0] += P[:, 2] * dt; P[:, 1] += P[:, 3] * dt; P[:, 4] += dt
            if b0r is not None: P[P[:, 1] < b0r[1] - 10, 4] += dt * 3.5             # o que sobe acima da cabeça se apaga logo
            fl = np.modf(P[:, 5] * 41.7)[0]; bt = (P[:, 1] > chao - 58 + 104 * fl * (1 - .45 * fl) + 12 * np.sin(P[:, 0] * .021 + t)) & (P[:, 3] > 0); n = bt.sum()      # bate no chão: abre para os lados e sobe em rolos
            if n: P[bt, 2] = P[bt, 2] * .55 + r.randn(n) * 380; P[bt, 3] = -np.abs(P[bt, 3]) * .16 - r.rand(n) ** 1.6 * 400; P[bt, 6] = np.minimum(P[bt, 6] * 1.12, 1.25); P[bt, 5] += .16
            P = P[P[:, 4] < P[:, 5]]
        ant = (np.float32(boca), np.float32(alvo)) if boca is not None else None
        out.append(np.uint8(np.clip(pinta(P, t, dt, corpo(man, b0r, a0r, t) if man is not None and b0r is not None else None, (b0r, a0r) if boca is not None else None), 0, 255)))
    return out
_yy, _xx = np.mgrid[0:H, 0:W].astype(np.float32); _fx = np.maximum(np.maximum(OX - _xx / EF, _xx / EF - 1280 - OX), _yy / EF - 720); _bd = np.minimum(np.minimum(_xx, W - 1 - _xx), H - 1 - _yy) / EF; _r = np.random.RandomState(9); RU = [(lambda z: (z - z.mean()) / z.std())(G(np.tile(_r.rand(128, 128).astype(np.float32), (3, 3)), q)[128:256, 128:256]) for q in (2.2, 1.1)]
def corpo(man, b, a, t):
    """a massa do fogo com o MESMO tamanho do fogo do vídeo (man: 1 = fogo, 2 = fogo por cima do dragão): garante que o corpo dele nunca aparece com corte ou mordida.
    devolve calor e cobertura; as correntes escorrem no sentido do jato"""
    m = np.float32(man > 0); c = np.float32(man > 1); d = np.float32([a[0] - b[0], a[1] - b[1]]); d /= max(np.hypot(*d), 1); s = (_xx - b[0] * EF) * d[0] + (_yy - b[1] * EF) * d[1]; q = -(_xx - b[0] * EF) * d[1] + (_yy - b[1] * EF) * d[0]
    am = lambda z, fx, fs, v: cv2.remap(z, np.float32((q * fx) % 127), np.float32((s * fs - t * v) % 127), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP); ru = .6 * am(RU[0], .30, .085, 62.) + .4 * am(RU[1], .42, .13, 105.)
    o1, o2 = am(RU[0], .16, .10, 40.), am(RU[0], .13, .16, 55.); torto = lambda z, e: cv2.remap(z, _xx + o1 * e, _yy + o2 * e, cv2.INTER_LINEAR)      # a borda se rasga: some o contorno do desenho
    fora = G(torto(m, 7.), 2.4); dt_ = cv2.distanceTransform(np.uint8(m), cv2.DIST_L2, 5); fundo = 1 - np.exp(-dt_ / 15); per = np.clip(G(cv2.dilate(c, np.ones((9, 9))), 2.2) * 1.25, 0, 1)
    cob = np.maximum(np.clip(fora * 1.35 - .12, 0, 1) * .80, np.clip(G(cv2.dilate(m, np.ones((5, 5))), 1.3) * 1.2, 0, 1) * per); z = np.clip(s / 360., 0, 1.4); cob = cob * (1 - s_(-46, 30, _yy / EF - 720 + 15 * o1 + 9 * o2) * (1 - per)) * (1 - s_(-6, 44, _fx + 14 * o1))     # fora do vídeo a massa se desfaz
    return np.clip(.40 + .27 * fundo + .125 * ru - .07 * z, .30, .92), cob
def pinta(P, t, dt, base=None, boca=None):
    D = np.zeros((H, W), np.float32); Q = D.copy()
    if len(P):
        k = P[:, 4] / P[:, 5]; T = P[:, 6] * (1 - .72 * k ** 1.25); w = (1 - k) ** .65 * P[:, 7]
        for m in (0, .2, .4, .6, .8):                                # rastro do movimento: o fogo corre, não pontilha
            x, y = (P[:, 0] - P[:, 2] * dt * 2.4 * m) * EF, (P[:, 1] - P[:, 3] * dt * 2.4 * m) * EF; ok = (x >= 1) & (y >= 1) & (x < W - 2) & (y < H - 2); i = y[ok].astype(int) * W + x[ok].astype(int)
            D += np.bincount(i, w[ok], W * H).reshape(H, W).astype(np.float32); Q += np.bincount(i, (w * T)[ok], W * H).reshape(H, W).astype(np.float32)
    D *= .45; Q *= .45; d1, d2, d3 = G(D, 1.2), G(D, 2.6), G(D, 6.); q = G(Q, 1.3) / np.maximum(G(D, 1.3), 1e-3); d = .42 * d1 + .36 * d2 + .22 * d3; a = 1 - np.exp(-d * 1.15); det = np.clip(d1 / np.maximum(d3, .05), 0, 2.4)
    v = q * (.42 + .58 * a) * (.74 + .24 * det); v = np.clip(v, 0, 1.04) ** 1.12; al = np.clip(a * s_(.05, .36, v) * 1.05, 0, 1)
    if base is not None: h, cb = base; k = np.clip(cb - al * s_(.30, .55, v), 0, 1); v = v * (1 - k) + np.maximum(h, v) * k; al = np.maximum(al, cb)
    if boca is not None:                                     # nasce exatamente onde nascia o fogo do vídeo: nada atrás da boca
        b, m = [np.float32(z) * EF for z in boca]; d = (m - b) / max(np.hypot(*(m - b)), 1); s = (_xx - b[0]) * d[0] + (_yy - b[1]) * d[1]; al = al * (1 - (1 - s_(-5, 2, s)) * (1 - s_(26, 60, np.hypot(_xx - b[0], _yy - b[1]))))
    al = al * s_(4, 46, _bd + 9 * cv2.remap(RU[0], np.float32((_xx * .16 + t * 9) % 127), np.float32((_yy * .16 - t * 30) % 127), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)); c = cor(v * .97)
    e = c * al[..., None]; lum = e * s_(.45, .9, v)[..., None]; b = G(lum, 7) * .34 + G(e, 20) * .40; base = e + b * (1 - .65 * al[..., None]); luz = s_(0, 40, _bd); al = al * luz; base = base * luz[..., None]; return np.dstack([np.minimum(base, 255), np.clip(al + (1 - al) * np.clip(b.max(-1) / 255, 0, 1) * .30 * luz, 0, 1) * 255])
if __name__ == "__main__":
    import time; t0 = time.time(); g = [((500 + 90 * np.sin(i / 16), 190), (260 + i * 11., 670), None) for i in range(44)]; o = simula(g); print(time.time() - t0); L = [np.uint8(np.clip(z[..., :3] + np.float32(bg) * (1 - z[..., 3:] / 255), 0, 255)) for z, bg in ((o[5], (70, 100, 80)), (o[10], (70, 100, 80)), (o[20], (70, 100, 80)), (o[30], (70, 100, 80)), (o[36], (24, 30, 52)), (o[43], (24, 30, 52)))]; cv2.imwrite("/tmp/o.png", np.vstack([np.hstack(L[:3]), np.hstack(L[3:])])[..., ::-1])
