#!/usr/bin/env python3
"""Rio e relevo novos do Bosque (amostra no trecho onde o Jin nasce): a forma.

Lê as zonas originais do rio (tools/rio/originais) e calcula, na janela JAN, a margem alta, a passagem rasa,
a elevação com rampa, a trilha e as coordenadas do rio (comprimento e largura). `python3 forma.py campos` grava os
campos do chão (onde nasce grama); `python3 pintar.py` pinta. Tudo sai dos originais, dá para repetir."""
import gzip, os, sys
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter1d

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ORIG = f"{RAIZ}/tools/rio/originais"
# o rio é feito em quatro janelas (falta memória para uma só); a variável JANELA escolhe. x0, y0, largura, altura, e as emendas.
JANELAS = {"A": (0, 512, 2560, 1536, None, 2300), "B": (2048, 512, 2560, 1536, 2300, 4350),
           "C": (4096, 1024, 3072, 2048, 4350, 6700), "D": (6144, 0, 2048, 2560, 6700, None)}
JAN = os.environ.get("JANELA", "A")
X0, Y0, W, H, EM0, EM1 = JANELAS[JAN]
SEMJ = {"A": 0, "B": 10000, "C": 20000, "D": 30000}[JAN]
ALTO = 34.                                     # altura do barranco do rio
PASSAGEM = np.array([[1478, 1350], [1512, 1480], [1560, 1610]], np.float32)
PASSAGENS = [PASSAGEM] + [np.array(p, np.float32) for p in (
    [[2885, 780], [2900, 940], [2925, 1100]], [[5160, 1775], [5300, 1700], [5450, 1625]], [[6215, 1925], [6310, 2050], [6405, 2175]])]
PRAIAS = [(5790, 2690, 230), (7130, 1790, 210), (7790, 620, 230)]      # margem baixa sem atravessar: árvore gigante e lagoa
ELEV_H = 66                                    # altura da elevação
RAMPA = (1482, 37)                             # centro x e meia largura
TRILHAS = [[[1255, 812], [1340, 850], [1440, 868], [1482, 900], [1482, 1010], [1496, 1120], [1500, 1220], [1480, 1300], [1486, 1385]],
           [[1556, 1580], [1580, 1660], [1570, 1750], [1610, 1850], [1600, 1960]],
           [[2888, 800], [2870, 730], [2890, 660], [2870, 600]], [[2925, 1080], [2935, 1160], [2915, 1240], [2930, 1330]],
           [[5180, 1765], [5110, 1800], [5030, 1800], [4950, 1830]], [[5430, 1635], [5500, 1600], [5570, 1605], [5640, 1570]],
           [[6225, 1940], [6190, 1880], [6140, 1990 - 120], [6090, 1960 - 60]], [[6395, 2160], [6440, 2230], [6430, 2310], [6470, 2390]]]


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ruido(esc, sem, h=H, w=W, oit=3):
    r = np.random.default_rng(sem + SEMJ)
    out, amp, tot = np.zeros((h, w), np.float32), 1., 0.
    for o in range(oit):
        e = esc / 2 ** o
        g = r.random((int(h / e) + 4, int(w / e) + 4)).astype(np.float32)
        M = np.float32([[e, 0, -e * r.random()], [0, e, -e * r.random()]])
        out += amp * cv2.warpAffine(g, M, (w, h), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
        tot += amp
        amp *= .5
    return out / tot


def dist_linha(pts, xx, yy):
    d = np.full(xx.shape, 1e9, np.float32)
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.float32(a), np.float32(b)
        v = b - a
        t = np.clip(((xx - a[0]) * v[0] + (yy - a[1]) * v[1]) / (v @ v), 0, 1)
        d = np.minimum(d, np.hypot(xx - a[0] - t * v[0], yy - a[1] - t * v[1]))
    return d


def parede(terra, alt):
    """para cada ponto fora da terra: distância (vertical) da borda acima e se cai na parede de altura alt"""
    yy = np.arange(terra.shape[0])[:, None]
    ult = np.maximum.accumulate(np.where(terra, yy, -9999), 0)
    v = yy - ult
    h = np.take_along_axis(alt, np.clip(ult, 0, None), 0)
    return v, h, (~terra) & (v <= h) & (ult >= 0) & (h > 3)


class Forma:
    def __init__(self):
        z = np.frombuffer(gzip.open(f"{ORIG}/river_zones.bin").read(), np.uint8).reshape(4600, 7835)
        self.zt = z
        zc = np.full((H, W), 7, np.uint8); q = z[Y0:Y0 + H, X0:X0 + W]; zc[:q.shape[0], :q.shape[1]] = q
        z = self.z = zc
        yy, xx = np.mgrid[Y0:Y0 + H, X0:X0 + W].astype(np.float32)
        self.xx, self.yy = xx, yy
        self.novo = np.ones((H, W), np.float32)
        self.J = np.ones((H, W), np.float32)                       # 0 na emenda: sem sorteio, as duas janelas concordam
        for e in (EM0, EM1):
            if e: self.J *= liso(50, 190, np.abs(xx - e))
        self.lago = liso(6900, 7250, xx - .35 * (yy - 1200))        # 1 = lagoa
        # ---- margem
        m = (z <= 4).astype(np.float32)
        kb = liso(6460, 6620, xx)                                    # a lagoa antiga tinha quinas: alisa mais
        m = cv2.GaussianBlur(m, (0, 0), 5) * (1 - kb) + cv2.GaussianBlur(m, (0, 0), 12) * kb > .5
        sd = (edt(m) - edt(~m)).astype(np.float32)
        dp = np.min([dist_linha(p, xx, yy) for p in PASSAGENS], 0); self.dp = dp
        self.f = 1 - liso(42, 150, dp + (ruido(60, 5) - .5) * 40)   # 1 = passagem rasa
        self.b = self.f.copy()                                     # 1 = margem baixa (passagem ou praia)
        for px, py, pr in PRAIAS:
            self.b = np.maximum(self.b, 1 - liso(pr * .55, pr * 1.15, np.hypot(xx - px, yy - py) + (ruido(60, 6) - .5) * 50))
        ing = self.J * (1 - self.b)
        sd = sd + (ruido(46, 11) - .5) * 26 * ing + (ruido(13, 12, oit=2) - .5) * 7 * ing
        self.agua0 = sd > 0
        self.alt = (ALTO + (ruido(150, 13) - .5) * 16 * self.J) * liso(.0, .75, 1 - self.b)
        self.v, self.vh, self.par = parede(~self.agua0, self.alt)
        self.agua = self.agua0 & ~self.par
        self.sd0 = sd
        self.morro = JAN == "A"
        zer = np.zeros((H, W), np.float32)
        if not self.morro:
            self.topo = self.epar = self.rampa = zer > 1
            self.ev = zer + 999; self.eh = zer + 1; self.enx = self.elat = self.rk = self.ru = zer
            self.ry0 = self.ry1 = 0
            self._trilha(); return
        # ---- elevação
        ex, ey = 1290., 795.
        a = np.arctan2(yy - ey, xx - ex)
        r = np.hypot((xx - ex) / 268, (yy - ey) / 118)
        e = 1 - r + .10 * np.sin(a * 3 + .6) + .04 * np.sin(a * 5 + 2) + (ruido(80, 21) - .5) * .12
        self.topo = e > 0
        n, lab, st, _ = cv2.connectedComponentsWithStats(self.topo.astype(np.uint8))
        self.topo = lab == 1 + np.argmax(st[1:, 4])
        self.topo = cv2.GaussianBlur(self.topo.astype(np.float32), (0, 0), 3) > .5
        ha = np.full((H, W), float(ELEV_H), np.float32) + (ruido(120, 22) - .5) * 8
        # a encosta abre para os lados conforme desce: o pé é mais largo que o topo e as laterais aparecem
        fora = edt(~self.topo).astype(np.float32)
        irr = (ruido(44, 24, oit=2) - .5) * 9
        self.ev = np.full((H, W), 999., np.float32); self.eh = np.clip(ha, 50, 80)
        for q in range(int(self.eh.max()), 0, -1):
            f2 = np.full_like(fora, 1e9); f2[q:] = fora[:-q]
            self.ev[(f2 <= .30 * q + irr * min(1, q / 25)) & (q <= self.eh)] = q
        self.epar = (~self.topo) & (self.ev < 900)
        self.ev[self.topo] = 0
        bl = cv2.GaussianBlur(self.topo.astype(np.float32), (0, 0), 16)
        self.enx = -cv2.Sobel(bl, cv2.CV_32F, 1, 0) * 16               # + vira para leste, - para oeste
        gx_, gy_ = cv2.Sobel(bl, cv2.CV_32F, 1, 0), cv2.Sobel(bl, cv2.CV_32F, 0, 1)
        self.elat = np.abs(gx_) / (np.hypot(gx_, gy_) + 1e-6)          # 1 = encosta lateral
        # rampa: sai da borda sul do topo e desce até o chão
        cx, mw = RAMPA
        col = np.where(self.topo[:, cx - X0])[0]
        self.ry0 = int(col.max()) + Y0 - 8
        self.ry1 = self.ry0 + 8 + ELEV_H + 34
        k = np.clip((yy - self.ry0) / (self.ry1 - self.ry0), 0, 1)
        larg = mw + 0 * k
        self.rampa = (np.abs(xx - cx - 6 * k) < larg) & (yy >= self.ry0) & (yy < self.ry1)
        self.rk, self.ru = k, (xx - cx - 6 * k) / larg
        self._trilha()

    def _trilha(self):
        xx, yy = self.xx, self.yy
        t = np.full((H, W), 1e9, np.float32)
        for p in TRILHAS:
            t = np.minimum(t, dist_linha(p, xx, yy))
        self.tri = 1 - liso(12, 34, t + (ruido(34, 31) - .5) * 26)

    # coordenadas do rio inteiro: s ao longo da corrente (cresce para onde a água vai: oeste), c de través
    def eixo(self):
        if hasattr(self, "_eixo"):
            return self._eixo
        ag = cv2.resize((self.zt <= 4).astype(np.uint8), None, fx=.25, fy=.25, interpolation=cv2.INTER_NEAREST) > 0
        xs = np.arange(0, 6640, 16)
        p = [(x, np.where(ag[:, x // 4])[0].mean() * 4) for x in xs]
        p += [(6800, 1650), (6980, 1520), (7140, 1390), (7290, 1240), (7390, 1080), (7450, 900), (7480, 720), (7490, 560), (7492, 430)]
        p = np.array(p, float)
        for it in range(7):
            d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
            u = np.arange(0, d[-1], 16.)
            p = np.stack([np.interp(u, d, p[:, i]) for i in (0, 1)], 1)
            p = np.stack([gaussian_filter1d(p[:, i], 4, mode='nearest') for i in (0, 1)], 1)
            if it < 6:
                tg = np.gradient(p, axis=0); tg /= np.hypot(*tg.T)[:, None]
                nn = np.stack([-tg[:, 1], tg[:, 0]], 1)
                for i in np.where(p[:, 0] < 6640)[0]:
                    lim = []
                    for sg in (-1, 1):
                        o = 0
                        while o < 180:
                            q = p[i] + nn[i] * sg * (o + 4)
                            if not ag[min(int(max(q[1], 0) / 4), ag.shape[0] - 1), min(int(max(q[0], 0) / 4), ag.shape[1] - 1)]: break
                            o += 4
                        lim.append(o)
                    p[i] += nn[i] * (lim[1] - lim[0]) / 2 * .6
        t0, t1 = p[0] - p[4], p[-1] - p[-5]
        t0, t1 = t0 / np.hypot(*t0), t1 / np.hypot(*t1)
        self._eixo = np.r_[[p[0] + t0 * k for k in range(320, 0, -16)], p, [p[-1] + t1 * k for k in range(16, 321, 16)]]
        return self._eixo

    def coords(self, xs, ys):
        p = self.eixo()
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        a, v = p[:-1], np.diff(p, axis=0)
        P = np.stack([xs.ravel(), ys.ravel()], 1).astype(np.float64)
        s, c, best = (np.zeros(len(P)) for _ in range(3)); best[:] = 1e18
        for i in range(len(a)):
            t = np.clip(((P - a[i]) @ v[i]) / (v[i] @ v[i]), 0, 1)
            q = P - a[i] - t[:, None] * v[i]
            dd = (q * q).sum(1)
            k = dd < best
            best[k] = dd[k]
            s[k] = (d[i] + t * (d[i + 1] - d[i]))[k]
            c[k] = (np.sign(v[i, 0] * q[:, 1] - v[i, 1] * q[:, 0]) * np.sqrt(dd))[k]
        return -s.reshape(xs.shape), c.reshape(xs.shape)


def campos(F):
    """rr = onde a grama não nasce. O barranco deixa a grama chegar à borda; a trilha a tira."""
    import json
    lp = f"{RAIZ}/data/river_fields/list.json"
    lst = json.load(open(lp))
    tem = {tuple(c) for c in lst["chunks"]}
    for cy in range(Y0, Y0 + H, 512):
        for cx in range(X0, X0 + W, 512):
            g = np.arange(136)
            wx = cx - 12 + (g - .5) * 4; wy = cy - 12 + (g - .5) * 4
            mx = np.clip(wx - X0, 0, W - 1).astype(np.float32); my = np.clip(wy - Y0, 0, H - 1).astype(np.float32)
            MX, MY = np.meshgrid(mx, my)
            am = lambda a: cv2.remap(a.astype(np.float32), MX, MY, cv2.INTER_LINEAR)
            o = f"{ORIG}/{cx}_{cy}.bin"
            R = np.fromfile(o, np.float32).reshape(136, 136) if os.path.exists(o) else np.zeros((136, 136), np.float32)
            n, f = am(F.novo), am(F.b)
            R2 = R * (1 - n * (1 - f) * .86)
            R2 = np.maximum(R2, am(F.tri) * .95)
            if R2.max() > 0:
                R2.astype(np.float32).tofile(f"{RAIZ}/data/river_fields/{cx}_{cy}.bin")
                if (cx, cy) not in tem:
                    tem.add((cx, cy)); lst["chunks"].append([cx, cy])
    # blocos do rio fora das janelas: a mesma regra, para não ficar corte reto entre um bloco e outro
    if JAN == "D":
        dentro = lambda x, y: any(a <= x < a + w and b <= y < b + h for a, b, w, h, _, _ in JANELAS.values())
        for x, y in tem:
            if not dentro(x, y) and os.path.exists(f"{ORIG}/{x}_{y}.bin"):
                (np.fromfile(f"{ORIG}/{x}_{y}.bin", np.float32) * .14).astype(np.float32).tofile(f"{RAIZ}/data/river_fields/{x}_{y}.bin")
                print("fora", x, y)
    json.dump(lst, open(lp, "w"))


if __name__ == "__main__":
    F = Forma()
    if "campos" in sys.argv:
        campos(F)
    v = np.zeros((H, W, 3), np.uint8); v[:] = (40, 90, 40)
    v[F.tri > .5] = (40, 60, 100)
    v[F.agua] = (150, 120, 60); v[F.agua & (F.f > .5)] = (200, 190, 120)
    v[F.par] = (30, 60, 110); v[F.topo] = (60, 140, 60); v[F.epar] = (30, 60, 110); v[F.rampa] = (90, 130, 170)
    v[(F.b > .5) & ~F.agua] = (90, 150, 180)
    cv2.polylines(v, [(F.eixo() - [X0, Y0]).astype(np.int32)], False, (0, 0, 255), 3)
    cv2.imwrite(f"/home/claude/torre/forma_{JAN}.jpg", cv2.resize(v, None, fx=.4, fy=.4, interpolation=cv2.INTER_AREA))
