"""Ícones das cinco peças do Dragão Vermelho e o cachecol no Jin: a volta do pescoço em cada quadro (assets/jin/dragao_cachecol.webp,
data/dragao_jin.json). O fogo em si vem de tools/cachecol_fogo.py; aqui sai o recorte por quadro: onde ele aparece e onde fica preso."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import arte_cristal as C, ambar_pose as A, arte_dragao as D
R = A.R; EL = A.EL; dil = C.dil
def verde(f): return D.limpa(cv2.imread(R + "tools/dragao/" + f), True)
CA = verde("cachecol.jpg")
def icone(p, n):
    a = p[..., 3] > 40; ys, xs = np.nonzero(a); p = p[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy(); p[..., :3] *= p[..., 3:] / 255; m = int(max(p.shape[:2]) * 1.08); z = np.zeros((m, m, 4), np.float32); y, x = (m - p.shape[0]) // 2, (m - p.shape[1]) // 2; z[y:y + p.shape[0], x:x + p.shape[1]] = p
    z = cv2.resize(z, (128, 128), interpolation=cv2.INTER_AREA); z[..., :3] /= np.maximum(z[..., 3:] / 255, .01); Image.fromarray(np.uint8(np.clip(z, 0, 255))).save(R + f"assets/ui/inv/it_{n}.png"); return z
def folha(f, amplia=1):
    """folha nova do Gemini: fundo verde fora, contorno sem verde (RGBA reto)"""
    a = np.array(Image.open(R + "tools/dragao/" + f).convert("RGB")).astype(np.float32); e = a[..., 1] - np.maximum(a[..., 0], a[..., 2]); al = np.clip((95 - e) / 75, 0, 1); c = (a - (1 - al[..., None]) * np.float32([0, 255, 0])) / np.maximum(al[..., None], .25); c = np.clip(c, 0, 255)
    lim = np.where(c[..., 0] > c[..., 2] + 30, c[..., 0] * .93, np.maximum(c[..., 2], c[..., 0] * .8)); c[..., 1] = np.minimum(c[..., 1], lim); return np.dstack([c, al * 255])
def pre(p): q = p.copy(); q[..., :3] *= q[..., 3:] / 255; return q
def ponta():
    """a ponta longa, inteira, com franja: tira de 96 pontos de largura"""
    p = folha("cachecol-ponta.jpg"); a = p[..., 3] > 128; ys = np.nonzero(a.any(1))[0]; xs = np.nonzero(a[:1900].any(0))[0]; p = pre(p[ys[0]:ys[-1] + 1, xs[0] - 14:xs[-1] + 15]); h = round(p.shape[0] * 96 / p.shape[1]); o = cv2.resize(p, (96, h), interpolation=cv2.INTER_AREA); o[..., :3] /= np.maximum(o[..., 3:] / 255, .01)
    a = np.float32(o[..., 3] > 128); d = cv2.distanceTransform(np.uint8(cv2.copyMakeBorder(a, 3, 3, 3, 3, cv2.BORDER_CONSTANT)), cv2.DIST_L2, 5)[3:-3, 3:-3]; k = np.clip((6.5 - d) / 2, 0, 1)[..., None] * (np.arange(o.shape[0]) < o.shape[0] - 62)[:, None, None]; o[..., :3] = o[..., :3] * (1 - k) + np.float32([44, 12, 12]) * k; return o      # contorno que ainda aparece com o pano pequeno na tela
# ---- a volta do pescoço: pintada pelo Gemini em cima do Jin parado, no lugar exato (2 pontos da folha = 1 ponto do Jin)
_F = folha("cachecol-anel-2.jpg")
def _cel(k): y, x = k // 2 * 512, k % 2 * 512; return _F[y:y + 512, x:x + 512]
def frontal():
    """a de frente sai do modelo do cachecol: volta completa, com a garra; as pontas são cortadas"""
    p = CA[96:404, 100:544].copy(); H, W = p.shape[:2]; z = np.zeros((H, W), np.uint8); q = np.int32([(0, 60), (60, 8), (220, 0), (380, 10), (444, 90), (444, 200), (420, 224), (372, 258), (330, 282), (262, 296), (205, 298), (150, 288), (96, 262), (40, 210), (0, 170)]); cv2.fillPoly(z, [q], 255, cv2.LINE_AA); p[..., 3] = np.minimum(p[..., 3], z); return p
def _orig(d): f, c, co, S = A.folhas()[f"idle_{d}"]; q = A.le(f, c, co)(0); a = q[..., 3] > 40; ys, xs = np.nonzero(a); return np.float32([int((xs.min() + xs.max()) / 2) - 128, int(ys.max()) - 116 - 128])
C.PAD.update({0: 0, 1: 6, 7: -6})
_L0 = {}
TR = json.load(open(R + "tools/dragao/pescoco_parado.json"))                                     # tronco do Jin parado nos 120 quadros (afim, em meio ponto)
def L0(d):
    if d not in _L0: _L0[d] = np.float32(C.laco(f"idle_{d}", d, 0)[0][0])
    return _L0[d]
NO = {0: (257, 200), 1: (727 - 512, 196), 2: (190, 712 - 512), 3: (690 - 512, 708 - 512)}       # onde as pontas saem (na célula de 512)
AJ = {4: (0, 0), 5: (0, 0), 6: (0, 0), 7: (0, 0)}                                              # acerto fino das direções espelhadas
ESC = .70                                                                                       # justo no pescoço: o Gemini desenhou largo como um poncho
SOBE = {4: (0, -4), 5: (-1, -4), 6: (-4.5, -6), 7: (0, -2), 0: (0, -2), 1: (0, -2), 2: (4.5, -6), 3: (1, -4)}      # acerto em pontos do Jin: cobre a gola da túnica
_A = {}
def arte(d):
    """devolve (arte pré-multiplicada, escala, ponto da arte que cai no cordão da gola, ponto de onde saem as pontas)"""
    if d in _A: return _A[d]
    if d in (0, 1, 2, 3):
        p = pre(_cel(d)); o = _orig(d); m = (L0(d) - o) * 2; r = (p, .5, m, np.float32(NO[d]))
    elif d == 4:
        p = pre(frontal()); k = 78. / p.shape[1]; r = (p, k, np.float32([p.shape[1] * .5, 186]), np.float32([p.shape[1] * .5, 60]))
    else:
        p, k, m, no = arte({5: 3, 6: 2, 7: 1}[d]); W = p.shape[1]; r = (p[:, ::-1].copy(), k, np.float32([W - 1 - m[0], m[1]]) + np.float32(AJ[d]) / k, np.float32([W - 1 - no[0], no[1]]))
    _A[d] = r; return r
def justa(d):
    """a volta já no tamanho certo: devolve a arte, a escala, o ponto do cordão e o do nó"""
    p, k, m, no = arte(d); a = p[..., 3] > 60; xs = np.nonzero(a.any(0))[0]; ys = np.nonzero(a.any(1))[0]; e = np.float32([(xs[0] + xs[-1]) / 2, ys[0] + (ys[-1] - ys[0]) * .40]); return p, k * ESC, e + (m - e) / ESC, no
import cachecol3d as V3, cachecol_pescoco as VP, cachecol_fogo as FG
LARG = 23.6                                                                                      # raio da volta, em pontos do Jin: justa no pescoço
def inclinacao(n, d):
    if n[:3] == "run": return {2: 12, 6: 14, 3: 7, 5: 7, 4: 6}.get(d, 5)
    if n[:4] == "walk": return 4 if d in (2, 6) else 2
    return {"jump": 9, "cast_idle": 2, "cast_walk": 4}.get(n, 5 if n[0] == "r" else 0)
_3D, _CT = {}, {}
def tresd(n, d):
    """a volta em 3D na direção e na inclinação da animação: arte, escala, ponto do cordão e nó das pontas"""
    i = inclinacao(n, d)
    if d not in _CT: p, k, m, _ = justa(d); a = p[..., 3] > 60; X = np.nonzero(a.any(0))[0]; Y = np.nonzero(a.any(1))[0]; _CT[d] = (np.float32([(X[0] + X[-1]) / 2, (Y[0] + Y[-1]) / 2]) - m) * k      # o meio da volta, a partir do cordão
    if (d, i) not in _3D:
        p = V3.desenha(d, i); a = p[..., 3] > 60; X = np.nonzero(a.any(0))[0]; Y = np.nonzero(a.any(1))[0]; k = LARG / 300.; q = V3.na_tela((0, 0, .02), d, i); c = np.float32([(X[0] + X[-1]) / 2, (Y[0] + Y[-1]) / 2]) if i < 8 else q + np.float32([0, 6]); _3D[d, i] = (p, k, c - _CT[d] / k, V3.na_tela((0, -.98, .05), d, i))
    return _3D[d, i]
_f = lambda x, y: (x * 1.5, y * 1.5 + 20)
DESMAIO = {8: _f(122, 122), 9: _f(104, 138), 10: _f(96, 165), 12: _f(128, 152), 18: _f(88, 155), 19: _f(94, 182), 24: _f(134, 137), 25: _f(122, 137), 26: _f(110, 140), 27: _f(99, 144), 32: _f(130, 127), 40: _f(138, 132), 41: _f(143, 133), 44: _f(146, 154), 49: _f(142, 133), 50: _f(156, 155), 51: _f(147, 186), 56: _f(150, 140), 57: _f(146, 146), 58: _f(146, 159)}
DEITADO = set(C.CAIDO) | {10, 18, 19, 58}
_R0, _DR = {}, {}
def rosto(q, d):
    """queixo: a beirada da frente e a de baixo da pele do rosto"""
    a_, prata, pele, couro, cabelo, v = A.cores(q); cb = A.cabeca(a_, cabelo, pele)
    if cb is None: return None
    x, y, w, h = cb[0]["b"]; G = 1. if q.shape[0] == 256 else 1.2; pele = pele & (np.mgrid[0:q.shape[0], 0:q.shape[1]][0] < y + 92 * G); cc = [e for e in A.comps(cv2.morphologyEx(np.uint8(pele), cv2.MORPH_OPEN, EL(3)), int(150 * G)) if abs(e["c"][0] - x - w / 2) < w * .45 and e["b"][1] > y + 20 * G]
    if not cc: return None
    e = max(cc, key=lambda e: e["a"]); X = np.nonzero(e["m"].any(0))[0]; Y = np.nonzero(e["m"].any(1))[0]; return np.float32([X[0] if d in (5, 6) else (X[-1] if d in (2, 3) else (X[0] + X[-1]) / 2), Y[-1]])
INCLINA = {}
def pescoco(n, d, t, q, L):
    """o cordão da gola engana quando o braço passa na frente: não pode sair do lugar que o queixo manda"""
    if d in (0, 1, 7): return L
    if d not in _R0: f, c, co, S = A.folhas()[f"idle_{d}"]; _R0[d] = rosto(A.le(f, c, co)(0), d) - L0(d)
    r_ = rosto(q, d)
    if r_ is None: return L
    G = 1. if q.shape[0] == 256 else 1.2; alvo = r_ - _R0[d] * G; e = L - alvo; lim = np.float32([1.5 if n[:3] == "run" else 2.5, 3.]) * G; return alvo + np.clip(e, -lim, lim) + np.float32(INCLINA.get(n, (0, 0)))
def pescocos(n, d):
    """todos os quadros da sequência, sem tremer"""
    if (n, d) not in _DR:
        f, c, co, S = A.folhas()[n]; le = A.le(f, c, co); O, _, Q = C.laco(n, d, 0); P = {t: (np.float32(DESMAIO.get(t, O.get(t))) if n == "feral" else pescoco(n, d, t, le(t), np.float32(O[t]))) for t in Q if t in O or n == "feral" and t in DESMAIO}; ts = list(P)
        if n[0] == "r" and n[1] in "0123" and d != 0:
            c_ = {t: rosto(le(t), d) for t in ts}; bo = [t for t in ts if c_[t] is not None]
            if len(bo) > 4:
                of = np.median([np.float32(O[t]) - c_[t] for t in bo], 0); cx = {t: c_[t] for t in bo}
                for t in ts:
                    if t not in cx: cx[t] = cx[min(bo, key=lambda b_: abs(b_ - t))]
                    al_ = cx[t] + of; P[t] = al_ + np.clip(np.float32(O[t]) - al_, -2.5, 2.5)
        if len(ts) > 12: P = {t: .25 * P[ts[i - 1]] + .5 * P[t] + .25 * P[ts[(i + 1) % len(ts)]] for i, t in enumerate(ts)}
        if n == "r1_garras": P.update({2: np.float32([197, 204]), 3: np.float32([200, 207]), 4: np.float32([203, 208])})      # o clarão tapa o rosto: posição do risco do Samuel
        _DR[n, d] = P
    return _DR[n, d]
_TP = {}
def topos(n, d):
    """para onde foi a cabeça: o mesmo cordão, levado pelo queixo"""
    if (n, d) not in _TP:
        P = pescocos(n, d); f, c, co, S = A.folhas()[n]; le = A.le(f, c, co); G = 1. if c == 256 else 1.2; ts = list(P); X = []
        for t in ts:
            b = base_de(n, d, t); e = rosto(le(t), d) if d in (2, 3, 4, 5, 6) and n != "feral" and not (n == "r1_garras" and t in (2, 3, 4)) else None
            X.append(b if e is None else b + np.clip(e - _R0[d] * G - b, -4.5 * G, 4.5 * G))
        X = np.float32(X); m = len(ts)
        if m > 12: X = np.median(np.stack([X[(np.arange(m) + k) % m] for k in (-2, -1, 0, 1, 2)]), 0); X = .25 * X[np.arange(m) - 1] + .5 * X + .25 * X[(np.arange(m) + 1) % m]
        _TP[n, d] = dict(zip(ts, X))
    return _TP[n, d]
def base_de(n, d, t):
    if n.startswith("idle_") and n[5:].isdigit(): w_ = np.float32(TR[n[5:]][t]); return w_[:, :2] @ L0(d) + w_[:, 2] / 2      # parado: segue o tronco, medido quadro a quadro
    return np.float32(pescocos(n, d)[t])
ATRAS = {2: -1, 6: 1, 3: -.7, 5: .7, 4: .75, 0: .2, 1: -.4, 7: .4}
def beirada(cab, cam, L, G):
    """onde a cabeça encosta no pano: uma linha contínua e lisa (feita 4x maior). Devolve o que a cabeça cobre e o contorno escuro logo abaixo"""
    H, W = cab.shape; yy = np.mgrid[0:H, 0:W][0]; pano = cam[..., 3] > 90; X = np.nonzero(pano.any(0))[0]; yb = np.full(W, np.nan)
    for x in range(max(X[0] - 6, 0), min(X[-1] + 7, W)):
        c = np.nonzero(cab[:, x] & (yy[:, x] < L[1] + 6 * G))[0]
        if len(c): yb[x] = c[-1] + 1
    ok = ~np.isnan(yb); z = np.zeros((H, W), np.float32)
    if ok.sum() < 5: return z, z
    a = np.where(ok, yb, 0); k = cv2.getGaussianKernel(int(9 * G) | 1, 1.9 * G).ravel(); num = np.convolve(a, k, "same"); den = np.convolve(ok * 1., k, "same"); s = np.where(ok, num / np.maximum(den, 1e-3), -99); xs = (np.arange(W * 4) + .5) / 4 - .5; i0 = np.clip(np.round(xs).astype(int), 0, W - 1); y4 = np.interp(xs, np.arange(W)[ok], s[ok]); y4[~ok[i0]] = -99
    m = np.uint8((np.mgrid[0:H * 4, 0:W * 4][0] + .5) / 4 < y4[None]); li = cv2.dilate(m, EL(int(5.6 * G) * 2 + 1)) & (1 - m); f = lambda v: cv2.resize(np.float32(v), (W, H), interpolation=cv2.INTER_AREA); m_, l_ = f(m), f(li); return m_, np.clip(l_ / np.maximum(1 - m_, .05), 0, 1)
def pinta(n, q, d, t):
    """Cachecol vivo: a volta nasce do pescoço (linhas do Samuel) e obedece a uma ordem fixa.
    Na frente dele, sempre: cabelo e juba, ombreira, braceletes, mãos, manga que cruza o peito e clarão dos golpes. Atrás: queixo (a beirada passa por baixo), gola e túnica."""
    H, W = q.shape[:2]; fim = np.zeros((H, W, 4), np.float32)
    if t not in pescocos(n, d): return None, None, None, 0.
    G = 1. if W == 256 else 1.2; L = base_de(n, d, t); cam, no = VP.desenha(d, topos(n, d)[t], L, G, H, W, 0., n, t)
    al = np.clip((cam[..., 3:] / 255 - .06) * 1.15, 0, 1); cor = cam[..., :3] / np.maximum(cam[..., 3:] / 255, .05); b = cv2.GaussianBlur(cor, (0, 0), 1.0); cor = np.clip(cor + (cor - b) * .75, 0, 255); cam = np.dstack([cor * al, al * 255])
    a_, prata, pele, couro, cabelo, v = A.cores(q); yy, xx = np.mgrid[0:H, 0:W]; rb = q[..., 2].astype(int) - q[..., 0]; hs = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV).astype(int); F = np.zeros((H, W), bool)
    # 1. cabelo e juba: tudo que é ligado à cabeça, com o contorno escuro dele
    cb = A.cabeca(a_, cabelo, pele)[0]["b"]; meio = cb[0] + cb[2] / 2; feral = n[0] == "r" and n[1] in "0123"; lim = L[1] + (40 if feral else -4) * G; quente = a_ & (rb < -14) & (hs[..., 0] < 14) & (hs[..., 1] > 84) & ~pele & (yy < lim); pelo = np.zeros((H, W), bool)
    for e in A.comps(cv2.morphologyEx(np.uint8(quente), cv2.MORPH_CLOSE, EL(3)), int(60 * G)):
        if e["b"][1] < L[1] - 26 * G and abs(e["c"][0] - meio) < cb[2] * .8: pelo |= e["m"] & (quente | (v < 60))
    pn = cam[..., 3] > 120; tp = np.where(pn.any(0), np.argmax(pn, 0), 9999)[None]; dx = (xx - L[0]) / G
    lado = {4: np.abs(dx) > 6.8, 2: (dx < -10.5) | (dx > 5), 6: dx > 9.5, 0: dx > -99}[d] if feral else np.zeros((H, W), bool)      # juba na frente; no Jin humano a beirada do Samuel já passa rente ao cabelo
    pelo = cv2.morphologyEx(np.uint8(cv2.medianBlur(np.uint8(pelo) * 255, 3) > 0), cv2.MORPH_OPEN, EL(5 if feral else 3)) > 0
    if feral and d in (2, 6):                                                                     # a mecha da frente vai até o contorno dela, linha por linha (sem corte reto)
        cor_ = pelo & (v > 62); lg = pelo & (v > 40) & (dx > 5) & (d == 2); viz = cor_ & lado & ((dx < 0) if d == 2 else (dx > 0)); pas = 1 if d == 2 else -1; ate = (dx < -1.5) if d == 2 else (dx > 5.5)
        for _ in range(int(11 * G)): viz |= np.roll(viz, pas, 1) & cor_ & ate
        for _ in range(int(8 * G)): lg |= np.roll(lg, -1, 1) & pelo & (v > 40) & (dx > -2)          # a mecha do outro lado também
        lado = lado | dil(viz, 3) | dil(lg, 3)
    pelo &= lado & (feral | (yy < tp + (3.2 if d not in (2, 3, 5, 6) else 5) * G)); F |= pelo | dil(pelo, 3) & a_ & (v < 70) & (rb < 8) & lado
    # 2. ombreira: o aço perto do ombro, inteiro, com o fio escuro em volta
    om = C.ombro(n, t, H, W); aco = a_ & (hs[..., 1] < 62) & (v > 66) & dil(om, 9); aco = cv2.morphologyEx(np.uint8(aco), cv2.MORPH_OPEN, EL(9)); o_ = np.zeros((H, W), np.uint8)
    for e in A.comps(cv2.morphologyEx(aco, cv2.MORPH_CLOSE, EL(3)), int(70 * G * G)): ct, _ = cv2.findContours(np.uint8(e["m"]), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(o_, ct, -1, 1, -1)
    o_ = o_ > 0; F |= o_ | dil(o_, 5) & a_ & (v < 80)
    # 3. mãos e braceletes
    mao = C.luvas(n, t, H, W); ab = cv2.morphologyEx(np.uint8(mao & (pele | couro | prata | (v < 60)) & (rb < 9)), cv2.MORPH_OPEN, EL(5)) > 0; m_ = np.zeros((H, W), np.uint8)
    for e in A.comps(ab, 40): m_ |= np.uint8(e["m"])
    m_ = np.uint8(mao & dil(m_, 5)); ct, _ = cv2.findContours(cv2.morphologyEx(m_, cv2.MORPH_CLOSE, EL(5)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(m_, ct, -1, 1, -1); F |= dil(m_ > 0, 3)
    # 4. mangas: braço levantado (parado, de lado) e braço da magia
    if n.startswith("idle_") and d == 2 and 27 <= t <= 85 and (a_ & (rb > 6) & (yy < L[1] - 26 * G) & (xx < L[0] - 18 * G)).sum() > 90: F |= xx < L[0] - 20.5 * G
    if n[:4] == "cast" and t % 4 == 2 and d in (2, 3):
        z_ = np.zeros((H, W), np.uint8); pl = [(-20, -2.8), (-14, -4.6), (-10, -6.6), (-6, -9.6), (-2, -12.8), (3, -14.2), (20, -14.8), (20, 25), (-20, 25)] if d == 2 else [(-2, 2.2), (1.5, .4), (3.5, -3.8), (6, -6.4), (20, -7.8), (20, 25), (-2, 25)]
        if n == "cast_walk" and d == 2: pl = [(-22, -2.8), (-12, -5), (-4, -1.4), (3, 4.2), (20, 7), (20, 25), (-22, 25)]
        cv2.fillPoly(z_, [np.int32((np.float32(pl) * G + L) * 16)], 1, cv2.LINE_8, 4); F |= z_ > 0
    # 5. clarão dos golpes
    if feral:
        for e in A.comps(cv2.morphologyEx(np.uint8(a_ & (q[..., 0] > 222) & (q[..., 1] > 168) & ~pele), cv2.MORPH_OPEN, EL(3)), 160): F |= dil(e["m"], 9)
    ct, _ = cv2.findContours(np.uint8(F), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)                  # furinhos no cabelo e retalhos soltos não mostram pano
    for c_ in ct:
        if cv2.contourArea(c_) < 30 * G * G: z_ = np.zeros((H, W), np.uint8); cv2.drawContours(z_, [c_], -1, 1, -1); F |= (z_ > 0) & dil(F, 5)
    # recorte do fogo: onde ele pode aparecer (macio, sem linha de contorno)
    pode = 1 - cv2.GaussianBlur(np.float32(F & a_), (0, 0), .7)
    if d not in (0, 1, 7): pode *= 1 - cv2.GaussianBlur(np.float32(dil(pele & (yy < tp + 1.5), 5)), (0, 0), 1.)      # nada passa na frente do rosto
    pode *= np.clip(cv2.GaussianBlur(np.float32(dil(a_, 13)), (0, 0), 1.6) * 1.25 - .1, 0, 1); c = (np.float32(topos(n, d)[t]) + np.float32(L)) / 2
    if n == "jump" and d in VP.PULO: c = c + (np.mean([np.mean(VP.curva(p), 0) for p in VP.PULO[d]], 0) - np.mean([np.mean(VP.curva(p), 0) for p in VP.VOLTA[d]], 0)) * G
    al = cv2.warpAffine(ANEL[d], np.float32([[G / FG.PP, 0, c[0] + FG.X0 * G], [0, G / FG.PP, c[1] + FG.Y0 * G]]), (W, H), flags=cv2.INTER_AREA); ver = pode * (al > 0)
    return np.float32(ver * 255), [round(float(no[0]), 1), round(float(no[1]), 1), ATRAS[d], int(d in (0, 1, 7))], [round(float(c[0]), 1), round(float(c[1]), 1), d, G], float((pode * al).sum()) / 255
def tarefa(n):
    f, c, co, S = A.folhas()[n]; le = A.le(f, c, co); s = []
    for d, Q in S:
        for t in Q:
            if n == "feral" and t % 8 > 1: continue                                              # caído não tem cachecol: ele se consome
            r = pinta(n, le(t), d, t)
            if r[1] is not None: s.append((n, d, t) + r)
    return s
def monta():
    from multiprocessing import Pool
    P = []; J = {}; N = {}; Z_ = {}; ult = {}
    with Pool(2) as po:
        for lote in po.imap(tarefa, list(A.folhas())):
            for n, d, t, im, pt, an, soma in lote:
                N.setdefault(n, {})[str(t)] = pt
                if soma < 24: continue
                a = im > 3; ys = np.nonzero(a.any(1))[0]; xs = np.nonzero(a.any(0))[0]; x0, y0, x1, y1 = int(xs[0]), int(ys[0]), int(xs[-1]) + 1, int(ys[-1]) + 1; cc = im[y0:y1, x0:x1]; ref = None
                for p in ult.get((n, d), [])[-8:]:
                    pc = P[p]
                    if abs(pc.shape[0] - cc.shape[0]) <= 1 and abs(pc.shape[1] - cc.shape[1]) <= 1:
                        h, w = min(pc.shape[0], cc.shape[0]), min(pc.shape[1], cc.shape[1])
                        if np.abs(pc[:h, :w] - cc[:h, :w]).mean() < 7: ref = p; break
                if ref is None: ref = len(P); P.append(cc); ult.setdefault((n, d), []).append(ref)
                J.setdefault(n, {})[str(t)] = [ref, x0, y0]; Z_.setdefault(n, {})[str(t)] = an
            print(lote[0][0] if lote else "-", len(P), flush=True)
    ordem = sorted(range(len(P)), key=lambda i: -P[i].shape[0]); L = 2048; x = y = alt = 0; pos = {}
    for i in ordem:
        h, w = P[i].shape[:2]
        if x + w + 2 > L: x = 0; y += alt + 2; alt = 0
        pos[i] = (x, y, w, h); x += w + 2; alt = max(alt, h)
    Z = np.zeros((y + alt, L), np.float32)
    for i, (x, y, w, h) in pos.items(): Z[y:y + h, x:x + w] = P[i]
    Z = np.uint8(np.clip(Z, 0, 255)); Image.fromarray(np.dstack([np.full_like(Z, 255)] * 3 + [Z])).save(R + "assets/jin/dragao_cachecol.webp", lossless=True, exact=True); print(Z.shape, len(P))
    json.dump({"cachecol": {n: {t: [*pos[r], ox, oy, pos[r][2] // 2, int(pos[r][3] * .6)] for t, (r, ox, oy) in f.items()} for n, f in J.items()}, "pontas": N, "anel": Z_}, open(R + "data/dragao_jin.json", "w"), separators=(",", ":"))
_AN = np.float32(Image.open(R + "assets/jin/cachecol_fogo_volta.png"))[..., 3]; ANEL = [cv2.dilate(_AN[d // 4 * FG.LH * FG.PP:(d // 4 + 1) * FG.LH * FG.PP, d % 4 * FG.LW * FG.PP:(d % 4 + 1) * FG.LW * FG.PP], EL(35)) for d in range(8)]
if __name__ == "__main__": monta()
