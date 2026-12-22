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
X0, Y0, W, H = 0, 512, 2560, 1536              # janela no mundo
OESTE, LESTE = (250, 480), (2120, 2400)        # onde o rio novo se funde ao antigo
ALTO = 34.                                     # altura do barranco do rio
PASSAGEM = np.array([[1478, 1350], [1512, 1480], [1560, 1610]], np.float32)
ELEV_H = 66                                    # altura da elevação
RAMPA = (1482, 37)                             # centro x e meia largura
TRILHAS = [[[1255, 812], [1340, 850], [1440, 868], [1482, 900], [1482, 1010], [1496, 1120], [1500, 1220], [1480, 1300], [1486, 1385]],
           [[1556, 1580], [1580, 1660], [1570, 1750], [1610, 1850], [1600, 1960]]]


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ruido(esc, sem, h=H, w=W, oit=3):
    r = np.random.default_rng(sem)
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
        z = self.z = z[Y0:Y0 + H, X0:X0 + W]
        yy, xx = np.mgrid[Y0:Y0 + H, X0:X0 + W].astype(np.float32)
        self.xx, self.yy = xx, yy
        self.novo = liso(*OESTE, xx) * (1 - liso(*LESTE, xx))      # 1 = rio novo
        # ---- margem
        m = cv2.GaussianBlur((z <= 4).astype(np.float32), (0, 0), 5) > .5
        sd = (edt(m) - edt(~m)).astype(np.float32)
        self.f = 1 - liso(42, 150, dist_linha(PASSAGEM, xx, yy) + (ruido(60, 5) - .5) * 40)   # 1 = passagem rasa
        ing = self.novo * (1 - self.f)
        sd = sd + (ruido(46, 11) - .5) * 26 * ing + (ruido(13, 12, oit=2) - .5) * 7 * ing
        self.agua0 = sd > 0
        self.alt = (ALTO + (ruido(150, 13) - .5) * 16) * liso(.0, .75, 1 - self.f) * self.novo
        self.v, self.vh, self.par = parede(~self.agua0, self.alt)
        self.agua = self.agua0 & ~self.par
        self.sd0 = sd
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
        # ---- trilha
        t = np.full((H, W), 1e9, np.float32)
        for p in TRILHAS:
            t = np.minimum(t, dist_linha(p, xx, yy))
        self.tri = 1 - liso(12, 34, t + (ruido(34, 31) - .5) * 26)

    # coordenadas do rio: s ao longo da corrente (cresce para onde a água vai: oeste), c de través
    def eixo(self):
        z0 = self.z <= 1
        xs = np.arange(0, W, 8)
        cy = np.array([np.where(z0[:, x])[0].mean() for x in xs])
        p = np.stack([xs.astype(float), cy], 1)
        for it in range(6):
            d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
            u = np.arange(0, d[-1], 8.)
            p = np.stack([np.interp(u, d, p[:, i]) for i in (0, 1)], 1)
            p = np.stack([gaussian_filter1d(p[:, i], 5, mode='nearest') for i in (0, 1)], 1)
            if it < 5:
                tg = np.gradient(p, axis=0); tg /= np.hypot(*tg.T)[:, None]
                nn = np.stack([-tg[:, 1], tg[:, 0]], 1)
                off = np.arange(-160, 161, 2.)
                q = p[:, None] + nn[:, None] * off[None, :, None]
                ins = z0[np.clip(q[..., 1].astype(int), 0, H - 1), np.clip(q[..., 0].astype(int), 0, W - 1)]
                ins &= np.abs(off)[None] < 120
                sh = (ins * off).sum(1) / np.maximum(ins.sum(1), 1)
                p = p + nn * sh[:, None] * .7
        # prolonga em linha reta além da janela
        t0, t1 = p[0] - p[6], p[-1] - p[-7]
        t0, t1 = t0 / np.hypot(*t0), t1 / np.hypot(*t1)
        p = np.r_[[p[0] + t0 * k for k in range(320, 0, -8)], p, [p[-1] + t1 * k for k in range(8, 321, 8)]]
        return p

    def coords(self, xs, ys):
        p = self.eixo()
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        a, v = p[:-1], np.diff(p, axis=0)
        P = np.stack([xs.ravel() - X0, ys.ravel() - Y0], 1).astype(np.float64)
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
            n, f = am(F.novo), am(F.f)
            R2 = R * (1 - n * (1 - f) * .86)
            R2 = np.maximum(R2, am(F.tri) * .95)
            if R2.max() > 0:
                R2.astype(np.float32).tofile(f"{RAIZ}/data/river_fields/{cx}_{cy}.bin")
                if (cx, cy) not in tem:
                    tem.add((cx, cy)); lst["chunks"].append([cx, cy])
    json.dump(lst, open(lp, "w"))


if __name__ == "__main__":
    F = Forma()
    print("rampa", F.ry0, F.ry1)
    if "campos" in sys.argv:
        campos(F)
    v = np.zeros((H, W, 3), np.uint8); v[:] = (40, 90, 40)
    v[F.tri > .5] = (40, 60, 100)
    v[F.agua] = (150, 120, 60); v[F.agua & (F.f > .5)] = (200, 190, 120)
    v[F.par] = (30, 60, 110); v[F.topo] = (60, 140, 60); v[F.epar] = (30, 60, 110); v[F.rampa] = (90, 130, 170)
    p = F.eixo(); cv2.polylines(v, [p.astype(np.int32)], False, (0, 0, 255), 3)
    cv2.circle(v, (1500 - X0, 1150 - Y0), 12, (255, 255, 255), -1)
    import json
    for t in json.load(open(f"{RAIZ}/data/world.json"))["trees"]:
        cv2.circle(v, (int(t["x"]) - X0, int(t["y"]) - Y0), 30, (0, 160, 255), 4)
    cv2.imwrite("/home/claude/torre/forma.jpg", cv2.resize(v, None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA))
