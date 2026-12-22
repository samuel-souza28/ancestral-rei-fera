"""Pintura dos paredões em resolução cheia (1 ponto da arte = 1 px do mundo, como a colina da saída).

A forma e as pedras vêm de gerar_paredoes.py (metade da resolução); aqui as mesmas pedras são repintadas com
contorno liso, e entram: borda de blocos grossos com faixa de terra (como a colina), escadas de lajes tortas
encaixadas na rocha e cavernas altas com arco de pedras. Sai em blocos de 512 px alinhados ao mundo.
"""
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter1d

import gerar_paredoes as G

PAL = G.PAL
AR = np.array([140, 146, 172], np.float32)


def cor(s):
    """tom contínuo (0..1) -> cor, em degraus com transição lisa entre eles"""
    p = np.clip(s, 0, .999) * len(PAL) - .5
    i = np.floor(p)
    f = np.clip((p - i - .5) / .36 + .5, 0, 1)
    f = f * f * (3 - 2 * f)
    a = PAL[np.clip(i, 0, 9).astype(int)]
    b = PAL[np.clip(i + 1, 0, 9).astype(int)]
    return a + (b - a) * f[..., None]


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Janela:
    def __init__(self, x0, y0, w, h):
        self.x0, self.y0, self.w, self.h = x0, y0, w, h
        self.rgb = np.zeros((h, w, 3), np.float32)
        self.a = np.zeros((h, w), np.float32)

    def recorte(self, pts, folga=2):
        """máscara lisa do polígono na caixa dele; devolve (fatias da janela, fatias da caixa, máscara, origem)"""
        bx, by = np.floor(pts.min(0)).astype(int) - folga
        ex, ey = np.ceil(pts.max(0)).astype(int) + folga + 1
        if ex <= self.x0 or ey <= self.y0 or bx >= self.x0 + self.w or by >= self.y0 + self.h:
            return None
        m = np.zeros((ey - by, ex - bx), np.uint8)
        cv2.fillPoly(m, [np.round((pts - [bx, by]) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        ax, ay = max(bx, self.x0), max(by, self.y0)
        cx, cy = min(ex, self.x0 + self.w), min(ey, self.y0 + self.h)
        return ((slice(ay - self.y0, cy - self.y0), slice(ax - self.x0, cx - self.x0)),
                (slice(ay - by, cy - by), slice(ax - bx, cx - bx)), m.astype(np.float32) / 255, (bx, by))

    def mistura(self, sj, m, c, alfa=True):
        r = self.rgb[sj]
        if alfa:
            a0 = self.a[sj]
            a1 = m + a0 * (1 - m)
            k = np.where(a1 > 0, m / np.maximum(a1, 1e-6), 0)[..., None]
            self.rgb[sj] = r * (1 - k) + c * k
            self.a[sj] = a1
        else:
            self.rgb[sj] = r * (1 - m[..., None]) + c * m[..., None]


def bloco(J, pts, tom, sem, topo=.36, alto=0., musgo=0., corte=None, contorno=True):
    """pedra solta: face de cima clara, frente média, lado direito escuro, chanfro e contorno, como na colina"""
    q = J.recorte(pts)
    if q is None:
        return
    sj, sc, m, (bx, by) = q
    r = np.random.default_rng(sem)
    H, W = m.shape
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    c = pts.mean(0) - [bx, by]
    rx, ry = np.ptp(pts[:, 0]) / 2 + .5, np.ptp(pts[:, 1]) / 2 + .5
    u, v = (xx - c[0]) / rx, (yy - c[1]) / ry
    d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5)
    inc, on = r.uniform(-.28, .28), r.uniform(0, 6)
    lin = -1 + 2 * topo + inc * u + .07 * np.sin(u * 5 + on)
    s = np.full((H, W), tom, np.float32) - .07 * v - .05 * u
    s += .17 * (1 - liso(-.05, .05, v - lin))
    k = r.uniform(.25, .7)
    s -= .11 * liso(-.05, .05, u - k - r.uniform(-.4, .4) * v) * liso(-.04, .06, v - lin)
    if r.random() < .55:                                  # lasca na frente
        k2 = r.uniform(-.6, .1)
        s += .055 * (1 - liso(-.04, .04, u - k2 + .5 * v)) * liso(0, .1, v - lin)
    g = cv2.GaussianBlur(m, (0, 0), 1.6)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1)
    n = np.hypot(gx, gy) + 1e-5
    luz = (gx * .55 + gy * .83) / n
    s += (.16 * np.clip(luz, 0, 1) - .13 * np.clip(-luz, 0, 1)) * (1 - liso(2.2, 3.6, d)) * liso(.6, 1.6, d)
    s += .014 * np.sin(xx * .31 + on) * np.sin(yy * .37 - on)
    if contorno:
        s = s * liso(.4, 1.9, d) + .13 * (1 - liso(.4, 1.9, d))
    col = cor(s) * (1 - .12 * alto) + AR * .12 * alto
    if musgo > 0:
        w = liso(0, .3, musgo - .5 + .32 * np.sin(xx * .16 + on) + .22 * np.sin(yy * .3 + xx * .11 + on * 2) - .5 * v) * .72
        col = col * (1 - w[..., None]) + (np.array([40, 74, 32]) * (.55 + s[..., None])) * w[..., None]
    mm = m[sc]
    if corte is not None:
        mm = mm * corte[sj]
    J.mistura(sj, mm, col[sc])


def torto(cx, cy, rx, ry, r, n=9, p=2.6, giro=0.):
    """polígono de pedra: superelipse com cantos sorteados"""
    a = np.arange(n) * 2 * np.pi / n + r.uniform(-.22, .22, n)
    e = 2 / p
    x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** e * rx * r.uniform(.88, 1.08, n)
    y = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** e * ry * r.uniform(.88, 1.08, n)
    c, s = np.cos(giro), np.sin(giro)
    return np.stack([cx + x * c - y * s, cy + x * s + y * c], 1)


# ---------------------------------------------------------------- pintor
class Pintor:
    def __init__(self, M):
        self.M = M
        self.W, self.H = M.w * 2, M.h * 2
        h, w, sem = M.h, M.w, M.sem
        # mesmas pedras da versão aprovada: guarda os pontos de cada mosaico
        self.arv = {}
        orig = G.celulas

        def grava(X, Y, dx, dy, s, p=3):
            o = orig(X, Y, dx, dy, s, p)
            self.arv.setdefault((s, round(dx, 3), round(dy, 3)), (orig.P, int(o[0].max()) + 1))
            return o
        G.celulas = grava
        M.fendas, M.lista_matacoes = [], []
        M.pinta()
        G.celulas = orig
        self.n1 = G.ruido(h, w, 90, sem + 1)
        self.n2 = G.ruido(h, w, 26, sem + 2)
        self.n3 = G.ruido(h, w, 9, sem + 3, 2)
        self.warp = G.ruido(h, w, 40, sem + 4, 2) * 5
        self.npil = {k: G.ruido(h, w, 60, sem + k * 7, 2) for k in range(1, M.K + 1)}
        self.suave, self.rumo, self.borda, self.cipos = {}, {}, {}, {}
        for k in range(1, M.K + 1):
            f = M.foot[k].astype(np.float32)
            self.suave[k] = cv2.GaussianBlur(f, (0, 0), 1.15, borderType=cv2.BORDER_REPLICATE)
            g = cv2.GaussianBlur(f, (0, 0), 9)
            gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(g, cv2.CV_32F, 0, 1, ksize=3)
            wl, v, ult = M.parede(k)
            u = np.clip(ult, 0, h - 1)
            q = np.arange(w)[None]
            lado = (-gx / (np.hypot(gx, gy) + 1e-6))[u, q]
            self.rumo[k] = cv2.GaussianBlur(lado, (5, 1), 1.2)
            self.borda[k] = self._pedras_da_borda(k)
            self.cipos[k] = self._cipos(k, wl, v)

    # ---------------- listas globais (iguais em qualquer janela)
    def _perto_escada(self, x, y, k, fx=20, fy=12):
        for e in self.M.escadas:
            if e["k"] == k and abs(x / 2 - e["xt"]) < fx and abs(y / 2 - e["yr"]) < fy:
                return True
        return False

    def _pedras_da_borda(self, k):
        f = cv2.resize(self.suave[k], (self.W, self.H), interpolation=cv2.INTER_LINEAR) > .5
        cs, _ = cv2.findContours(f.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        r = np.random.default_rng(self.M.sem + 500 + k)
        fundo, frente = [], []
        for c in cs:
            p = c[:, 0].astype(np.float64)
            if len(p) < 120:
                continue
            fora = (p[:, 0] < 3) | (p[:, 0] > self.W - 4) | (p[:, 1] < 3) | (p[:, 1] > self.H - 4)
            s = np.stack([gaussian_filter1d(p[:, i], 5, mode="wrap") for i in (0, 1)], 1)
            t = np.roll(s, -4, 0) - np.roll(s, 4, 0)
            t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9
            nn = np.stack([-t[:, 1], t[:, 0]], 1)
            am = np.clip(np.round(p + nn * 5).astype(int), 0, [self.W - 1, self.H - 1])
            if f[am[:, 1], am[:, 0]].mean() > .5:
                nn = -nn
            i, N = 0, len(s)
            while i < N - 8:
                sul = nn[min(N - 1, i + 14), 1] > .30
                L = int(r.choice([20, 27, 34, 43, 54], p=[.2, .28, .26, .17, .09]) * (1.0 if sul else .92))
                j = min(N - 1, i + L)
                seg = np.arange(i, j + 1)
                i = j
                if len(seg) < 9 or fora[seg].any():
                    continue
                mp = s[seg[len(seg) // 2]]
                if sul and self._perto_escada(mp[0], mp[1], k, 21):
                    continue
                q = np.linspace(0, len(seg) - 1, 6).round().astype(int)
                P, n = s[seg[q]], nn[seg[q]]
                arr = np.array([.62, .95, 1.05, 1.05, .95, .62])           # cantos arredondados
                if sul:
                    dentro, fo = r.uniform(5, 8), r.uniform(13, 25)
                    d = n * .25 + np.array([0, .75])
                    A = P - n * (dentro * arr * r.uniform(.85, 1.12, 6))[:, None]
                    B = P + d * (fo * arr * r.uniform(.9, 1.12, 6))[:, None]
                    tp = .30 + dentro / (dentro + fo) * .45
                else:
                    dentro, fo = r.uniform(6, 9), r.uniform(4.5, 7)
                    A = P - n * (dentro * arr * r.uniform(.85, 1.15, 6))[:, None]
                    B = P + n * (fo * arr * r.uniform(.85, 1.15, 6))[:, None]
                    tp = .62
                pts = np.concatenate([A, B[::-1]])
                ct = pts.mean(0)
                pts = ct + (pts - ct) * (1 - 1.2 / max(12, L))
                (frente if sul else fundo).append((pts, .60 + r.normal(0, .045) + (.03 if not sul else 0), int(r.integers(1 << 30)), tp, r.random()))
        return fundo + frente

    def _cipos(self, k, wl, v):
        r = np.random.default_rng(self.M.sem + 700 + k)
        yb, xb = np.where(wl & (v == 7))
        out = []
        if not len(yb):
            return out
        for _ in range(len(yb) // 95):                      # em tufos, não espalhados por igual
            i = r.integers(len(yb))
            for _ in range(int(r.integers(2, 6))):
                x, y = xb[i] + r.normal(0, 6), float(yb[i])
                if self._perto_escada(x * 2, y * 2, k, 48, 40):
                    continue
                n = int(r.integers(10, 18 + self.M.H[k - 1] // 3))
                px = x + np.cumsum(r.normal(0, .5, n)) * .8
                out.append((np.stack([px, y - 3 + np.arange(n)], 1) * 2, int(r.integers(1 << 30))))
        return out

    # ---------------- campos na janela
    def up(self, arr, J, interp=cv2.INTER_CUBIC):
        X = np.tile(((np.arange(J.x0, J.x0 + J.w) + .5) / 2 - .5).astype(np.float32)[None], (J.h, 1))
        Y = np.tile(((np.arange(J.y0, J.y0 + J.h) + .5) / 2 - .5).astype(np.float32)[:, None], (1, J.w))
        return cv2.remap(arr.astype(np.float32), X, Y, interp, borderMode=cv2.BORDER_REPLICATE)

    def cel(self, X, Y, dx, dy, s, p=3):
        P, n = self.arv[(s, round(dx, 3), round(dy, 3))]
        d, i = P.query(np.stack([X / dx, Y / dy], 1), k=2, p=p)
        c = P.data[i[:, 0]]
        return i[:, 0], (d[:, 1] - d[:, 0]) * min(dx, dy), X / dx - c[:, 0], Y / dy - c[:, 1], n

    def rocha(self, X, Y, sem):
        r = np.random.default_rng(sem + 5)
        a = np.zeros(len(X), np.float32)
        gr = (np.sin(X * .031 + sem) + np.sin(Y * .043 + X * .017)) > .1
        for sel, dx, dy in ((gr, 19, 40), (~gr, 13, 21)):
            if (sem + dx, float(dx), float(dy)) not in self.arv and (sem + dx, dx, dy) not in self.arv:
                continue
            n = self.arv[(sem + dx, dx, dy)][1]
            tom, tx, ty = r.normal(0, .075, n), r.normal(0, .16, n), r.normal(0, .12, n)
            n2 = self.arv[(sem + dx + 9, round(dx * .62, 3), round(dy * .55, 3))][1]
            t2 = r.normal(0, .055, n2)
            if not sel.any():
                continue
            x, y = X[sel], Y[sel]
            i, f, ox, oy, _ = self.cel(x, y, dx, dy, sem + dx)
            i = np.minimum(i, n - 1)
            s = tom[i] + tx[i] * ox + ty[i] * oy - .13 * ox - .20 * oy
            j, f2, _, _, _ = self.cel(x, y, dx * .62, dy * .55, sem + dx + 9, 2)
            s += t2[np.minimum(j, n2 - 1)] * liso(0, .7, f2)
            b = liso(1.0, 1.5, f) * (1 - liso(2.4, 3.4, f))
            lz = ox + 1.2 * oy
            s += b * (.13 * (1 - liso(-.25, -.05, lz)) - .10 * liso(.15, .35, lz))
            s -= .09 * (1 - liso(.15, .6, f2)) * liso(2.6, 3.4, f)
            w = liso(.5, 1.55, f)
            a[sel] = s * w - .30 * (1 - w)
        return a

    # ---------------- uma janela
    def janela(self, x0, y0, w, h):
        M = self.M
        mt, mb, mx = 330, 70, 90
        J = Janela(x0 - mx, y0 - mt, w + 2 * mx, h + mt + mb)
        J.x0, J.y0 = x0 - mx, y0 - mt
        n1, n2, n3, warp = (self.up(q, J) for q in (self.n1, self.n2, self.n3, self.warp))
        yy, xx = np.mgrid[J.y0:J.y0 + J.h, J.x0:J.x0 + J.w].astype(np.float32)
        dentro = (xx >= 0) & (xx < self.W) & (yy >= 0) & (yy < self.H)
        ab = self.up(cv2.GaussianBlur(M.abismo.astype(np.float32), (0, 0), 1), J) > .5
        for k in range(1, M.K + 1):
            H = M.H[k - 1] * 2
            alto = (k - 1) / max(4, M.K - 1)
            f = (self.up(self.suave[k], J) > .5) & dentro
            col = np.arange(J.h)[:, None]
            ult = np.maximum.accumulate(np.where(f, col, -10 ** 6), axis=0)
            v = (col - ult).astype(np.float32)
            wl = (~f) & (v <= H) & dentro
            if not f.any() and not wl.any():
                continue
            # beira de lado da parede: quebra a linha reta com dentes de pedra
            corpo = f | wl
            dl = self._dist_lado(corpo & dentro | ~dentro)
            wl &= dl > 2 + 5 * np.clip(self._serra(yy, k) + .5 * n3, 0, 1)
            # sombra no que está embaixo
            pl = np.zeros_like(f)
            pl[H:] = f[:J.h - H]
            som = np.zeros((J.h, J.w), np.float32)
            for i in range(3, int(24 + H * .22), 4):
                dy = int(i * .42)
                som[dy:, i:] = np.maximum(som[dy:, i:], pl[:J.h - dy, :J.w - i])
            som = cv2.GaussianBlur(som, (0, 0), 3) * ~(f | wl)
            z = J.a < .02
            J.rgb[z] = (18, 14, 28)
            J.a = np.where(z, .42 * som, J.a)
            J.rgb = np.where(z[..., None], J.rgb, J.rgb * (1 - som[..., None] * np.array([.40, .42, .30], np.float32)))
            relva = self._topo(J, f, k, alto, n1, n2, n3, xx, yy)
            self._parede(J, wl, v, H, k, alto, n1, n2, n3, warp, xx, yy, dl)
            self._rasgos(J, wl, k)
            for pts, tom, s, tp, mg in self.borda[k]:
                bloco(J, pts, tom, s, tp, alto, .55 if mg < .22 - .12 * alto else 0)
            self._gramado(J, relva, f, k)
            for c in M.cavernas:
                if c[1] == k:
                    self._caverna(J, c, wl, alto)
            for i, e in enumerate(M.escadas):
                if e["k"] == k:
                    self._escada(J, e, i, alto)
            for pts, s in self.cipos[k]:
                self._cipo(J, pts, s)
            for kk, pts, s in M.lista_matacoes:
                if kk == k:
                    self._sombra(J, pts)
                    bloco(J, pts * 2 + .5, .60, s, .42, 0)
        if ab.any():
            self._abismo(J, ab, xx, yy)
        return np.dstack([np.clip(J.rgb, 0, 255), J.a * 255])[mt:mt + h, mx:mx + w].round().astype(np.uint8)

    @staticmethod
    def _serra(yy, k):
        return .5 + .5 * np.sin(yy * .075 + k * 2.1 + 1.6 * np.sin(yy * .021 + k)) * np.sin(yy * .19 + k)

    @staticmethod
    def _dist_lado(m):
        """distância horizontal até o fim do maciço"""
        c = np.arange(m.shape[1])[None]
        e = np.maximum.accumulate(np.where(~m, c, -999), axis=1)
        d = np.minimum.accumulate(np.where(~m, c, 99999)[:, ::-1], axis=1)[:, ::-1]
        return np.minimum(c - e, d - c).astype(np.float32)

    def _topo(self, J, f, k, alto, n1, n2, n3, xx, yy):
        M = self.M
        if not f.any():
            return np.zeros_like(f)
        d = cv2.distanceTransform(np.pad(f, 1, mode="edge").astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1] / 2
        yi, xi = np.where(f)
        N1, N2, N3, D = n1[yi, xi], n2[yi, xi], n3[yi, xi], d[yi, xi]
        g = N1 * .7 + N2 * .5 + .42 - .34 * alto * 1.6
        rel = liso(-.03, .03, g) * liso(5.6, 6.6, D + 1.6 * N3)
        ter = liso(-.16, -.10, g + .04 * N3)
        X, Y = xx[yi, xi] / 2 + M.x0, yy[yi, xi] / 2 + M.y0
        i, fz, ox, oy, n = self.cel(X + 4 * N2, Y + 4 * N2, 24, 15, M.sem + k * 17, 2)
        rr = np.random.default_rng(M.sem + k)
        s = .60 + rr.normal(0, .03, n)[np.minimum(i, n - 1)] - .05 * oy - .03 * ox + .035 * N1
        s -= .09 * (1 - liso(.4, 1.1, fz))
        c = cor(s) * .55 + PAL[5] * .45
        ct = np.array([70, 62, 52]) + np.array([12, 12, 6]) * liso(-.1, .3, N3)[:, None]
        c = c + (ct - c) * (.65 * ter)[:, None]
        gn = (N2 + N3 * .7) * 2 + 1.5
        q = np.clip(gn, 0, 2.99)
        cg = np.array([[24, 54, 25], [29, 65, 28], [36, 76, 31], [43, 86, 34]], np.float32)
        fr = liso(.35, .65, q - np.floor(q))[:, None]
        cg = cg[np.floor(q).astype(int)] * (1 - fr) + cg[np.floor(q).astype(int) + 1] * fr
        c = c + (cg - c) * rel[:, None]
        # faixa de terra entre a grama e as pedras da borda, como na colina
        larg = 7.3 + 1.7 * N3
        fx = (1 - liso(larg - .8, larg + .6, D)) * liso(-.12, .05, g)
        tc = np.array([92, 50, 30]) + (np.array([60, 28, 18]) - np.array([92, 50, 30])) * (1 - liso(4.2, 5.6, D))[:, None]
        c = c + (tc - c) * (fx * .88)[:, None]
        c = c * (1 - .10 * alto) + AR * .10 * alto
        J.rgb[yi, xi] = c
        J.a[yi, xi] = 1
        out = np.zeros(f.shape, bool)
        out[yi, xi] = (rel > .6) & (D > 7.6)
        return out

    def _parede(self, J, wl, v, H, k, alto, n1, n2, n3, warp, xx, yy, dl):
        yi, xi = np.where(wl)
        if not len(yi):
            return
        M = self.M
        wx = warp[yi, xi]
        X = (xx[yi, xi] + .5) / 2 - .5 + M.x0 + wx
        Y = (yy[yi, xi] + .5) / 2 - .5 + M.y0 + warp[yi, np.minimum(xi + 14, J.w - 1)]
        s = self.rocha(X, Y, M.sem + k * 31)
        vv, HH = v[yi, xi] / 2, H / 2
        N1, N2, N3 = n1[yi, xi], n2[yi, xi], n3[yi, xi]
        t, pid = G.pilares(X + self.up(self.npil[k], J)[yi, xi] * 5, M.sem + k * 13)
        rp = np.random.default_rng(M.sem + k).normal(0, .06, 1000)
        s += -.21 * t + rp[pid] - .24 * liso(.86, .97, np.abs(t)) * liso(4, 8, vv)
        lado = self.up(self.rumo[k], J, cv2.INTER_LINEAR)[yi, xi]
        s += np.where(lado < 0, -.16 * lado, -.34 * lado)
        s += .50 + .16 * np.exp(-vv / 7) - .22 * vv / HH - .16 * np.exp(-(HH - vv) / 7) + .05 * N1
        s += .07 * np.sin(Y * .085 + N1 * 3 + k)
        s -= .20 * np.exp(-np.maximum(0, vv - 8) / 4) * (vv > 3)            # sombra debaixo da borda
        s -= .30 * (1 - liso(2, 7, dl[yi, xi]))
        c = cor(s)
        mu = (1 - liso(-1.2, 1.2, vv - (9 + 9 * np.clip(N2 + .25, 0, 1) + 3 * N3))) * liso(-.05, .05, N1 + .35 - .25 * alto) * liso(.12, .28, s) * .72
        c = c * (1 - mu[:, None]) + np.array([42, 78, 33]) * (.36 + .85 * np.clip(s, 0, 1))[:, None] * mu[:, None]
        J.rgb[yi, xi] = c * (1 - .13 * alto) + AR * .13 * alto
        J.a[yi, xi] = 1

    def _rasgos(self, J, wl, k):
        for kk, tr in self.M.fendas:
            if kk != k or len(tr) < 6:
                continue
            t = np.array(tr)
            t[:, 1] = gaussian_filter1d(t[:, 1], 2)
            e = np.stack([t[:, 1] - t[:, 2] / 2, t[:, 0]], 1) * 2
            d = np.stack([t[:, 1] + t[:, 2] / 2, t[:, 0]], 1) * 2
            for desl, c, op in ((-2.2, PAL[1], .55), (1.8, PAL[5], .45), (0, PAL[0], 1)):
                q = J.recorte(np.concatenate([e, d[::-1]]) + [desl, 0])
                if q is None:
                    continue
                sj, sc, m, _ = q
                J.mistura(sj, m[sc] * wl[sj] * op, c, False)

    def _gramado(self, J, relva, f, k):
        """tufos finos como os da colina, flores e moitas"""
        r = np.random.default_rng(self.M.sem + 900 + k)
        n = int(self.W * self.H * .034)
        px, py = r.integers(0, self.W, n), r.integers(0, self.H, n)
        tp, cc = r.integers(0, 4, n), r.integers(0, 4, n)
        rar = r.random(n)
        s = (px > J.x0 + 6) & (px < J.x0 + J.w - 7) & (py > J.y0 + 8) & (py < J.y0 + J.h - 4)
        px, py, tp, cc, rar = px[s] - J.x0, py[s] - J.y0, tp[s], cc[s], rar[s]
        s = relva[py, px]
        px, py, tp, cc, rar = px[s], py[s], tp[s], cc[s], rar[s]
        cores = np.array([[52, 106, 34], [66, 126, 38], [82, 146, 44], [96, 160, 52]], np.float32)
        forma = [[(0, 0), (0, -1), (0, -2), (-1, -3), (2, -1), (2, -2)], [(0, 0), (0, -1), (1, -2), (-2, 0), (-2, -1), (-3, -2)],
                 [(0, 0), (0, -1), (0, -2), (0, -3), (2, 0), (3, -1)], [(0, 0), (-1, -1), (2, 0), (2, -1), (3, -2), (-1, -2)]]
        for q in range(4):
            m = tp == q
            for i, (dx, dy) in enumerate(forma[q]):
                J.rgb[py[m] + dy, px[m] + dx] = cores[cc[m]] * (.72 + .11 * -dy)
        fl = rar < .0042
        for x, y, c in zip(px[fl], py[fl], cc[fl]):
            t = np.array([[238, 230, 200], [242, 177, 69], [226, 200, 98], [206, 190, 226]][c], np.float32)
            for dx, dy, b in ((0, -2, 1), (-1, -1, .92), (1, -1, .92), (0, 0, .8), (0, -1, .62)):
                J.rgb[y + dy, x + dx] = t * b
        for x, y, c in zip(px[rar > .9988], py[rar > .9988], cc[rar > .9988]):
            self._moita(J, x + J.x0, y + J.y0, 8 + 4 * c)

    def _moita(self, J, cx, cy, R):
        r = np.random.default_rng(cx * 7919 + cy)
        n = R * 7
        x, y = cx + r.normal(0, R * .5, n), cy - np.abs(r.normal(0, R * .45, n))
        for i in np.argsort(-(cy - y) * -1):
            l = (cy - y[i]) / R - (x[i] - cx) / R * .4
            c = [(20, 44, 24), (32, 68, 30), (50, 98, 36), (74, 130, 44)][int(np.clip(l * 2 + 1.1 + r.normal(0, .45), 0, 3))]
            a = r.uniform(0, 3.1)
            v = np.array([np.cos(a), np.sin(a) * .7]) * 3.4
            u = np.array([-v[1], v[0]]) * .42
            p = np.array([x[i], y[i]])
            q = J.recorte(np.stack([p - v, p - u, p + v, p + u]))
            if q:
                J.mistura(q[0], q[2][q[1]], np.array(c, np.float32), False)

    def _cipo(self, J, pts, sem):
        if pts[:, 0].max() < J.x0 or pts[:, 0].min() > J.x0 + J.w or pts[-1, 1] < J.y0 or pts[0, 1] > J.y0 + J.h:
            return
        r = np.random.default_rng(sem)
        lg = np.linspace(.95, .4, len(pts))[:, None] * [1, 0]
        q = J.recorte(np.concatenate([pts - lg, (pts + lg)[::-1]]))
        if q:
            J.mistura(q[0], q[2][q[1]], np.array([32, 58, 28], np.float32), False)
        for i in range(1, len(pts), 2):
            d = 1 if (i // 2) % 2 else -1
            t = r.uniform(2.2, 3.8) * (1 - .4 * i / len(pts))
            p = pts[i] + [d * 1.8, 0]
            a = r.uniform(.2, 1.0)
            v = np.array([d * np.cos(a), np.sin(a)]) * t
            u = np.array([-v[1], v[0]]) * .45
            c = np.array([[44, 82, 34], [60, 106, 40], [76, 126, 46]][r.integers(3)], np.float32)
            q = J.recorte(np.stack([p - v * .4, p - u, p + v, p + u]))
            if q:
                J.mistura(q[0], q[2][q[1]], c, False)

    def _sombra(self, J, pts):
        p = pts * 2 + [5, 5]
        q = J.recorte(p)
        if q:
            sj, sc, m, _ = q
            J.mistura(sj, m[sc] * .40, np.array([18, 14, 28], np.float32))

    # ---------------- caverna alta com arco de pedras
    def _caverna(self, J, c, wl, alto):
        cx, k, larg, alt, base = c
        cx, larg, alt, base = cx * 2, larg * 2, alt * 2, base * 2
        if cx + larg * 2 < J.x0 or cx - larg * 2 > J.x0 + J.w or base < J.y0 or base - alt * 1.4 > J.y0 + J.h:
            return
        r = np.random.default_rng(int(cx * 31 + base))
        ang = np.linspace(0, np.pi, 41)
        ond = gaussian_filter1d(r.normal(0, 1, 41), 3) * .10
        ex = np.sign(np.cos(ang)) * np.abs(np.cos(ang)) ** .78 * (1 + ond) * larg
        ey = np.abs(np.sin(ang)) ** .86 * (1 + ond * .6) * alt
        ex += .07 * larg * np.sin(ey / alt * 3 + r.uniform(0, 6))
        arco = np.stack([cx + ex, base - ey], 1)
        chao = wl.astype(np.float32)
        chao = cv2.dilate(chao, np.ones((9, 1), np.uint8))
        q = J.recorte(np.concatenate([arco, [[cx - larg, base + 24], [cx + larg, base + 24]]]))
        if q:
            sj, sc, m, (bx, by) = q
            hh, ww = m.shape
            yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
            d = cv2.distanceTransform(np.pad(m > .5, ((1, 0), (1, 1))).astype(np.uint8), cv2.DIST_L2, 5)[1:, 1:-1]
            X, Y = xx + bx, yy + by
            # rocha de dentro: as mesmas pedras, sumindo no escuro
            s = self.rocha((X.ravel() / 2 + self.M.x0), (Y.ravel() / 2 + self.M.y0), self.M.sem + k * 31).reshape(hh, ww)
            esc = np.exp(-d / (larg * .20))
            s = (.40 + .8 * s + .10 * np.where(X < cx, -1, 1)) * esc
            col = np.array([8, 6, 14]) * (1 - esc[..., None]) + cor(s) * esc[..., None]
            # piso entrando na sombra
            pf = liso(base - 34, base - 6, Y + 5 * np.sin(X * .06)) * (.55 + .45 * liso(0, larg * .5, d))
            piso = np.array([78, 68, 66]) * (.55 + .45 * liso(base - 30, base + 6, Y))[..., None] * (1 + .10 * np.sin(X * .21 + 2 * np.sin(Y * .3)))[..., None]
            col = col + (piso - col) * pf[..., None]
            J.mistura(sj, m[sc] * chao[sj], col[sc])
        # estalactites
        for _ in range(5):
            i = int(r.integers(11, 30))
            p, l, g = arco[i] + [0, 3], r.uniform(14, 40), r.uniform(4, 8)
            bloco(J, np.array([p + [-g, -5], p + [g, -5], p + [g * .4, l * .6], p + [1, l], p + [-g * .5, l * .55]]), .27, int(r.integers(1 << 30)), .1, alto)
        # pedras do arco, de baixo para cima e a chave por último
        cp = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(arco, axis=0).T))])
        cort, x = [0.], 0.
        while x < cp[-1] - 26:
            x += r.uniform(27, 48)
            cort.append(min(x, cp[-1]))
        cort[-1] = cp[-1]
        lista = []
        for a, b in zip(cort[:-1], cort[1:]):
            t = np.linspace(a + .8, b - .8, 5)
            P = np.stack([np.interp(t, cp, arco[:, i]) for i in (0, 1)], 1)
            T = np.gradient(P, axis=0)
            n = np.stack([-T[:, 1], T[:, 0]], 1)
            n /= np.hypot(n[:, 0], n[:, 1])[:, None] + 1e-9
            if ((P + n * 4 - [cx, base - alt * .4]) ** 2).sum() < ((P - n * 4 - [cx, base - alt * .4]) ** 2).sum():
                n = -n
            meio = 1 - abs((a + b) / cp[-1] - 1)              # 0 nos pés, 1 na chave
            g = r.uniform(17, 26) + 9 * (1 - meio)
            arr = np.array([.8, 1.04, 1.1, 1.04, .8])
            lista.append((meio, np.concatenate([P - n * r.uniform(3, 7), (P + n * (g * arr * r.uniform(.9, 1.1, 5))[:, None])[::-1]])))
        for meio, p in sorted(lista, key=lambda q: q[0]):
            bloco(J, p, .56 + .06 * meio + r.normal(0, .035), int(r.integers(1 << 30)), .34, alto, .5 if r.random() < .3 else 0)
        for lado in (-1, 1):                                  # pedras no pé do arco
            for _ in range(3):
                R = r.uniform(9, 19)
                p = torto(cx + lado * (larg + r.uniform(4, 40)), base - R * .4 + r.uniform(0, 8), R, R * .8, r)
                bloco(J, p, .60, int(r.integers(1 << 30)), .42, alto)
        for _ in range(9):                                    # raízes e folhas penduradas na boca
            i = int(r.integers(9, 32))
            n = int(r.integers(9, 26))
            p = arco[i] + [0, -8]
            self._cipo(J, np.stack([p[0] + np.cumsum(r.normal(0, .8, n)), p[1] + np.arange(n) * 2.], 1), int(r.integers(1 << 30)))

    # ---------------- escada de lajes tortas
    def _escada(self, J, e, num, alto):
        M = self.M
        ye, H = e["yr"] * 2, e["H"] * 2
        a, b = min(e["xt"], e["xb"]) * 2 - 90, max(e["xt"], e["xb"]) * 2 + 90
        if b < J.x0 or a > J.x0 + J.w or ye + H + 50 < J.y0 or ye - 50 > J.y0 + J.h:
            return
        r = np.random.default_rng(M.sem + 1300 + num)
        n = max(7, round(H / 15))
        alt = r.uniform(.72, 1.3, n)
        for j in r.choice(np.arange(1, n - 1), max(1, n // 5), replace=False):   # degraus fundos, quase patamares
            alt[j] *= 1.45
        ys = ye - 3 + np.concatenate([[0], np.cumsum(alt / alt.sum())]) * (H + 4)
        cen = lambda y: 2 * M.centro_escada(e, (y - ye) / H) + .5
        m = e["m"] * 2
        d = 1 if e["xb"] > e["xt"] else -1
        # vala na rocha: o escuro em volta dos degraus
        yq = np.linspace(ye - 6, ye + H + 2, 24)
        o1, o2 = gaussian_filter1d(r.normal(0, 1, 24), 1.3) * 7, gaussian_filter1d(r.normal(0, 1, 24), 1.3) * 7
        q = J.recorte(np.concatenate([np.stack([cen(yq) - m - 11 + o1, yq], 1), np.stack([cen(yq) + m + 11 + o2, yq], 1)[::-1]]))
        if q:
            sj, sc, mk, _ = q
            mk = cv2.GaussianBlur(mk, (0, 0), 1.5)
            J.mistura(sj, mk[sc] * .92, PAL[1])
        # pedras de arrimo dos dois lados, atrás dos degraus
        def arrimo(frente):
            rr = np.random.default_rng(M.sem + 1700 + num + frente)
            for lado in (-1, 1):
                y = ye + rr.uniform(4, 14)
                while y < ye + H + 4:
                    R = rr.uniform(9, 16) + 5 * (y - ye) / H
                    x = cen(y) + lado * (m + R * .55 + rr.uniform(1, 6))
                    p = torto(x, y, R * rr.uniform(.8, 1.1), R * rr.uniform(.85, 1.35), rr)
                    if (lado == d) != bool(frente):
                        bloco(J, p, .53 + rr.normal(0, .04) - .06 * (y - ye) / H, int(rr.integers(1 << 30)), .36, alto, .5 if rr.random() < .2 else 0)
                    y += R * rr.uniform(1.25, 1.9)
        arrimo(0)
        incl = d * r.uniform(2.5, 5.0)
        for j in range(n):
            y0, y1 = ys[j], ys[j + 1]
            h = y1 - y0
            c = cen((y0 + y1) / 2)
            l0, l1 = c - m + r.uniform(-6, 5), c + m + r.uniform(-5, 6)
            tl = incl * r.uniform(.3, 1.2) + r.normal(0, 1.0)               # cada laje com a sua inclinação
            pis = h * r.uniform(.50, .62)
            N = 9
            u = np.linspace(0, 1, N)
            X = l0 + (l1 - l0) * u
            bq = gaussian_filter1d(r.normal(0, 1, N), .8) * 1.5
            top = y0 + tl * (u - .5) * -1 + gaussian_filter1d(r.normal(0, 1, N), 1) * .8
            fre = top + pis + bq
            for ponta in (0, -1):                                           # cantos gastos ou lascados
                g = r.uniform(1, 3.5)
                top[ponta] += g
                fre[ponta] -= g * r.uniform(.4, 1)
            pe = np.full(N, y1 + 4.) + tl * (u - .5) * -1
            t = (y0 - ye) / H
            tom = .62 - .13 * t + r.normal(0, .022)
            # espelho do degrau (frente escura), com juntas
            q = J.recorte(np.concatenate([np.stack([X, fre - 2], 1), np.stack([X, pe], 1)[::-1]]))
            if q:
                sj, sc, mk, (bx, by) = q
                hh, ww = mk.shape
                yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
                uu, vv = (xx + bx - l0) / (l1 - l0), (yy + by - np.interp(xx + bx, X, fre)) / max(3., h - pis + 4)
                s = tom - .27 - .10 * vv - .07 * uu
                for z in r.uniform(.15, .9, int(r.integers(1, 3))):
                    s -= .12 * (1 - liso(.6, 1.6, np.abs(xx + bx - l0 - z * (l1 - l0) + 1.5 * vv)))
                s -= .16 * (1 - liso(0, .35, vv))
                J.mistura(sj, mk[sc], cor(s)[sc])
            # piso da laje
            q = J.recorte(np.concatenate([np.stack([X, top], 1), np.stack([X, fre], 1)[::-1]]))
            if q:
                sj, sc, mk, (bx, by) = q
                hh, ww = mk.shape
                yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
                uu = (xx + bx - l0) / (l1 - l0)
                vv = (yy + by - np.interp(xx + bx, X, top)) / pis
                z, dz = r.uniform(.25, .75), r.uniform(-.25, .25)
                s = tom + .035 * np.where(uu < z + dz * vv, 1, -1) - .05 * uu
                s += .020 * np.sin((xx + bx) * .23 + j) * np.sin((yy + by) * .5 + (xx + bx) * .07)
                s -= .17 * (1 - liso(.02, .34, vv))                          # sombra do degrau de cima
                s += .15 * liso(.70, .84, vv)                                # quina gasta e clara
                if r.random() < .5:                                          # laje partida
                    s -= .20 * (1 - liso(.5, 1.5, np.abs(xx + bx - l0 - (z + dz * vv) * (l1 - l0))))
                bor = np.minimum(uu, 1 - uu) * (l1 - l0)
                s -= .13 * (1 - liso(.5, 2.2, bor))
                col = cor(s)
                if r.random() < .45:                                         # musgo num canto
                    la = r.choice([0., 1.])
                    w = (1 - liso(.05, .26, np.abs(uu - la) + .10 * np.sin((xx + bx) * .5) + .12 * vv)) * .75
                    col = col * (1 - w[..., None]) + np.array([46, 82, 35]) * (.5 + s[..., None]) * w[..., None]
                J.mistura(sj, mk[sc], col[sc])
        arrimo(1)
        # pedras maiores guardando o pé e a cabeça da escada
        for y, k2 in ((ye + H, 1), (ye - 2, .8)):
            for lado in (-1, 1):
                for _ in range(2):
                    R = r.uniform(11, 18) * k2
                    p = torto(cen(y) + lado * (m + R * .7 + r.uniform(3, 14)), y - R * .3 + r.uniform(-3, 5), R, R * .85, r)
                    bloco(J, p, .62, int(r.integers(1 << 30)), .44, alto)

    def _abismo(self, J, m, xx, yy):
        M = self.M
        ult = np.maximum.accumulate(np.where(~m, np.arange(J.h)[:, None], -1), axis=0)
        yi, xi = np.where(m)
        vv = (yi - ult[yi, xi]) / 2
        X, Y = xx[yi, xi] / 2 + M.x0, yy[yi, xi] / 2 + M.y0
        s = self.rocha(X, Y, M.sem + 991) + .50
        t, _ = G.pilares(X.astype(np.float32), M.sem + 5)
        s += -.15 * t + .10 * np.exp(-vv / 5) - vv / 62
        c = cor(s)
        fu = liso(22, 40, vv + 20 * (.3 - s))[:, None]
        J.rgb[yi, xi] = c * (1 - fu) + np.array([12, 9, 18]) * fu
        # beira com pedras, como a borda dos patamares
        cs, _ = cv2.findContours(M.abismo.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        for c in cs:
            p = c[:, 0] * 2.
            p = np.stack([gaussian_filter1d(p[:, i], 4, mode="wrap") for i in (0, 1)], 1)
            r = np.random.default_rng(int(p[0, 0] * 13 + p[0, 1]))
            i, ps = 0, []
            while i < len(p) - 5:
                L = int(r.integers(9, 21))
                q = p[i:i + L + 1]
                i += L
                if len(q) < 5:
                    continue
                a, b = q[0], q[-1]
                g = np.arctan2(*(b - a)[::-1])
                ps.append(torto(*(q.mean(0)), np.hypot(*(b - a)) / 2 + 1.5, r.uniform(6, 9), r, 9, 3, g))
            for q in sorted(ps, key=lambda q: q[:, 1].mean()):
                bloco(J, q, .62, int(q[0, 0] * 17) % (1 << 30), .5)


def pinta_tudo(M, so=None):
    """gera as janelas alinhadas ao mundo (múltiplos de 512) e devolve {(x, y) do mundo: bloco 512 x 512 RGBA}"""
    P = Pintor(M)
    ox, oy = M.x0 * 2, M.y0 * 2
    T = 1024
    tarefas = []
    for wy in range(oy // T * T, oy + P.H, T):
        for wx in range(ox // T * T, ox + P.W, T):
            if so and not (so[0] < wx + T and so[2] > wx and so[1] < wy + T and so[3] > wy):
                continue
            a = [np.clip(q, 0, m) for q, m in (((wx - ox) // 2 - 60, M.w), ((wx - ox + T) // 2 + 60, M.w), ((wy - oy) // 2 - 180, M.h), ((wy - oy + T) // 2 + 40, M.h))]
            if any(q[a[2]:a[3], a[0]:a[1]].any() for q in M.foot.values()):
                tarefas.append((wx - ox, wy - oy, T, T))
    out = {}
    for x, y, w, h in tarefas:
        im = P.janela(x, y, w, h)
        for j in (0, 512):
            for i in (0, 512):
                b = im[j:j + 512, i:i + 512]
                if b[..., 3].max() > 3:
                    out[(x + ox + i, y + oy + j)] = b.copy()
    return out
