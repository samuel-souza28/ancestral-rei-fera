#!/usr/bin/env python3
"""Paredões esculpidos ponto a ponto (sem ladrilhos): cordilheiras norte e leste, montanha cinza e a do corredor.

Lições usadas (estudo de Chrono Trigger, Seiken Densetsu 3 e Sea of Stars; nenhuma arte copiada):
 - contorno em lóbulos e diagonais, nunca em degraus de grade; abismos e fendas escuras quebram a massa;
 - onde se anda, pouco contraste; o detalhe forte fica na parede; sombra puxada para o roxo;
 - altura legível: borda clara, sombra projetada no patamar de baixo, pedra mais clara e fria lá em cima.

Geometria: cada patamar k tem uma planta e uma altura H[k]. Na tela o topo aparece deslocado para cima pela
altura somada; a parede é o vão entre a borda sul do topo e a planta. Mapa de níveis (1 ponto = 2 px do mundo):
0 chão, 1..9 topo do patamar, 11..19 parede do patamar (sólida), 20+i escada i.

Uso: python3 tools/gerar_paredoes.py [--previa pasta] [--so nome]
"""
import gzip, json, os, sys
import cv2
import numpy as np
from scipy.ndimage import distance_transform_edt, label
from scipy.spatial import cKDTree

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEM = 71931
PAL = np.array([[27, 23, 33], [39, 34, 45], [53, 46, 58], [69, 61, 71], [87, 78, 84], [106, 97, 100],
                [126, 117, 117], [147, 138, 134], [170, 160, 151], [194, 184, 170]], np.float32)


# ---------------------------------------------------------------- ruído
def ruido(h, w, esc, sem, oit=3, escy=None):
    escy = escy or esc
    out = np.zeros((h, w), np.float32)
    amp, tot = 1.0, 0.0
    for o in range(oit):
        r = np.random.default_rng(sem * 101 + o)
        ex, ey = esc / 2 ** o, escy / 2 ** o
        gw, gh = int(w / ex) + 5, int(h / ey) + 5
        g = r.random((gh, gw), np.float32) * 2 - 1
        mx = np.tile((np.arange(w, dtype=np.float32) / ex + 1.5)[None], (h, 1))
        my = np.tile((np.arange(h, dtype=np.float32) / ey + 1.5)[:, None], (1, w))
        out += amp * cv2.remap(g, mx, my, cv2.INTER_CUBIC)
        tot += amp
        amp *= 0.5
    return out / tot * 1.6


def sobe(m, n):
    """desloca a máscara n linhas para cima"""
    o = np.zeros_like(m)
    if n >= m.shape[0]:
        return o
    o[:m.shape[0] - n] = m[n:]
    return o


def pilares(xx, sem):
    """divide a parede em contrafortes verticais: devolve posição dentro do pilar (-1..1) e o número dele"""
    r = np.random.default_rng(sem)
    b = np.cumsum(r.choice([13, 17, 22, 28, 36, 47], 900) + r.random(900) * 5) - 60
    i = np.clip(np.searchsorted(b, xx) - 1, 0, len(b) - 2)
    c, l = (b[i] + b[i + 1]) / 2, (b[i + 1] - b[i]) / 2
    return ((xx - c) / l).astype(np.float32), i


def celulas(X, Y, dx, dy, sem, p=3):
    """Voronoi com pontos embaralhados: (id, F2-F1, desvio x, desvio y do centro)"""
    x0, x1, y0, y1 = X.min() - 3 * dx, X.max() + 3 * dx, Y.min() - 3 * dy, Y.max() + 3 * dy
    r = np.random.default_rng(sem)
    gx, gy = np.meshgrid(np.arange(x0, x1, dx), np.arange(y0, y1, dy))
    gx = gx + (np.arange(gx.shape[0]) % 2)[:, None] * dx * 0.5
    P = np.stack([(gx + r.uniform(-.42, .42, gx.shape) * dx).ravel() / dx, (gy + r.uniform(-.42, .42, gy.shape) * dy).ravel() / dy], 1)
    celulas_arv = cKDTree(P)
    celulas.P = _orig_celulas.P = celulas_arv
    d, i = celulas_arv.query(np.stack([X / dx, Y / dy], 1), k=2, p=p, workers=-1)
    c = P[i[:, 0]]
    return i[:, 0], (d[:, 1] - d[:, 0]) * min(dx, dy), X / dx - c[:, 0], Y / dy - c[:, 1]


_orig_celulas = celulas


def rocha(xx, yy, sem):
    """claridade da pedra (0..1) nos pontos dados: blocos facetados, chanfro, lascas e rachaduras"""
    r = np.random.default_rng(sem + 5)
    a = np.zeros(len(xx), np.float32)
    grande = (np.sin(xx * .031 + sem) + np.sin(yy * .043 + xx * .017)) > .1
    for sel, dx, dy in ((grande, 19, 40), (~grande, 13, 21)):
        if not sel.any():
            continue
        X, Y = xx[sel], yy[sel]
        i, f, ox, oy = celulas(X, Y, dx, dy, sem + dx)
        n = i.max() + 1
        tom, tx, ty = r.normal(0, .075, n), r.normal(0, .16, n), r.normal(0, .12, n)
        s = tom[i] + tx[i] * ox + ty[i] * oy - .13 * ox - .20 * oy
        # quebra do bloco em duas ou três faces chapadas
        j, f2, qx, qy = celulas(X, Y, dx * .62, dy * .55, sem + dx + 9, 2)
        s += r.normal(0, .055, j.max() + 1)[j]
        nx, ny = ox, oy
        borda = (f > 1.3) & (f < 3.0)
        s = np.where(borda & (nx + 1.2 * ny < -.15), s + .13, s)
        s = np.where(borda & (nx + 1.2 * ny > .25), s - .10, s)
        s = np.where(f <= 1.2, -.30, s)
        s = np.where((f2 < .45) & (f > 3), s - .09, s)
        a[sel] = s
    return a


# ---------------------------------------------------------------- escultor
class Macico:
    def __init__(self, nome, x0, y0, w, h, H, sem):
        self.nome, self.x0, self.y0, self.w, self.h, self.H, self.sem = nome, x0, y0, w, h, H, sem
        self.X = np.arange(w, dtype=np.float32) + x0
        self.xx, self.yy = np.meshgrid(self.X, np.arange(h, dtype=np.float32) + y0)
        self.foot = {}
        self.abismo = np.zeros((h, w), bool)
        self.escadas, self.cavernas, self.fendas, self.lista_matacoes = [], [], [], []
        self.fora = 0

    def fecha(self, plantas):
        """plantas[k] em coordenadas do chão; o topo k sobe pela altura somada"""
        Z, ant = 0, None
        for k, P in enumerate(plantas, 1):
            Z += self.H[k - 1]
            f = P if not isinstance(P, tuple) else P[0]
            f = sobe(f, 0)
            if ant is not None:
                f &= sobe(ant, self.H[k - 1])
            f = cv2.morphologyEx(f.astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 9))).astype(bool)
            n, lab, st, _ = cv2.connectedComponentsWithStats(f.astype(np.uint8), connectivity=4)
            for i in range(1, n):
                if st[i, 4] < 900:
                    f[lab == i] = False
            self.foot[k] = f
            ant = f
        self.K = len(plantas)

    def parede(self, k):
        """(máscara, v = distância abaixo da borda, linha da borda)"""
        f = self.foot[k]
        lin = np.where(f, np.arange(self.h)[:, None], -10 ** 6)
        ult = np.maximum.accumulate(lin, axis=0)
        v = np.arange(self.h)[:, None] - ult
        return (~f) & (v > 0) & (v <= self.H[k - 1]), v, ult

    def niveis(self):
        lv = np.zeros((self.h, self.w), np.uint8)
        for k in range(1, self.K + 1):
            w, _, _ = self.parede(k)
            lv[w] = 10 + k
            lv[self.foot[k]] = k
        lv[self.abismo] = np.where((lv[self.abismo] >= 1) & (lv[self.abismo] <= 9), lv[self.abismo] + 10, lv[self.abismo])
        return lv

    # ------------------------------------------------------------ escadas diagonais talhadas na parede
    def poe_escadas(self, k, quantas, dist=260, faixa=None, meia=15, linhas=None):
        H = self.H[k - 1]
        run = int(H * .78)
        f = self.foot[k]
        lv = self.niveis()
        alc = self.alcance(lv)
        lin = np.where(f, np.arange(self.h)[:, None], -1)
        cand = []
        for x in range(meia + 20, self.w - run - meia - 20, 5):
            if faixa and not any(a <= x + self.x0 <= b for a, b in faixa):
                continue
            a, b = x - meia - 6, x + run + meia + 6
            # trechos de topo dessas colunas: usa a borda mais ao sul de cada coluna do meio
            col = f[:, x + run // 2]
            for y in np.where(col[:-1] & ~col[1:])[0]:
                y1, y2 = max(0, y - 44), min(self.h - 1, y + 45)
                jan = f[y1:y2, a:b]
                if not jan[0].all() or jan[-1].any():
                    continue
                rim = y1 + jan.sum(0) - 1
                var = int(rim.max() - rim.min())
                yr, yb = int(np.median(rim)), int(np.median(rim)) + H
                if linhas and not linhas[0] <= yr + self.y0 <= linhas[1]:
                    continue
                if yb + 16 >= self.h or yr < 14:
                    continue
                for d in (1, -1):
                    xp = x + run if d > 0 else x          # pé da escada
                    pe = alc[yb + 3:yb + 14, xp - meia:xp + meia]
                    if not pe.all():
                        continue
                    if not (np.isin(lv[yr + 45:yb - 45, a:b], (10 + k,)).all() and np.isin(lv[yr - 60:yb + 8, a:b], (k, 10 + k, k - 1)).all()):
                        continue
                    cand.append((var, x, yr, d))
        cand.sort()
        feitos = []
        for var, x, yr, d in cand:
            if any(abs(x - q) < dist for q in feitos):
                continue
            a, b = x - meia - 6, x + run + meia + 6
            # aplaina a borda na largura da escada
            f[yr + 1:yr + 46, a:b] = False
            f[yr - 44:yr + 1, a:b] = True
            for lado in (range(a - 22, a), range(b, b + 22)):
                for i, q in enumerate(lado):
                    if 0 <= q < self.w:
                        c = np.where(f[max(0, yr - 60):yr + 61, q])[0]
                        if len(c):
                            r0 = max(0, yr - 60) + c[-1]
                            t = (i + 1) / 23 if lado.start == a - 22 else 1 - (i + 1) / 23
                            alvo = int(round(r0 + (yr - r0) * t))
                            f[max(0, yr - 60):alvo + 1, q] = True
                            f[alvo + 1:yr + 61, q] = False
            self.escadas.append({"k": k, "xt": x if d > 0 else x + run, "xb": x + run if d > 0 else x, "yr": yr, "H": H, "m": meia + 2, "onda": 4.5 if (x // 5) % 2 else -4.5})
            feitos.append(x)
            if len(feitos) >= quantas:
                break
        if self.nome == 'cordilheira': print(f"  {self.nome}: patamar {k}: {len(feitos)} escada(s) de {len(cand)} lugares possíveis")

    @staticmethod
    def centro_escada(e, t):
        t = np.clip(t, 0, 1)
        return e["xt"] + (e["xb"] - e["xt"]) * t + e["onda"] * np.sin(2 * np.pi * t)

    def mascara_escada(self, e, folga=0):
        yy, xx = np.arange(self.h)[:, None], np.arange(self.w)[None]
        c = self.centro_escada(e, (yy - e["yr"]) / e["H"])
        return (np.abs(xx - c) <= e["m"] + folga) & (yy > e["yr"] - 3) & (yy <= e["yr"] + e["H"] + 3)

    def alcance(self, lv):
        """pontos onde o Jin chega a pé: chão da beira + escadas já postas"""
        cam = np.zeros(lv.shape, bool)
        g = np.where((lv >= 1) & (lv <= 9), lv, np.where(lv == 0, 0, 255)).astype(np.uint8)
        labs = {}
        for k in range(0, self.K + 1):
            m = cv2.erode((g == k).astype(np.uint8), np.ones((3, 7), np.uint8), borderValue=1)
            labs[k] = label(m)[0]
        cam |= labs[0] > 0
        for e in sorted(self.escadas, key=lambda e: e["k"]):
            k = e["k"]
            pb = cam[e["yr"] + e["H"] + 5, e["xb"]]
            i = labs[k][e["yr"] - 7, e["xt"]]
            if pb and i:
                cam |= labs[k] == i
        return cam

    # ------------------------------------------------------------ pintura
    def pinta(self):
        h, w = self.h, self.w
        S = np.full((h, w), np.nan, np.float32)          # claridade da pedra
        rgb = np.zeros((h, w, 3), np.float32)
        a = np.zeros((h, w), np.float32)
        r = np.random.default_rng(self.sem + 77)
        n1 = ruido(h, w, 90, self.sem + 1)
        n2 = ruido(h, w, 26, self.sem + 2)
        n3 = ruido(h, w, 9, self.sem + 3, 2)
        warp = ruido(h, w, 40, self.sem + 4, 2) * 5
        lvz = self.niveis()
        verde = np.zeros((h, w), bool)
        solido_ant = None
        for k in range(1, self.K + 1):
            f = self.foot[k]
            wl, v, ult = self.parede(k)
            H = self.H[k - 1]
            alto = (k - 1) / max(4, self.K - 1)
            # sombra projetada no que está embaixo (luz do noroeste)
            planta = np.zeros_like(f)
            planta[H:] = f[:h - H]
            som = np.zeros((h, w), np.float32)
            L = int(12 + H * .22)
            for i in range(2, L, 2):
                m = np.zeros_like(f)
                dy = int(i * .42)
                m[dy:, i:] = planta[:h - dy, :w - i]
                som[m] = np.maximum(som[m], 1.0)
            som = cv2.GaussianBlur(som, (0, 0), 1.0) > .5
            som &= ~(f | wl)
            chao = som & (a == 0)
            rgb[chao] = (18, 14, 28)
            a[chao] = .42
            pint = som & (a > .9)
            rgb[pint] = rgb[pint] * np.array([.60, .58, .70])
            # ---- topo
            self._topo(rgb, a, verde, f, k, alto, n1, n2, n3)
            # ---- parede
            yi, xi = np.where(wl)
            if len(yi) == 0:
                continue
            X = xi + self.x0 + warp[yi, xi]
            Y = yi + self.y0 + warp[yi, (xi + 7) % w]
            s = rocha(X.astype(np.float32), Y.astype(np.float32), self.sem + k * 31)
            vv = v[yi, xi].astype(np.float32)
            t, pid = pilares(X + ruido(h, w, 60, self.sem + k * 7, 2)[yi, xi] * 5, self.sem + k * 13)
            rp = np.random.default_rng(self.sem + k).normal(0, .06, 1000)
            s += -.21 * t + rp[pid] - .24 * (np.abs(t) > .93) * (vv > 6)
            # para onde a parede olha: borda que desce para a direita olha para sudoeste (luz); o contrário, sombra
            g = cv2.GaussianBlur(f.astype(np.float32), (0, 0), 9)
            gx = cv2.Sobel(g, cv2.CV_32F, 1, 0, ksize=3)
            gy = cv2.Sobel(g, cv2.CV_32F, 0, 1, ksize=3)
            ur = np.clip(ult[yi, xi], 0, h - 1)
            nx = -gx[ur, xi]
            nn = np.hypot(nx, gy[ur, xi]) + 1e-6
            lado = nx / nn
            s += np.where(lado < 0, -.16 * lado, -.34 * lado)
            # faixas: primeira fiada clara, escurece até o pé
            fr = vv / H
            s += .50 + .16 * np.exp(-vv / 7) - .22 * fr - .16 * np.exp(-(H - vv) / 7) + .05 * n1[yi, xi]
            s += .07 * np.sin(Y * .085 + n1[yi, xi] * 3 + k)            # camadas da rocha
            S[yi, xi] = s
            q = np.clip(np.floor(np.clip(s, 0, .999) * len(PAL)), 0, len(PAL) - 1).astype(int)
            c = PAL[q]
            # musgo escorrendo da borda e nas juntas úmidas
            musgo = (vv < 5 + 9 * np.clip(n2[yi, xi] + .25, 0, 1) + 3 * n3[yi, xi]) & (n1[yi, xi] > -.35 + .25 * alto)
            c = np.where((musgo & (q > 1))[:, None], c * .30 + np.array([44, 78, 34]) * (.34 + .085 * q[:, None]), c)
            # ar entre o olho e o alto da montanha: mais claro e frio
            c = c * (1 - .13 * alto) + np.array([140, 146, 172]) * .13 * alto
            rgb[yi, xi] = c
            a[yi, xi] = 1
            verde[wl] = False
            self._fendas(rgb, wl, v, ult, k, r)
            self._borda(rgb, f, wl, v, k, alto, n2)
        self._cavernas(rgb)
        self._abismos(rgb)
        self._escadas(rgb, a)
        self._pedras_soltas(rgb, a, r)
        self._plantas(rgb, a, verde, r)
        out = np.dstack([np.clip(rgb, 0, 255), a * 255]).astype(np.uint8)
        return out

    def _topo(self, rgb, a, verde, f, k, alto, n1, n2, n3):
        yi, xi = np.where(f)
        if not len(yi):
            return
        d = distance_transform_edt(np.pad(f, ((1, 0), (1, 1)), mode="edge"))[1:, 1:-1][yi, xi]
        g = n1[yi, xi] * .7 + n2[yi, xi] * .5 + .42 - .34 * alto * 1.6
        relva = (g > 0) & (d > 6 + 3 * n3[yi, xi])
        terra = (g > -.13) & ~relva
        # pedra do piso: placas grandes, pouco contraste
        X, Y = (xi + self.x0).astype(np.float32), (yi + self.y0).astype(np.float32)
        i, fz, ox, oy = celulas(X + 4 * n2[yi, xi], Y + 4 * n2[yi, xi], 24, 15, self.sem + k * 17, 2)
        rr = np.random.default_rng(self.sem + k)
        s = .60 + rr.normal(0, .03, i.max() + 1)[i] - .05 * oy - .03 * ox + .035 * n1[yi, xi]
        s = np.where(fz < .9, s - .09, s)
        s = np.where((n3[yi, xi] > .62), s - .05, s)
        pos = np.clip(s, 0, .999) * len(PAL)
        c = PAL[np.floor(pos).astype(int)] * .55 + PAL[5] * .45
        c = c * np.array([.98, .97, 1.0])
        ct = np.where((n3[yi, xi] > .15)[:, None], np.array([82, 74, 58]), np.array([70, 62, 52]))
        c = np.where(terra[:, None], c * .35 + ct * .65, c)
        gn = n2[yi, xi] + n3[yi, xi] * .7
        cg = np.array([[27, 58, 26], [32, 68, 29], [39, 79, 32], [47, 90, 36]])[np.clip((gn * 2 + 2).astype(int), 0, 3)]
        c = np.where(relva[:, None], cg, c)
        c = c * (1 - .10 * alto) + np.array([140, 146, 172]) * .10 * alto
        rgb[yi, xi] = c
        a[yi, xi] = 1
        verde[f] = False
        verde[yi[relva], xi[relva]] = True

    def _borda(self, rgb, f, wl, v, k, alto, n2):
        """fiada de pedras claras na beira do topo"""
        d = distance_transform_edt(np.pad(f, ((1, 0), (0, 0)), mode="edge"))[1:]
        esp = 4.2 + 1.6 * n2
        b = f & (d <= esp)
        b[:, :1] = b[:, -1:] = False
        b[0] = False
        yi, xi = np.where(b)
        if not len(yi):
            return
        i, fz, ox, oy = celulas((xi + self.x0).astype(np.float32), (yi + self.y0).astype(np.float32), 13, 11, self.sem + k * 19, 2)
        rr = np.random.default_rng(self.sem + 3 * k)
        s = .74 + rr.normal(0, .06, i.max() + 1)[i] - .12 * ox - .16 * oy
        s = np.where(fz < 1.0, .30, s)
        s = np.where(d[yi, xi] > esp[yi, xi] - 1.1, .27, s)
        # contorno do lado de fora só onde não há parede embaixo (costas e lados)
        ext = np.zeros_like(f)
        ext[:-1] |= ~f[1:] & ~wl[1:]
        ext[1:] |= ~f[:-1]
        ext[:, 1:] |= ~f[:, :-1]
        ext[:, :-1] |= ~f[:, 1:]
        s = np.where(ext[yi, xi] & (d[yi, xi] <= 1), .16, s)
        rgb[yi, xi] = PAL[np.clip((np.clip(s, 0, .999) * len(PAL)).astype(int), 0, 9)] * (1 - .10 * alto) + np.array([140, 146, 172]) * .10 * alto

    def _fendas(self, rgb, wl, v, ult, k, r):
        """frestas: rasgos escuros que nascem na borda e afinam até sumir"""
        H = self.H[k - 1]
        x = 30
        while x < self.w - 30:
            x += int(r.integers(55, 210))
            if x >= self.w - 30:
                break
            col = np.where(wl[:, x])[0]
            if len(col) < H * .8:
                continue
            y0 = col[-1] - H + 1
            comp, larg = H * r.uniform(.45, 1.0), r.uniform(3, 5 + H / 14)
            cx, dx = float(x), r.uniform(-.25, .25)
            traco = []
            self.fendas.append((k, traco))
            for i in range(int(comp)):
                y = y0 + i
                if y >= self.h:
                    break
                dx = np.clip(dx + r.normal(0, .12), -.55, .55)
                cx += dx
                l = larg * (1 - i / comp) ** .7
                traco.append((y, cx, l))
                a0, b0 = int(round(cx - l / 2)), int(round(cx + l / 2))
                for q in range(a0 - 1, b0 + 2):
                    if 0 <= q < self.w and wl[y, q]:
                        if q == b0 + 1 and l > 2:
                            rgb[y, q] = np.minimum(rgb[y, q] * 1.28 + 8, 205)
                        elif q == a0 - 1:
                            rgb[y, q] *= .68
                        else:
                            rgb[y, q] = PAL[0] if a0 < q < b0 or l < 3 else PAL[1]

    def poe_cavernas(self, pedidos, dist=420):
        """pedidos: [(patamar, quantas, faixa de x do mundo ou None, precisa dar para chegar)]"""
        al = self.alcance(self.niveis())
        lv = self.niveis()
        for k, quantas, faixa, chega in pedidos:
            H = self.H[k - 1]
            alt = min(int(H * .76), 100)
            larg = int(alt * .43)
            f = self.foot[k]
            cand = []
            for x in range(larg + 30, self.w - larg - 30, 4):
                if faixa and not faixa[0] <= x + self.x0 <= faixa[1]:
                    continue
                a, b = x - larg - 14, x + larg + 15
                for y in np.where(f[:-1, x] & ~f[1:, x])[0]:
                    y1 = max(0, y - 48)
                    if y + H + 14 >= self.h or y < 20:
                        continue
                    jan = f[y1:y + 49, a:b]
                    if not jan[0].all() or jan[-1].any():
                        continue
                    rim = jan.sum(0) - 1 + y1
                    yr = int(np.median(rim))
                    base = yr + H
                    if not (lv[yr + 49:base - 49, a:b] == 10 + k).all() or not np.isin(lv[yr - 10:base + 10, a:b], (k, 10 + k, k - 1)).all():
                        continue
                    if (lv[base + 5:base + 13, x - larg:x + larg] != k - 1).mean() > .35:
                        continue
                    if chega and not al[base + 8:base + 14, x - 8:x + 8].any():
                        continue
                    if any(min(e["xt"], e["xb"]) - larg - 52 < x < max(e["xt"], e["xb"]) + larg + 52 and abs(e["yr"] - yr) < H for e in self.escadas):
                        continue
                    cand.append((int(np.ptp(rim)), x, yr))
            n = 0
            for var, x, yr in sorted(cand):
                if n >= quantas or any(abs(x - c[0]) < dist for c in self.cavernas):
                    continue
                for q in range(x - larg - 50, x + larg + 51):       # nivela a borda em cima da boca
                    if not 0 <= q < self.w:
                        continue
                    c = np.where(f[max(0, yr - 60):yr + 61, q])[0]
                    if not len(c):
                        continue
                    r0 = max(0, yr - 60) + c[-1]
                    t = np.clip((larg + 50 - abs(q - x)) / 36, 0, 1)
                    alvo = int(round(r0 + (yr - r0) * t * t * (3 - 2 * t)))
                    f[max(0, yr - 60):alvo + 1, q] = True
                    f[alvo + 1:yr + 61, q] = False
                self.cavernas.append((x, k, larg, alt, yr + H))
                n += 1
            print(f"  {self.nome}: {n} caverna(s) na parede {k} ({H * 2} px), boca de {alt * 2} px, {len(cand)} lugares")

    def _cavernas(self, rgb):
        pass

    def _abismos(self, rgb):
        m = self.abismo
        if not m.any():
            return
        lin = np.where(~m, np.arange(self.h)[:, None], -1)
        v = np.arange(self.h)[:, None] - np.maximum.accumulate(lin, axis=0)
        yi, xi = np.where(m)
        s = rocha((xi + self.x0).astype(np.float32), (yi + self.y0).astype(np.float32), self.sem + 991) + .50
        t, pid = pilares((xi + self.x0).astype(np.float32), self.sem + 5)
        vv = v[yi, xi]
        s += -.15 * t + .10 * np.exp(-vv / 5) - vv / 62.0
        rgb[yi, xi] = PAL[np.clip((np.clip(s, 0, .999) * 10).astype(int), 0, 9)]
        fundo = (vv > 34) & (s < .12)
        rgb[yi[fundo], xi[fundo]] = (15, 12, 22)
        # beira: escura ao norte, pedra clara ao sul
        d = distance_transform_edt(~m)
        b = (d > 0) & (d <= 3.2)
        rgb[b] = np.where((d[b] < 1.5)[:, None], PAL[3], PAL[7])

    def _escadas(self, rgb, a):
        for e in self.escadas:
            n = max(5, round(e["H"] / 7))
            for j in range(-0, n):
                y0 = e["yr"] + int(j * e["H"] / n)
                y1 = e["yr"] + int((j + 1) * e["H"] / n)
                cx = e["xt"] + (e["xb"] - e["xt"]) * (j + .5) / n
                x0, x1 = int(cx - e["m"]), int(cx + e["m"])
                # vão escuro talhado na rocha dos dois lados
                rgb[y0 - 3:y1 + 1, x0 - 4:x0] = PAL[1]
                rgb[y0 - 3:y1 + 1, x1 + 1:x1 + 4] = PAL[2]
                for y in range(y0, y1):
                    i = y - y0
                    c = PAL[8] if i < 1 else PAL[7] if i < 3 else PAL[5] if i < y1 - y0 - 1 else PAL[2]
                    rgb[y, x0:x1 + 1] = c * .96
                rgb[y0:y1, x0] = PAL[8]
                for q in range(x0 + 5 + (j * 7) % 9, x1, 13):
                    rgb[y0 + 2:y1 - 1, q] = PAL[4]
            a[self.mascara_escada(e)] = 1

    def _pedras_soltas(self, rgb, a, r):
        """matacões no pé das paredes"""
        lv = self.niveis()
        self.matacoes = np.zeros((self.h, self.w), bool)
        esc = np.zeros((self.h, self.w), bool)
        for e in self.escadas:
            x0, x1 = min(e["xt"], e["xb"]) - 40, max(e["xt"], e["xb"]) + 40
            esc[max(0, e["yr"] - 40):e["yr"] + e["H"] + 45, max(0, x0):x1] = True
        for c in self.cavernas:
            esc[max(0, c[4] - 30):c[4] + 30, max(0, c[0] - c[2] - 22):c[0] + c[2] + 22] = True
        for k in range(1, self.K + 1):
            wl, v, _ = self.parede(k)
            pe = wl & (v == self.H[k - 1])
            ys, xs = np.where(pe & ~esc)
            if not len(ys):
                continue
            x = 0
            ordem = np.argsort(xs)
            i = 0
            while i < len(ordem):
                y, xq = ys[ordem[i]], xs[ordem[i]]
                i += int(r.integers(5, 60))
                R = int(r.choice([3, 4, 5, 6, 8, 11], p=[.22, .22, .2, .16, .13, .07]))
                cy = y + int(r.integers(-2, 4)) - R // 3
                if cy - R < 1 or cy + R >= self.h - 1 or xq - R < 1 or xq + R >= self.w - 1:
                    continue
                if lv[min(self.h - 1, cy + R + 1), xq] not in (k - 1,):
                    continue
                self._k = k
                self._matacao(rgb, a, xq, cy, R, r)

    def _matacao(self, rgb, a, cx, cy, R, r):
        n = int(r.integers(6, 9))
        ang = np.sort(r.uniform(0, 2 * np.pi, n) * .3 + np.arange(n) * 2 * np.pi / n * .95)
        pts = np.stack([cx + np.cos(ang) * R * r.uniform(.85, 1.15, n), cy + np.sin(ang) * R * .82 * r.uniform(.85, 1.1, n)], 1)
        self.lista_matacoes.append((self._k, pts, int(r.integers(1 << 30))))
        y0, x0 = max(0, cy - R - 3), max(0, cx - R - 3)
        sub = np.zeros((2 * R + 8, 2 * R + 8), np.uint8)
        cv2.fillPoly(sub, [np.round(pts - [x0, y0]).astype(np.int32)], 1)
        d = distance_transform_edt(np.pad(sub, 1))[1:-1, 1:-1]
        ys, xs = np.where(sub)
        qx, qy = cx - R * .15, cy - R * .2
        rx, ry = xs + x0 - qx, ys + y0 - qy
        face = np.where(ry < -abs(R) * .15 + .35 * rx, 8, np.where(rx < -.1 * R + .3 * ry, 6, np.where(ry > .45 * R, 3, 4)))
        face = np.where(d[ys, xs] <= 1, 1, face)
        Y, X = np.clip(ys + y0, 0, self.h - 1), np.clip(xs + x0, 0, self.w - 1)
        # sombra no chão
        sy, sx = np.clip(Y + max(1, R // 3), 0, self.h - 1), np.clip(X + max(1, R // 3), 0, self.w - 1)
        z = a[sy, sx] == 0
        rgb[sy[z], sx[z]] = (18, 14, 28)
        a[sy[z], sx[z]] = .42
        rgb[Y, X] = PAL[face]
        a[Y, X] = 1
        if R >= 6:
            self.matacoes[Y, X] = True

    def _plantas(self, rgb, a, verde, r):
        """tufos, flores, samambaias pequenas e cipós: vida nos patamares e nas frestas"""
        lv = self.niveis()
        esc = np.zeros((self.h, self.w), bool)
        for e in self.escadas:
            esc |= self.mascara_escada(e, 6)
        ys, xs = np.where(verde & ~esc & ~self.matacoes & ~self.abismo)
        if len(ys):
            for i in r.choice(len(ys), int(len(ys) * .035), replace=False):
                y, x = ys[i], xs[i]
                if y < 5 or x < 3 or x >= self.w - 3:
                    continue
                c = np.array([[66, 128, 38], [84, 150, 44], [54, 108, 36]][r.integers(3)])
                for dx, dy in (((0, 0), (0, -1), (-1, -2), (1, -1)), ((0, 0), (1, -1), (1, -2), (-1, -1)), ((0, 0), (0, -1), (0, -2)))[r.integers(3)]:
                    if verde[y + dy, x + dx]:
                        rgb[y + dy, x + dx] = c
            for i in r.choice(len(ys), max(1, len(ys) // 900), replace=False):
                y, x = ys[i], xs[i]
                if 2 < y and 2 < x < self.w - 2:
                    c = np.array([[236, 226, 190], [242, 177, 69], [222, 196, 92]][r.integers(3)])
                    rgb[y - 1, x] = c
                    rgb[y, x - 1:x + 2] = c * .85
            for i in r.choice(len(ys), max(1, len(ys) // 2600), replace=False):
                self._moita(rgb, xs[i], ys[i], int(r.integers(4, 9)), r)
        # cipós
        for k in range(1, self.K + 1):
            wl, v, _ = self.parede(k)
            yb, xb = np.where(wl & (v == 1) & ~esc)
            if not len(yb):
                continue
            for i in r.choice(len(yb), len(yb) // 40, replace=False):
                x, y = float(xb[i]), yb[i]
                for j in range(int(r.integers(8, 16 + self.H[k - 1] // 3))):
                    x += r.normal(0, .35)
                    q = int(round(x))
                    if y + j >= self.h or not (1 <= q < self.w - 1) or not wl[y + j, q] or esc[y + j, q]:
                        break
                    rgb[y + j, q] = (34, 62, 30)
                    if j % 3 == 1:
                        rgb[y + j, q + (1 if (j // 3) % 2 else -1)] = (62, 104, 40)

    def _moita(self, rgb, cx, cy, R, r):
        for _ in range(R * 7):
            x, y = int(cx + r.normal(0, R * .5)), int(cy - abs(r.normal(0, R * .45)))
            if not (1 < x < self.w - 2 and 1 < y < self.h - 2) or self.abismo[y, x]:
                continue
            l = (cy - y) / R - (x - cx) / R * .4
            c = [(22, 46, 24), (34, 70, 30), (52, 100, 36), (78, 134, 44)][int(np.clip(l * 2 + 1.2 + r.normal(0, .5), 0, 3))]
            rgb[y, x:x + 2] = c
            rgb[y + 1, x] = (22, 46, 24)

    # ------------------------------------------------------------ saída
    def final(self):
        self.pecas = pintar_paredoes.pinta_tudo(self)
        lv = self.niveis()
        m = self.matacoes & (lv < 10)
        lv[m] = lv[m] + 10
        lv[m & (lv == 10)] = 11
        for i, e in enumerate(self.escadas):
            lv[self.mascara_escada(e)] = 20 + i
        al = self.alcance(self.niveis())
        for k in range(1, self.K + 1):
            t = self.foot[k]
            print(f"  {self.nome}: patamar {k}: {100 * (al & t).sum() / max(1, t.sum()):.0f}% alcançável")
        return lv


def meta(nome, x, y, lv, escadas):
    H, W = lv.shape
    st = []
    for e in escadas:
        dx = (e["xt"] - e["xb"]) / e["H"]
        n = (dx * dx + 1) ** .5
        st.append({"a": e["k"] - 1, "b": e["k"], "ax": round(dx / n, 4), "ay": round(-1 / n, 4)})
    nv = np.where((lv >= 1) & (lv <= 9), lv, np.where((lv >= 11) & (lv <= 19), lv - 10, 0))
    for i, s in enumerate(st):
        nv[lv == 20 + i] = s["b"]
    segs = []
    for L in range(int(nv.max())):
        d = np.diff(np.pad((nv > L).astype(np.int8), ((1, 1), (0, 0))), axis=0)
        segs.append([[int(q) for q in np.where(d[:, x])[0]] for x in range(W)])
    return {"name": nome, "x": x * 2, "y": y * 2, "s": 2, "w": W, "h": H, "stairs": st, "segs": segs}


TODAS = {}


def junta(M):
    for q, b in M.pecas.items():
        if q in TODAS:                                   # duas montanhas no mesmo bloco
            a, c = TODAS[q].astype(np.float32), b.astype(np.float32)
            k = c[..., 3:] / 255
            al = c[..., 3:] + a[..., 3:] * (1 - k)
            rgb = (c[..., :3] * k + a[..., :3] * a[..., 3:] / 255 * (1 - k)) / np.maximum(al / 255, 1e-6)
            b = np.dstack([rgb, al]).clip(0, 255).astype(np.uint8)
        TODAS[q] = b


def grava(partes, nome, x, y, lv, escadas):
    open(f"{RAIZ}/data/mtn_{nome}.bin", "wb").write(gzip.compress(lv.tobytes(), 9, mtime=0))
    partes.append(meta(nome, x, y, lv, escadas))


# ---------------------------------------------------------------- formas (em pontos: 1 = 2 px do mundo)
def lobulos(xx, yy, bolhas):
    """união suave de elipses (cx, cy, rx, ry): > 0 dentro"""
    ac = np.zeros(xx.shape, np.float32)
    for cx, cy, rx, ry in bolhas:
        q = 1 - np.sqrt(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2)
        ac += np.exp(np.clip(q, -3, 1) * 9)
    return np.log(ac + 1e-9) / 9


def relevo_borda(M, k):
    t, _ = pilares(M.xx + 0, M.sem + k * 13)
    return 9 * (1 - t * t) + 11 * ruido(M.h, M.w, 62, M.sem + 40 + k) + 4 * ruido(M.h, M.w, 14, M.sem + 60 + k, 2)


def montanha(nome, cx, cy, rx, ry, H, sem, abismos=()):
    """montanha solta, de subir até o cume"""
    Z = sum(H)
    x0, y0 = cx - rx - 40, cy - ry - Z - 10
    M = Macico(nome, x0, y0, 2 * rx + 80, 2 * ry + Z + 40, H, sem)
    r = np.random.default_rng(sem)
    P, z = [], 0
    # esporões e recortes: cada patamar herda parte dos de baixo e inventa a sua
    n = 6
    base = np.arange(n) * 6.283 / n + r.uniform(-.35, .35, n)
    forca = r.uniform(.30, .62, n)
    gar = [(cx + q * rx, larg, prof) for q, larg, prof in ((r.uniform(-.55, -.3), 30, 95), (r.uniform(.12, .42), 26, 80))]
    for k in range(1, len(H) + 1):
        z += H[k - 1]
        e = 1 - .20 * (k - 1)
        bx, by = cx + rx * .10 * np.sin(k * 2.1 + sem), cy - 22 * (k - 1)
        bol = [(bx, by - z, rx * e * .60, ry * e * .62)]
        for i in range(n):
            q = base[i] + .33 * np.sin(k * 1.7 + i)
            fo = forca[i] * (1 + .25 * np.sin(k * 2.9 + i * 2.2))
            bol.append((bx + np.cos(q) * rx * e * fo, by - z + np.sin(q) * ry * e * fo, rx * e * .37, ry * e * .40))
        L = lobulos(M.xx, M.yy, bol) * min(rx, ry) * e + relevo_borda(M, k)
        if k <= 3:                      # gargantas: a mesma fresta corta vários patamares
            for gx, larg, prof in gar:
                w2 = larg * (1 - .18 * (k - 1)) + 5 * ruido(M.h, M.w, 30, sem + 3)
                fundo = cy + ry * .62 - z - prof - 30 * (k - 1)
                dy = M.yy - fundo
                torto = gx + (dy - 60) * (.35 if gx < cx else -.28)
                L = np.where((np.abs(M.xx - torto) < w2 * np.clip(.25 + dy / 85, 0, 1.5)) & (dy > 0), -9, L)
        P.append(L > 0)
    M.fecha(P)
    return M


def cordilheira():
    """norte + leste numa peça só: x 0..4640, y -480..2304"""
    H = [72, 128, 96, 150, 110]
    M = Macico("cordilheira", 0, -480, 4640, 2784, H, SEM)
    X = M.X
    r = np.random.default_rng(SEM)
    nx = lambda e, s, o=3: ruido(4, M.w, e, SEM + s, o)[1]
    # linha do pé da cordilheira norte (chão): 300 no Bosque, sobe para passar atrás da colina da saída
    pe = 292 + 16 * nx(330, 1) + 9 * nx(90, 2)
    s = np.clip((X - 2700) / 230, 0, 1)
    s = s * s * (3 - 2 * s)
    pe = pe * (1 - s) + (8 + 8 * nx(120, 3)) * s
    # recuos (frestas largas onde o Jin entra) e esporões
    def morro(c, l, p):
        u = np.clip(1 - np.abs(X - c) / l, 0, 1)
        return p * np.clip(u * 2.6, 0, 1) ** 1.5
    rec = morro(355, 52, 62) + morro(1010, 44, 74) + morro(1650, 60, 58) + morro(2330, 46, 70)
    esp = morro(690, 95, 20) + morro(1960, 110, 16)
    P, z, d = [], 0, np.zeros(M.w, np.float32)
    # leste: espinha de lóbulos de norte a sul, com a passagem entre y 1382 e 1568
    esp_n = [(4250 + r.uniform(-45, 45), y, r.uniform(255, 315), r.uniform(125, 165)) for y in range(-250, 1240, 185)]
    esp_s = [(4250 + r.uniform(-45, 45), y, r.uniform(255, 315), r.uniform(125, 165)) for y in range(1735, 3500, 185)]
    esp_n[-1] = (4262, 1235, 270, 142)
    esp_s[0] = (4240, 1735, 262, 150)
    for k in range(1, 6):
        z += H[k - 1]
        if k > 1:
            led = 44 + 40 * nx(260, 10 + k) + 14 * nx(70, 20 + k)
            if k in (2, 3):
                led = np.maximum(led + (16 if k == 2 else 26), 8)
            d = d + np.maximum(led, 0)
        rk = rec * (1.0 if k == 1 else .75 if k == 2 else .25 if k == 3 else 0)
        linha = pe - d - z - rk + esp * (k <= 2)
        n = linha[None] - M.yy
        e = 1 - .17 * (k - 1)
        bol = []
        for q, (cx, cy, rx, ry) in enumerate(esp_n + esp_s):
            sul = q >= len(esp_n)
            if k == 5 and q % 3 == 1:
                continue
            kk = e * (1 + .10 * np.sin(q * 2.3 + k * 1.7))
            cy = cy - (62 if k > 1 and q == len(esp_n) - 1 else 0)
            bol.append((cx + 26 * np.sin(q * 1.9 + k), cy - z - (0 if sul else 8 * (k - 1)), rx * kk, ry * (.55 + .45 * kk)))
        L = lobulos(M.xx, M.yy, bol) * 170
        f = np.maximum(n, L) + relevo_borda(M, k)
        # passagem leste livre: o maciço do sul só sobe depois dela; o do norte acaba antes
        ond = 7 * ruido(M.h, M.w, 48, SEM + 300 + k)
        lado = M.xx > 3700
        recuo = 1588 + (k - 1) * 30 + (k - 1) ** 2 * 4 + ond + np.abs(M.xx - 4250) ** 2 / 2600
        meio = (M.yy > 1384 - H[0] + ond - (k - 1) * 0) & (M.yy < recuo) & lado
        f = np.where(meio, -9, f)
        P.append(f > 0)
    # a passagem leste fica livre
    M.fecha(P)
    return M


def main():
    prev = sys.argv[sys.argv.index("--previa") + 1] if "--previa" in sys.argv else None
    so = sys.argv[sys.argv.index("--so") + 1] if "--so" in sys.argv else None
    partes = []
    if so in (None, "cinza"):
        for nome, cx, cy, rx, ry, H, sem in (("cinza", 5380, 950, 560, 330, [84, 104, 92, 112], 411), ("corredor", 6720, 1530, 560, 330, [96, 84, 120, 90], 907)):
            for ten in range(40):
                M = montanha(nome, cx, cy, rx, ry, H, sem + ten)
                for k in range(1, len(H) + 1):
                    M.poe_escadas(k, 2 if k < 3 else 1, 260)
                al = M.alcance(M.niveis())
                if all((al & M.foot[k]).sum() > .45 * M.foot[k].sum() for k in range(1, len(H) + 1)):
                    break
            print(nome, "semente", sem + ten)
            M.poe_cavernas([(k, 1, None, True) for k in range(2, 5) if H[k - 1] >= 104], 150)
            lv = M.final()
            junta(M)
            grava(partes, nome, M.x0, M.y0, lv, M.escadas)
    if so in (None, "cordilheira"):
        M = cordilheira()
        for cx, cy, rx, ry in ():
            pass
        M.poe_escadas(1, 1, 300, [(4020, 4480)], linhas=(1280, 1330))
        M.poe_escadas(1, 6, 420, [(0, 3700)])
        M.poe_escadas(2, 1, 300, [(3950, 4550)])
        M.poe_escadas(2, 4, 480, [(0, 3700)])
        M.poe_escadas(3, 3, 600)
        r = np.random.default_rng(5)
        M.poe_cavernas([(2, 4, (0, 3700), True), (4, 2, (0, 3000), False)])
        # abismos no alto dos patamares largos
        lvl = M.niveis()
        n4 = ruido(M.h, M.w, 26, 88)
        postos = 0
        for _ in range(4000):
            x, y = int(r.integers(60, M.w - 60)), int(r.integers(40, M.h - 60))
            rx, ry = int(r.integers(22, 46)), int(r.integers(15, 27))
            j = lvl[y - ry - 16:y + ry + 16, x - rx - 18:x + rx + 18]
            if j.size == 0 or j[0, 0] == 0 or j[0, 0] > 5 or not (j == j[0, 0]).all():
                continue
            if M.abismo[max(0, y - 160):y + 160, max(0, x - 260):x + 260].any():
                continue
            M.abismo |= ((M.xx - M.x0 - x) / rx) ** 2 + ((M.yy - M.y0 - y) / ry) ** 2 + .35 * n4 < 1
            postos += 1
            if postos >= 9:
                break
        print("  abismos:", postos)
        lv = M.final()
        junta(M)
        for nome, x0, y0, x1, y1 in (("norte", 0, 0, 2320, 830), ("nordeste", 2320, 0, 4640, 830), ("leste", 3880, 830, 4640, 2784)):
            sub = lv[y0:y1, x0:x1].copy()
            ids = [i for i in range(len(M.escadas)) if (sub == 20 + i).any()]
            novo = sub.copy()
            for j, i in enumerate(ids):
                novo[sub == 20 + i] = 20 + j
            grava(partes, nome, M.x0 + x0, M.y0 + y0, novo, [M.escadas[i] for i in ids])
        json.dump([[e["k"], (e["xb"] + M.x0) * 2, (e["yr"] + e["H"] + M.y0) * 2, (e["xt"] + M.x0) * 2, (e["yr"] + M.y0) * 2] for e in M.escadas], open("/tmp/escadas.json", "w"))
        for e in M.escadas:
            print("  escada", e["k"], "pé", (e["xb"] + M.x0) * 2, (e["yr"] + e["H"] + M.y0) * 2, "topo", (e["xt"] + M.x0) * 2, (e["yr"] + M.y0) * 2)
    if so is None:
        pasta = f"{RAIZ}/assets/mountains"
        for a in os.listdir(pasta):
            if a.endswith(".png") and a not in {f"b_{x}_{y}.png" for x, y in TODAS}:
                os.remove(f"{pasta}/{a}")
                if os.path.exists(f"{pasta}/{a}.import"):
                    os.remove(f"{pasta}/{a}.import")
        for (x, y), b in TODAS.items():
            cv2.imwrite(f"{pasta}/b_{x}_{y}.png", cv2.cvtColor(b, cv2.COLOR_RGBA2BGRA))
        json.dump(sorted(TODAS), open(f"{RAIZ}/data/mtn_blocos.json", "w"), separators=(",", ":"))
        print(len(TODAS), "blocos de arte")
        json.dump(partes, open(f"{RAIZ}/data/mountains.json", "w"), separators=(",", ":"))
        print("total", sum(p["w"] * p["h"] for p in partes) // 1000, "mil pontos")


import pintar_paredoes  # noqa: E402

if __name__ == "__main__":
    sys.modules["gerar_paredoes"].main() if "gerar_paredoes" in sys.modules else main()
