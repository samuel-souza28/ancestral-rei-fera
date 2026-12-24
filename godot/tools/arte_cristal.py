"""Botas de Cristal e Colar da Noite pintados por cima do que o Jin já veste, quadro a quadro -> assets/jin/cristal_botas.webp,
assets/jin/cristal_colar.webp e data/cristal.json (mesmo formato de data/ambar.json, com os pontos de luz)."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A, ambar_pinta as T_
R = A.R; K = 4; EL = A.EL; DBG = False
GELO = np.float32([[6, 14, 40], [14, 52, 108], [32, 116, 180], [84, 190, 226], [168, 236, 250], [246, 255, 255]])
PRATA = np.float32([[20, 15, 34], [58, 50, 80], [104, 98, 132], [160, 156, 188], [214, 212, 234], [255, 253, 255]])
COURO = np.float32([[17, 11, 13], [36, 25, 27], [62, 44, 40], [94, 68, 56], [128, 96, 76], [168, 134, 106]])
dil = lambda m, k: cv2.dilate(np.uint8(m), EL(k)) > 0
_J = json.load(open(R + "data/ambar.json"))["luvas"]; _L = np.array(Image.open(R + "assets/jin/ambar_luvas.webp"))[..., 3]
def luvas(n, t, H, W):
    """onde passam as mãos e os braços (o recorte das luvas de âmbar): ficam na frente das botas e do colar"""
    m = np.zeros((H, W), bool); q = _J.get(n, {}).get(str(t))
    if q: x, y, w, h, ox, oy = q[:6]; m[oy:oy + h, ox:ox + w] = _L[y:y + h, x:x + w] > 190
    return m
def geodesica(m, semente, lim=400):
    d = np.full(m.shape, 999., np.float32); f = semente & m; d[f] = 0; vis = f.copy(); k = 0; C = np.ones((3, 3), np.uint8); X = cv2.getStructuringElement(cv2.MORPH_CROSS, (3, 3)); passo = 0.
    while f.any() and k < lim:
        k += 1; passo += 1. if k % 2 else 1.; f = (cv2.dilate(np.uint8(f), X if k % 2 else C) > 0) & m & ~vis; d[f] = passo * 1.; vis |= f
    return d
def acha_botas(n, q, d, t):
    H, W = q.shape[:2]; G = 1. if W == 256 else 1.2; hs = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV).astype(int); h, s, v = hs[..., 0], hs[..., 1], hs[..., 2]; r, g, b = [q[..., i].astype(int) for i in range(3)]
    a = q[..., 3] > 110; ys, xs = np.nonzero(a); topo, pe = ys.min(), ys.max(); gy = np.mgrid[0:H, 0:W][0]
    azul = a & (b > r + 5); barra = a & (s < 66) & (v > 78) & (b >= r - 6); veste = cv2.morphologyEx(np.uint8(azul | barra), cv2.MORPH_OPEN, EL(3)) > 0; veste &= gy < topo + (pe - topo) * .84
    laranja = a & (v > 105) & (s > 130) & (h > 9) & (h < 20)
    cauda = np.zeros((H, W), bool)
    if W == 384 and n != 'feral':                                                                             # a cauda do Jin feral
        for c in A.comps(cv2.morphologyEx(np.uint8(laranja), cv2.MORPH_OPEN, EL(3)), 60): cauda |= dil(c["m"], 5)
        for c in A.comps(cv2.morphologyEx(np.uint8(a & (s > 150) & (v > 66) & (v < 170) & ((h < 10) | (h > 174))), cv2.MORPH_OPEN, EL(3)), 50): cauda |= dil(c["m"], 5)      # e a ponta dela
    cb = A.cabeca(*[A.cores(q)[i] for i in (0, 4, 2)])
    if cb and n == 'feral': cauda |= np.hypot(np.mgrid[0:H, 0:W][1] - cb[0]["c"][0], gy - cb[0]["c"][1]) < 74
    return a, veste, cauda, topo, pe, (h, s, v, r, g, b), G
def segmenta(n, q, d, t):
    a, veste, cauda, topo, pe, (h, s, v, r, g, b), G = acha_botas(n, q, d, t); H, W = q.shape[:2]; gy, gx = np.mgrid[0:H, 0:W]
    if not veste.any(): return None
    lin = np.nonzero(veste.sum(1) > 5)[0]; fim = lin.max(); mao = luvas(n, t, H, W); pele = a & (r > 180) & (g > 108) & (r - b > 40) & (s < 130)
    pernas = a & (gy > topo + (pe - topo) * .55) & ~veste & ~cauda & ~dil(mao, 5) & ~pele
    # começo das pernas: onde encostam na barra da túnica
    semente = pernas & dil(veste, 7) & (gy > fim - 26 * G); D = geodesica(pernas, semente); D[D > 900] = 999
    if (D < 900).sum() < 200: return None
    marrom = (s > 108) & (v > 124) & ((h < 14) | (h > 176))
    calca = pernas & ((D < 13 * G) | (cv2.morphologyEx(np.uint8(marrom & pernas & (D < 40 * G)), cv2.MORPH_OPEN, EL(7)) > 0))
    ouro = pernas & (h > 8) & (h < 27) & (((s > 66) & (v > 150)) | ((s > 112) & (v > 112) & (h > 10))) & (D > 20 * G)
    cano = cv2.morphologyEx(np.uint8(pernas & (s < 117) & (s > 40) & (v > 66) & (v < 125) & (D > 19 * G)), cv2.MORPH_OPEN, EL(5)) > 0
    pontas = np.zeros((H, W), bool)                                                          # pé erguido, visto de frente ou de costas: a ponta da perna é bota
    longe = pernas & (D > 50 * G) & (D < 900)
    for c in A.comps(pernas & (D < 900) & (D > 27 * G), 90):
        for e in A.comps(c["m"] & (D > D[c["m"]].max() - 17 * G), 30): pontas |= e["m"]
        resto = c["m"] & ~dil(cv2.morphologyEx(np.uint8(longe), cv2.MORPH_OPEN, EL(5)), 41)
        for e in A.comps(resto, 160): pontas |= e["m"] & (D > max(D[e["m"]].max() - 17 * G, 30 * G))
    calca &= ~pontas
    bota = pernas & pontas | pernas & ((D > 50 * G) | cano | (dil(ouro, 5) & pernas & (D > 24 * G))) & ~calca
    mk = np.zeros((H, W), np.int32); mk[~a | veste | mao | cauda | pele] = 1; mk[calca] = 3; mk[bota] = 2; img = cv2.resize(cv2.cvtColor(np.where(a[..., None], q[..., :3], 0).astype(np.uint8), cv2.COLOR_RGB2BGR), (W * 2, H * 2), interpolation=cv2.INTER_CUBIC)
    z = cv2.watershed(img, cv2.resize(np.uint8(mk), (W * 2, H * 2), interpolation=cv2.INTER_NEAREST).astype(np.int32)); m = cv2.resize(np.float32(z == 2), (W, H), interpolation=cv2.INTER_AREA) > .45; m &= pernas; m = cv2.morphologyEx(cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, EL(3)), cv2.MORPH_OPEN, EL(3)) > 0
    claro = cv2.morphologyEx(np.uint8(marrom & pernas), cv2.MORPH_OPEN, EL(9)) > 0                                  # curta demais: sobe até onde a calça clareia
    for c in A.comps(m, int(150 * G)):
        x = D[c["m"]]; x = x[x < 900]
        if len(x) < 40: continue
        ma, mi = np.percentile(x, 98), np.percentile(x, 3)
        if ma - mi < 41 * G:
            sobe = pernas & (D > max(ma - 47 * G, 17 * G)) & (D < 900) & ~claro & dil(c["m"], 45); n_, lb = cv2.connectedComponents(np.uint8(sobe | c["m"])); m |= (lb == lb[c["m"]][0]) & sobe
    m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_OPEN, EL(5)) > 0
    for c in A.comps(m, int(150 * G)):                                                       # sem fiapos subindo pela calça
        x = D[c["m"]]; x = x[x < 900]
        if len(x) > 40: alto = c["m"] & (D < np.percentile(x, 98) - 34 * G); m &= ~alto | (cv2.morphologyEx(np.uint8(c["m"]), cv2.MORPH_OPEN, EL(13)) > 0)
    m |= pernas & (v < 60) & dil(m, 3) & ~calca
    m2 = np.zeros((H, W), bool)
    for c in A.comps(m, int(150 * G)):
        solta = (D[c["m"]] > 900).mean() > .6
        if (solta and (c["a"] < 700 or n == 'feral')) or (c["a"] < 520 and (dil(c["m"], 7) & cauda).any()): continue
        m2 |= c["m"]
    return m2, calca, D, ouro & m2, (h, s, v), G, pernas
FIV = {3: [(178, 180), (220, 186)], 11: [(208, 242), (248, 274)], 27: [(223, 317), (256, 294)], 35: [(141, 318), (198, 311)]}
def plano_b(n, q, d, t):
    """encolhido no pulo ou caído no chão: a bota é a parte da perna mais longe da cabeça"""
    a, veste, cauda, topo, pe, (h, s, v, r, g, b), G = acha_botas(n, q, d, t); H, W = q.shape[:2]; gy, gx = np.mgrid[0:H, 0:W]
    pele = a & (r > 180) & (g > 108) & (r - b > 40) & (s < 130); cb = A.cabeca(*[A.cores(q)[i] for i in (0, 4, 2)]); quente = a & ~dil(veste, 3) & ~pele & ~dil(luvas(n, t, H, W), 5) & ((h < 27) | (h > 168) | (v < 60)) & ((s > 36) | (v < 60))
    cab = {3: (196, 320), 11: (104, 316), 59: (256, 316)}.get(t) if n == "feral" else None; cab = cab or (cb[0]["c"] if cb else (W / 2, topo)); ouro_ = a & ~dil(luvas(n, t, H, W), 5) & ~dil(veste, 3) & ~dil(cv2.morphologyEx(np.uint8(pele), cv2.MORPH_OPEN, EL(7)), 5) & (h > 9) & (h < 27) & (s > 66) & (v > 128)
    dist = gy.astype(np.float32) if n == "jump" or cb is None else np.hypot(gx - cab[0], gy - cab[1]).astype(np.float32); m = quente if n == "jump" or cb is None else (quente | ouro_) & (dist > (62 if t in (2, 34, 35) else 88))
    m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_OPEN, EL(7)) > 0; z = np.zeros((H, W), bool)
    if not m.any(): return None
    fv = [c for c in A.comps(dil(ouro_ & (dist > dist[m].max() - 66), 5), 60) if c["a"] < 700 and c["a"] > 110] if n == "feral" else []; fv = sorted(fv, key=lambda c: -c["a"])[:2]; alt = 37; sabe = FIV.get(t) if n == "feral" else None
    if sabe: gs = A.comps(dil(ouro_, 5), 40); fv = [min((c for c in gs if c["a"] < 900), key=lambda c: np.hypot(c["c"][0] - x, c["c"][1] - y)) for x, y in sabe]; m |= quente & (dist > 60) & (np.minimum.reduce([np.hypot(gx - x, gy - y) for x, y in sabe]) < 48)
    if fv:                                                                                   # cada bota começa um pouco acima da fivela dela
        for c in fv:
            e = np.float32(c["c"]) - np.float32(cab); d0 = float(np.hypot(*e)); e /= d0; lat = np.abs((gx - c["c"][0]) * -e[1] + (gy - c["c"][1]) * e[0]); z |= m & (dist > d0 - 15) & (lat < 25)
        z = cv2.morphologyEx(np.uint8(z), cv2.MORPH_CLOSE, EL(5)) > 0; z &= m | ouro_
    else:
        for c in A.comps(m & (dist > dist[m].max() - alt * G), 160): z |= c["m"]
    z |= a & (v < 60) & dil(z, 3)
    if z.sum() < 200: return None
    return z, np.zeros((H, W), bool), dist - dist[z].min(), ouro_ & z, (h, s, v), G, z
def botas_de(n, q, d, t):
    if n == "feral" and t % 8 in (2, 3): return plano_b(n, q, d, t)
    z = segmenta(n, q, d, t)
    return plano_b(n, q, d, t) if n == "jump" and (z is None or z[0].sum() < 700) else z
def risco(x, e): return np.clip(1 - np.abs(x) / e, 0, 1)
def facetas(s, t, cel, sem=3):
    """cristais lapidados presos à peça: devolve o tom de cada face e a distância até a aresta"""
    x, y = s / cel + 40, t / cel + 40; i, j = np.floor(x), np.floor(y); a = np.full(x.shape, 9., np.float32); b = a.copy(); cor = a * 0; R_ = np.random.RandomState(sem).rand(97, 89, 3).astype(np.float32)
    for u in (-1, 0, 1):
        for w in (-1, 0, 1):
            k = R_[((i + u) % 97).astype(int), ((j + w) % 89).astype(int)]; e = np.hypot(i + u + .15 + .7 * k[..., 0] - x, j + w + .15 + .7 * k[..., 1] - y); m = e < a; b = np.where(m, a, np.minimum(b, e)); cor = np.where(m, k[..., 2], cor); a = np.minimum(a, e)
    return cor, (b - a) * cel
def cristal(l, s, t, G, claro=1., cel=7.6):
    c, ar = facetas(s, t, cel * G); liso = cv2.GaussianBlur(np.float32(l), (0, 0), .9 * K); z = np.clip((liso * .72 + l * .28) * claro + (c - .5) * .46, .03, .99); o = T_.tom(z, GELO); w = risco(ar, .85 * G)[..., None] * np.clip(l * 2.2, 0, 1)[..., None]; o = o * (1 - .62 * w) + np.float32([206, 248, 255]) * .62 * w
    br = (c > .84) * np.clip((l - .42) * 3, 0, 1); return o + 46 * br[..., None]
def esp(o, al, X, Y, base, dr, larg, alto, pode, luz=.0):
    """uma ponta de cristal: metade clara, metade na sombra, aresta no meio e contorno"""
    dr = np.float32(dr) / max(float(np.hypot(*dr)), 1e-3); s = (X - base[0]) * dr[0] + (Y - base[1]) * dr[1]; t = -(X - base[0]) * dr[1] + (Y - base[1]) * dr[0]; w = np.where(s < alto * .28, larg * (.62 + .38 * np.clip(s / (alto * .28), 0, 1)), larg * (1 - np.clip((s - alto * .28) / (alto * .72), 0, 1)))
    m = (s > 0) & (s < alto) & (np.abs(t) < w) & (pode > .5); c = (s > -1) & (s < alto + 1.2) & (np.abs(t) < w + 1.0) & (pode > .5) & ~m
    lado = (t * (dr[1] + dr[0] * .35) < 0) if abs(dr[1]) > .3 else (t * np.sign(dr[0]) < 0); z = np.where(lado, .86, .52) + luz + .10 * (s / alto); k = T_.tom(np.clip(z, .05, .99), GELO); a = risco(t, .55)[..., None]; k = k * (1 - a) + np.float32([236, 254, 255]) * a
    o = np.where(c[..., None], GELO[0] * 1.2, o); o = np.where(m[..., None], k, o); return o, np.maximum(al, np.float32(m | c))
def junta4(o, al, H, W, x0, y0, x1, y1):
    q4 = np.dstack([np.clip(o, 0, 255) * al[..., None], al * 255]).astype(np.float32); z = np.zeros((H, W, 4), np.float32); z[y0:y1, x0:x1] = cv2.resize(q4, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA); return z
def pinta_botas(n, q, d, t):
    """devolve a camada (RGBA pré-multiplicada, na célula) com as Botas de Cristal"""
    H, W = q.shape[:2]; fim = np.zeros((H, W, 4), np.float32); B = botas_de(n, q, d, t)
    if B is None or not B[0].any(): return fim
    m, calca, D, ouro, (h, s_, v), G, pernas = B; a = q[..., 3] > 110;
    for c in A.comps(a & ~m & (h > 5) & (h < 28) & (s_ > 60) & (v > 140) & dil(m, 9), 3):          # lasca clara da fivela que ficou de fora
        if c["a"] < 60 * G * G and dil(m, 5)[c["m"]].mean() > .6 and (dil(c["m"], 5) & ouro).any(): m = m | c["m"]; ouro = ouro | c["m"]
    D = np.where(m & (D > 900), 40 * G, D)
    caido = n == "feral" and t % 8 in (2, 3); mao = luvas(n, t, H, W); veste = acha_botas(n, q, d, t)[1]; xs = np.nonzero(a)[1]; meio = np.median(np.nonzero(m)[1])
    frente = {0: (0, -1), 1: (.8, -.6), 2: (1, .1), 3: (.8, .6), 4: (0, 1), 5: (-.8, .6), 6: (-1, .1), 7: (-.8, -.6)}[d]
    for c in A.comps(m, 60):
        M = c["m"]; perna = pernas & ~m & (v > 34); borda = M & dil(perna, 11) & (D < np.percentile(D[M], 16) + 5 * G); S = geodesica(M, borda) if borda.sum() > 5 else D - np.percentile(D[M], 2); S = np.where(M, np.clip(S, 0, 90), 0); S = np.where(S > 88, np.clip(D - np.percentile(D[M], 2), 0, 88), S)
        ys, xs = np.nonzero(M); P = np.float32([xs, ys]).T; sv = S[M]; comp = float(np.percentile(sv, 98)); alto = P[sv < 10 * G].mean(0) if (sv < 10 * G).sum() > 8 else P.mean(0); cano = P[(sv > 13 * G) & (sv < 26 * G)]; u = (cano.mean(0) if len(cano) > 8 else P.mean(0)) - alto; L_ = float(np.hypot(*u)); u = u / L_ if L_ > 4 else np.float32([0, 1]); nn = np.float32([-u[1], u[0]])
        tt = (P - alto) @ nn; mc = float(np.median(tt[sv < 32 * G])) if (sv < 32 * G).sum() > 8 else 0.; w = float(np.clip(np.percentile(np.abs(tt[sv < 30 * G] - mc), 92) if (sv < 30 * G).sum() > 8 else 9 * G, 6 * G, 14.5 * G)); so = c["a"] < 2300 * G * G
        gm = ouro & M; fc = max(A.comps(dil(gm, 5), 12), key=lambda e: e["a"], default=None) if gm.sum() > 6 and (d != 0 or caido) else None; fiv = np.float32([fc["b"][0] + (fc["b"][2] - 1) / 2, fc["b"][1] + (fc["b"][3] - 1) / 2]) if fc else None
        if DBG: print(n, t, 'a', c['a'], 'c', c['c'].round(), 'borda', borda.sum(), 'comp', comp, 'w', w, 'u', u, 'alto', alto, 'D', np.percentile(D[M], (2, 16, 98)))
        x0, y0, x1, y1 = T_.janela(M, q, 18); X, Y = T_.grade(x0, y0, x1, y1); cor, al = T_.puxa(q, M, X, Y); l = cor @ np.float32([.3, .59, .11]) / 255; dentro = al > .5
        if dentro.sum() < 50: continue
        Sh = cv2.remap(cv2.GaussianBlur(np.float32(np.where(M, S, 0)), (0, 0), 1.2) / np.maximum(cv2.GaussianBlur(np.float32(M), (0, 0), 1.2), .05), X.astype(np.float32), Y.astype(np.float32), cv2.INTER_LINEAR); t_ = (X - alto[0]) * nn[0] + (Y - alto[1]) * nn[1] - mc
        ch = l > .13; ln = np.where(ch, T_.faixa(T_.nitida(l, dentro, 1.0), dentro & ch, .20, .94, (4, 97)), l * .9); o = T_.tom(np.clip(ln * .92, .02, .99), COURO)
        # placas: o punho, a canela, a biqueira e o calcanhar
        punho = Sh < (11.5 + 1.6 * risco(t_, w * .55)) * G; pl = punho
        if fiv is not None: tf = (fiv[0] - alto[0]) * nn[0] + (fiv[1] - alto[1]) * nn[1] - mc
        else: tf = float(np.clip((np.float32(frente) @ nn) * w * .55, -w * .5, w * .5))
        costas = d == 0 or (fiv is None and d in (1, 7))
        if not costas and so: pl = pl | ((Sh < 28 * G) & (np.abs(t_ - tf) < (w * .50 - .10 * np.clip(Sh - 12 * G, 0, 30))))
        pe_ = Sh > 26.5 * G
        if pe_.any():
            f = np.float32(frente if not caido else u); f = f / np.hypot(*f); e = X * f[0] + Y * f[1]; ed = e[pe_ & dentro]
            if len(ed) > 30:
                lo, hi = np.percentile(ed, 3), np.percentile(ed, 97); k = (e - lo) / max(hi - lo, 1)
                if costas: pl = pl | (pe_ & (Sh < 34 * G))
                elif d == 4 or caido: pl = pl | (Sh > 27.5 * G)
                else: pl = pl | (pe_ & (k > .40)) | (pe_ & (k < .13))
        pl = pl & dentro; pl = cv2.morphologyEx(np.uint8(pl), cv2.MORPH_OPEN, EL(2 * K + 1)) > 0
        kt = np.zeros(al.shape, np.float32)
        if pe_.any() and not costas:
            f = np.float32(frente if not caido else u); f = f / np.hypot(*f); e_ = X * f[0] + Y * f[1]; ed = e_[pe_ & dentro]
            if len(ed) > 30: kt = (e_ - np.percentile(ed, 3)) / max(np.percentile(ed, 97) - np.percentile(ed, 3), 1)
        # veios de cristal crescendo pelo couro
        _, av = facetas(Sh * .8 + 31, t_ + 17, 8.6 * G, 5); veia = risco(av, .75 * G) * (np.sin(Sh * .33 / G + t_ * .21 / G + 1.3) > -.25) * dentro * ch * ~pl; hv = cv2.GaussianBlur(np.float32(veia), (0, 0), 1.5 * K)
        o = o + np.float32([10, 70, 96]) * np.clip(hv * 1.5, 0, 1)[..., None]; o = o * (1 - .72 * veia[..., None]) + np.float32([86, 214, 240]) * .72 * veia[..., None]
        o = np.where(pl[..., None], cristal(np.where(ch, np.clip(ln * 1.08 + .05, 0, .99), l), Sh, t_, G), o)
        # escamas: cada placa é feita de lâminas sobrepostas em V
        can = pl & ~punho & (Sh < 28 * G); vv_ = Sh - .62 * np.abs(t_ - tf); fv_ = (vv_ + 30 * G) % (5.6 * G); lam = np.where(can, risco(fv_ - .7 * G, .8 * G), 0); lab = np.where(can, risco(fv_ - 2.0 * G, .8 * G), 0); esc_ = np.where(can, np.clip(fv_ / (5.6 * G) - .45, 0, 1) * .38, 0)
        bic = pl & pe_ & (kt > .40) & (not costas)
        for kk in (.60, .80): x_ = kt - kk - .05 * np.cos(np.clip(t_ / max(w, 1), -1, 1) * 1.5); lam = np.maximum(lam, np.where(bic, risco(x_, .035), 0)); lab = np.maximum(lab, np.where(bic, risco(x_ - .055, .035), 0))
        pu = punho & pl; q_ = np.abs(((t_ / (w * .50)) + 40.5) % 1 - .5) * 2; gomo = np.where(pu, risco(q_ - 1, .22), 0); esc_ = np.maximum(esc_, np.where(pu, np.clip(q_ - .35, 0, 1) * .42, 0)); lab = np.maximum(lab, np.where(pu, risco(q_, .20) * .8, 0))
        o = o * (1 - esc_[..., None]); o = o * (1 - .80 * np.maximum(lam, gomo * .8)[..., None]) + GELO[0] * .80 * np.maximum(lam, gomo * .8)[..., None]; o = o * (1 - .72 * lab[..., None]) + np.float32([222, 250, 255]) * .72 * lab[..., None]
        # quina de prata e sulco escuro onde a placa encontra o couro
        dp = cv2.distanceTransform(np.uint8(pl), cv2.DIST_L2, 5) / K; dc = cv2.distanceTransform(np.uint8(~pl), cv2.DIST_L2, 5) / K; dv = cv2.distanceTransform(np.uint8(dentro & ~pl), cv2.DIST_L2, 5) / K
        perto_c = cv2.dilate(np.uint8(dentro & ~pl & ch), EL(int(3 * K) | 1)) > 0; e = risco(dp - .9 * G, .95 * G) * pl * perto_c; pr = T_.tom(np.clip(.50 + .55 * ln, .1, .99), PRATA); o = o * (1 - .88 * e[..., None]) + pr * .88 * e[..., None]; e = np.clip(1 - dc / (1.3 * G), 0, 1) * (dentro & ~pl); o = o * (1 - .85 * e[..., None])
        pt_ = risco(dc - 2.9 * G, .65 * G) * (np.sin((X * .8 + Y) * 1.75 / G) > .05) * (dentro & ~pl & ch) * (ln > .22); o = o * (1 - .60 * pt_[..., None]) + np.float32([206, 176, 138]) * .60 * pt_[..., None]
        rm = risco(Sh - 1.6 * G, .95 * G) * dentro * ch * (borda.sum() > 5 or caido); o = o * (1 - .80 * rm[..., None]) + pr * .80 * rm[..., None]
        # tira de prata embaixo do punho e fivela com gema
        faixa_ = risco(Sh - 13.2 * G, 1.0 * G) * dentro * ch; o = o * (1 - .8 * faixa_[..., None]) + np.clip(np.float32([196, 210, 224]) * (.45 + .75 * ln[..., None]), 0, 255) * .8 * faixa_[..., None]
        co_ = risco(Sh - 24.5 * G, 1.5 * G) * (dentro & ~pl & ch); o = o * (1 - .7 * np.clip(co_ * 1.6, 0, 1)[..., None]) + T_.tom(np.clip(ln * .8 + .10, 0, .99), COURO * 1.25) * .7 * np.clip(co_ * 1.6, 0, 1)[..., None]; bo_ = risco(np.abs(Sh - 24.5 * G) - 1.7 * G, .5 * G) * (dentro & ~pl & ch); o = o * (1 - .7 * bo_[..., None])
        for fc in (sorted(A.comps(dil(gm, 5), 110), key=lambda e: -e['a'])[:2] if caido else [fc] if fiv is not None else []):
            fiv = np.float32([fc['b'][0] + (fc['b'][2] - 1) / 2, fc['b'][1] + (fc['b'][3] - 1) / 2])
            an_ = cv2.remap(np.float32((fc["m"] & (gm | dil(gm, 3)) & (v > (96 if caido else 120))) | (M & (h > 8) & (h < 28) & (s_ > 84) & (v > (116 if W == 256 else 128)) & (not caido) & (np.hypot(*(np.mgrid[0:H, 0:W][::-1] - fiv[:, None, None])) < 8.5 * G))), X.astype(np.float32), Y.astype(np.float32), cv2.INTER_LINEAR) > .5; an_ &= dentro; do = cv2.distanceTransform(np.uint8(~an_), cv2.DIST_L2, 5) / K; r0 = np.hypot(X - fiv[0], Y - fiv[1]); o = np.where(((do < 1.1) & dentro & ~an_)[..., None], GELO[0] * 1.3, o)
            o = np.where(an_[..., None], np.clip(np.float32([214, 226, 238]) * (.42 + .72 * np.clip(l, 0, 1)[..., None]), 0, 255), o); r2 = np.abs(X - fiv[0]) + np.abs(Y - fiv[1]) * .85; luz = ((X - fiv[0]) + (Y - fiv[1])) < 0
            o = np.where(((r2 < 4.9 * G) & dentro)[..., None], GELO[0], o); o = np.where(((r2 < 3.9 * G) & dentro)[..., None], np.where(luz[..., None], np.float32([190, 253, 255]), np.float32([40, 176, 224])), o)
        # luz de gelo na sola
        ds = cv2.distanceTransform(np.uint8(dentro), cv2.DIST_L2, 5) / K; baixo = np.zeros(al.shape, bool); kz = int(4.2 * G * K); baixo[:-kz] = al[kz:] < .5; baixo[-kz:] = True; so_ = risco(ds - 2.0, 1.1) * baixo * (Sh > 26 * G) * dentro; o = o * (1 - .55 * so_[..., None]) + np.float32([128, 236, 255]) * .55 * so_[..., None]
        pode = np.float32(~(mao | veste | (m & ~M))); pode = cv2.remap(pode, X.astype(np.float32), Y.astype(np.float32), cv2.INTER_LINEAR)
        if borda.sum() > 5 and w < 17 * G and comp > 24 * G and not (n == "run_4" and comp < 36 * G):
            topo_ = lambda tx: alto + nn * (mc + tx) + u * (np.percentile((P - alto) @ u, 3) + 3.2 * G)
            lat = [(-.86, 2.5, 7.5), (.86, 2.5, 7.5)] + ([(-.32, 3.0, 10.), (.32, 3.0, 10.)] if costas else [(np.clip(tf / w - .46, -.7, .7), 3.0, 10.5), (np.clip(tf / w + .46, -.7, .7), 3.0, 10.5), (tf / w, 4.6, 16.5)])
            Mp = dil(M, 7)
            for tx, lg, at in lat:
                bx, by = topo_(tx * w) + u * 1.5 * G
                if not Mp[int(np.clip(by, 0, H - 1)), int(np.clip(bx, 0, W - 1))]: continue
                o, al = esp(o, al, X, Y, topo_(tx * w), -u + nn * tx * .22, lg * G, at * G, pode, -.10 if abs(tx) > .7 else 0)
        # asinhas no tornozelo, para trás ou para fora
        if comp > 30 * G and so and not caido:
            fora = np.sign(c["c"][0] - meio) or 1.; tr = np.float32({2: (-1, -.15), 6: (1, -.15), 1: (-1, 0), 7: (1, 0), 3: (-1, -.1), 5: (1, -.1)}.get(d, (fora, 0))); an = cano.mean(0) + u * 3.5 * G if len(cano) > 8 else P.mean(0); lar = np.abs((P[(sv > 14 * G) & (sv < 27 * G)] - an) @ nn); b0 = an + tr * (np.percentile(lar, 88) - 2.6 * G)
            for i_, (dy, at) in enumerate(((4.6, 8.0), (1.6, 11.), (-1.6, 14.), (-4.8, 16.5))): o, al = esp(o, al, X, Y, b0 + np.float32([0, dy * G]), tr * (1., 1.)[0] + np.float32([0, -.42 - .30 * i_]), 2.35 * G, at * G, pode, .06 - .05 * (i_ % 2))
        z = junta4(o, al, H, W, x0, y0, x1, y1); fim = z + fim * (1 - z[..., 3:] / 255)
    return fim
# ---------------------------------------------------------------- Colar da Noite
NOITE = np.float32([[24, 6, 60], [66, 22, 140], [112, 52, 214], [158, 98, 250], [208, 168, 255], [255, 246, 255]])
_O = np.array(Image.open(R + "assets/jin/ambar_ombreira.webp"))[..., 3]; _JO = json.load(open(R + "data/ambar.json"))["ombreira"]
def ombro(n, t, H, W):
    m = np.zeros((H, W), bool); q = _JO.get(n, {}).get(str(t))
    if q: x, y, w, h, ox, oy = q[:6]; m[oy:oy + h, ox:ox + w] = _O[y:y + h, x:x + w] > 190
    return m
CAIDO = {2: (192, 248), 3: (196, 282), 11: (144, 304), 26: (146, 222), 27: (136, 240), 34: (190, 242), 35: (190, 250), 42: (222, 232), 43: (208, 242), 50: (224, 228), 51: (244, 292), 59: (224, 306)}
PAD = {2: 17, 3: 9, 4: 2, 5: -1, 6: -18}; ALT = {"feral": 74}
def lacos(n, d, Q, le):
    """o cordão dourado da gola em cada quadro: é dele que o colar pende (onde some atrás do braço, vai pela cabeça e pelos quadros vizinhos)"""
    C_, B_ = {}, {}
    for t in Q:
        q = le(t); cb = A.cabeca(*[A.cores(q)[i] for i in (0, 4, 2)]); G = 1. if q.shape[0] == 256 else 1.2; H, W = q.shape[:2]
        if n == "feral" and t % 8 in (2, 3) and t not in CAIDO: continue
        if cb is None: continue
        hs = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV).astype(int); h, s, v = [hs[..., i] for i in range(3)]; m = (q[..., 3] > 110) & (h > 11) & (h < 30) & (s > 95) & (v > 118); az = (q[..., 2].astype(int) > q[..., 0].astype(int) + 5) | (v < 60); b = cb[0]["b"]; B_[t] = (b[0] + b[2] / 2, float(b[1]), G, cb[0]["c"])
        C_[t] = [(e["c"], e["a"]) for e in A.comps(dil(m, 3), 34) if e["a"] < 270 * G * G and e["b"][2] < 26 * G and az[dil(e["m"], 7) & ~e["m"]].mean() > .22]
    P = {}
    for volta in (0, 1):
        ref = (PAD[d], ALT.get(n, 92 if n[0] != "r" or n[1] not in "123" else 88)) if not volta or len(P) < max(3, len(B_) * .3) else tuple(np.median([((P[t][0] - B_[t][0]) / B_[t][2], (P[t][1] - B_[t][1]) / B_[t][2]) for t in P], axis=0)); P = {}
        for t in B_:
            cx, y, G, _ = B_[t]; al = np.float32([cx + ref[0] * G, y + ref[1] * G]) if not (n == "feral" and t in CAIDO) else np.float32(CAIDO[t]); e = min(C_[t], key=lambda e: np.hypot(*(e[0] - al)), default=None); lim = (13 if not volta else 10) * G if t not in CAIDO or n != "feral" else 26
            if e is not None and np.hypot(*(np.float32(e[0]) - al)) < lim: P[t] = np.float32(e[0])
    ts = [t for t in Q if t in B_]; o = {}
    for i, t in enumerate(ts):
        cx, y, G, _ = B_[t]; base = np.float32([cx, y])
        if t in P: o[t] = P[t]; continue
        if n == "feral" and t in CAIDO: o[t] = np.float32(CAIDO[t]); continue
        viz = [(j, ts[(i + j) % len(ts)]) for j in range(-6, 7) if j and ts[(i + j) % len(ts)] in P]; viz = sorted(viz, key=lambda e: abs(e[0]))[:4]
        o[t] = base + (np.average([(P[k] - np.float32(B_[k][:2])) / B_[k][2] for _, k in viz], axis=0, weights=[1 / abs(j) for j, _ in viz]) if viz else np.float32(ref)) * G
    if len(ts) > 12:                                                                          # tira o tremor de um quadro para o outro
        z = {t: o[t] - np.float32(B_[t][:2]) for t in ts}; o = {t: np.float32(B_[t][:2]) + .25 * z[ts[i - 1]] + .5 * z[t] + .25 * z[ts[(i + 1) % len(ts)]] for i, t in enumerate(ts)}
    return o, {t: B_[t][3] for t in B_}
_LC = {}
def laco(n, d, t):
    if (n, d) not in _LC: f, c, co, S = A.folhas()[n]; Q = [x[1] for x in S if x[0] == d][0]; _LC[n, d] = (*lacos(n, d, list(Q), A.le(f, c, co)), list(Q))
    return _LC[n, d]
PONTAS = {2: [(-19, -13)], 3: [(-17, -13), (8, -13)], 4: [(-12.5, -14), (12.5, -14)], 5: [(-8, -13), (15, -12)], 6: [(17, -13)]}
def pinta_colar(n, q, d, t):
    H, W = q.shape[:2]; fim = np.zeros((H, W, 4), np.float32)
    if d not in PONTAS: return fim
    O, Cb, Q = laco(n, d, t)
    if t not in O: return fim
    G = 1. if W == 256 else 1.2; L = O[t]; deitado = n == "feral" and t in CAIDO; dn = np.float32([0, 1])
    if deitado: dn = L - np.float32({3: (196, 320), 11: (104, 316), 59: (256, 316)}.get(t, Cb[t])); dn /= max(float(np.hypot(*dn)), 1)
    ln = np.float32([dn[1], -dn[0]]); i_ = Q.index(t); bal = {"run": .20, "wal": .10}.get(n[:3], 0.) * np.sin(4 * np.pi * i_ / len(Q)) + (.10 * np.sin(2 * np.pi * i_ / len(Q)) if n[0] == "r" and n[1] in "0123" else 0.)
    dp = dn * np.cos(bal) + ln * np.sin(bal); lp = np.float32([dp[1], -dp[0]])
    x0, y0, x1, y1 = int(max(L[0] - 34 * G, 0)), int(max(L[1] - 34 * G, 0)), int(min(L[0] + 34 * G, W)), int(min(L[1] + 40 * G, H)); X, Y = T_.grade(x0, y0, x1, y1); o = np.zeros(X.shape + (3,), np.float32); al = np.zeros(X.shape, np.float32)
    argola = L + dn * 4.5 * G + ln * (0 if d != 2 else -.5) * G
    # corrente: elos de prata que acompanham o peito
    for a_ in PONTAS[d]:
        p0 = L + ln * a_[0] * G + dn * a_[1] * G; p1 = p0 * .45 + argola * .55 + (dn * 4.6 - ln * np.sign(-a_[0]) * 3.0) * G; u = np.linspace(0, 1, 60)[:, None]; C_ = (1 - u) ** 2 * p0 + 2 * u * (1 - u) * p1 + u * u * argola; comp = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(C_, axis=0).T))]); ne = max(int(comp[-1] / (2.55 * G)), 3)
        for passada in (0, 1):
            for k in range(ne + 1):
                s = comp[-1] * k / ne; c = np.float32([np.interp(s, comp, C_[:, 0]), np.interp(s, comp, C_[:, 1])]); j = min(int(np.searchsorted(comp, s)), 58); v = C_[j + 1] - C_[max(j - 1, 0)]; v = v / max(float(np.hypot(*v)), 1e-3); a = (X - c[0]) * v[0] + (Y - c[1]) * v[1]; b = -(X - c[0]) * v[1] + (Y - c[1]) * v[0]; lg = (1.25 if k % 2 else .85) * G; r = np.hypot(a / (1.7 * G), b / lg)
                if passada == 0: m = np.hypot(a / (2.5 * G), b / (lg + .85 * G)) < 1; o[m] = PRATA[0]; al = np.maximum(al, m)
                else: m = r < 1; z = np.clip(.62 - b / lg * .30 * np.sign(v[0] or 1) - (.0 if k % 2 else .16), 0, .99); o = np.where(m[..., None], T_.tom(z, PRATA), o); al = np.maximum(al, m)
    # pingente: a lua de prata abraçando a ametista
    fx = {2: .80, 6: .80, 3: .92, 5: .92}.get(d, 1.); R1 = 7.6 * G; c = argola + dp * (R1 + 1.4 * G); a = ((X - c[0]) * lp[0] + (Y - c[1]) * lp[1]) / fx; b = (X - c[0]) * dp[0] + (Y - c[1]) * dp[1]; r = np.hypot(a, b); vz = np.hypot(a - 2.9 * G, b + 1.6 * G); lua = (r < R1) & (vz > 5.3 * G)
    bo = (r < R1 + 1.0 * G) & (vz > 4.2 * G) | (np.hypot(a - 2.7 * G, b + 1.2 * G) < 5.1 * G); o[bo] = PRATA[0]; al = np.maximum(al, bo)
    arg = np.hypot(X - argola[0], Y - argola[1]); m = arg < 2.3 * G; o[m] = PRATA[0]; al = np.maximum(al, m); m = (arg < 1.6 * G); o = np.where(m[..., None], T_.tom(np.clip(.75 - (Y - argola[1]) / (4 * G), 0, .99), PRATA), o)
    meio_ = (R1 - r) / np.maximum(R1 - r + vz - 5.3 * G, .1); z = np.clip(.58 - .26 * (a + b) / R1 + .34 * (1 - np.abs(meio_ - .5) * 2) - .10, .05, .99); o = np.where(lua[..., None], T_.tom(z, PRATA), o)
    an = np.arctan2(b, a); grav = lua & (np.abs(meio_ - .5) < .10) & (np.sin(an * 11) > .2); o = np.where(grav[..., None], PRATA[1], o)
    ga, gb = a - 2.7 * G, b + 1.2 * G; gr = np.hypot(ga, gb); ang = np.arctan2(gb, ga); fac = np.floor((ang + np.pi) / (np.pi / 4)); octo = gr * np.cos((ang + np.pi) % (np.pi / 4) - np.pi / 8); gem = octo < 4.0 * G; mesa = octo < 1.9 * G; lz = np.float32([.30, .58, .86, .74, .46, .30, .16, .20])[np.clip(fac, 0, 7).astype(int)]; z = np.where(mesa, .56 - .18 * (ga + gb) / (2 * G), lz)
    o = np.where(gem[..., None], T_.tom(np.clip(z, .02, .99), NOITE), o); ar = gem & (np.abs(octo - 1.9 * G) < .32 * G); o = np.where(ar[..., None], NOITE[4], o); br = np.hypot(ga + 1.5 * G, gb + 1.7 * G) < .85 * G; o = np.where(br[..., None], 255., o)
    gt = np.hypot((X - c[0] - dp[0] * (R1 + 2.2 * G)) , (Y - c[1] - dp[1] * (R1 + 2.2 * G))); pg = (gt < 1.9 * G); o[pg] = PRATA[0]; al = np.maximum(al, pg); o = np.where((gt < 1.15 * G)[..., None], NOITE[3], o)
    cam = junta4(o, al, H, W, x0, y0, x1, y1); a_, prata, pele, couro, cabelo, vv = A.cores(q); az = a_ & (q[..., 2].astype(int) > q[..., 0].astype(int) + 5); tapa = np.zeros((H, W), bool)
    for m_, mi in ((pele, 150), (cabelo, 160)):
        for e in A.comps(m_ & ~az, int(mi * G)):
            if np.hypot(*(np.float32(e["c"]) - L)) > 13 * G and (deitado or m_ is pele or e["b"][1] < L[1] - 24 * G): tapa |= e["m"]
    if n[0] == "r" and n[1] in "0123":                                                        # o clarão das garras passa na frente
        for e in A.comps(cv2.morphologyEx(np.uint8(a_ & (q[..., 0] > 222) & (q[..., 1] > 168)), cv2.MORPH_OPEN, EL(3)), 160): tapa |= dil(e["m"], 13)
    om = ombro(n, t, H, W); mao = luvas(n, t, H, W); tapa = dil(tapa, 3) | dil(om, 3) | dil(mao, 3); tapa |= ~dil(a_, 5 if not deitado else 3)
    pode = cv2.GaussianBlur(np.float32(~tapa), (0, 0), .5) * ~tapa; cam = cam * pode[..., None]
    if cam[..., 3].sum() < 255 * 26: return fim
    so = cv2.GaussianBlur(cv2.warpAffine(cam[..., 3] / 255, np.float32([[1, 0, 1.2 * G], [0, 1, 1.8 * G]]), (W, H)), (0, 0), 1.0 * G) * .5 * (a_ & ~tapa) * (1 - cam[..., 3] / 255); cam[..., :3] += np.float32([12, 8, 26]) * so[..., None]; cam[..., 3] += so * 255; return cam
import botas_ref as BR
NOME = {4: ("frente_e", "frente_d"), 0: ("costas_e", "costas_d"), 6: ("lado6",) * 2, 2: ("lado2",) * 2, 5: ("tresq5",) * 2, 3: ("tresq5*",) * 2, 1: ("atras1",) * 2, 7: ("atras1*",) * 2}
REP = {4: 27., 0: 27., 2: 37., 6: 37., 5: 35., 3: 35., 1: 34., 7: 34.}
def mede(M, D, perna, v, d, G, n, W):
    """boca do cano, calcanhar e ponta do pé de uma perna (M = a bota antiga)"""
    ys, xs = np.nonzero(M); P = np.float32([xs, ys]).T; dm = D[M]; borda = M & dil(perna & (v > 34), 9) & (D < np.percentile(dm[dm < 900], 22) + 5 * G if (dm < 900).any() else False)
    if borda.sum() < 6: borda = M & (D <= np.percentile(dm, 10))
    S = geodesica(M, borda); sv = np.where(S[M] > 88, 88, S[M]); comp = float(np.percentile(sv, 98)); alto = P[sv < 7 * G].mean(0) if (sv < 7 * G).sum() > 6 else P.mean(0); cano = P[(sv > 9 * G) & (sv < 25 * G)]
    u = (cano.mean(0) if len(cano) > 12 else P.mean(0)) - alto; L_ = float(np.hypot(*u)); u = u / L_ if L_ > 3 else np.float32([0, 1]); _, F = BR.arte(NOME[d][0]); T, Hh, Oo = F; ft = (Oo - Hh) / np.hypot(*(Oo - Hh)); cl = float(np.hypot(*(Oo - Hh)))
    rot = np.arctan2(u[1], u[0]) - np.pi / 2; R_ = lambda x: np.float32([[np.cos(x), -np.sin(x)], [np.sin(x), np.cos(x)]]); pe_ = P[sv > max(comp * .52, comp - 24 * G)]; f = R_(rot) @ ft
    if d not in (0, 4) and len(pe_) > 40:
        z = pe_ - pe_.mean(0); ev, V = np.linalg.eigh(z.T @ z / len(z))
        if ev[1] > 1.35 * ev[0]: e = V[:, 1] * np.sign(V[:, 1] @ ft or 1); dv = np.arctan2(ft[0] * e[1] - ft[1] * e[0], ft @ e); f = R_(np.clip(.35 * rot + .65 * dv, -1.35, 1.35)) @ ft
    f = f / np.hypot(*f); w = np.float32([-f[1], f[0]]); w = w if w @ u > 0 else -w
    if len(pe_) < 20: pe_ = P
    lo, hi = np.percentile(pe_ @ f, (2, 98)); bx = np.percentile(pe_ @ w, 97.5); rep = REP[d] * G * (1.08 if W == 384 else 1.); la = np.clip((hi - lo) * 1.10, rep * .92, rep * 1.10); cm = (lo + hi) / 2
    if d not in (0, 4): cm = hi - la / 2 + .035 * la
    H2, O2 = f * (cm - la / 2) + w * (bx + .8 * G), f * (cm + la / 2) + w * (bx + .8 * G); T2 = alto + u * 1.0 * G; ideal = float(abs((T - (Hh + Oo) / 2) @ np.float32([-ft[1], ft[0]]))) * la / cl; alt = float((f * cm + w * bx - T2) @ w)
    if alt < ideal * .56: T2 = f * float(T2 @ f) + w * (bx - ideal * .56)
    if alt > ideal * 1.18: T2 = T2 + w * (alt - ideal * 1.18)
    return np.float32([T2, H2, O2])
def poe_bota(nome, E, H, W, K3=3):
    art, F = BR.arte(nome); Af = cv2.getAffineTransform(np.float32(F), (np.float32(E) + .5) * K3 - .5); esc = np.hypot(*(E[2] - E[1])) / np.hypot(*(F[2] - F[1])); cam = cv2.warpAffine(art, np.float32(Af), (W * K3, H * K3), flags=cv2.INTER_LINEAR)
    return cv2.resize(cam, (W, H), interpolation=cv2.INTER_AREA)
_EN = {}
def encaixes(n, d):
    """segue as duas pernas pela animação: onde uma cobre a outra, o encaixe vem dos quadros vizinhos e é ajustado ao desenho"""
    if (n, d) in _EN: return _EN[n, d]
    f, c, co, S = A.folhas()[n]; Q = [x[1] for x in S if x[0] == d][0]; Q = list(Q); le = A.le(f, c, co); cic = n[:3] in ("run", "wal", "idl"); X = {}
    for t in Q:
        q = le(t); H, W = q.shape[:2]
        if n == "feral" and t % 8 in (2, 3): continue
        B = botas_de(n, q, d, t)
        if B is None or not B[0].any(): continue
        m, calca, D, ouro, (h, s_, v), G, pernas = B; Cs = [e for e in A.comps(m, int(120 * G)) if e["c"][1] > np.nonzero(q[..., 3] > 110)[0].max() - 78 * G]; X[t] = (m, D, pernas & ~m, v, G, Cs, H, W)
    ar = [e["a"] for x in X.values() if len(x[5]) == 2 for e in x[5]]; med = float(np.median(ar)) if ar else 1300.; ok = {}
    for t, (m, D, perna, v, G, Cs, H, W) in X.items():
        if len(Cs) == 2 and all(.60 * med < e["a"] < 1.45 * med for e in Cs): ok[t] = [mede(e["m"], D, perna, v, d, G, n, W) for e in Cs]
    o = {}; N = len(Q); ts = [t for t in Q if t in ok]
    if len(ts) >= 3 and n != "jump" and n[:3] != "cas" and n != "feral" and n != "idle_first":
        idx = {t: i for i, t in enumerate(Q)}; cen = lambda E: E.mean(0); tr = {ts[0]: ok[ts[0]]}; vel = [np.zeros(2, np.float32)] * 2; seq = ts[1:]
        def veloc(t, par):                                                                    # velocidade a partir do vizinho limpo ao lado
            for s in (1, -1):
                k = Q[(idx[t] + s) % N] if cic or 0 <= idx[t] + s < N else None
                if k in ok:
                    r = []
                    for E in par: z = min(ok[k], key=lambda e: np.hypot(*(cen(e) - cen(E)))); r.append((cen(z) - cen(E)) * s)
                    return r
            return [np.zeros(2, np.float32)] * 2
        ant = ts[0]
        for t in seq:
            g = idx[t] - idx[ant]; va, vb = veloc_tras(ant, tr, Q, idx, ok, cen, veloc), veloc(t, ok[t]); a_, b_ = tr[ant], ok[t]; cu = lambda i, k: np.hypot(*((cen(a_[i]) + va[i] * g / 2) - (cen(b_[k]) - vb[k] * g / 2)))
            tr[t] = [b_[0], b_[1]] if cu(0, 0) + cu(1, 1) <= cu(0, 1) + cu(1, 0) else [b_[1], b_[0]]; ant = t
        troca = False
        if cic:                                                                                # fecha o ciclo
            a_, b_ = tr[ts[-1]], tr[ts[0]]; g = N - idx[ts[-1]] + idx[ts[0]]; va, vb = veloc(ts[-1], a_), veloc(ts[0], b_); cu = lambda i, k: np.hypot(*((cen(a_[i]) + va[i] * g / 2) - (cen(b_[k]) - vb[k] * g / 2))); troca = cu(0, 0) + cu(1, 1) > cu(0, 1) + cu(1, 0)
        base = [np.max([tr[t][i][1:, 1].mean() for t in ts]) for i in (0, 1)]
        if DBG: print(n, d, "limpos", len(ts), "de", N, "troca", troca, "base", base)
        for t in Q:
            if t not in X: continue
            if t in tr: o[t] = [(i, tr[t][i]) for i in (0, 1)]; continue
            i0 = idx[t]; a = next((k for k in range(1, N) if (cic or i0 - k >= 0) and Q[(i0 - k) % N] in tr), None); b = next((k for k in range(1, N) if (cic or i0 + k < N) and Q[(i0 + k) % N] in tr), None)
            if a is None or b is None or a + b > 9: continue
            ta, tb = Q[(i0 - a) % N], Q[(i0 + b) % N]; volta = troca and (i0 - a < 0 or i0 + b >= N); Ea = tr[ta]; Eb = tr[tb][::-1] if volta else tr[tb]; va, vb = veloc(ta, Ea), veloc(tb, Eb); L = a + b; x = a / L; r = []
            for i in (0, 1): h00, h10, h01, h11 = 2 * x ** 3 - 3 * x * x + 1, x ** 3 - 2 * x * x + x, -2 * x ** 3 + 3 * x * x, x ** 3 - x * x; r.append((i if i0 - a >= 0 or not troca else 1 - i, h00 * Ea[i] + h10 * L * va[i] + h01 * Eb[i] + h11 * L * vb[i]))
            o[t] = r
        perto = int(np.argmax(base))
        for t in o:
            o[t] = [(NOME[d][0 if t_i(o[t], i) else 1], E, i == perto) for i, E in o[t]] if d in (0, 4) else [(NOME[d][0], E, i == perto) for i, E in o[t]]; o[t].sort(key=lambda e: e[2] if d not in (0, 4) else e[1][1:, 1].mean())
            if t not in ok:                                                                    # encosta nos pixels da bota de verdade
                m, D, perna, v, G, Cs, H, W = X[t]
                for _ in (0, 1):
                    for z in range(len(o[t])):
                        mk = [poe_bota(e[0], e[1], H, W, 1)[..., 3] > 90 for e in o[t]]; outro = np.zeros((H, W), bool)
                        for y, k in enumerate(mk):
                            if y != z: outro |= k
                        best = max(((float(((np.roll(mk[z], (dy, dx), (0, 1)) | outro) & m).sum()) - .7 * float((np.roll(mk[z], (dy, dx), (0, 1)) & ~m).sum()) - .8 * (dx * dx + dy * dy), dx, dy) for dx in range(-7, 8) for dy in range(-7, 8)), key=lambda e: e[0]); o[t][z] = (o[t][z][0], o[t][z][1] + np.float32([best[1], best[2]]), o[t][z][2])
    for t, (m, D, perna, v, G, Cs, H, W) in X.items():
        if t in o: continue
        Cs = [e for e in Cs if e["a"] > 260 * G * G] or Cs; meio = np.mean([e["c"][0] for e in Cs]) if len(Cs) > 1 else np.nonzero(m)[1].mean(); r = []
        for e in Cs: E = mede(e["m"], D, perna, v, d, G, n, W); r.append((NOME[d][0 if e["c"][0] < meio or len(Cs) == 1 else 1], E, False))
        o[t] = sorted(r, key=lambda e: e[1][1:, 1].mean())
    _EN[n, d] = {t: (o[t], X[t]) for t in o}; return _EN[n, d]
def t_i(par, i): return dict((k, E) for k, E in par)[i][:, 0].mean() < dict((k, E) for k, E in par)[1 - i][:, 0].mean()
def veloc_tras(t, tr, Q, idx, ok, cen, veloc):
    return veloc(t, tr[t])
def pinta_bota_ref(n, q, d, t):
    """encaixa a bota da folha em cada perna. O que sobra da bota antiga some do Jin (marcado com alfa 2/255, lido pelo shader)"""
    H, W = q.shape[:2]; fim = np.zeros((H, W, 4), np.float32)
    if n == "feral" and t % 8 in (2, 3): return pinta_botas(n, q, d, t)
    En = encaixes(n, d)
    if t not in En: return fim
    R_, (m, D, perna, v, G, Cs, H, W) = En[t]; a = q[..., 3] > 110; mao = luvas(n, t, H, W); veste = acha_botas(n, q, d, t)[1]; gy, gx = np.mgrid[0:H, 0:W].astype(np.float32); junto = np.zeros((H, W), bool); per = np.zeros((H, W), bool)
    for nome, E, _ in R_:
        cam = poe_bota(nome, E, H, W); bl = cv2.GaussianBlur(cam, (0, 0), .9); cam[..., :3] = np.clip(cam[..., :3] + (cam[..., :3] - bl[..., :3]) * .5, 0, cam[..., 3:])
        T2 = E[0]; u = E[1:].mean(0) - T2; alt = float(np.hypot(*u)); u /= max(alt, 1); s = (gx - T2[0]) * u[0] + (gy - T2[1]) * u[1]; tt = np.abs((gx - T2[0]) * -u[1] + (gy - T2[1]) * u[0])
        tapa = mao | veste | (perna & (np.hypot(gx - T2[0], gy - T2[1]) > 18 * G) & (s > -4 * G) & ~dil(m, 3)); cam = cam * (cv2.GaussianBlur(np.float32(~tapa), (0, 0), .4) * ~tapa)[..., None]
        junto |= dil(cam[..., 3] > 100, int(15 * G) | 1); per |= (s < 3.5 * G) & (s > -16 * G) & (tt < 12.5 * G); fim = cam + fim * (1 - cam[..., 3:] / 255)
    tudo = dil(m, 5) & a & ~mao & ~veste & ~(perna & (v > 58)); l = q[..., :3].astype(np.float32) @ np.float32([.3, .59, .11]) / 255
    longe = np.zeros((H, W), bool)
    for e in A.comps(tudo & (fim[..., 3] < 60) & ~junto, int(110 * G * G)): longe |= e["m"]
    calca_ = tudo & per; fun = np.zeros((H, W, 4), np.float32); CAL = np.float32([[24, 12, 12], [52, 27, 23], [82, 44, 36], [110, 60, 46], [128, 70, 53], [140, 78, 60]]); fun[..., :3] = T_.tom(np.clip(l * .9 + .10, 0, .95), CAL) * calca_[..., None]; fun[..., 3] = 255 * calca_; fim = fim + fun * (1 - fim[..., 3:] / 255)
    if longe.any(): old = pinta_botas(n, q, d, t) * dil(longe, 3)[..., None]; fim = fim + old * (1 - fim[..., 3:] / 255)
    some = tudo & ~calca_ & ~longe & (fim[..., 3] < 250); fim[..., 3] = np.where(some, np.maximum(fim[..., 3], 2.), np.where(fim[..., 3] < 7, 0, fim[..., 3])); fim[..., :3] = np.where((fim[..., 3] < 7)[..., None], 0, fim[..., :3]); pinta_bota_ref.some = some; return fim
def junta(q, *cs):
    a = q[..., 3:] / 255.; f = q[..., :3] * a; al = a
    for c in cs: k = c[..., 3:] / 255; f = c[..., :3] + f * (1 - k); al = k + al * (1 - k)
    return f, al
def tira(q, cam):
    if hasattr(pinta_bota_ref, 'some') and pinta_bota_ref.some.shape == q.shape[:2]: q = q.copy(); q[..., 3] = np.where(pinta_bota_ref.some, 0, q[..., 3])
    return q
def mostra(quais, out, cols, z=2, alt=112, larg=150, dy=0, fun=None):
    F = A.folhas(); L = []
    for n, k in quais:
        f, c, co, S = F[n]; q = A.le(f, c, co)(k); d = [x[0] for x in S if k in x[1]][0]; cam_ = (fun or pinta_bota_ref)(n, q, d, k); q = tira(q, cam_) if fun is None else q; r, a = junta(q, cam_); i = np.uint8(np.clip(r + np.array([74, 112, 82]) * (1 - a), 0, 255)); ys, xs = np.nonzero(q[..., 3] > 60); y1 = ys.max() + 6 + dy; cx = (xs.min() + xs.max()) // 2
        i = np.pad(i, ((0, 20), (120, 120), (0, 0)), mode="edge")[max(y1 - alt, 0):y1, cx + 120 - larg // 2:cx + 120 + larg // 2]; i = np.ascontiguousarray(cv2.resize(i, (larg * z, alt * z), interpolation=cv2.INTER_NEAREST)); cv2.putText(i, f"{n} {k}", (2, 12), 0, .4, (255, 255, 255), 1); L.append(i)
    while len(L) % cols: L.append(L[0] * 0)
    Image.fromarray(np.vstack([np.hstack(L[j:j + cols]) for j in range(0, len(L), cols)])).save(out)
if __name__ == "__main__" and "seg" in sys.argv:
    F = A.folhas(); L = []
    for n, ks in (("idle_4", (0,)), ("idle_5", (0,)), ("idle_6", (0,)), ("idle_0", (0,)), ("run_6", (0, 3, 6, 9, 12, 15, 18, 21)), ("run_4", (0, 3, 6, 9, 12, 15)), ("run_0", (0, 4, 8, 12)), ("walk_2", (0, 4, 8, 12)), ("walk_7", (0, 4, 8)), ("run_5", (0, 5, 10, 15)), ("jump", (1, 6, 9, 18, 19, 26)), ("cast_idle", (5, 13, 21)), ("r1_punhos", (0, 6)), ("r3_garras", (3, 8)), ("r2_pisadas", (4, 9)), ("r0_rugido", (6,)), ("feral", (2, 34, 43, 11))):
        f, c, co, S = F[n]; ga = A.le(f, c, co)
        for k in ks:
            d = [x[0] for x in S if k in x[1]][0]; q = ga(k); z = botas_de(n, q, d, k); al = q[..., 3:] / 255.; i = q[..., :3] * al + np.array([74, 112, 82]) * (1 - al)
            if z: i = np.where(z[0][..., None], i * .55 + np.array([0, 230, 255]) * .45, i)
            ys, xs = np.nonzero(q[..., 3] > 60); y1 = ys.max() + 4; cx = (xs.min() + xs.max()) // 2; i = np.pad(np.uint8(i), ((0, 20), (90, 90), (0, 0)), mode="edge")[y1 - 104:y1, cx + 90 - 72:cx + 90 + 72]; i = np.ascontiguousarray(cv2.resize(i, None, fx=2, fy=2, interpolation=0)); cv2.putText(i, f"{n} {k}", (2, 12), 0, .4, (255, 255, 255), 1); L.append(i)
    while len(L) % 9: L.append(L[0] * 0)
    Image.fromarray(np.vstack([np.hstack(L[j:j + 9]) for j in range(0, len(L), 9)])).save("/tmp/z.png")
if __name__ == "__main__" and "perto" in sys.argv:
    mostra([("idle_4", 0), ("idle_5", 0), ("idle_6", 0), ("idle_0", 0), ("run_6", 6), ("r1_punhos", 0)], "/tmp/z.png", 3, 6, 72, 120)
if __name__ == "__main__" and "passos" in sys.argv:
    mostra([("run_6", k) for k in (0, 3, 9, 12, 15, 18, 21)] + [("run_4", k) for k in (0, 3, 6, 9, 15)] + [("run_0", k) for k in (0, 4, 8, 12)] + [("walk_2", k) for k in (0, 4, 8, 12)] + [("walk_7", k) for k in (0, 4)] + [("run_5", k) for k in (0, 5, 10, 15)] + [("jump", k) for k in (1, 6, 9, 18, 19, 26)] + [("cast_idle", 13), ("r1_punhos", 6), ("r3_garras", 8), ("r2_pisadas", 4), ("r2_pisadas", 9), ("r0_rugido", 6), ("feral", 2), ("feral", 34), ("feral", 43), ("feral", 11)], "/tmp/z.png", 9)
if __name__ == "__main__" and "caido" in sys.argv: mostra([("feral", k) for k in range(64) if k % 8 in (2, 3)] + [("jump", k) for k in range(1, 33, 4)], "/tmp/z.png", 8, 1.0 and 2, 150, 150)
if __name__ == "__main__" and "caido" in sys.argv: mostra([("feral", k) for k in range(64) if k % 8 in (2, 3)], "/tmp/z.png", 6, 2, 190, 230)
if __name__ == "__main__" and "colar" in sys.argv:
    mostra([("idle_4", 0), ("idle_3", 0), ("idle_5", 0), ("idle_2", 0), ("idle_6", 0), ("run_4", 3), ("run_6", 6), ("run_5", 5), ("walk_2", 4), ("jump", 18), ("jump", 9), ("cast_idle", 13), ("r1_punhos", 0), ("r2_pisadas", 4), ("r3_garras", 8), ("r1_garras", 5), ("feral", 34), ("feral", 43)], "/tmp/z.png", 6, 4, 90, 90, -88, pinta_colar)
def monta():
    """guarda só os recortes; quadros quase iguais reaproveitam o mesmo desenho; os pontos são de onde saem luz e faíscas"""
    P = {"botas": [], "colar": []}; J = {"botas": {}, "colar": {}}; ult = {}
    for n, (f, c, co, S) in A.folhas().items():
        le = A.le(f, c, co)
        for d, Q in S:
            for t in Q:
                q = le(t)
                for k, fun in (("botas", pinta_bota_ref), ("colar", pinta_colar)):
                    im = fun(n, q, d, t); a = im[..., 3] > 1; ys = np.nonzero(a.any(1))[0]
                    if not len(ys): continue
                    xs = np.nonzero(a.any(0))[0]; x0, y0, x1, y1 = int(xs[0]), int(ys[0]), int(xs[-1]) + 1, int(ys[-1]) + 1; cc = im[y0:y1, x0:x1]; ref = None
                    for p in ult.get((k, n, d), [])[-8:]:
                        pc = P[k][p]
                        if abs(pc.shape[0] - cc.shape[0]) <= 1 and abs(pc.shape[1] - cc.shape[1]) <= 1:
                            h, w = min(pc.shape[0], cc.shape[0]), min(pc.shape[1], cc.shape[1])
                            if np.abs(pc[:h, :w] - cc[:h, :w]).mean() < (7.5 if k == "botas" else 12): ref = p; break
                    if ref is None: ref = len(P[k]); P[k].append(cc); ult.setdefault((k, n, d), []).append(ref)
                    J[k].setdefault(n, {})[str(t)] = [ref, x0, y0]
        print(n, {k: len(P[k]) for k in P}, flush=True)
    saida = {}
    for k in P:
        ordem = sorted(range(len(P[k])), key=lambda i: -P[k][i].shape[0]); L = 4096 if k == "botas" else 2048; x = y = alt = 0; pos = {}
        for i in ordem:
            h, w = P[k][i].shape[:2]
            if x + w + 2 > L: x = 0; y += alt + 2; alt = 0
            pos[i] = (x, y, w, h); x += w + 2; alt = max(alt, h)
        A_ = np.zeros((y + alt, L, 4), np.float32); pt = {}
        for i, (x, y, w, h) in pos.items():
            A_[y:y + h, x:x + w] = P[k][i]; cs = sorted(A.comps(cv2.morphologyEx(np.uint8(P[k][i][..., 3] > 180), cv2.MORPH_CLOSE, EL(5)), 60), key=lambda e: -e["a"])[:2 if k == "botas" else 1]
            if k == "colar":
                v = P[k][i]; m = (v[..., 2] > 150) & (v[..., 2] > v[..., 1] * 1.5); g, xx = np.nonzero(m); pt[i] = [int(xx.mean()), int(g.mean())] if len(xx) > 4 else [w // 2, int(h * .7)]
            else: pt[i] = [int(v) for e in cs for v in e["c"]]
        a = A_[..., 3:] / 255; A_[..., :3] = np.where(a > .01, A_[..., :3] / np.maximum(a, .01), 0); Image.fromarray(np.uint8(np.clip(A_, 0, 255))).save(R + f"assets/jin/cristal_{k}.webp", lossless=True); print(k, A_.shape, len(P[k]), flush=True)
        saida[k] = {n: {t: [*pos[r], ox, oy, *pt[r]] for t, (r, ox, oy) in f.items()} for n, f in J[k].items()}
    json.dump(saida, open(R + "data/cristal.json", "w"), separators=(",", ":"))
if __name__ == "__main__" and "corre" in sys.argv:
    k = sys.argv[-1]; F = A.folhas()[k]; mostra([(k, t) for t in F[3][0][1]], "/tmp/z.png", 8, 2, 100, 130)
if __name__ == "__main__" and len(sys.argv) == 1: monta()
