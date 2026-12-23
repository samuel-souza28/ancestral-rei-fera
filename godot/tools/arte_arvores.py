#!/usr/bin/env python3
"""Árvores novas do Bosque (Gemini, tools/arvores/*.jpg, fundo magenta) em perspectiva 3/4
-> assets/arvores/{nome}_{copa,tronco,base,gemas}.png e data/arvores.json {w,h,pe,base}.
copa balança; tronco (com os galhos) parado, raiz enterrada; base = terra remexida, sombra e folhas; gemas = âmbar.
A tela é simétrica em volta do pé: o meio do desenho é o meio do tronco. Uso: arte_arvores.py modelo.pth [nomes]"""
import os, sys, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
sys.path.insert(0, R + "tools/restaura")
from sr import sessao, x4
O = R + "assets/arvores/"
PAD = 40
G = lambda a, s: cv2.GaussianBlur(np.float32(a), (0, 0), s)
el = lambda a, b: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (a, b))
def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
VERDE = [(38, 104, 82), (30, 78, 60), (52, 128, 120)]
AGULHA = [(34, 62, 88), (28, 52, 74), (40, 84, 70)]
OURO = [(24, 120, 214), (20, 92, 178), (40, 160, 240)]
# medidas em fração da imagem: pe = meio do tronco no chão; raio = alcance das raízes; chao = daqui para baixo é só madeira
COMUM = {"pe": (.490, .781), "raio": (.273, .128)}
FRUTA = {"raio": (.209, .100), "folha": VERDE}
T = {
    "ambar1": {**COMUM, "chao": .70, "folha": OURO, "ambar": 1, "tom": "ambar2"},
    "ambar2": {**COMUM, "chao": .70, "folha": OURO, "ambar": 1, "tora": (30, [[(245, 152), (205, 200), (200, 235), (255, 262), (276, 292), (232, 340)]])},
    "ambar3": {"pe": (.500, .775), "raio": (.313, .130), "chao": .60, "folha": OURO, "ambar": 1, "tora": (40, [[(190, 196), (190, 236), (196, 262), (245, 300)], [(225, 262), (250, 232), (300, 232)]])},
    "pinheiro": {**COMUM, "chao": .735, "folha": AGULHA, "sat": .86},
    "pinheiro_fino": {"pe": (.498, .850), "raio": (.163, .075), "chao": .785, "folha": AGULHA, "sat": .9},
    "salgueiro": {**COMUM, "chao": .80, "folha": VERDE, "sat": .80, "verde": 1, "tronco_de": "torta"},
    "carvalho": {**COMUM, "chao": .70, "folha": VERDE},
    "torta": {**COMUM, "chao": .62, "folha": VERDE},
    "macieira": {**FRUTA, "pe": (.496, .780), "chao": .67},
    "laranjeira": {**FRUTA, "pe": (.496, .833), "chao": .70},
    "pereira": {**FRUTA, "pe": (.496, .833), "chao": .70},
    "angelim": {"pe": (.500, .812), "raio": (.400, .130), "chao": .705, "folha": VERDE},
}

T["pinheiro_neve"] = {**T["pinheiro"], "arte": "pinheiro", "neve": 1}              # Cataratas: as mesmas, com neve nos galhos
T["pinheiro_fino_neve"] = {**T["pinheiro_fino"], "arte": "pinheiro_fino", "neve": 1}


def pontos(nome):
    """a arte num ponto por pixel dela, sem fundo; devolve cor, alfa"""
    f = cv2.imread(R + f"tools/arvores/{nome}.jpg")
    q = 512 if nome == "angelim" else 256
    p = f.shape[0] // q
    v = f[:q * p, :q * p].reshape(q, p, q, p, 3).transpose(0, 2, 1, 3, 4)
    m = p // 4
    n = np.median(v[:, :, m:p - m, m:p - m].reshape(q, q, -1, 3), 2).astype(np.float32)
    k = np.minimum(n[..., 0], n[..., 2]) - n[..., 1]
    fu = (k > 34).astype(np.uint8)
    a = 1 - fu
    _, lb, st, _ = cv2.connectedComponentsWithStats(a)
    a = (lb == 1 + st[1:, 4].argmax()).astype(np.uint8)
    # beira rosada: tira o rosa; pontos rosa soltos dentro da arte: tapa
    m0 = (np.minimum(n[..., 0], n[..., 2]) > n[..., 1] * 1.25 + 14) & (a > 0) & (cv2.dilate(fu, np.ones((3, 3))) > 0)
    lim = n[..., 1] * 1.05 + 6
    n[..., 0] = np.where(m0, np.minimum(n[..., 0], lim), n[..., 0])
    _, lf, sf, _ = cv2.connectedComponentsWithStats(fu)
    s = (fu > 0) & (cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) > 0) & (sf[lf][..., 4] < 60) & (cv2.boxFilter(np.float32(k > 34), -1, (41, 41)) < .10)
    a[s] = 1
    n = cv2.inpaint(np.uint8(n), ((a == 0) | s).astype(np.uint8), 3, cv2.INPAINT_TELEA)
    return n, a


def madeira(n, a, t):
    """1 onde é tronco ou galho: cor, com voto dos vizinhos"""
    b, g, r = [c.astype(np.float32) for c in cv2.split(n)]
    q = n.shape[0]
    if t.get("ambar"):
        e = np.clip((b / np.maximum(r, 1) - .235) / .08, -1, 1)                    # folha dourada quase não tem azul
        e *= np.clip(r / 70, 0, 1)
    else:
        e = np.clip((r / np.maximum(g, 1) - 1.18) / .15, -1, 1) * np.clip(np.maximum(r, g) / 60, 0, 1)
    s = 1.0 if q == 256 else 1.3
    w = G(a, s) + 1e-3
    m = ((G(e * a, s) / w > 0) & (a > 0)).astype(np.uint8)
    if "tora" in t:                                                        # tronco com gemas da cor da folha: marcado à mão (imagem de 480)
        cv2.polylines(m, [np.int32(np.float32(p) * q / 480) for p in t["tora"][1]], False, 1, int(t["tora"][0] * q / 480))
        m &= a
    y = int(t["chao"] * q)
    m[y:] = a[y:]
    for val, mi in ((1, 26), (0, 30)):                                      # some com as manchinhas
        x = ((m == val) & (a > 0)).astype(np.uint8)
        _, lb, st, _ = cv2.connectedComponentsWithStats(x, connectivity=4)
        m[(x > 0) & (st[lb][..., 4] < mi * (q // 256) ** 2)] = 1 - val
    return m & a


def troca_tronco(n, a, md, t):
    """salgueiro: a madeira do Gemini veio lustrosa e pontilhada; entra o tronco da irmã, espelhado, por trás dos ramos claros"""
    q = n.shape[0]
    o = T[t["tronco_de"]]
    n2, a2 = pontos(t["tronco_de"])
    m2 = madeira(n2, a2, o)
    _, lb, st, _ = cv2.connectedComponentsWithStats(m2)
    m2 = (lb == 1 + st[1:, 4].argmax()).astype(np.uint8)                       # só o tronco com os galhos presos nele
    eixo = 2 * t["pe"][0] * q
    M = np.float32([[-1, 0, eixo], [0, 1, 0]])
    n2 = cv2.warpAffine(n2, M, (q, q), flags=cv2.INTER_NEAREST)
    m2 = cv2.warpAffine(m2, M, (q, q), flags=cv2.INTER_NEAREST)
    fo = ((a > 0) & (md == 0)).astype(np.uint8)
    # vão que o tronco velho deixa na copa: folhagem de dentro, mais escura
    vao = (cv2.morphologyEx(cv2.copyMakeBorder(fo, 60, 60, 60, 60, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, el(61, 41))[60:-60, 60:-60] > 0) & (md > 0)
    cc = np.arange(q)                                                         # embaixo acaba em pontas, como os outros ramos
    vao &= np.arange(q)[:, None] < q * .565 + 11 * np.abs(((cc / 11.) % 1) - .5) * 2 + 5 * np.sin(cc * .37)
    x = n.astype(np.float32)
    for y, c in zip(*np.nonzero(vao)):
        for d in range(24, 110):
            s_ = c - d if c < q * .53 else c + d
            if 0 <= s_ < q and fo[y, s_]:
                x[y, c] = n[y, s_] * np.float32([.62, .46, .34])
                break
    copa = (fo > 0) | vao
    # ramos claros da frente passam por cima do tronco novo; o miolo escuro fica atrás
    lu = n.max(2)
    fr = ((lu > 96) & (fo > 0)).astype(np.uint8)
    fr = cv2.morphologyEx(cv2.morphologyEx(fr, cv2.MORPH_CLOSE, el(5, 5)), cv2.MORPH_OPEN, el(3, 3)) & fo
    _, lb, st, _ = cv2.connectedComponentsWithStats(fr)
    fr[st[lb][..., 4] < 60] = 0
    ox, oy, dx, dy = 154, 80, -12, 2                                          # um ramo a mais na frente, por cima da ponta do galho
    for y in range(oy, 126):
        for c in range(ox, 169):
            if fr[y, c] and n[y, c].max() > 70 and fr[y - 1:y + 2, c - 1:c + 2].sum() > 5 and c > ox + 3 * (y > 100):
                x[y + dy, c + dx] = n[y, c]
                fr[y + dy, c + dx] = 2
    novo = fr == 2
    copa |= novo
    tr = (m2 > 0) & (fr == 0)
    _, lb, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx(tr.astype(np.uint8), cv2.MORPH_OPEN, el(5, 5)), connectivity=4)
    tr &= cv2.dilate((lb == 1 + st[1:, 4].argmax()).astype(np.uint8), np.ones((3, 3))) > 0      # sem pedaços soltos de galho
    x[tr] = n2[tr]
    a = (copa | tr).astype(np.uint8)
    x = cv2.inpaint(np.uint8(x), 1 - a, 3, cv2.INPAINT_TELEA)
    return x, a, tr.astype(np.uint8)


def cortar(nome, S, info):
    t = T[nome]
    rg = np.random.default_rng(77)
    n, a = pontos(t.get("arte", nome))
    md = madeira(n, a, t)
    if "tronco_de" in t:
        n, a, md = troca_tronco(n, a, md, t)
    if "tom" in t:                                                         # as folhas no mesmo ouro das irmãs
        n2, a2 = pontos(t["tom"])
        f1, f2 = (a > 0) & (md == 0), (a2 > 0) & (madeira(n2, a2, T[t["tom"]]) == 0)
        L1, L2 = [cv2.cvtColor(np.float32(x) / 255, cv2.COLOR_BGR2LAB) for x in (n, n2)]
        L1 = (L1 - L1[f1].mean(0)) * (L2[f2].std(0) / L1[f1].std(0)) + L2[f2].mean(0)
        c = np.clip(cv2.cvtColor(np.float32(L1), cv2.COLOR_LAB2BGR) * 255, 0, 255)
        n = np.where(f1[..., None], c, n).astype(np.uint8)
    q = n.shape[0]
    H = q * 2
    g = cv2.resize(x4(S, n), (H, H), interpolation=cv2.INTER_AREA).astype(np.float32)
    al = np.clip((G(cv2.resize(a.astype(np.float32), (H, H), interpolation=cv2.INTER_CUBIC), .8) - .32) / .36, 0, 1)
    tr = np.clip((G(cv2.resize(md.astype(np.float32), (H, H), interpolation=cv2.INTER_CUBIC), .8) - .32) / .36, 0, 1)
    cx, cy = t["pe"][0] * H, t["pe"][1] * H
    rx, ry = t["raio"][0] * H, t["raio"][1] * H
    ku = H / 512
    if "verde" in t:                                                       # menos limão, mais perto do verde das outras
        g *= 1 - (1 - tr[..., None]) * np.float32([0, .06, .17])
    if "sat" in t:
        ci = (g @ np.float32([.114, .587, .299]))[..., None]
        g = np.clip(ci + (g - ci) * t["sat"], 0, 255)
    yy, xx = np.mgrid[0:H, 0:H].astype(np.float32)
    def ruido(h, w, c):
        r_ = rg.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32)
        return np.clip(cv2.resize(r_, (w, h), interpolation=cv2.INTER_CUBIC), 0, 1)
    r = lambda c: ruido(H, H, c)
    if t.get("neve"):                                                      # neve pousada nas pontas claras, mais em cima
        lu = g @ np.float32([.114, .587, .299])
        su = cv2.Sobel(G(lu, 2.2), cv2.CV_32F, 0, 1, ksize=3)
        kn = liso(92, 150, lu + (r(9) - .5) * 60 + np.clip(su, -10, 10) * 2.5) * (1 - tr) * .94
        ne = np.float32([250, 236, 222]) * np.clip(.62 + lu / 420, 0, 1)[..., None]
        g = g * (1 - kn[..., None]) + ne * kn[..., None]
        fr = (1 - tr[..., None]) * .30
        g = g * (1 - fr) + (g @ np.float32([.114, .587, .299]))[..., None] * np.float32([1.15, 1.0, .82]) * fr
    fo_ = cv2.dilate(cv2.morphologyEx(cv2.resize(((a > 0) & (md == 0)).astype(np.uint8), (H, H), interpolation=cv2.INTER_NEAREST), cv2.MORPH_OPEN, np.ones((3, 3))), np.ones((3, 3)))
    copa = np.dstack([g, al * (1 - tr) * G(fo_, .7) * 255])
    at = al * cv2.dilate(tr, np.ones((7, 7), np.uint8))                    # a madeira continua um pouco por baixo da folha
    ro = np.hypot((xx - cx) / rx, (yy - cy) / ry)
    on = (al * tr > .5).astype(np.uint8)
    es = cv2.distanceTransform(on, cv2.DIST_L2, 5)
    zo = liso(cy - ry * .85, cy - ry * .35, yy)
    # raízes que afundam na terra
    en = liso(1.02, .74, ro + (r(14) - .5) * .30 - np.clip(es, 0, 9) * .018)
    at *= 1 - zo * (1 - en)
    terra = np.float32([20, 32, 58]) * (.7 + .6 * r(5))[..., None]
    k = zo * liso(.42, .95, ro + (r(18) - .5) * .25) * .78
    c = g * (1 - k[..., None]) + terra * k[..., None]
    gy = cv2.Sobel(G(on, 2.), cv2.CV_32F, 0, 1)
    mu = zo * np.clip(gy * 2., 0, 1) * liso(.42, .62, r(16)) * liso(.25, .5, ro) * .8
    c = c * (1 - mu[..., None]) + np.float32([24, 88, 56]) * (.7 + .8 * r(3))[..., None] * mu[..., None]
    tronco = np.dstack([c, at * 255])
    # chão em volta
    Hp = H + 2 * PAD
    b = lambda m: cv2.copyMakeBorder(np.float32(m), PAD, PAD, PAD, PAD, cv2.BORDER_CONSTANT)
    z = b(at * tr * zo)
    R2 = lambda c_: ruido(Hp, Hp, c_)
    ro2 = b(ro) + (b(np.ones((H, H))) == 0) * 9
    te = liso(.20, .55, G(cv2.dilate(z, el(33, 17)), 10) * liso(1.30, .8, ro2) + (R2(26) - .5) * .5 + (R2(9) - .5) * .25) * .9 * liso(1.42, 1.15, ro2)
    tc = np.float32([20, 32, 60]) * (.62 + .55 * R2(7) + .35 * R2(3))[..., None]
    pe = ((R2(2.2) > .90) * liso(.3, .7, te))[..., None]
    tc = tc * (1 - .5 * pe) + np.float32([70, 88, 112]) * .5 * pe
    so = np.clip(G(np.roll(np.roll(z, 6, 0), 3, 1), 6) * .9 + .62 * liso(1.0, .25, ro2), 0, .78)
    ca = 1 - (1 - te) * (1 - so)
    base = np.uint8(np.clip(np.dstack([tc * (te * (1 - so) / np.maximum(ca, 1e-3))[..., None] + np.float32([8, 10, 14]) * (so / np.maximum(ca, 1e-3))[..., None], ca * 255]), 0, 255)).copy()
    for _ in range(int(70 * rx / 140 / ku)):
        g_, d = rg.uniform(0, 6.283), rg.uniform(.45, 1.28)
        x, y = int(cx + PAD + np.cos(g_) * rx * d), int(cy + PAD + np.sin(g_) * ry * d)
        s, w = rg.uniform(2.4, 4.2), rg.uniform(0, 180)
        fo = t["folha"][rg.integers(len(t["folha"]))]
        if 6 < x < Hp - 6 and 6 < y < Hp - 6:
            cv2.ellipse(base, (x + 1, y + 2), (int(s), int(s * .5) + 1), w, 0, 360, (8, 12, 18, 200), -1, cv2.LINE_AA)
            cv2.ellipse(base, (x, y), (int(s), int(s * .5) + 1), w, 0, 360, (*fo, 255), -1, cv2.LINE_AA)
    # tela: simétrica em volta do pé
    ys, xs = np.nonzero(al > .3)
    me = int(np.ceil(max(cx - xs.min(), xs.max() + 1 - cx))) + 3
    x0, x1 = int(round(cx)) - me, int(round(cx)) + me
    y0, y1 = max(0, ys.min() - 2), min(H, ys.max() + 3)
    M = 80
    def rec(m):
        m = cv2.copyMakeBorder(np.float32(m), 0, 0, M, M, cv2.BORDER_CONSTANT)
        return m[y0:y1, x0 + M:x1 + M]
    def grava(nm, m):
        cv2.imwrite(O + f"{nome}_{nm}.png", np.uint8(np.clip(m, 0, 255)))
    grava("copa", rec(copa))
    grava("tronco", rec(tronco))
    by = max(0, int(cy - ry * 1.6))
    grava("base", base[by:])
    if t.get("ambar"):
        h_, s2, v2 = cv2.split(cv2.cvtColor(np.uint8(np.clip(g, 0, 255)), cv2.COLOR_BGR2HSV))
        ba = (tr > .6) & (cv2.erode(tr, np.ones((5, 5))) > .4)
        x = ((s2 > 212) & (v2 > 150) & ba).astype(np.uint8)
        x = cv2.morphologyEx(cv2.morphologyEx(x, cv2.MORPH_CLOSE, el(3, 3)), cv2.MORPH_OPEN, el(5, 5))
        sem = (s2 > 225) & (h_ >= 13) & (v2 > 190)                       # miolo amarelo: só gema tem
        _, lb, st, _ = cv2.connectedComponentsWithStats(x)
        nu = np.bincount(lb.ravel(), sem.ravel().astype(np.float32), len(st))
        x[(nu < 9)[lb] | (st[lb][..., 4] < 24) | (st[lb][..., 4] > 900)] = 0
        for ct in cv2.findContours(x, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0]:
            cv2.fillConvexPoly(x, cv2.convexHull(ct), 1)
        m = G(x, .8) * at
        grava("gemas", rec(g * m[..., None] + G(g * m[..., None], 5) * .9))
        cv2.imwrite(R + f"tools/arvores/{nome}_gemas_mascara.png", np.uint8(rec(m * 255)))
    info[nome] = {"w": x1 - x0, "h": int(y1 - y0), "pe": [float(cx - x0), float(cy - y0)], "base": [float(-PAD - x0), float(by - PAD - y0)], "raio": [rx, ry]}
    print(nome, info[nome])


if __name__ == "__main__":
    S = sessao(sys.argv[1])
    J = R + "data/arvores.json"
    info = json.load(open(J)) if os.path.exists(J) else {}
    for nome in sys.argv[2:] or T:
        cortar(nome, S, info)
    json.dump(info, open(J, "w"))
