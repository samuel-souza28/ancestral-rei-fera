#!/usr/bin/env python3
"""Pico da Torre Ancestral: esculpido e pintado com o mesmo sistema dos paredões (gerar_paredoes.py + pintar_paredoes.py),
mais neve nos patamares altos e o pé da montanha sumindo no mar de nuvens. Região própria, longe do Bosque: canto em (OX, 0).

Três patamares: 1 verde (chegada, porta branca, jardim), 2 pedra e grama, 3 neve (a Torre e o mirante a oeste/noroeste).
Uso: python3 tools/gerar_torre.py [--rapido]     (rapido: só a planta, sem pintura)
"""
import gzip, json, os, sys
import cv2
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_paredoes as G  # noqa: E402
import pintar_paredoes as T  # noqa: E402

RAIZ = G.RAIZ
OX = 51200
W, H = 2048, 2048                      # em pontos (1 = 2 px)
ALT = [170, 112, 96]
SEM = 5407
ARTE = json.load(open(f"{RAIZ}/data/torre_arte.json"))
TX, TB = 2560, 2090                    # centro e pé da Torre (px, na região)


class Pico(G.Macico):
    def alcance(self, lv):
        """aqui o Jin chega pelo patamar 1 (porta branca), não pelo chão"""
        g = np.where((lv >= 1) & (lv <= 9), lv, 255).astype(np.uint8)
        labs = {k: G.label(cv2.erode((g == k).astype(np.uint8), np.ones((3, 7), np.uint8)))[0] for k in range(1, self.K + 1)}
        cont = np.bincount(labs[1].ravel())
        cont[0] = 0
        cam = labs[1] == cont.argmax()
        for e in sorted(self.escadas, key=lambda e: e["k"]):
            i = labs[e["k"]][e["yr"] - 7, e["xt"]]
            if cam[e["yr"] + e["H"] + 5, e["xb"]] and i:
                cam |= labs[e["k"]] == i
        return cam


def planta():
    M = Pico("torre", 0, 0, W, H, ALT, SEM)
    x, y = M.xx, M.yy
    def forma(b, esc, k):
        return G.lobulos(x, y, b) * esc + G.relevo_borda(M, k) * .8 > 0
    # patamar 3: adro da Torre e o mirante que avança para o oeste e o noroeste
    p3 = forma([(1280, 1010, 335, 210), (1130, 1090, 190, 110), (1450, 1060, 210, 130), (960, 985, 190, 88), (760, 935, 170, 78), (610, 880, 118, 68)], 150, 3)
    p2 = forma([(1290, 1140, 400, 268), (1120, 1270, 300, 130), (1500, 1220, 240, 150), (900, 1140, 250, 120), (700, 1050, 215, 108), (590, 990, 140, 88)], 170, 2)
    p1 = forma([(1290, 1330, 460, 340), (1000, 1500, 420, 175), (1480, 1490, 330, 170), (820, 1360, 300, 200), (650, 1230, 230, 170), (570, 1140, 160, 110)], 190, 1)
    p2 |= G.sobe(p3[::-1], ALT[2] + 7)[::-1]
    p1 |= G.sobe(p2[::-1], ALT[1] + 9)[::-1]
    for i, p in enumerate((p1, p2, p3)):                    # sem furinhos nem riscos finos na borda
        q = cv2.morphologyEx(p.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15)))
        cs, _ = cv2.findContours(q, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        q[:] = 0
        cv2.drawContours(q, [max(cs, key=cv2.contourArea)], -1, 1, -1)
        p[:] = q > 0
    # atrás da Torre o adro acaba logo: dali para o norte é céu
    M.fecha([p1, p2, p3])
    M.poe_escadas(2, 1, 300, [(880, 1130)])
    M.poe_escadas(3, 1, 300, [(1180, 1520)])
    return M


# ---------------------------------------------------------------- neve
NEVE = {0.0: 0.0, 0.25: .34, 0.5: 1.0}
CN = np.array([[150, 164, 196], [182, 196, 222], [212, 224, 240], [236, 243, 250]], np.float32)
_bloco = T.bloco


def cor_neve(s):
    p = np.clip(s, 0, .999) * 3
    i = np.floor(p).astype(int)
    f = T.liso(.3, .7, p - i)[..., None]
    return CN[i] + (CN[np.minimum(i + 1, 3)] - CN[i]) * f


def bloco(J, pts, tom, sem, topo=.36, alto=0., musgo=0., corte=None, contorno=True):
    q0 = NEVE.get(round(alto, 2), 0)
    _bloco(J, pts, tom, sem, topo, alto, 0 if q0 >= 1 else musgo, corte, contorno)
    r = np.random.default_rng(sem + 9)
    if q0 <= 0 or r.random() > q0 * .92:
        return
    q = J.recorte(pts)                                     # capa de neve em cima da pedra, com a beira derretida
    if q is None:
        return
    sj, sc, m, (bx, by) = q
    hh, ww = m.shape
    yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
    ys = np.where(m > .5, yy, 1e6).min(0)
    alt = np.ptp(pts[:, 1])
    on = r.uniform(0, 6)
    cap = alt * topo * r.uniform(.55, 1.0) + 2.2 * np.sin(xx * .33 + on) + 1.4 * np.sin(xx * .71 + on * 2)
    v = (yy - ys[None]) / np.maximum(3, cap)
    c = cor_neve(1.02 - .75 * T.liso(.45, 1.0, v) - .10 * (xx - ww / 2) / ww)
    w = m * (1 - T.liso(.88, 1.06, v)) * T.liso(.2, 1.8, yy - ys[None])
    if corte is not None:
        w[sc] *= corte[sj]
    J.mistura(sj, w[sc], c[sc], False)


class PintorPico(T.Pintor):
    def _topo(self, J, f, k, alto, n1, n2, n3, xx, yy):
        rel = super()._topo(J, f, k, alto, n1 - (.8 if k == 3 else 0), n2, n3, xx, yy)
        q = NEVE.get(round(alto, 2), 0)
        if q <= 0 or not f.any():
            return rel
        d = cv2.distanceTransform(np.pad(f, 1, mode="edge").astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1] / 2
        X, Y = xx / 2, yy / 2
        # caminho limpo da escada até a Torre
        e = self.M.escadas[-1]
        t = np.clip((Y - TB / 2) / (e["yr"] - TB / 2), 0, 1)
        cx = TX / 2 + (e["xt"] - TX / 2) * t * t * (3 - 2 * t) + 7 * np.sin(Y * .06)
        cam = np.clip((1 - np.abs(X - cx) / 58) * 1.6, 0, 1) * (Y > TB / 2 - 30)
        campo = n1 * .8 + n2 * .55 + .18 * n3 + (-.42 if k == 2 else .52) - (1.3 * cam if k == 3 else 0)
        s = T.liso(-.05, .06, campo) * T.liso(3.5, 5.5, d + n3)
        gx = cv2.GaussianBlur(np.roll(campo, -4, 1) - np.roll(campo, 4, 1) + .8 * (np.roll(campo, -4, 0) - np.roll(campo, 4, 0)), (0, 0), 1.5)
        gx = cv2.GaussianBlur(gx, (0, 0), 5)
        lum = .80 + .85 * gx + .12 * n2 - .32 * (1 - T.liso(.0, .16, campo))
        c = cor_neve(lum + .02 * n3)
        w = (s * f)[..., None]
        J.rgb = J.rgb * (1 - w) + c * w
        return rel & (s < .25)

    def _parede(self, J, wl, v, HH, k, alto, *a):
        super()._parede(J, wl, v, HH, k, alto, *a)
        q = NEVE.get(round(alto, 2), 0)
        if q <= 0 or not wl.any():
            return
        n1, n2, n3 = a[0], a[1], a[2]
        # neve presa nas quinas: onde a pedra clareia de cima para baixo
        lum = J.rgb.mean(2)
        cima = lum - np.roll(lum, 5, 0)
        w = T.liso(16, 30, cima) * T.liso(.0, .5, n1 * .5 + n2 * .6 + .15 + (.1 if k == 3 else -.35)) * (1 - T.liso(.3, 1.0, v / HH)) * wl * .85 * q
        w = cv2.GaussianBlur(w.astype(np.float32), (0, 0), .8)[..., None]
        J.rgb = J.rgb * (1 - w) + CN[2] * w


def nuvem_no_pe(P, im, x0, y0):
    """a parede de baixo some no mar de nuvens"""
    h, w = im.shape[:2]
    J = T.Janela(x0, y0 - 420, w, h + 420)
    f = P.up(P.suave[1], J) > .5
    col = np.arange(J.h)[:, None]
    v = (col - np.maximum.accumulate(np.where(f, col, -10 ** 6), axis=0))[420:]
    f = f[420:]
    n = (P.up(P.n1, J) * .5 + P.up(P.n2, J) * .3)[420:]
    q = v / (ALT[0] * 2.) + n * .55
    baixo = ~f & (v < 10 ** 5)
    ar = T.liso(.10, .75, q) * baixo
    solta = (im[..., 3] < 118) & (im[..., :3].max(2) < 36)          # sombra que cairia no vazio
    im = im.astype(np.float32)
    im[..., 3][solta] = 0
    im[..., :3] += (np.array([176, 192, 222]) - im[..., :3]) * (ar * .62)[..., None]
    im[..., 3] *= 1 - T.liso(.80, 1.10, q) * baixo
    return im.clip(0, 255).astype(np.uint8)


def sombra_e_nivel(M, lv, blocos):
    """Torre no adro: sombra de contato pintada no chão e a base sólida no mapa de níveis"""
    t = cv2.imread(f"{RAIZ}/assets/torre/torre.png", cv2.IMREAD_UNCHANGED)
    th, tw = t.shape[:2]
    x0, y0 = int(round(TX - ARTE["cx"])), int(round(TB - ARTE["base"]))
    m = np.zeros((H * 2, W * 2), np.uint8)
    m[y0:y0 + th, x0:x0 + tw] = t[..., 3]
    m[:int(y0 + ARTE["porta"][1])] = 0
    base = m[:int(TB + 60)].copy()
    som = np.zeros((H * 2, W * 2), np.float32)
    for i in range(2, 60, 4):                                       # luz do noroeste, como nas paredes
        som[int(i * .42):, i:] = np.maximum(som[int(i * .42):, i:], (m[:H * 2 - int(i * .42), :W * 2 - i] > 128) * (1 - i / 90.))
    som = cv2.GaussianBlur(cv2.dilate(som, np.ones((9, 9))), (0, 0), 6) * .55
    for (bx, by), b in blocos.items():
        lx, ly = bx - OX, by
        if 0 <= lx < W * 2 and 0 <= ly < H * 2:
            s = som[ly:ly + 512, lx:lx + 512]
            if s.max() > .01:
                b[..., :3] = (b[..., :3] * (1 - s[..., None] * np.array([.80, .74, .56]))).astype(np.uint8)
    # sólido: a silhueta da base, menos os degraus e a soleira; e tudo o que fica atrás dela
    sol = cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA) > 100
    sx, sy, e = TX / 2, (TB - ARTE["base"] + ARTE["soleira"]) / 2, .73 / 2
    yy, xx = np.mgrid[0:H, 0:W]
    deg = (np.abs(xx - sx) < np.where(yy < sy + 12, 80 * e, 118 * e)) & (yy >= sy - 2)
    sol &= ~deg
    larg = 580 * e + 40
    sol |= (yy < sy + 6) & (np.abs(xx - sx) < larg) & (yy > sy - 260)
    lv[sol & (lv >= 1) & (lv <= 9)] = 13
    return lv


def bancos_no_pe(M, blocos):
    """nuvens densas agarradas ao pé e aos lados da montanha: tapam o fim da parede e o fundo que aparecia por trás"""
    import fundo_torre as F
    f = M.foot[1]
    pw, v, _ = M.parede(1)
    corpo = np.zeros_like(f)
    for k in range(1, M.K + 1):
        corpo |= M.foot[k] | M.parede(k)[0]
    F.L = W * 2
    h, w = H * 2, W * 2
    r = np.random.default_rng(91)
    cor = np.tile(F.PAL[2], (h, w, 1)).astype(np.float32)
    a = np.zeros((h, w), np.float32)
    # contorno de baixo e dos lados: pontos do corpo com vazio ao lado ou embaixo
    pe, lado = [], []
    for x in range(6, W - 6, 6):
        c = np.where(corpo[:, x])[0]
        if len(c):
            pe.append((x * 2., c[-1] * 2.))
    ex = np.where(corpo.any(1))[0]
    for y in range(ex[0], ex[-1], 14):
        c = np.where(corpo[y])[0]
        for x, d in ((c[0], -1), (c[-1], 1)):
            topo = np.where(f[:, x])[0]                       # quanto já desceu desde a borda do patamar verde
            desc = (y - topo[-1]) * 2 if len(topo) else 200
            if desc > 60:
                lado.append((x * 2., y * 2., d, desc))
    pe = np.array(pe)
    # corpo de névoa: cheio na linha do pé, some para cima e para baixo
    yy = np.arange(h, dtype=np.float32)[:, None]
    lin = np.interp(np.arange(w), pe[:, 0], pe[:, 1])
    lin = cv2.GaussianBlur(lin[None].astype(np.float32), (0, 0), 40)[0]
    dentro = F.liso(pe[0, 0] - 150, pe[0, 0] + 30, np.arange(w)) * (1 - F.liso(pe[-1, 0] - 30, pe[-1, 0] + 150, np.arange(w)))
    a[:] = F.liso(-150, -60, yy - lin[None]) * (1 - F.liso(70, 330, yy - lin[None])) * dentro[None]
    montes = []
    for prof, passo, esc in ((-150, 120, .62), (-70, 135, .85), (30, 165, 1.15)):         # de trás para a frente
        x = pe[0, 0] - 60
        while x < pe[-1, 0] + 60:
            montes.append((np.interp(x, np.arange(w), lin) + prof + r.uniform(-34, 34), x, esc * r.uniform(.8, 1.25)))
            x += passo * r.uniform(.7, 1.2)
    for x, y, d, desc in lado:
        if r.random() < .85:
            montes.append((y + 20, x + d * r.uniform(-8, 46), min(1.0, .24 + desc / 420.) * r.uniform(.8, 1.15)))
    for ty, cx, e in sorted(montes):
        raio, lx, ly = 50 * e, 135 * e, 92 * e
        g = []
        for _ in range(34):
            u = r.uniform(-1, 1)
            alto = np.sqrt(max(0, 1 - u * u)) * r.uniform(.05, 1)
            R = raio * r.uniform(.38, .82) * (1.12 - .45 * abs(u))
            g.append((ty + ly * (1 - alto) - ly * .4 + R * .6, cx + u * lx, R, .47 + .27 * (alto - .55) - .11 * u + r.normal(0, .02)))
        for cy, x0, R, b in sorted(g):
            if R + 4 < x0 < w - R - 4:
                F.tufo(cor, a, x0, cy, R, b, r)
    # embaixo de cada banco a nuvem se desfaz no mar de nuvens
    a *= 1 - F.liso(60, 330, yy - lin[None] + 40 * cv2.resize(M_n(M), (w, h)))
    a[:, :4] = a[:, -4:] = 0
    # o patamar verde e a borda dele ficam livres
    livre = cv2.dilate(cv2.resize((f | (pw & (v < 34))).astype(np.uint8), (w, h), interpolation=cv2.INTER_NEAREST), np.ones((9, 9), np.uint8)).astype(np.float32)
    a *= 1 - cv2.GaussianBlur(livre, (0, 0), 14)
    n = 0
    for by in range(0, h, 512):
        for bx in range(0, w, 512):
            c, q = cor[by:by + 512, bx:bx + 512], a[by:by + 512, bx:bx + 512, None]
            if q.max() < .02:
                continue
            b = blocos.get((bx + OX, by), np.zeros((512, 512, 4), np.uint8)).astype(np.float32)
            ab = b[..., 3:] / 255
            al = q + ab * (1 - q)
            rgb = (c * q + b[..., :3] * ab * (1 - q)) / np.maximum(al, 1e-4)
            blocos[(bx + OX, by)] = np.dstack([rgb, al * 255]).clip(0, 255).round().astype(np.uint8)
            n += 1
    print(n, "blocos com nuvem")


def M_n(M):
    return G.ruido(M.h, M.w, 70, SEM + 808)


def main():
    M = planta()
    rapido = "--rapido" in sys.argv
    for e in M.escadas:
        print("escada", e["k"], "topo", e["xt"] * 2, e["yr"] * 2, "pé", e["xb"] * 2, (e["yr"] + e["H"]) * 2)
    if rapido:
        lv = M.niveis()
        al = M.alcance(lv)
        C = np.array([[60, 40, 30], [60, 140, 60], [90, 150, 110], [230, 230, 230]], np.uint8)
        im = np.where((lv > 10)[..., None], np.array([90, 90, 100], np.uint8), C[np.minimum(lv, 3)])
        im[~al & (lv < 10) & (lv > 0)] //= 2
        for e in M.escadas:
            im[M.mascara_escada(e)] = (0, 160, 255)
        t = cv2.imread(f"{RAIZ}/assets/torre/torre.png", cv2.IMREAD_UNCHANGED)
        t = cv2.resize(t, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
        x0, y0 = int(TX / 2 - ARTE["cx"] / 2), int(TB / 2 - ARTE["base"] / 2)
        s = im[y0:y0 + t.shape[0], x0:x0 + t.shape[1]]
        a = t[..., 3:] / 255.
        s[:] = s * (1 - a) + t[..., :3] * a
        cv2.imwrite("/home/claude/torre/planta.png", cv2.resize(im, None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA))
        return
    T.bloco = bloco
    G.pintar_paredoes = T
    P = {}

    class Pp(PintorPico):
        def __init__(self, M):
            super().__init__(M)
            M.lista_matacoes = [q for q in M.lista_matacoes if q[0] > 1]
            P["p"] = self

        def janela(self, x0, y0, w, h):
            return nuvem_no_pe(self, super().janela(x0, y0, w, h), x0, y0)
    T.Pintor = Pp
    lv = M.final()
    blocos = {(x + OX, y): b for (x, y), b in M.pecas.items()}
    m = G.meta("torre", 0, 0, lv, M.escadas)
    m["x"] = OX
    lv = sombra_e_nivel(M, lv, blocos)
    bancos_no_pe(M, blocos)
    open(f"{RAIZ}/data/mtn_torre.bin", "wb").write(gzip.compress(lv.tobytes(), 9, mtime=0))
    json.dump([m], open(f"{RAIZ}/data/torre_montanha.json", "w"), separators=(",", ":"))
    pasta = f"{RAIZ}/assets/mountains"
    for a in os.listdir(pasta):
        if a.startswith("b_5") and len(a.split("_")[1]) == 5:
            os.remove(f"{pasta}/{a}")
    n = []
    for (x, y), b in sorted(blocos.items()):
        if b[..., 3].max() > 3:
            cv2.imwrite(f"{pasta}/b_{x}_{y}.png", cv2.cvtColor(b, cv2.COLOR_RGBA2BGRA))
            n.append([x, y])
    json.dump(n, open(f"{RAIZ}/data/torre_blocos.json", "w"), separators=(",", ":"))
    print(len(n), "blocos")


if __name__ == "__main__":
    main()
