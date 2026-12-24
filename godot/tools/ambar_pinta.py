"""Luvas e Ombreira de Âmbar pintadas por cima do que o Jin já veste: a forma, a perspectiva e a luz são as do próprio desenho.
O metal, o couro e os dedos viram pedra pela luz de cada ponto; depois a peça cresce um pouco e ganha placa, pontas e veios de âmbar."""
import cv2, numpy as np
import ambar_pose as A
K = 4
RAMPA = np.float32([[20, 13, 11], [54, 41, 34], [98, 79, 64], [146, 123, 99], [194, 171, 138], [238, 222, 188]])
RAMPA_E = np.float32([[18, 12, 11], [44, 32, 27], [78, 60, 49], [114, 92, 74], [152, 128, 103], [196, 172, 140]])          # placas da mão, mais escuras
def tom(l, r): k = np.clip(l, 0, .999) * 5; i = k.astype(int); f = (k - i)[..., None]; return r[i] * (1 - f) + r[np.minimum(i + 1, 5)] * f
def faixa(l, m, a, b, p=(6, 97)):
    """estica a luz do pedaço m para [a, b], guardando o desenho das sombras"""
    if m.sum() < 8: return l
    x, y = np.percentile(l[m], p); return a + (l - x) / max(y - x, .12) * (b - a)
def janela(M, q, f=12):
    H, W = M.shape; ys, xs = np.nonzero(M); return max(xs.min() - f, 0), max(ys.min() - f, 0), min(xs.max() + f + 1, W), min(ys.max() + f + 1, H)
def grade(x0, y0, x1, y1):
    gy, gx = np.mgrid[0:(y1 - y0) * K, 0:(x1 - x0) * K].astype(np.float32); return (gx + .5) / K + x0 - .5, (gy + .5) / K + y0 - .5
def puxa(q, M, mx, my):
    m = M.astype(np.float32); z = cv2.remap(np.dstack([q[..., :3].astype(np.float32) * m[..., None], m]), mx.astype(np.float32), my.astype(np.float32), cv2.INTER_LINEAR); al = np.clip((z[..., 3] - .30) / .4, 0, 1)
    return z[..., :3] / np.maximum(z[..., 3:], .05), al
_r = np.random.RandomState(7); _g = cv2.resize(np.float32(_r.rand(32, 32)), (256, 256), interpolation=cv2.INTER_CUBIC); _f = cv2.GaussianBlur(np.float32(_r.rand(256, 256)), (0, 0), 1.6)
GRAO = (_g - _g.mean()) / _g.std() * .55 + (_f - _f.mean()) / _f.std() * .45
def grao(s, t, passo):
    """textura da rocha presa na peça (e não na tela): anda junto com o braço"""
    return cv2.remap(GRAO, np.float32((s / passo * 8 + 90) % 255), np.float32((t / passo * 8 + 40) % 255), cv2.INTER_LINEAR)
def lascas(o, px, py, pts, G):
    """lascas da pedra: um talho escuro com a quina de baixo clara"""
    for (x, y), ang, tam in pts:
        c, n = np.cos(ang), np.sin(ang); a = (px - x) * c + (py - y) * n; b = -(px - x) * n + (py - y) * c; q = np.clip(1 - np.abs(a) / (tam * G), 0, 1); e = np.clip(1 - np.abs(b) / (.62 * G * q + .01), 0, 1) * (q > 0); l = np.clip(1 - np.abs(b - 1.05 * G) / (.6 * G * q + .01), 0, 1) * (q > 0)
        o = o * (1 - .70 * e[..., None]) + RAMPA[0] * .70 * e[..., None]; o = o + 46 * l[..., None]
    return o
def nitida(l, m, f=.75):
    """realça o desenho original: os sulcos ficam mais fundos e as quinas mais vivas"""
    w = np.float32(m); b = cv2.GaussianBlur(np.float32(l) * w, (0, 0), 1.5 * K) / np.maximum(cv2.GaussianBlur(w, (0, 0), 1.5 * K), .05); return l + (l - b) * f * w
def risca(o, veio, forte=1., nos=None):
    """veio: distância (px da folha) até a rachadura. A pedra em volta recebe a luz; depois fenda escura, brasa e miolo claro, mais forte nos nós"""
    h = np.exp(-np.maximum(veio - 1., 0) / 1.9)[..., None] * .40 * forte; lum = (o @ np.float32([.3, .59, .11]))[..., None] / 255; o = o * (1 - h) + (np.float32([255, 138, 34]) * (.30 + .85 * lum)) * h
    veio = veio - (0 if nos is None else .55 * np.exp(-nos / 1.6)); f = np.clip((1.9 - veio) / .6, 0, 1)[..., None]; b = np.clip((1.22 - veio) / .5, 0, 1)[..., None]; c = np.clip((.60 - veio) / .42, 0, 1)[..., None]
    o = o * (1 - .72 * f * forte) + np.float32([38, 15, 7]) * .72 * f * forte; o = o * (1 - b * forte) + np.float32([232, 108, 16]) * b * forte; o = o * (1 - c * forte) + np.float32([255, 206, 92]) * c * forte
    if nos is not None: n = np.clip((1.0 - nos) / .6, 0, 1)[..., None]; o = o * (1 - n) + np.float32([255, 244, 190]) * n
    return o
def rebite(o, X, Y, x, y, raio):
    d = np.hypot(X - x, Y - y); a = np.clip((raio + .9 - d) / .5, 0, 1)[..., None]; o = o * (1 - a) + RAMPA[0] * a; z = np.clip(.62 - ((X - x) + (Y - y)) / raio * .30, .2, .99); a = np.clip((raio - d) / .4, 0, 1)[..., None]; return o * (1 - a) + tom(z, RAMPA) * a
def linha(px, py, pts):
    d = np.full(px.shape, 99., np.float32)
    for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
        vx, vy = bx - ax, by - ay; t = np.clip(((px - ax) * vx + (py - ay) * vy) / max(vx * vx + vy * vy, 1e-3), 0, 1); d = np.minimum(d, np.hypot(px - ax - t * vx, py - ay - t * vy))
    return d
def fecha(o, al, H, W, x0, y0, x1, y1):
    borda = cv2.dilate(np.float32(al), A.EL(2 * K - 1)); a2 = np.maximum(al, borda * .95); o = np.where((al > .5)[..., None], o, RAMPA[0]); q4 = np.dstack([np.clip(o, 0, 255) * a2[..., None], a2 * 255]).astype(np.float32)
    z = np.zeros((H, W, 4), np.float32); z[y0:y1, x0:x1] = cv2.resize(q4, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA); return z
def ponta(px, py, base, d, larg, alto):
    """espinho de pedra: base (meio), direção d; devolve máscara e lado da luz"""
    s = (px - base[0]) * d[0] + (py - base[1]) * d[1]; t = -(px - base[0]) * d[1] + (py - base[1]) * d[0]; m = (s > -2) & (s < alto) & (np.abs(t) < larg * (1 - np.clip(s / alto, 0, 1) ** 1.15)); return m, t
def luva(q, M, c, u, G, pulso, maoM, costas, so_mao=False, espinho=True):
    H, W = M.shape; x0, y0, x1, y1 = janela(M, q); X, Y = grade(x0, y0, x1, y1); u = np.float32(u); n = np.float32([-u[1], u[0]]); s = (X - c[0]) * u[0] + (Y - c[1]) * u[1]; t = (X - c[0]) * n[0] + (Y - c[1]) * n[1]
    abre = 1.13 + .13 * np.clip(-s / (12 * G), 0, 1); s0, t0 = (s / 1.07, t / abre) if not so_mao else (s / 1.10, t / 1.10)
    cor, al = puxa(q, M, c[0] + s0 * u[0] + t0 * n[0], c[1] + s0 * u[1] + t0 * n[1]); dentro = al > .5
    if dentro.sum() < 40: return np.zeros((H, W, 4), np.float32)
    mao = cv2.remap(np.float32(maoM & M), np.float32(c[0] + s0 * u[0] + t0 * n[0]), np.float32(c[1] + s0 * u[1] + t0 * n[1]), cv2.INTER_LINEAR) > .5
    l = cor @ np.float32([.3, .59, .11]) / 255; rb = cor[..., 0] - cor[..., 2]; pele = mao & (cor[..., 0] > 118) & (rb > 40); couro = mao & ~pele & dentro; metal = dentro & ~mao; cheio = l > .16; lz = l.copy()
    lz = np.where(metal, np.where(cheio, faixa(nitida(l, metal), metal & cheio, .20, .98), l * .9), lz); lz = np.where(pele, faixa(nitida(l, pele, .5), pele, .36, .88, (4, 95)), lz); lz = np.where(couro, np.where(l > .09, faixa(nitida(l, couro, .9), couro & (l > .09), .30, .74, (6, 97)), l), lz)
    # por dentro da peça nada fica preto: só o contorno e os sulcos
    fundo = cv2.distanceTransform(np.uint8(dentro), cv2.DIST_L2, 5) / K; piso = np.clip((fundo - 1.6) / 1.6, 0, 1); lz = np.maximum(lz, piso * np.where(mao, .25 + .55 * np.clip(l, 0, .3), .20))
    gr = grao(s, t, 9 * G); lz = lz + np.where(cheio, gr * np.where(metal, .030, .016), 0)
    o = np.where((metal | pele)[..., None], tom(np.clip(lz, .02, .99), RAMPA), tom(np.clip(lz, .02, .99), RAMPA_E))
    if metal.sum() > 60 * K and not so_mao:
        sm, tm = s[metal], t[metal]; a, b = np.percentile(sm, 3), np.percentile(sm, 97); meio, meia = (np.percentile(tm, 97) + np.percentile(tm, 3)) / 2, max((np.percentile(tm, 97) - np.percentile(tm, 3)) / 2, 3)
        P = lambda ss, tt: (meio + tt * meia, a + (b - a) * ss); px, py = t, s; T = np.clip((t - meio) / meia, -1.2, 1.2); lig = metal & cheio; g = b - a
        # friso talhado perto da boca e outro perto do pulso, dando a volta no braço
        for ss in ((.13, .90) if g > 13 * G else ()):
            cr = s - (a + g * ss) - 1.5 * G * (1 - T * T) + .7 * G; e = np.clip(1 - np.abs(cr) / (.70 * G), 0, 1) * lig; q_ = np.clip(1 - np.abs(cr - 1.25 * G) / (.7 * G), 0, 1) * lig; o = o * (1 - .62 * e[..., None]) + RAMPA[0] * .62 * e[..., None]; o = o + 38 * q_[..., None]
        if g > 12 * G: o = np.where(lig[..., None], lascas(o, px, py, [(P(.30, -.62), .5, 1.9), (P(.68, .58), -.4, 2.1), (P(.80, -.34), .3, 1.6)], G), o)
        cam = [[P(-.02, .30), P(.16, .02), P(.34, .22), P(.52, -.12), P(.72, .10), P(1.0, -.10)], [P(.34, .22), P(.42, .48), P(.40, .80)], [P(.52, -.12), P(.58, -.44), P(.70, -.72)], [P(.72, .10), P(.84, .42)]]
        v = np.minimum.reduce([linha(px, py, c_) + (.32 if k_ else 0) for k_, c_ in enumerate(cam)]); nos = np.minimum.reduce([np.hypot(px - p[0], py - p[1]) for p in (cam[0][2], cam[0][3], cam[0][4])]); o = np.where(lig[..., None], risca(o, v / max(G, 1), 1., nos / G), o)
        for lado in (-1, 1) if espinho else ():
            m, tt = ponta(t, s, (meio + lado * meia * .72, a + 3.4 * G), np.float32([lado * .55, -.84]), 2.9 * G, 6.2 * G); novo = m & ~dentro; o[novo] = tom(np.where(tt * lado > 0, .42, .84), RAMPA)[novo]; al = np.maximum(al, np.float32(m))
    # brasa no dorso
    if costas and couro.sum() > 60 * K * K / 4:
        so, to = np.median(s[couro]), np.median(t[couro]); pt = [(to - 1.8 * G, so - 4.4 * G), (to + .5 * G, so - 1.9 * G), (to - .5 * G, so + .8 * G)]; v = np.minimum(linha(t, s, pt), linha(t, s, [pt[1], (to + 3.0 * G, so - .6 * G)]) + .3); o = np.where((couro & (l > .09))[..., None], risca(o, v / G + .1, 1., np.hypot(t - pt[1][0], s - pt[1][1]) / G), o)
    return fecha(o, al, H, W, x0, y0, x1, y1)
def ombreira(q, m, G, desce, fora_, cheia=True, brasa=True):
    """m: a ombreira prateada do Jin (cúpula e aro)"""
    H, W = m.shape; M = cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, A.EL(5)) > 0
    if cheia:                                                                             # solta a gola, que encosta na ombreira
        k = A.EL(int(np.clip(.62 * np.sqrt(M.sum()), 11 * G, 21 * G)) | 1); nuc = A.comps(cv2.morphologyEx(np.uint8(M), cv2.MORPH_OPEN, k), 40)
        if nuc: M = M & (cv2.dilate(np.uint8(max(nuc, key=lambda c: c["a"])["m"]), A.EL(5)) > 0)
    ys, xs = np.nonzero(M); c = np.float32([(xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2]); rx, ry = (xs.max() - xs.min()) / 2 + .5, (ys.max() - ys.min()) / 2 + .5
    x0, y0, x1, y1 = janela(M, q, 18); X, Y = grade(x0, y0, x1, y1); esc = 1.20 if cheia else 1.04; d = np.float32(desce)
    def cam(cx, cy, e, claro, escuro):
        cor, al = puxa(q, M, c[0] + (X - cx) / e, c[1] + (Y - cy) / e); dentro = al > .5; l = cor @ np.float32([.3, .59, .11]) / 255; ch = l > .18; lz = np.where(ch, faixa(nitida(l, dentro, .9), dentro & ch, escuro, claro) + grao(X - cx, Y - cy, 11 * G) * .042, l * .8); return tom(np.clip(lz, .02, .99), RAMPA), al, dentro, ch
    cima = c - d * (1.6 * G if cheia else 0); o, al, dentro, ch = cam(cima[0], cima[1], esc, .98, .24)
    if not cheia and not brasa: return fecha(o, al, H, W, x0, y0, x1, y1)
    if not cheia:
        v = linha(X, Y, [(c[0] - rx * .1, c[1] - ry * .8), (c[0] + rx * .3, c[1] - ry * .1), (c[0] - rx * .1, c[1] + ry * .6)]); o = np.where((dentro & ch)[..., None], risca(o, v + .1), o); return fecha(o, al, H, W, x0, y0, x1, y1)
    # placa de baixo: a mesma peça, menor e na sombra da de cima, na direção do cotovelo
    b = c + d * 6.2 * G; o2, al2, d2, ch2 = cam(b[0], b[1], esc * .93, .78, .20); so = cv2.GaussianBlur(np.float32(cv2.warpAffine(al, np.float32([[1, 0, d[0] * 2.4 * K * G], [0, 1, d[1] * 2.4 * K * G]]), (al.shape[1], al.shape[0]))), (0, 0), 1.0 * K); o2 = o2 * (1 - .50 * so[..., None])
    sep = cv2.dilate(np.float32(al), A.EL(2 * K + 1)); o2 = np.where((sep > .5)[..., None], RAMPA[0], o2)
    E, Fy = (X - cima[0]) / (rx * esc), (Y - cima[1]) / (ry * esc); r = np.hypot(E, Fy); rr = min(rx, ry) * esc / 14.; P = lambda ex, ey: (cima[0] + ex * rx * esc, cima[1] + ey * ry * esc); f = fora_
    # friso: a cúpula em duas lascas de pedra
    y_ = d[0] * E + d[1] * Fy; x_ = -d[1] * E + d[0] * Fy; cr = y_ - (.10 - .42 * x_ * x_) * 1.; w = 1 / (ry * esc); fr = np.clip(1 - np.abs(cr) / (.85 * w), 0, 1) * (r < .86); br = np.clip(1 - np.abs(cr - 1.7 * w) / (.9 * w), 0, 1) * (r < .84); o = o * (1 - .72 * fr[..., None]) + RAMPA[0] * .72 * fr[..., None]; o = o + 34 * br[..., None]
    o = np.where((dentro & ch)[..., None], lascas(o, X, Y, [(P(-.48 * f, -.38), .7, 2.3), (P(.42 * f, -.30), -.5, 2.0), (P(-.30 * f, .52), .2, 1.8), (P(.46 * f, .50), -.3, 2.2)], G), o)
    v = linha(X, Y, [P(-.12 * f, -.92), P(.10 * f, -.55), P(-.10 * f, -.22), P(.16 * f, .12), P(.02 * f, .48), P(.16 * f, .90)]); v = np.minimum(v, linha(X, Y, [P(-.10 * f, -.22), P(-.44 * f, -.02), P(-.60 * f, .30)]) + .3); v = np.minimum(v, linha(X, Y, [P(.16 * f, .12), P(.50 * f, .02), P(.72 * f, .28)]) + .3); v = np.minimum(v, linha(X, Y, [P(.10 * f, -.55), P(.34 * f, -.50), P(.44 * f, -.66)]) + .4); nos = np.minimum.reduce([np.hypot(X - p[0], Y - p[1]) for p in (P(.10 * f, -.55), P(-.10 * f, -.22), P(.16 * f, .12))])
    o = np.where((dentro & ch)[..., None], risca(o, v, 1., nos), o)
    for a_ in (-.95, .95):                                                                # rebites no aro
        w_ = np.float32([d[0] * np.cos(a_) - d[1] * np.sin(a_), d[0] * np.sin(a_) + d[1] * np.cos(a_)]); p_ = P(w_[0] * .80, w_[1] * .80); o = np.where((dentro & ch)[..., None], rebite(o, X, Y, p_[0], p_[1], 1.35 * G), o)
    v2 = linha(X, Y, [(b[0] + .16 * f * rx, b[1] + ry * .5), (b[0] + .02 * f * rx, b[1] + ry * 1.2)]); o2 = np.where((d2 & ch2 & (sep < .5))[..., None], risca(o2, v2 + .1), o2)
    # chifre curto no alto, do lado de fora
    p = P(.46 * f, -.62); dc = np.float32([.42 * f, -.91]); m3, tt = ponta(X, Y, p, dc, 3.8 * G, 11. * G); sc = (X - p[0]) * dc[0] + (Y - p[1]) * dc[1]; o3 = tom(np.clip(.66 - tt * f / (3.2 * G) * .42 - .16 * (((sc + .5 * tt * f) / G) % 2.6 < .75), .12, .97), RAMPA); novo = m3 & ~dentro
    a = al[..., None]; O = o * a + o2 * (1 - a); AL = np.maximum(al, al2); O = np.where(novo[..., None], o3, O); base = novo & (cv2.dilate(np.float32(dentro), A.EL(2 * K + 1)) > .5); O[base] = RAMPA[1]; AL = np.maximum(AL, np.float32(m3))
    return fecha(O, AL, H, W, x0, y0, x1, y1)
