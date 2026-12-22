#!/usr/bin/env python3
"""Pintura do rio e do relevo novos. Uso: python3 tools/rio/pintar.py pasta_do_chao  (fotos do --groundtest=.../..rio)
Grava assets/rio/chao_X_Y.png (barrancos, elevação, rampa, praia, pedras e luz do relevo: entra na pintura do chão),
data/rio/agua_X_Y.bin (contorno e coordenadas da água), assets/rio/fundo.png e ruido.png, data/rio/zonas e o nível da elevação."""
import gzip, json, os, sys
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt as edt
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from forma import *
import pintar_paredoes as P

TERRA = np.array([[16, 8, 5], [32, 16, 10], [52, 27, 15], [77, 41, 22], [103, 59, 33], [131, 81, 47], [160, 108, 67], [190, 142, 96]], np.float32)
GRAMA = np.array([[10, 36, 10], [17, 56, 13], [28, 82, 17], [48, 114, 24], [84, 150, 36], [124, 180, 52]], np.float32)


def rampa_cor(s, pal=TERRA):
    p = np.clip(s, 0, .9999) * (len(pal) - 1)
    i = np.floor(p).astype(int)
    f = np.clip((p - i - .5) / .6 + .5, 0, 1)[..., None]
    return pal[i] * (1 - f) + pal[np.minimum(i + 1, len(pal) - 1)] * f


def worley(X, Y, dx, dy, sem):
    """distância à borda da célula, sorteio da célula e posição relativa"""
    ci, cj = np.floor(X / dx).astype(int), np.floor(Y / dy).astype(int)
    r = np.random.default_rng(sem)
    TX, TY, TV = r.random((3, 256, 256)).astype(np.float32)
    b1 = np.full(X.shape, 1e9, np.float32); b2 = b1.copy()
    val = np.zeros(X.shape, np.float32); rx = val.copy(); ry = val.copy()
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            a, b = (cj + j) & 255, (ci + i) & 255
            px, py = X - (ci + i + .15 + .7 * TX[a, b]) * dx, Y - (cj + j + .15 + .7 * TY[a, b]) * dy
            d = np.sqrt((px / dx) ** 2 + (py / dy) ** 2)
            k = d < b1
            b2 = np.where(k, b1, np.minimum(b2, d)); b1 = np.where(k, d, b1)
            val = np.where(k, TV[a, b], val); rx = np.where(k, px / dx, rx); ry = np.where(k, py / dy, ry)
    return b2 - b1, val, rx, ry


class Tela(P.Janela):
    def __init__(self):
        super().__init__(0, 0, W, H)

    def cobre(self, m, c):
        m = m.astype(np.float32)
        ys, xs = np.where(m > 0)
        if len(ys) == 0:
            return
        sj = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
        self.mistura(sj, m[sj], c[sj] if isinstance(c, np.ndarray) and c.ndim == 3 else np.broadcast_to(np.float32(c), m[sj].shape + (3,)))


def pinta_parede(T, F, par, v, h, sem, gfrac, molhada):
    xx, yy = F.xx, F.yy
    t = v / np.maximum(h, 1)
    wx = xx + (ruido(18, sem) - .5) * 10
    e, val, rx, ry = worley(wx, v * 1.0 + (ruido(40, sem + 1) - .5) * 16, 19, 13, sem + 2)
    e2, val2, rx2, ry2 = worley(wx * 1.0, v + 300, 8, 6, sem + 3)
    s = .56 - .26 * t + (val - .5) * .22 + (val2 - .5) * .10
    s += np.clip(-(rx * .5 + ry), -.5, .5) * .30                       # torrões: luz de cima e da esquerda
    s -= .22 * (1 - liso(.02, .16, e)) + .07 * (1 - liso(.0, .12, e2))
    s += (ruido(9, sem + 4, oit=2) - .5) * .12
    s -= .30 * (1 - liso(0, 7, v))                                     # sombra da beirada
    s -= .20 * liso(.72, 1., t)
    # curva da encosta: lados mais escuros quando a parede vira
    c = rampa_cor(s)
    if molhada:
        w = liso(h - 11, h - 3, v)[..., None] * .55
        c = c * (1 - w) + np.float32([24, 26, 24]) * w
    T.cobre(cv2.GaussianBlur(par.astype(np.float32), (0, 0), .6) * (par | (v < 0)), c)
    # raízes e pedras
    r = np.random.default_rng(sem + 9)
    ys, xs = np.where(par & (v < 4) & (h > 20))
    if len(ys) == 0:
        return
    for i in r.choice(len(ys), min(len(ys), int(len(ys) / 3 / 34)), replace=False):
        x, y, hh = float(xs[i]), float(ys[i]), float(h[ys[i], xs[i]])
        n = int(r.integers(5, 9)); L = hh * r.uniform(.45, .95); g = r.normal(0, 3)
        p = [(x, y - 2)]
        for q in range(n):
            g = g * .7 + r.normal(0, 2.2)
            p.append((p[-1][0] + g, p[-1][1] + L / n))
        p = np.array(p)
        for esp, cc in ((4.6, TERRA[0]), (2.8, np.float32([112, 66, 38])), (1.1, np.float32([178, 120, 74]))):
            m = np.zeros((H, W), np.uint8) if False else None
            bx, by = np.floor(p.min(0)).astype(int) - 6; ex, ey = np.ceil(p.max(0)).astype(int) + 6
            bx, by = max(bx, 0), max(by, 0); ex, ey = min(ex, W), min(ey, H)
            m = np.zeros((ey - by, ex - bx), np.uint8)
            for q in range(n):
                k = max(1, int(round(esp * (1 - .75 * q / n))))
                a = tuple(np.round((p[q] - [bx, by] - (.6 if esp < 2 else 0)) * 16).astype(int)); b = tuple(np.round((p[q + 1] - [bx, by] - (.6 if esp < 2 else 0)) * 16).astype(int))
                cv2.line(m, a, b, 255, k, cv2.LINE_AA, 4)
            sj = (slice(by, ey), slice(bx, ex))
            mm = m.astype(np.float32) / 255 * par[sj]
            T.mistura(sj, mm, np.broadcast_to(cc, mm.shape + (3,)))
    ys, xs = np.where(par & (np.abs(v - h * .62) < 1) & (h > 20))
    for i in r.choice(len(ys), int(len(ys) / 2 / 21), replace=False):
        k = r.uniform(.6, 1.35)
        P.bloco(T, P.torto(xs[i], ys[i] + r.uniform(-9, 7), 8.5 * k, 6. * k, r), r.uniform(.36, .56), int(r.integers(1e9)), musgo=r.uniform(.1, .55), corte=(par | (v > 0)).astype(np.float32))


TAPETE = np.array([[14, 38, 10], [19, 50, 13], [25, 61, 16]], np.float32)


def tapete():
    n = ruido(13, 301, oit=1) * .6 + ruido(5, 302, oit=1) * .4
    return TAPETE[np.where(n < .42, 0, np.where(n < .60, 1, 2))]


def tufo(T, x, y, r, lush=.5, claro=0):
    """um tufo igual aos do chão do Bosque (ground_paint.gdshader, passo 3): fios de 1 px em leque"""
    n = 2 + int(r.random() * 3.6); warm = int(r.random() > .5)
    for q in range(n):
        off = int(np.floor((q - (n - 1) / 2) * 1.4 + .5)); cen = abs(off) < 1
        h = (4 if cen else 3) + int(r.random() * 3 + lush * 2.5 * r.random())
        lean = np.sign(off); yo = 1 if abs(off) > 1 else 0
        for k in range(h):
            s2 = k / (h - 1); px = x + off + (lean if s2 > .5 else 0); py = y + yo - k
            if not (0 <= px < W and 0 <= py < H):
                continue
            ci = 0 if k == 0 else 1 + warm + int(s2 * 2.2) + claro
            if cen and k == h - 1 and r.random() < .55: ci = 5
            T.rgb[py, px] = GRAMA[min(ci, 5 if cen else 4)]; T.a[py, px] = 1


def gramado(T, onde, dens, r, claro=0, tap=None):
    """cobre 'onde' com o mesmo tapete e os mesmos tufos do chão"""
    if tap is not None:
        T.cobre(onde.astype(np.float32), tap)
    ys, xs = np.where(onde)
    i = r.permutation(len(ys))[:int(len(ys) * dens / 25)]
    i = i[np.argsort(ys[i], kind="stable")]
    for x, y in zip(xs[i], ys[i]):
        tufo(T, int(x), int(y), r, claro=claro)


PAL_CINZA = P.PAL.copy()
def tinge(k):
    """pedras do morrinho: marrom acinzentado, como pedra suja de terra (k = 0 volta ao cinza)"""
    l = PAL_CINZA.mean(1, keepdims=True)
    P.PAL = (PAL_CINZA * (1 - k) + l * np.float32([[1.17, .95, .76]]) * .93 * k).astype(np.float32)


def encosta(T, F):
    tinge(.9)
    xx, v, h, par = F.xx, F.ev, F.eh, F.epar
    t = v / h; nx = F.enx
    wx = xx + (ruido(24, 400) - .5) * 14
    e, val, rx, ry = worley(wx, v + (ruido(50, 401) - .5) * 20, 27, 19, 402)
    e2, val2, rx2, ry2 = worley(wx, v + 300, 10, 7, 403)
    g, gv, grx, _ = worley(xx + (ruido(60, 404) - .5) * 30, v * .25, 74, 200, 405)          # bojos largos da encosta
    s = .60 - .24 * t + (val - .5) * .20 + (val2 - .5) * .08 - .26 * np.clip(nx, -.8, 1)
    s += np.clip(-(rx * .55 + ry), -.5, .5) * .30 - .16 * np.clip(grx, -.5, .5) - .13 * (1 - liso(0, .22, g))
    s -= .20 * (1 - liso(.02, .14, e)) + .06 * (1 - liso(0, .12, e2))
    s += (ruido(9, 406, oit=2) - .5) * .10
    s -= .42 * (1 - liso(5, 24, v))                                      # sombra funda sob a grama pendurada
    s -= .16 * liso(.80, 1., t)
    T.cobre(cv2.GaussianBlur(par.astype(np.float32), (0, 0), .6) * par, rampa_cor(s))
    r = np.random.default_rng(411)
    # pedras: grandes no pé, menores no meio, meio enterradas
    cor0 = (par | (v >= 900)).astype(np.float32)
    L = []
    gr = ruido(70, 412, oit=2)                                       # pedras em grupos, com terra à mostra entre eles
    gr = (gr - gr.min()) / np.ptp(gr)
    def semeia(q0, q1, n, k0, k1, afast):
        c = np.argwhere(par & (t > q0) & (t < q1) & ~F.rampa); k_ = 0
        for y, x in c[r.permutation(len(c))]:
            k = k0 + (k1 - k0) * r.random() ** 1.6 * (1 - .5 * min(1, abs(F.enx[y, x])))
            if gr[y, x] > .5 and F.elat[y, x] < .86 and all(np.hypot(x - a, (y - b) * 1.25) > afast * (k + c2) for a, b, c2 in L):
                L.append((float(x), float(y), k)); k_ += 1
            if k_ >= n: break
    semeia(.78, .98, 22, 7, 21, .74)
    semeia(.36, .74, 26, 5, 10, 1.05)
    for x, y, k in sorted(L, key=lambda q: q[1]):
        so = np.clip(F.enx[int(y), int(x)], -.8, 1)
        P.bloco(T, P.torto(x, y, k * r.uniform(1., 1.25), k * r.uniform(.78, .98), r), .54 - .10 * so + r.normal(0, .05), int(r.integers(1e9)), topo=.42, musgo=r.uniform(.0, .5), corte=cor0)
    tinge(0)


def pedras(T, lista, r, molhado=None):
    for x, y, k in sorted(lista, key=lambda q: q[1]):
        # sombra
        m = np.zeros((int(40 * k) + 12, int(64 * k) + 12), np.uint8)
        cv2.ellipse(m, (m.shape[1] // 2, m.shape[0] // 2), (int(17 * k), int(8 * k)), 0, 0, 360, 255, -1, cv2.LINE_AA)
        m = cv2.GaussianBlur(m, (0, 0), 2.2 * k + .5).astype(np.float32) / 255 * .55
        yy, xx = int(y + 7 * k) - m.shape[0] // 2, int(x + 2) - m.shape[1] // 2
        if yy >= 0 and xx >= 0 and yy + m.shape[0] < H and xx + m.shape[1] < W:
            T.mistura((slice(yy, yy + m.shape[0]), slice(xx, xx + m.shape[1])), m, np.broadcast_to(np.float32([10, 9, 8]), m.shape + (3,)))
        P.bloco(T, P.torto(x, y, 15 * k, 11 * k, r), r.uniform(.5, .66), int(r.integers(1e9)), topo=.5, musgo=r.uniform(.2, .75))


def fundo():
    """areia e seixos do fundo, repetível, 512"""
    r = np.random.default_rng(77); S = 512
    def rt(e, s, o=3):
        out = 0; a = 1.
        for k in range(o):
            n = np.random.default_rng(s + k).random((S, S)).astype(np.float32)
            f = np.fft.fft2(n); q = np.fft.fftfreq(S)[:, None] ** 2 + np.fft.fftfreq(S)[None] ** 2
            g = np.fft.ifft2(f * np.exp(-q * 2 * np.pi ** 2 * (e / 2 ** k / 2.6) ** 2)).real
            out = out + a * (g - g.mean()) / g.std(); a *= .5
        return out / 1.3
    b = rt(60, 1); d = rt(7, 9, 2)
    s = .5 + .07 * b + .045 * d
    c = np.float32([150, 126, 88]) * (s * 1.0 + .5)[..., None]
    c = c * (1 - .25 * np.clip(b, 0, 1)[..., None]) + np.float32([104, 108, 84]) * .25 * np.clip(b, 0, 1)[..., None]
    pal = np.float32([[134, 120, 98], [112, 108, 100], [152, 134, 104], [92, 92, 90], [140, 104, 74], [164, 152, 128]])
    ps = []
    for i in range(1500):
        k = min(13, 2.2 + r.exponential(2.3))
        x, y = r.random(2) * S
        if b[int(y), int(x)] < r.normal(.1, .7):
            ps.append((k, x, y))
    for k, x, y in sorted(ps):
        n = int(k * 2 + 6); q = np.arange(-n, n + 1)
        X, Y = np.meshgrid(q, q); a = r.uniform(-.6, .6); el = r.uniform(.62, .85)
        fx, fy = x - int(x), y - int(y)
        u = ((X - fx) * np.cos(a) + (Y - fy) * np.sin(a)) / k; v = (-(X - fx) * np.sin(a) + (Y - fy) * np.cos(a)) / (k * el)
        rr = (np.abs(u) ** 2.4 + np.abs(v) ** 2.4) ** (1 / 2.4)
        m = np.clip((1 - rr) * k * .9 + .5, 0, 1)
        u2, v2 = (X - fx - 1) / k, (Y - fy - 2.) / (k * el)
        sm = np.clip((1.15 - np.hypot(u2, v2)) * 2.5, 0, 1) * .5
        iy, ix = (int(y) + Y) % S, (int(x) + X) % S
        c[iy, ix] *= (1 - sm)[..., None]
        co = pal[r.integers(6)] * r.uniform(.8, 1.1)
        lz = 1 + .30 * np.clip(-(u * .5 + v * .85), -1, 1) - .35 * np.clip(rr - .72, 0, 1) * 2
        c[iy, ix] = c[iy, ix] * (1 - m[..., None]) + (co * lz[..., None]) * m[..., None]
    cv2.imwrite(f"{RAIZ}/assets/rio/fundo.png", np.clip(c, 0, 255).astype(np.uint8)[..., ::-1])
    can = []
    for i, e in enumerate((26, 26, 11)):                            # ruído repetível 256, distribuição uniforme
        S = 256
        g = rt2(S, e, 40 + 7 * i)
        o = np.argsort(np.argsort(g.ravel())).reshape(S, S) / S ** 2
        can.append((o * 255).astype(np.uint8))
    cv2.imwrite(f"{RAIZ}/assets/rio/ruido.png", np.dstack(can)[..., ::-1])


def rt2(S, e, s):
    out = 0; a = 1.
    for k in range(3):
        f = np.fft.fft2(np.random.default_rng(s + k).random((S, S)))
        q = np.fft.fftfreq(S)[:, None] ** 2 + np.fft.fftfreq(S)[None] ** 2
        g = np.fft.ifft2(f * np.exp(-q * 2 * np.pi ** 2 * (e / 2 ** k / 2.6) ** 2)).real
        out = out + a * (g - g.mean()) / g.std(); a *= .45
    return out


def sombra_morro(T, F, pe, dt):
    lanca = np.zeros((H, W), np.float32)
    for q in range(0, 30, 2):                                       # sombra lançada para baixo e à direita
        lanca = np.maximum(lanca, np.roll(np.roll(F.epar.astype(np.float32), q, 0), q // 2, 1) * (1 - q / 34))
    T.cobre(cv2.GaussianBlur(lanca, (0, 0), 3) * .62 * (~pe), np.float32([5, 8, 6]))
    T.cobre((1 - liso(0, 13, edt(~F.topo).astype(np.float32))) * .55 * (~pe), np.float32([5, 10, 5]))    # atrás do morrinho
    T.cobre((1 - liso(6, 60, dt)) * F.topo * .13, np.float32([150, 205, 70]))


def limpa(F, solido):
    """tira plantas e capim que ficariam em cima da parede, da água, da rampa ou da trilha"""
    ruim = F.par | F.epar | F.rampa | (F.agua & (F.novo > .3)) | (F.tri > .5)
    ruim = cv2.dilate(ruim.astype(np.uint8), np.ones((7, 7))) > 0
    fora = lambda x, y: not (0 <= x - X0 < W and 0 <= y - Y0 < H and ruim[int(y - Y0), int(x - X0)])
    for arq, ch in (("world", "plants"), ("tallgrass", "tufts")):
        p = f"{RAIZ}/data/{arq}.json"; d = json.load(open(p)); n = len(d[ch])
        d[ch] = [q for q in d[ch] if fora(q[0], q[1])]
        print(arq, "tirados", n - len(d[ch]))
        if len(d[ch]) < n:
            json.dump(d, open(p, "w"), separators=(",", ":"), ensure_ascii=False)


def main(pasta):
    os.makedirs(f"{RAIZ}/assets/rio", exist_ok=True); os.makedirs(f"{RAIZ}/data/rio", exist_ok=True)
    F = Forma(); xx, yy = F.xx, F.yy
    vz = np.zeros((512, 512, 3), np.uint8)
    le = lambda q: cv2.imread(q) if os.path.exists(q) else vz
    chao = np.vstack([np.hstack([le(f"{pasta}/ground_{x}_{y}.png") for x in range(X0, X0 + W, 512)]) for y in range(Y0, Y0 + H, 512)])[..., ::-1].astype(np.float32)
    gf = liso(.1, .55, cv2.blur((chao[..., 1] > chao[..., 0] * 1.15).astype(np.float32), (25, 25)))
    r = np.random.default_rng(4 + SEMJ)
    T = Tela()
    # ---------- luz do relevo: ondulações suaves
    hh = (ruido(330, 51, oit=2) - .5) * 100 + (ruido(120, 52, oit=1) - .5) * 14
    hh = cv2.GaussianBlur(hh, (0, 0), 14)
    dtopo = cv2.GaussianBlur(F.topo.astype(np.float32), (0, 0), 30)
    gx, gy = np.gradient(hh, axis=1), np.gradient(hh, axis=0)
    luz = gx * .55 + gy * .85                                       # sobe para baixo-direita = virado para a luz
    bx = liso(0, 160, xx - X0) * (1 - liso(W - 200, W - 20, xx - X0)) * liso(0, 110, yy - Y0) * (1 - liso(H - 130, H - 10, yy - Y0))
    if not F.morro: bx = 1 - liso(90, 280, edt(~F.agua).astype(np.float32))        # fora da amostra: só perto do rio
    luz = luz / np.std(luz) * bx * F.J
    esc = np.clip(-luz, 0, 2.2) / 2.2 * .42; cla = np.clip(luz, 0, 2.2) / 2.2 * .17
    T.rgb[:] = np.where((luz < 0)[..., None], np.float32([4, 14, 8]), np.float32([196, 214, 92]))
    T.a[:] = np.where(luz < 0, esc, cla)
    # sombra no chão ao pé da elevação e claridade no alto dela
    pe = F.epar | F.topo | F.rampa
    dt = edt(F.topo).astype(np.float32)
    if F.morro:
     sombra_morro(T, F, pe, dt)
    # trilha: pisada mais clara no meio
    tr = F.tri * (~F.agua)
    T.cobre(tr * .34 * (.6 + .8 * (ruido(30, 61) - .2)), np.float32([150, 98, 60]))
    # ---------- praia da passagem
    sdw = (edt(~F.agua) - 0).astype(np.float32)
    praia = F.b * F.novo * (~F.agua) * (1 - liso(22, 66, sdw + (ruido(28, 62) - .5) * 34))
    ar = ruido(12, 63, oit=3)
    T.cobre(praia * .95, np.float32([150, 124, 86])[None, None] * (.72 + .5 * ar[..., None]))
    T.cobre((1 - liso(0, 13, sdw + (ruido(20, 64) - .5) * 9)) * F.b * F.novo * (~F.agua) * .62, np.float32([66, 54, 40]))
    # ---------- barrancos
    if F.morro: encosta(T, F)
    pinta_parede(T, F, F.par, F.v, F.vh, 200, gf, True)
    # beirada sul do rio e norte da elevação: aro de terra fino
    ing = F.novo * liso(.15, .6, 1 - F.b)
    ds = edt(~F.agua0).astype(np.float32)
    sul = (~F.agua0) & (np.roll(F.agua0, 9, 0) | np.roll(F.agua0, 6, 0) | np.roll(F.agua0, 3, 0) | np.roll(F.agua0, 9, 1) | np.roll(F.agua0, -9, 1)) & (F.v > 3)
    aro = sul * (1 - liso(3, 8, ds)) * ing
    T.cobre(aro, rampa_cor(.80 - .07 * ds + (ruido(8, 71) - .5) * .3))
    # ---------- rampa
    class Falso:                                                    # a escada de lajes aprovada nas montanhas, na medida do morrinho
        sem = 7
        def centro_escada(self, e, k): return e["xt"] + (e["xb"] - e["xt"]) * k
    pt = P.Pintor.__new__(P.Pintor); pt.M = Falso()
    y0e, y1e = F.ry0 - Y0, F.ry1 - Y0
    esc_ = {"yr": y0e / 2, "H": (y1e - y0e) / 2, "xt": (RAMPA[0] - X0 - 1) / 2, "xb": (RAMPA[0] - X0 + 7) / 2, "m": RAMPA[1] / 2}
    E_ = Tela()
    if F.morro:
        tinge(.9); pt._escada(E_, esc_, 1, 0.); tinge(0)
        suja = liso(.45, .8, ruido(22, 340)) * .34 + .10                    # terra assentada nas lajes
        E_.rgb = E_.rgb * (1 - suja[..., None]) + np.float32([96, 62, 40]) * (.35 + E_.rgb.mean(2, keepdims=True) / 150) * suja[..., None]
        T.cobre(E_.a, E_.rgb)
    # ---------- pedras soltas: pé da elevação, margens e passagem
    if F.morro:
     tinge(.9)
     L = []
     ys, xs = np.where(F.epar & (np.abs(F.ev - F.eh) < 1.2) & ~F.rampa)
     sel = F.elat[ys, xs] < .86; ys, xs = ys[sel], xs[sel]
     for i in r.choice(len(ys), 22, replace=False):
        if abs(xs[i] + X0 - RAMPA[0]) > 80:
            L.append((xs[i] + r.normal(0, 4), ys[i] + r.uniform(0, 7), r.uniform(.3, .85)))
     pedras(T, L, r); tinge(0)
    rio = []
    cand = np.argwhere(F.agua & (F.f > .15) & (F.f < .93) & (F.dp > 48) & (F.J > .9))
    r2 = np.random.default_rng(19 + SEMJ)
    npas = sum(X0 <= p[1][0] < X0 + W and Y0 <= p[1][1] < Y0 + H and (EM0 or 0) <= p[1][0] < (EM1 or 9e9) for p in PASSAGENS); base = 17 * npas
    for i in r2.permutation(len(cand)):
        y, x = cand[i]; k = r2.uniform(.55, 1.5)
        if all(np.hypot(x - a, (y - b) * 1.3) > 24 * (k + c) for a, b, c in rio):
            rio.append((float(x), float(y), k))
        if len(rio) >= 17 * npas:
            break
    cand = np.argwhere(F.agua & (F.b < .1) & (F.sd0 < 52) & (F.J > .9) & (F.v < 60) & (F.v > F.vh))
    for i in r2.permutation(len(cand))[:400]:                        # pedras na água ao pé do barranco
        y, x = cand[i]; k = r2.uniform(.45, 1.2)
        if len(rio) < base + 30 and all(np.hypot(x - a, (y - b)) > 46 + 20 * k for a, b, c in rio):
            rio.append((float(x), float(y), k))
    TP = Tela(); solido = np.zeros((H, W), np.uint8)
    for x, y, k in rio:
        cv2.ellipse(solido, (int(round(x * 16)), int(round((y - 1.5 * k) * 16))), (int(14.2 * k * 16), int(9.0 * k * 16)), 0, 0, 360, 255, -1, cv2.LINE_AA, 4)
    pedras(TP, rio, np.random.default_rng(23))
    T.cobre(TP.a, TP.rgb)
    # seixos na praia: tons de areia e barro, mais juntos perto da água
    cp = np.argwhere((praia > .2) & (r.random((H, W)) < np.exp(-sdw / 17)))
    velha = P.PAL.copy(); lum = velha.mean(1, keepdims=True)
    for i in range(330 if JAN == "A" else 620):
        y, x = cp[r.integers(len(cp))]
        P.PAL = np.clip(lum * np.float32([[1.12, .98, .80], [1.0, .97, .92], [1.16, .92, .72]][r.integers(3)]) * .95, 0, 255).astype(np.float32)
        P.bloco(T, P.torto(float(x), float(y), 2.4 + r.exponential(1.5), 1.8 + r.exponential(1.), r, n=7), r.uniform(.45, .72), int(r.integers(1e9)))
    P.PAL = velha
    # ---------- grama nas beiradas
    tap = tapete()
    nov = F.novo > .5
    tronco = np.hypot((xx - 1185) / 120, (yy - 742) / 40) < 1 + (ruido(16, 310) - .5) * .5
    esc2 = cv2.dilate((E_.a > .5).astype(np.uint8), np.ones((3, 3))) > 0
    if F.morro:
        # topo do morrinho todo gramado (menos a trilha e o pé da árvore)
        falta = F.topo & (gf < .8) & (F.tri < .3) & ~tronco & (r.random((H, W)) < 1.4 - gf)
        gramado(T, falta & ~F.rampa, 1.0, r, tap=tap)
        # beirada: o próprio gramado dobra por cima da terra, com barra irregular
        esc2 = cv2.dilate((E_.a > .5).astype(np.uint8), np.ones((3, 3))) > 0
        barra = 3 + 13 * liso(.25, .8, ruido(17, 320, oit=2)) + 4 * r.random((1, W)).astype(np.float32)
        barra = barra + 34 * liso(.80, .99, F.elat) * (.6 + .8 * ruido(14, 321, oit=2))        # nas laterais a grama desce mais
        dobra = F.epar & (F.ev < barra) & ~F.rampa & ~esc2
        T.cobre((F.epar & (F.ev < barra + 2.5) & ~F.rampa & ~esc2).astype(np.float32) * .85, np.float32([8, 20, 7]))
        faixa = F.topo & (dt < 9) & ~F.rampa & ~esc2 & (F.tri < .5)
        gramado(T, dobra, 1.5, r, tap=tap)
        gramado(T, faixa & (~tronco), 1.0, r, claro=1)
    # rio: mesma dobra, só onde o chão é gramado; na terra, tufos soltos
    barra2 = (2 + 9 * liso(.25, .8, ruido(15, 330, oit=2)) + 3 * r.random((1, W)).astype(np.float32)) * liso(.35, .7, gf)
    d2 = F.par & (F.v < barra2) & nov
    T.cobre((F.par & (F.v < barra2 + 2) & (barra2 > 2) & nov).astype(np.float32) * .8, np.float32([8, 20, 7]))
    gramado(T, d2, 1.5, r, tap=tap)
    perto = (~F.agua0) & (ds < 7) & (ing > .5)
    gramado(T, perto & (gf > .45), 1.1, r)
    gramado(T, perto & (gf <= .45) & (ruido(30, 331, oit=2) > .55), .55, r)
    # pé do morrinho: tufos do chão subindo na frente das pedras
    if F.morro:
     pebase = (~F.topo) & (~F.epar) & (cv2.dilate(F.epar.astype(np.uint8), np.ones((9, 9))) > 0) & ~esc2 & ~F.rampa
     gramado(T, pebase & (gf > .3) & (ruido(26, 332, oit=2) > .42), 1.2, r)
     e8 = E_.a > .5
     assenta = (cv2.dilate(e8.astype(np.uint8), np.ones((9, 13))) > 0) & (~cv2.erode(e8.astype(np.uint8), np.ones((3, 3))).astype(bool)) & (yy > F.ry1 - 34) & (np.abs(xx - RAMPA[0] - 6) > 24)
     gramado(T, assenta & (F.tri < .4), 1.1, r)
    # ---------- folhas de âmbar caídas
    for x, y, n, sx, sy in ((1185, 760, 90, 120, 50), (1206, 1800, 0, 0, 0), (1440, 1010, 26, 60, 30), (1580, 1690, 46, 70, 60), (1945, 1470, 40, 110, 50)) if F.morro else ():
        for i in range(n):
            px, py = x - X0 + r.normal(0, sx / 2), y - Y0 + r.normal(0, sy / 2)
            if not (0 < px < W and 0 < py < H) or F.agua0[int(py), int(px)] or F.epar[int(py), int(px)] or E_.a[int(py), int(px)] > .2:
                continue
            a = r.uniform(0, 6.3); l = r.uniform(2.6, 4.4); d1 = np.array([np.cos(a), np.sin(a) * .7]); d2 = np.array([-d1[1], d1[0]])
            c = np.array([px, py]); pts = np.array([c - d1 * l, c + d2 * l * .5, c + d1 * l, c - d2 * l * .5])
            for off, co in ((1.2, [40, 20, 6]), (0, [[232, 150, 24], [248, 192, 52], [196, 104, 18]][r.integers(3)])):
                q = T.recorte(pts + [off * .5, off])
                if q: T.mistura(q[0], q[2][q[1]], np.broadcast_to(np.float32(co), q[2][q[1]].shape + (3,)))
    # ---------- entrega da janela (juntar.py corta nas emendas)
    img = np.dstack([np.clip(T.rgb, 0, 255), np.clip(T.a, 0, 1) * 255]).astype(np.uint8)
    livre = F.agua & (solido < 128)
    sd = np.where(livre, edt(livre) - .5, .5 - edt(~livre)).astype(np.float32)
    prof = liso(-4, 84 + 110 * F.lago, F.sd0) * (1 - .80 * F.f)
    prof = np.maximum(prof, .30 * (1 - F.b))
    prof = np.clip(prof + (ruido(70, 91) - .5) * .22 * F.J, 0.03, 1)
    prof = cv2.GaussianBlur(prof, (0, 0), 6)
    corre = cv2.GaussianBlur(np.where(F.f > .02, F.f, -F.lago), (0, 0), 10)
    # ---------- zonas: 8 = barranco (não passa, mas não é água)
    o = F.z
    larga = F.novo > .02
    n = o.copy()
    n[(o <= 4) & ~F.agua] = 5
    ag = larga & F.agua
    n[ag] = np.where(F.sd0[ag] < 36, 3, np.where(F.sd0[ag] < 62, 2, np.minimum(o[ag], 1)))
    n[ag & (F.f > .5)] = 3
    alto = (1 - F.b) > .22
    lip = (F.par & (F.vh > 5)) | (alto & ~F.agua0 & (ds < 11))
    n[lip] = 8
    n[(solido > 100) & larga] = 8
    np.savez(f"/tmp/rio_{JAN}.npz", img=img, sd=np.clip(sd, -60, 60).astype(np.float16), prof=prof.astype(np.float16), corre=corre.astype(np.float16), zona=n, agua=livre)
    limpa(F, solido)
    if not F.morro:
        return
    # ---------- nível da elevação (pontos de 2 px)
    x0, x1, y0, y1 = 960, 1640, 620, 1060
    c = lambda a: a[y0 - Y0:y1 - Y0:2, x0 - X0:x1 - X0:2]
    lv = np.zeros(c(F.topo).shape, np.uint8)
    lv[c(F.topo)] = 1
    lv[c(F.epar | (F.topo & (dt < 7)) )] = 11
    anel = (~F.topo) & (edt(~F.topo) < 5) & ~F.epar
    lv[c(anel)] = 11
    cor = F.rampa & (np.abs(F.ru) < .84)
    lv[c(F.rampa & ~cor)] = 11
    lv[c(cor)] = 20
    open(f"{RAIZ}/data/mtn_outeiro.bin", "wb").write(gzip.compress(lv.tobytes(), 9, mtime=0))
    json.dump([{"name": "outeiro", "x": x0, "y": y0, "s": 2, "w": lv.shape[1], "h": lv.shape[0], "stairs": [{"a": 0, "b": 1, "ax": -.05, "ay": -.9987}], "segs": []}], open(f"{RAIZ}/data/outeiro.json", "w"))
    capim(F)
    fundo()


def capim(F):
    """moitas de capim alto na frente do morrinho (sempre a partir do original)"""
    p = f"{RAIZ}/data/tallgrass.json"; d = json.load(open(p)); d["tufts"] = [q for q in d["tufts"] if len(q) < 5]
    r = np.random.default_rng(88); novos = []
    for cx, cy, rx, ry, n in ((1112, 990, 58, 24, 36), (1205, 1016, 26, 15, 12), (1322, 1014, 50, 21, 28), (1400, 1004, 16, 9, 6), (1594, 972, 32, 22, 19)):
        k = 0
        while k < n:
            a, q = r.uniform(0, 6.283), r.random() ** .5
            x, y = int(cx + rx * q * np.cos(a)), int(cy + ry * q * np.sin(a))
            if not (F.epar | F.rampa)[y - Y0, x - X0] and F.tri[y - Y0, x - X0] < .3 and abs(x - RAMPA[0]) > 62:
                novos.append([x, y, int(r.integers(0, 7)), round(float(r.uniform(0, 6.28)), 4), 1])
            k += 1
    d["tufts"] = sorted(d["tufts"] + novos, key=lambda q: q[1])
    json.dump(d, open(p, "w"), separators=(",", ":"))


main(sys.argv[1])
