"""Botas de Cristal em todos os quadros: usa os quadros desenhados (botas_gem) e leva as botas deles aos vizinhos parecidos,
perna por perna, medindo no próprio Jin quanto cada pé andou, girou e mudou de tamanho."""
import os, sys, json, cv2, numpy as np, pickle
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A, arte_cristal as C, botas_gem as B
R = A.R; F = A.folhas(); FAM = {4: 0, 0: 1, 2: 2, 6: 2, 3: 3, 5: 3, 1: 4, 7: 4}; S_ = 160; dil = C.dil
def frente(n, t, q, z=None):
    """o que passa na frente das botas: mãos, túnica, cauda e clarões"""
    H, W = q.shape[:2]; m = C.luvas(n, t, H, W)
    if n[0] == "r" and n[1] in "0123" and n[2] == "_":
        cl = (q[..., 3] > 100) & (q[..., 0] > 190) & (q[..., 1] > 180) & (q[..., 2] > 165)
        for e in A.comps(cv2.morphologyEx(np.uint8(cl), cv2.MORPH_OPEN, C.EL(3)), 90): m |= dil(e["m"], 3)
    return m
def extrai(n, t, d, q, z):
    """camada das botas (RGBA pré-multiplicada) e a região trocada"""
    H, W = q.shape[:2]; G = 1. if W == 256 else 1.2; a = q[..., 3] / 255.; en = C.botas_de(n, q, d, t); m = en[0] if en is not None else np.zeros((H, W), bool); za = z[..., 3] / 255; c = z[..., :3] / np.maximum(za, .05)[..., None]; r, g, b = [c[..., i] for i in range(3)]
    rox = (np.minimum(r, b) - g > 16) & (b > r * .75) & (g < 150); r2 = np.where(rox, np.minimum(r, g + 10), r); b2 = np.where(rox & (g < 60), np.minimum(b, g * 1.7 + 26), b); c = np.dstack([r2, g, b2]); az = (b2 > r2 + 22) & (za > .5)
    dif = np.abs(c - q[..., :3]).max(-1) * (za > .5) * (a > .5) + 200 * ((za > .5) != (a > .5)); livre = n == "feral" or "pisadas" in n or not m.any(); perto = dil(m, int(31 * G) | 1) | livre; m_ = m; m = m & dil(az & (np.float32(q[..., 2]) < q[..., 0] + 8), 25) if livre else m; nova = perto & ((az & (np.float32(q[..., 2]) < q[..., 0] + 8)) | m); nova = cv2.morphologyEx(np.uint8(nova), cv2.MORPH_CLOSE, C.EL(11 if livre else 7)) > 0; Rg = np.zeros((H, W), bool)
    for e in A.comps(nova, int(60 * G)): Rg |= e["m"] & (not livre or cv2.erode(np.uint8(e["m"] & (az | m)), C.EL(5)).sum() > 12)
    Rg = dil(Rg, 3) | (dil(Rg, 7) & (dif > 38)); Rg &= ~frente(n, t, q) | az; f = cv2.GaussianBlur(np.float32(Rg), (0, 0), .6); za = np.clip((za - .25) * 1.5, 0, 1); bl = cv2.GaussianBlur(np.float32(c), (0, 0), 1.); c = np.clip(c + (c - bl) * .45, 0, 255); al = za * f
    return np.dstack([c * al[..., None], al * 255]).astype(np.float32), Rg, (m_ if not livre or n != "feral" else Rg)
def norma(q, m, G):
    """recorte das pernas na mesma escala, centrado nas botas"""
    ys, xs = np.nonzero(m); cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2; return np.float32([[1 / G, 0, S_ / 2 - cx / G], [0, 1 / G, S_ / 2 - cy / G]])
def cinza(q): a = q[..., 3:] / 255.; return cv2.cvtColor(np.uint8(np.clip(q[..., :3] * a + np.float32([70, 150, 90]) * (1 - a), 0, 255)), cv2.COLOR_RGB2GRAY)
class Pose:
    def __init__(s, n, t, d, q, m, cam=None, esp=False):
        G = 1. if q.shape[0] == 256 else 1.2; s.n, s.t, s.d, s.G, s.M = n, t, d, G, norma(q, m, G); w = lambda e, f=cv2.INTER_AREA: cv2.warpAffine(e, s.M, (S_, S_), flags=cv2.INTER_LINEAR); s.g = cinza(w(np.float32(q))).astype(np.float32); s.m = w(np.float32(m)); s.cam = cv2.warpAffine(cam, s.M, (S_, S_), flags=cv2.INTER_CUBIC) if cam is not None else None
        if esp: s.g = s.g[:, ::-1].copy(); s.m = s.m[:, ::-1].copy(); s.cam = s.cam[:, ::-1].copy() if cam is not None else None
        s.b = cv2.GaussianBlur(s.m, (0, 0), 1.2); s.fam = FAM[d]; s.lado = (d in (5, 6, 7)) != esp; s.cs = sorted(A.comps(s.m > .5, 260), key=lambda e: -e["a"])
def erro(g0, m0, gt, mt):
    u = np.maximum(cv2.GaussianBlur(m0, (0, 0), 1), cv2.GaussianBlur(mt, (0, 0), 1)) > .25; return float((np.minimum(np.abs(g0 - gt), 70)[u]).mean() + 45 * np.abs(m0 - mt)[u].mean())
def ecc(gt, gk, w, modo, m, it=60):
    try: return cv2.findTransformECC(cv2.GaussianBlur(gt, (0, 0), 1), cv2.GaussianBlur(gk, (0, 0), 1), w.copy(), modo, (3, it, 1e-4), np.uint8(m), 1)[1]
    except cv2.error: return w
def leva(k, a):
    """k: pose desenhada, a: pose alvo -> camada das botas na pose alvo, e o erro medido no Jin"""
    I = np.float32([[1, 0, 0], [0, 1, 0]]); wa = lambda e, w, f=cv2.INTER_LINEAR: cv2.warpAffine(e, w, (S_, S_), flags=f | cv2.WARP_INVERSE_MAP); op = []
    e0 = erro(k.g, k.m, a.g, a.m); op.append((e0 + .4, k.cam)); zona = dil((a.m > .4) | (k.m > .4), 9)
    w = ecc(a.g, k.g, I, cv2.MOTION_AFFINE, zona)
    if .8 < w[0, 0] * w[1, 1] < 1.25: op.append((erro(wa(k.g, w), wa(k.m, w), a.g, a.m), wa(k.cam, w, cv2.INTER_CUBIC)))
    dis = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); dis.setFinestScale(0); up = lambda e: np.uint8(np.clip(cv2.resize(e, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC), 0, 255)); fl = cv2.resize(dis.calc(up(a.g), up(k.g), None), (S_, S_), interpolation=cv2.INTER_AREA) / 2; gy, gx = np.mgrid[0:S_, 0:S_].astype(np.float32)
    for sg in (4., 8.):
        f = cv2.GaussianBlur(fl * zona[..., None], (0, 0), sg) / np.maximum(cv2.GaussianBlur(np.float32(zona), (0, 0), sg), .05)[..., None]; rm = lambda e, i=cv2.INTER_LINEAR: cv2.remap(e, gx + f[..., 0], gy + f[..., 1], i); j = [np.gradient(f[..., i]) for i in (0, 1)]; pz = (rm(k.cam)[..., 3] > 60); dt = np.maximum.reduce([np.abs(j[0][0]), np.abs(j[0][1]), np.abs(j[1][0]), np.abs(j[1][1])])[pz] if pz.any() else np.ones(1); est = float(np.percentile(dt, 90)); op.append((erro(rm(k.g), rm(k.m), a.g, a.m) + 34 * max(est - .08, 0), rm(k.cam, cv2.INTER_CUBIC)))
    if len(k.cs) == 2 and len(a.cs) == 2:                                                       # duas botas soltas nos dois quadros: cada uma vai sozinha
        for par in ((0, 1), (1, 0)):
            tg, tm, tc = np.full((S_, S_), 0., np.float32), np.zeros((S_, S_), np.float32), np.zeros((S_, S_, 4), np.float32); d0 = [cv2.distanceTransform(np.uint8(~c["m"]), cv2.DIST_L2, 5) for c in k.cs]; ruim = False; fund = np.ones((S_, S_), np.float32)
            for i in sorted((0, 1), key=lambda i: a.cs[par[i]]["b"][1] + a.cs[par[i]]["b"][3]):
                ck, ca = k.cs[i], a.cs[par[i]]; dono = d0[i] <= d0[1 - i]; so = lambda e: np.where(dono if e.ndim == 2 else dono[..., None], e, 0).astype(np.float32); w = I.copy(); w[:, 2] = np.float32(ck["c"]) - np.float32(ca["c"]); w = ecc(a.g, k.g, w, cv2.MOTION_EUCLIDEAN, dil(ca["m"], 9)); w = ecc(a.g, k.g, w, cv2.MOTION_AFFINE, dil(ca["m"], 9)); s = np.linalg.svd(w[:, :2])[1]; ruim |= s[0] > 1.22 or s[1] < .82; mk = wa(so(k.m), w); tm = np.maximum(tm, mk); zz = wa(np.float32(dono & (d0[i] < 13)), w) > .5; tg = np.where(zz, wa(k.g, w), tg); fund[zz] = 0; cc = wa(so(k.cam), w, cv2.INTER_CUBIC); tc = cc + tc * (1 - np.clip(cc[..., 3:] / 255, 0, 1))
            tg = np.where(fund > .5, a.g, tg)
            if not ruim: op.append((erro(tg, tm, a.g, a.m) - .5, tc))
    pt = a.m > .5; longe = ~dil(pt, 25); op = [(e + 90 * float((pt & (c[..., 3] < 90)).sum()) / max(pt.sum(), 1) + 60 * float((longe & (c[..., 3] > 90)).sum()) / max(pt.sum(), 1), c) for e, c in op]
    e, c = min(op, key=lambda x: x[0]); return e, np.clip(c, 0, 255)
def biblioteca():
    L = []; fei = {}
    for nome in sorted(B.REG, key=lambda e: e[0] == "7"):
        if not nome.startswith(("1_par", "correndo_lado_p", "lote", "7_caindo")) or not os.path.exists(B.P + nome + ".jpg"): continue
        for n, t, q, z, w, e in B.quadros(nome):
            d = [x[0] for x in F[n][3] if t in x[1]][0]; cam, Rg, m = extrai(n, t, d, q, z); 
            if nome[0] == "7" and (n, int(t)) in fei: continue
            fei[n, int(t)] = (cam, Rg)
            if m.any():
                for esp in (False, True): L.append(Pose(n, t, d, q, m, cam, esp))
    sentado12(fei)
    return L, fei
def sentado12(fei):
    """sentado de costas para a direita: o Gemini juntou as duas pernas numa. A bota de cima fica, e a perna deitada na frente ganha a bota do quadro 20"""
    f, c, co, _ = F["feral"]; q = A.le(f, c, co)(12); H, W = q.shape[:2]; gy, gx = np.mgrid[0:H, 0:W].astype(np.float32); p = lambda x, y: (60 + x / 3, 190 + y / 3)
    alta = fei["feral", 12][0].copy(); alta *= (np.clip((190 + 392 / 3 - gy) / 1.5 + .5, 0, 1) * (gx > 60 + 556 / 3) * (gy > 190 + 235 / 3))[..., None]
    b = fei["feral", 20][0].copy(); X0, Y0 = p(1335 - 810, 325); b *= (gx >= X0 - 16)[..., None] * (gy > Y0 + 12 - np.clip((gx - X0 - 8) * 1.2, 0, 60))[..., None]
    w = cv2.getAffineTransform(np.float32([p(530, 372), p(700, 342), p(690, 478)]), np.float32([p(600, 372), p(748, 356), p(742, 470)])); b = np.clip(cv2.warpAffine(b, w, (W, H), flags=cv2.INTER_CUBIC), 0, 255); cam = b + alta * (1 - b[..., 3:] / 255)
    vel = (q[..., 3] > 60) & (((gx > 60 + 612 / 3) & (gy > 190 + 372 / 3)) | dil(alta[..., 3] > 60, 3) | ((np.abs(gx - 60 - 640 / 3) < 13) & (gy > 190 + 322 / 3) & (gy < 190 + 376 / 3) & (gx > 60 + 612 / 3))); fei["feral", 12] = (cam, (cam[..., 3] > 40) | vel)
def desfaz(cam, a, H, W):
    M = cv2.invertAffineTransform(a.M); return np.clip(cv2.warpAffine(cam, M, (W, H), flags=cv2.INTER_CUBIC), 0, 255)
def quadro(n, t, d, q, L, fei, cn=7):
    """camada final na célula e a máscara do que some do Jin; devolve também o erro (quanto a pose foge das desenhadas)"""
    H, W = q.shape[:2]; a_ = q[..., 3] > 60; en = C.botas_de(n, q, d, t); m = en[0] if en is not None else None
    if (n, t) in fei: cam, Rg = fei[n, t]; e = 0.
    elif n == "feral" and t % 8 == 4 and any((n, (8 - x) % 8 * 8 + 4) in fei for x in (d,)):
        t2 = (8 - d) % 8 * 8 + 4; f_, c_, co_, _ = F[n]; q2 = A.le(f_, c_, co_)(t2)[:, ::-1]; w = ecc(cinza(np.float32(q)).astype(np.float32), cinza(np.float32(q2)).astype(np.float32), np.float32([[1, 0, 0], [0, 1, 0]]), cv2.MOTION_AFFINE, np.ones((H, W)), 200); cam = np.clip(cv2.warpAffine(fei[n, t2][0][:, ::-1].copy(), w, (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP), 0, 255); Rg = dil(cam[..., 3] > 40, 5); e = 1.
    elif m is None or not m.any(): return np.zeros((H, W, 4), np.float32), np.zeros((H, W), bool), 99.
    else:
        a = Pose(n, t, d, q, m); lado = d in (5, 6, 7); ks = [k for k in L if k.fam == a.fam and (d in (0, 4) or k.lado == lado)]; iou = [(k.b * a.b).sum() / ((k.b ** 2).sum() + (a.b ** 2).sum() - (k.b * a.b).sum()) + (.04 if k.n == n else 0) for k in ks]; r = [leva(ks[i], a) for i in np.argsort(iou)[::-1][:cn]]; e, c = min(r, key=lambda x: x[0]); cam = desfaz(c, a, H, W); Rg = (cam[..., 3] > 40) | dil(m, 3)
        tapa = frente(n, t, q) | (C.acha_botas(n, q, d, t)[1] & ~dil(m, 3)); cam = cam * (cv2.GaussianBlur(np.float32(~tapa), (0, 0), .4) * ~tapa)[..., None]; Rg &= ~tapa
    return encolhe(n, t, d, q, cam, Rg, en, a_) + (e,)
TAM = .87
_AN = {}
def ancoras(n, t, d, q, en):
    """os pés: [(ponto que fica parado, boca do cano)] de cada bota"""
    if n[:5] == "idle_": n, t = "idle_first", d
    if (n, t) in _AN: return _AN[n, t]
    r = []
    if not (n == "feral" and t % 8 in (2, 3, 4)):
        E = C.encaixes(n, d).get(t)
        if E: r = [(e[1][1:].mean(0), e[1][0]) for e in E[0]]
    if not r and en is not None and en[0].any():
        G = 1. if q.shape[0] == 256 else 1.2; D = en[2]
        for c in A.comps(en[0], int(250 * G * G)): ys, xs = np.nonzero(c["m"]); v = D[c["m"]]; f = v >= np.percentile(v, 72); h = v <= np.percentile(v, 15); r.append((np.float32([xs[f].mean(), ys[f].mean()]), np.float32([xs[h].mean(), ys[h].mean()])))
    if not r and t > 0 and any(t - 1 in x[1] for x in F[n][3] if x[0] == d): f_, c_, co_, _ = F[n]; q1 = A.le(f_, c_, co_)(t - 1); r = ancoras(n, t - 1, d, q1, C.botas_de(n, q1, d, t - 1))
    _AN[n, t] = r; return r
def encolhe(n, t, d, q, cam, Rg, en, a_):
    """botas do tamanho das que o Jin usava: cada uma encolhe na direção do próprio pé"""
    H, W = q.shape[:2]; G = 1. if W == 256 else 1.2; an = ancoras(n, t, d, q, en); gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)
    if not an and (cam[..., 3] > 60).any(): ys, xs = np.nonzero(cam[..., 3] > 60); an = [(np.float32([xs.mean(), ys.mean()]),) * 2]
    grande = cam
    if an:
        ws, cs = [], []
        for p, b in an: v = b - p; L2 = max(float(v @ v), 1); k = np.clip(((gx - p[0]) * v[0] + (gy - p[1]) * v[1]) / L2, 0, 1); dd = np.hypot(gx - p[0] - k * v[0], gy - p[1] - k * v[1]); ws.append(1 / (dd + 2) ** 3); cs.append(p)
        ws = np.array(ws); ws /= ws.sum(0); cx = sum(w * c[0] for w, c in zip(ws, cs)).astype(np.float32); cy = sum(w * c[1] for w, c in zip(ws, cs)).astype(np.float32); cam = np.clip(cv2.remap(cam, cx + (gx - cx) / TAM, cy + (gy - cy) / TAM, cv2.INTER_CUBIC), 0, 255); bl = cv2.GaussianBlur(cam, (0, 0), .9); cam[..., :3] = np.clip(cam[..., :3] + (cam[..., :3] - bl[..., :3]) * .3, 0, cam[..., 3:])
    cob = cam[..., 3] > 40; gr = grande[..., 3] > 40; m = en[0] if en is not None and en[0].any() and n != "feral" else np.zeros((H, W), bool); tapa = frente(n, t, q) & ~gr; cam = cam * (~tapa)[..., None]
    baixo = np.ones((H, W), bool); lat = np.zeros((H, W), np.float32)
    if an:                                                                                     # abaixo da faixa da coroa é bota; acima, é calça
        dm = np.stack([np.hypot(gx - (p[0] + b[0]) / 2, gy - (p[1] + b[1]) / 2) for p, b in an]).argmin(0)
        for z, (p, b) in enumerate(an): v = b - p; L_ = max(float(np.hypot(*v)), 1.); u = v / L_; k = ((gx - p[0]) * u[0] + (gy - p[1]) * u[1]) / L_; baixo = np.where(dm == z, (k < .70) | (L_ < 9), baixo); lat = np.where(dm == z, np.abs(-(gx - p[0]) * u[1] + (gy - p[1]) * u[0]), lat)
    ab = C.acha_botas(n, q, d, t); veste = ab[1] | (ab[2] if n != "feral" else False) | (a_ & (q[..., 0] > 175) & (q[..., 1] > 108) & ~m); velha = a_ & ~tapa & ~veste & (dil(m, 3) | (gr & baixo)); falta = velha & (cam[..., 3] < 250); l = q[..., :3].astype(np.float32) @ np.float32([.3, .59, .11]) / 255; calca = a_ & ~velha & ~tapa; calca = cv2.morphologyEx(np.uint8(calca), cv2.MORPH_OPEN, C.EL(5)) > 0
    per = falta & ((~baixo & (lat < 13 * G) & dil(calca, int(15 * G) | 1)) | (dil(calca, int(13 * G) | 1) & dil(cob, int(13 * G) | 1) & ~(baixo & (lat > 11 * G)))) & dil(cob, int(25 * G) | 1)
    sil = (a_ & ~falta) | cob | per; fecha = cv2.morphologyEx(np.uint8(sil), cv2.MORPH_CLOSE, C.EL(int(11 * G) | 1)) > 0; per |= falta & fecha & dil(calca, int(19 * G) | 1) & ~(baixo & (lat > 12 * G) & ~dil(calca, 7)); viva = (a_ & ~falta) | cob | per; solto = np.zeros((H, W), bool)
    for c in A.comps(viva & ~cob, 1):                                                           # fiapos soltos
        if c["a"] < 90 * G * G and not (dil(c["m"], 3) & a_ & ~velha & ~c["m"]).any() and dil(c["m"], 25)[cob].any(): solto |= c["m"]
    per &= ~solto; falta |= solto & a_
    # a calça continua até a coroa com a cor dela mesma ali perto
    pq = np.float32(q[..., :3]); mk = np.float32(calca & (l < .55) & (pq[..., 0] > pq[..., 2] * 1.12)); num = cv2.GaussianBlur(pq * mk[..., None], (0, 0), 5); den = cv2.GaussianBlur(mk, (0, 0), 5)[..., None]; tom = np.where(den > .004, num / np.maximum(den, .004), np.float32([92, 50, 40])); tex = np.clip(.80 + (l - .25) * .55, .62, 1.05)[..., None]; f = np.zeros((H, W, 4), np.float32); f[..., :3] = np.clip(tom * tex, 0, 255) * per[..., None]; f[..., 3] = 255 * per; cam = cam + f * (1 - cam[..., 3:] / 255)
    return cam, falta & ~per
def poe(q, cam, some): a = np.where(some, 0, q[..., 3] / 255.)[..., None]; k = cam[..., 3:] / 255; return cam[..., :3] + q[..., :3] * a * (1 - k), k + a * (1 - k)
def monta():
    L, fei = biblioteca(); P, J, ult = [], {}, {}; ruins = []
    for n, (f, c, co, S) in F.items():
        le = A.le(f, c, co)
        for d, Q in S:
            Li = [k for k in L if k.n == "idle_first" and k.d == d and k.lado == (d in (5, 6, 7))] if n[:5] == "idle_" and n != "idle_first" else L
            for t in Q:
                q = le(t); cam, so, e = quadro(n, t, d, q, Li, fei, 1 if Li is not L else 7); cam = np.clip(cam, 0, 255); al = np.uint8(np.round(cam[..., 3])); cor = np.uint8(np.clip(cam[..., :3] / np.maximum(cam[..., 3:] / 255, .02), 0, 255)); al = np.where(al < 6, 0, al); z = np.dstack([np.where(al[..., None] > 0, cor, 0), (al & 254) | np.uint8(so)]).astype(np.uint8); v = z[..., 3] > 0
                if e > 30 and Li is L: ruins.append((round(float(e), 1), n, int(t)))
                if not v.any(): continue
                ys, xs = np.nonzero(v); x0, y0, x1, y1 = int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1; cc = z[y0:y1, x0:x1]; ref = None
                for p in ult.get((n, d), [])[-10:]:
                    pc = P[p]
                    if pc.shape == cc.shape and np.abs(pc[..., :3].astype(int) * (pc[..., 3:] > 90) - cc[..., :3].astype(int) * (cc[..., 3:] > 90)).mean() < 5 and ((pc[..., 3] & 1) != (cc[..., 3] & 1)).mean() < .02: ref = p; break
                if ref is None: ref = len(P); P.append(cc); ult.setdefault((n, d), []).append(ref)
                J.setdefault(n, {})[str(t)] = [ref, x0, y0]
        print(n, len(P), flush=True)
    ordem = sorted(range(len(P)), key=lambda i: -P[i].shape[0]); W = 4096; x = y = alt = 0; pos = {}
    for i in ordem:
        h, w = P[i].shape[:2]
        if x + w + 2 > W: x = 0; y += alt + 2; alt = 0
        pos[i] = (x, y, w, h); x += w + 2; alt = max(alt, h)
    T = np.zeros((y + alt, W, 4), np.uint8); pt = {}
    for i, (x, y, w, h) in pos.items():
        T[y:y + h, x:x + w] = P[i]; cs = sorted(A.comps(cv2.morphologyEx(np.uint8(P[i][..., 3] > 180), cv2.MORPH_CLOSE, C.EL(5)), 60), key=lambda e: -e["a"])[:2]; pt[i] = [int(v) for e in cs for v in e["c"]] or [w // 2, h // 2]
    # cor nos pixels transparentes vizinhos, para a borda não escurecer no filtro
    b = cv2.blur(T[..., :3].astype(np.float32) * (T[..., 3:] > 90), (3, 3)); k = cv2.blur(np.float32(T[..., 3] > 90), (3, 3)); f = (T[..., 3] <= 1) & (k > 0); T[..., :3][f] = np.uint8(np.clip(b / np.maximum(k, .01)[..., None], 0, 255))[f]
    Image.fromarray(T).save(R + "assets/jin/cristal_botas.webp", lossless=True, exact=True); D = json.load(open(R + "data/cristal.json")); D["botas"] = {n: {t: [*pos[r], ox, oy, *pt[r]] for t, (r, ox, oy) in f.items()} for n, f in J.items()}; json.dump(D, open(R + "data/cristal.json", "w"), separators=(",", ":")); print(T.shape, len(P), "a rever:", len(ruins), sorted(ruins)[::-1][:60])
if __name__ == "__main__": monta()
