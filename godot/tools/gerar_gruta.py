#!/usr/bin/env python3
"""Um andar das cavernas do Bosque de Âmbar: labirinto de salas e túneis no sistema dos paredões (gerar_paredoes.py + pintar_paredoes.py),
com a rocha virada para dentro e a borda de blocos no jeito da Colina. A parede fica ao norte de cada túnel; ao sul, só a borda.
uso: gerar_gruta.py N [--planta]   (--planta: só o traçado, /tmp/gruta_N.png)
saída: assets/cavernas/aN/b_X_Y.webp (blocos de 512; onde não há arte é chão liso ou rocha preta), aN_luz.webp (luz das peças, multiplicada),
aN_chao.webp (chão que se repete), data/gruta_N.json (peças, lagoas, salas) e data/gruta_N.bin (sólido, 1 ponto = 4 px)"""
import glob, gzip, json, os, sys
import cv2, numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
import gerar_paredoes as G, pintar_paredoes as P, gruta_rocha as GR
PAL, liso = G.PAL, P.liso
ANDAR = {1: dict(sem=41, cel=(6, 5), passo=(1700, 1500), lacos=3, musgo=.0, lagoas=4),
         2: dict(sem=207, cel=(6, 5), passo=(1700, 1500), lacos=4, musgo=.2, lagoas=14, pecas=1, agua=True),          # Lagoas Escondidas: quase toda sala tem água
         3: dict(sem=333, cel=(6, 5), passo=(1700, 1500), lacos=4, musgo=.4, lagoas=3, pecas=1, fungo=True),          # Bosque de Cogumelos: sombrio, salas grandes de fungo, quase sem âmbar
         4: dict(sem=451, cel=(6, 5), passo=(1700, 1500), lacos=3, musgo=.3, lagoas=2, pecas=1, tam=(7168, 6144), colunas=True),          # Acampamento dos Pequebites
         5: dict(sem=512, cel=(6, 5), passo=(1700, 1500), lacos=4, musgo=.0, lagoas=4, gelo=True)}          # Salões de Cristal: salões largos com colunas, cristais de gelo nas paredes e teias          # Acampamento dos Pequebites: um salão só, sustentado por colunas, sem chefe
N = int(sys.argv[1]); A = ANDAR[N]; SEM = A['sem']; NX, NY = A['cel']; W, H = A.get('tam', (10240, 7680)); COL = A.get('colunas', False); w, h = W // 2, H // 2; AL = 118; BL = 512; PN = A.get('pecas', N); RIOS_ = A.get('agua', False); FUN = A.get('fungo', False); GEL = A.get('gelo', False)
r = np.random.default_rng(SEM)
# ---------------------------------------------------------------- labirinto em malha: árvore sorteada + alguns laços
tudo = [(i, j) for j in range(NY) for i in range(NX)]; E0 = (1, 0); viz = {}
def dist(a):
    d, f = {a: 0}, [a]
    for c in f:
        for n in viz[c]:
            if n not in d: d[n] = d[c] + 1; f.append(n)
    return d
def malha(sem):
    """labirinto que cresce ora pela ponta, ora por um galho sorteado; laços só onde não encurtam o caminho do chefe"""
    global viz
    r = np.random.default_rng(sem); viz = {}; ativo, visto = [E0], {E0}
    while ativo:
        i = len(ativo) - 1 if r.random() < .55 else int(r.integers(len(ativo))); c = ativo[i]; op = [(c[0] + dx, c[1] + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]; op = [q for q in op if q in tudo and q not in visto]
        if not op: ativo.pop(i); continue
        n = op[r.integers(len(op))]; viz.setdefault(c, set()).add(n); viz.setdefault(n, set()).add(c); visto.add(n); ativo.append(n)
    d0 = dist(E0); fim = [c for c in tudo if len(viz[c]) == 1 and c != E0]; ch = max(fim, key=lambda c: d0[c]); L = d0[ch]; op = [(a, b) for a in tudo for b in ((a[0] + 1, a[1]), (a[0], a[1] + 1)) if b in tudo and b not in viz[a] and ch not in (a, b) and abs(d0[a] - d0[b]) > 3]; k = 0
    for i in r.permutation(len(op)):
        a, b = op[i]
        if k >= A['lacos'] or len(viz[a]) > 2 or len(viz[b]) > 2: continue
        viz[a].add(b); viz[b].add(a)
        if dist(E0)[ch] < L - 1: viz[a].discard(b); viz[b].discard(a)
        else: k += 1
    return ch, dist(E0)[ch], sum(len(viz[c]) == 1 for c in tudo)
nota = max(((lambda q: (-(abs(q[1] - 12)) + 1.5 * min(q[2], 9), s))(malha(s)) for s in range(SEM, SEM + 400)))[1]; CHEFE, _, _ = malha(nota); d0 = dist(E0); cam_ = [CHEFE]
while cam_[-1] != E0: cam_.append(min(viz[cam_[-1]], key=lambda q: (d0[q], q)))
X0, Y0 = (W - (NX - 1) * A['passo'][0]) / 2, (H - (NY - 1) * A['passo'][1]) / 2 + 60
pos = {c: (X0 + c[0] * A['passo'][0] + r.uniform(-300, 300), Y0 + c[1] * A['passo'][1] + r.uniform(-230, 230)) for c in tudo}
# de que é cada sala
becos = [c for c in tudo if len(viz[c]) == 1 and c not in (E0, CHEFE)]; hubs = [c for c in tudo if len(viz[c]) >= 3 and c != E0]; pas = [c for c in tudo if len(viz[c]) == 2 and c not in (E0, CHEFE)]
for l in (becos, hubs, pas): r.shuffle(l)
becos, hubs, pas = ([tuple(int(q) for q in c) for c in l] for l in (becos, hubs, pas)); tipo = {E0: 'entrada', CHEFE: 'chefe'}
for k, c in enumerate(hubs): tipo[c] = ('lagoa', 'cristais', 'mina')[k % 3]
for k, c in enumerate(becos): tipo[c] = ('cristais', 'lagoa', 'mina', 'vazia')[k % 4]
for k, c in enumerate(pas): tipo[c] = ('curva', 'vazia', 'cogumelos', 'curva', 'mina')[k % 5]
if RIOS_:
    for k, c in enumerate(hubs): tipo[c] = ('lagoa', 'lagoa', 'cristais')[k % 3]
    for k, c in enumerate(becos): tipo[c] = ('lagoa', 'cristais', 'lagoa', 'vazia')[k % 4]
    for k, c in enumerate(pas): tipo[c] = ('lagoa', 'cogumelos', 'lagoa', 'curva', 'vazia')[k % 5]
if FUN:
    for k, c in enumerate(hubs): tipo[c] = ('cogumelos', 'cogumelos', 'lagoa')[k % 3]
    for k, c in enumerate(becos): tipo[c] = ('cogumelos', 'vazia', 'cogumelos', 'lagoa')[k % 4]
    for k, c in enumerate(pas): tipo[c] = ('cogumelos', 'curva', 'cogumelos', 'vazia', 'cogumelos')[k % 5]
if GEL:          # teia: sala das aranhas; cristais: salão com colunas
    for k, c in enumerate(hubs): tipo[c] = ('cristais', 'teia', 'cristais')[k % 3]
    for k, c in enumerate(becos): tipo[c] = ('teia', 'cristais', 'lagoa', 'cristais')[k % 4]
    for k, c in enumerate(pas): tipo[c] = ('cristais', 'curva', 'teia', 'lagoa', 'cristais')[k % 5]
RAIO = dict(teia=(540, 370), entrada=(590, 350), chefe=(700, 470), lagoa=(560, 370), cristais=(480, 320), mina=(480, 300), vazia=(330, 230), cogumelos=(400, 270), curva=(170, 140))
if RIOS_: RAIO.update(chefe=(860, 570), lagoa=(600, 400))
if FUN: RAIO.update(chefe=(770, 520), cogumelos=(560, 380))
if GEL: RAIO.update(chefe=(900, 600), cristais=(620, 420))
raio = {c: tuple(q * r.uniform(.92, 1.1) for q in RAIO[tipo[c]]) for c in tudo}
pos = {c: (float(np.clip(pos[c][0], raio[c][0] + 130, W - raio[c][0] - 130)), float(np.clip(pos[c][1], raio[c][1] + 260, H - raio[c][1] - 130))) for c in tudo}
pos[E0] = (pos[E0][0], 1010.); ex, ey = pos[E0]; YB = ey - raio[E0][1] - 150          # YB: soleira da boca
print({t: sum(v == t for v in tipo.values()) for t in RAIO}, 'becos', len(becos) + 14, 'até o chefe', d0[CHEFE], 'salas')
if COL:          # o salão: o acampamento no meio, clareiras em volta, o mirante no norte, a escada no sudeste e algumas grutas laterais
    r = np.random.default_rng(SEM); E0, CHEFE, CAMPO, MIRA = (0, 0), (9, 9), (5, 5), (3, 0)
    S_ = {E0: ('entrada', 1560, 1010, 590, 350), CAMPO: ('campo', 3560, 3180, 1000, 700), MIRA: ('mirante', 4560, 1190, 980, 400), CHEFE: ('descida', 6050, 5080, 560, 380),
          (1, 1): ('cristais', 1620, 2280, 480, 320), (2, 1): ('cogumelos', 3060, 1720, 420, 280), (4, 1): ('mina', 5600, 2230, 480, 310), (1, 2): ('mina', 1330, 3420, 470, 310), (4, 2): ('cogumelos', 5780, 3400, 440, 300),
          (1, 3): ('cogumelos', 1720, 4480, 470, 310), (2, 3): ('cristais', 3020, 4880, 500, 310), (3, 3): ('mina', 4420, 4860, 480, 310), (0, 9): ('lagoa', 640, 4420, 430, 390), (6, 1): ('cristais', 6520, 2900, 400, 330), (0, 8): ('lagoa', 2160, 5420, 600, 400), (6, 0): ('vazia', 6330, 1560, 360, 260)}
    tudo = list(S_); tipo = {c: v[0] for c, v in S_.items()}; pos = {c: (float(v[1]), float(v[2])) for c, v in S_.items()}; raio = {c: (float(v[3]), float(v[4])) for c, v in S_.items()}; viz = {c: set() for c in tudo}
    for a, b in ((E0, (1, 1)), (E0, (2, 1)), ((1, 1), (1, 2)), ((1, 2), (1, 3)), ((1, 3), (2, 3)), ((2, 3), (3, 3)), ((3, 3), CHEFE), ((4, 2), CHEFE), ((4, 1), (4, 2)), (MIRA, (4, 1)), ((2, 1), MIRA), ((1, 1), CAMPO), ((4, 2), CAMPO), ((2, 3), CAMPO), ((0, 9), (1, 3)), ((6, 1), (4, 2)), ((0, 8), (1, 3)), ((6, 0), (4, 1))): viz[a].add(b); viz[b].add(a)
    d0 = dist(E0); cam_ = [CHEFE]; ex, ey = pos[E0]; YB = ey - raio[E0][1] - 150; becos = []
    while cam_[-1] != E0: cam_.append(min(viz[cam_[-1]], key=lambda q: (d0[q], q)))
    PILAR = []          # [x, y, meia largura, meia altura]: a mesma rocha das paredes, do chão ao teto escuro
    for n_, (ax_, ay_), f_ in ((11, (1500, 1130), .15), (17, (2280, 1700), .02)):
        for k_ in range(n_):
            a_ = 2 * np.pi * (k_ + f_) / n_ + r.uniform(-.07, .07); g_ = r.uniform(.94, 1.06); PILAR.append((pos[CAMPO][0] + np.cos(a_) * ax_ * g_, pos[CAMPO][1] + 40 + np.sin(a_) * ay_ * g_, r.uniform(118, 178), r.uniform(196, 232)))
# ---------------------------------------------------------------- planta (meia resolução), contorno em curvas largas
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); X = xx * 2 + G.ruido(h, w, 150, SEM, 2) * 62; Y = yy * 2 + G.ruido(h, w, 150, SEM + 9, 2) * 58; D = np.full((h, w), 1e9, np.float32)
def jan(x0, y0, x1, y1, f=230): return slice(max(0, int((y0 - f) / 2)), min(h, int((y1 + f) / 2))), slice(max(0, int((x0 - f) / 2)), min(w, int((x1 + f) / 2)))
def sala(c):
    (x, y), (rx, ry) = pos[c], raio[c]; s = jan(x - rx, y - ry, x + rx, y + ry); q = ((np.abs(X[s] - x) / rx) ** 2.5 + (np.abs(Y[s] - y) / ry) ** 2.5) ** .4; D[s] = np.minimum(D[s], (q - 1) * min(rx, ry))
def tunel(pts, l):
    pts = np.float32(pts)
    for a, b in zip(pts, pts[1:]):
        s = jan(*np.minimum(a, b), *np.maximum(a, b)); v = b - a; u = np.clip(((X[s] - a[0]) * v[0] + (Y[s] - a[1]) * v[1]) / (v @ v), 0, 1); D[s] = np.minimum(D[s], np.hypot(X[s] - a[0] - u * v[0], (Y[s] - a[1] - u * v[1]) * 1.1) - l)
if COL:
    x_, y_ = pos[CAMPO]; q = ((np.abs(X - x_) / 2760) ** 2.7 + (np.abs(Y - y_ - 60) / 2020) ** 2.7) ** (1 / 2.7); D = np.minimum(D, (q - 1) * 2020)
    x_, y_ = pos[MIRA]; rx_, ry_ = raio[MIRA]; q = np.maximum(np.maximum(np.abs(xx * 2 - x_) - rx_, y_ - ry_ + G.ruido(h, w, 40, SEM + 3, 1) * 7 - yy * 2), yy * 2 - y_ - 500); D[:int(y_ / 2) + 100] = np.minimum(D[:int(y_ / 2) + 100], q[:int(y_ / 2) + 100])          # parede reta: é onde fica o mirante
del xx, yy
for c in tudo:
    if tipo[c] != 'mirante': sala(c)
CAM = {}
for a in tudo:
    for b in viz[a]:
        if b < a: continue
        p, q = np.array(pos[a]), np.array(pos[b]); v = q - p; n = np.array([-v[1], v[0]]) / np.hypot(*v); f1, f2 = r.choice([-1, 1]) * r.uniform(150, 420), r.uniform(-380, 380)
        pts = [p, p + v * .33 + n * f1, p + v * .66 + n * f2, q]; t = np.linspace(0, 1, 12)[:, None]; cv = (1 - t) ** 3 * pts[0] + 3 * t * (1 - t) ** 2 * pts[1] + 3 * t * t * (1 - t) * pts[2] + t ** 3 * pts[3]; CAM[a, b] = cv; tunel(cv, r.uniform(98, 122))
BOLSO = []                                      # bolsões: túneis curtos que não dão em nada
for _ in range(900):
    if len(BOLSO) >= 14: break
    ks = list(CAM); cv = CAM[ks[r.integers(len(ks))]]; i = int(r.integers(3, 9)); v = cv[i + 1] - cv[i - 1]; n = np.array([-v[1], v[0]]) / np.hypot(*v) * r.choice([-1, 1]); f = cv[i] + n * r.uniform(480, 720) + r.uniform(-90, 90, 2)
    if not (330 < f[0] < W - 330 and 420 < f[1] < H - 420): continue
    s = jan(*f, *f, 330)
    if D[s].min() < 45: continue
    m = (cv[i] + f) / 2 + np.array([-n[1], n[0]]) * r.uniform(-110, 110); tunel([cv[i], m, f], r.uniform(88, 104)); rr = r.uniform(170, 230); D[s] = np.minimum(D[s], np.hypot((X[s] - f[0]) / 1.25, Y[s] - f[1]) - rr); BOLSO.append(f)
if COL:
    tr_ = np.concatenate([cv for (a, b), cv in CAM.items() if not {tipo[a], tipo[b]} & {'lagoa', 'entrada', 'campo', 'mirante'}]); fica = []; r_ = np.random.default_rng(SEM + 77)
    for _ in range(4000):          # as que faltam, sorteadas longe do acampamento, da entrada, do mirante e da escada
        q = (r_.uniform(900, W - 900), r_.uniform(1500, H - 1100), r_.uniform(112, 170), r_.uniform(192, 228)); (a_, b_) = pos[CAMPO]; j_ = D[max(0, int(q[1] / 2) - 190):int(q[1] / 2) + 190, max(0, int(q[0] / 2) - 160):int(q[0] / 2) + 160]
        if np.hypot((q[0] - a_) / 1330, (q[1] - b_) / 1000) > 1 and j_.max() < -10 and np.hypot(q[0] - pos[MIRA][0], (q[1] - pos[MIRA][1]) * 1.2) > 1050 and np.hypot(q[0] - pos[CHEFE][0], q[1] - pos[CHEFE][1]) > 640 and np.hypot(q[0] - ex, q[1] - ey) > 760: PILAR.append(q)
    for q in PILAR:          # coluna não fica em cima de trilho nem encosta em outra
        if np.maximum(np.abs(tr_[:, 0] - q[0]) / (q[2] + 95), np.abs(tr_[:, 1] - q[1]) / (q[3] + 70)).min() < 1: continue
        if any(abs(q[0] - z[0]) < q[2] + z[2] + 190 and abs(q[1] - z[1]) < q[3] + z[3] + 130 for z in fica): continue
        fica.append(q)
    PILAR = fica; print(len(PILAR), 'colunas')
    for x_, y_, rx_, ry_ in []: s = jan(x_ - rx_, y_ - ry_, x_ + rx_, y_ + ry_); q = ((np.abs(X[s] * .5 + (np.arange(s[1].start, s[1].stop)[None] * 2) * .5 - x_) / rx_) ** 3 + (np.abs(Y[s] * .5 + (np.arange(s[0].start, s[0].stop)[:, None] * 2) * .5 - y_) / ry_) ** 3) ** (1 / 3); D[s] = np.where(q < 1, 99, D[s])
F = D < 0; del D, X, Y; cv2.fillPoly((F_ := F.astype(np.uint8)), [np.int32(np.array([(ex - 118, YB), (ex + 118, YB), (ex + 150, YB + 260), (ex - 150, YB + 260)]) / 2)], 1); F = F_ > 0
F = cv2.morphologyEx(F.astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (41, 41))); F[:4] = 0; F[:, :4] = 0; F[:, -4:] = 0
sob = F > 0
for i in range(AL): sob[:-1] |= sob[1:]
n_, lab, st, _ = cv2.connectedComponentsWithStats((~sob).astype(np.uint8), connectivity=4)          # ilhotas de rocha pequenas viram chão
for i in range(1, n_):
    if st[i, 4] < 5200: m = lab == i; sob |= m; F[m] = 1
topo = ~sob; M_ = sob & ~(F > 0)
_, lab = cv2.connectedComponents(F); F = (lab == lab[int(ey / 2), int(ex / 2)]).astype(np.uint8)
def pontas(F):
    """quina de rocha em V fino vira coluna com frente chanfrada; parede fina entre salas fica como está"""
    R = (F == 0).astype(np.uint8); ab_ = cv2.morphologyEx(np.pad(R, 60, constant_values=1), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (47, 47)))[60:-60, 60:-60]; _, lr = cv2.connectedComponents(ab_); n, lb, st, _ = cv2.connectedComponentsWithStats(R & (1 - ab_)); F = F.copy(); q = 0
    for i in range(1, n):
        x, y, a, b, _ = st[i]; s = (slice(max(0, y - 3), y + b + 3), slice(max(0, x - 3), x + a + 3)); m = lb[s] == i; v = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0; k = cv2.connectedComponents((v & (ab_[s] > 0)).astype(np.uint8))[0] - 1
        if k <= 1: F[s][m] = 1; q += st[i, 4] > 60
    print(q, 'quinas chanfradas'); return F
def facetado(F):
    """contorno em retas de 44 a 100 px, com os vértices um pouco fora do lugar"""
    cs, hi = cv2.findContours(F, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); o = np.zeros_like(F); q = np.random.default_rng(SEM + 88)
    for fase in (0, 1):
        for c, z in zip(cs, hi[0]):
            if (z[3] >= 0) != (fase == 1): continue
            c = c[:, 0].astype(float); u = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c, axis=0).T))]); v, x = [], q.uniform(0, 20)
            while x < u[-1] - 12: v.append(c[np.searchsorted(u, x)] + q.normal(0, 1.6, 2)); x += q.uniform(22, 50)
            if len(v) > 4: cv2.fillPoly(o, [np.int32(np.round(v))], 1 - fase)
    return o
if 1:
    b_ = [int((ex - 160) / 2), int((ex + 160) / 2), int((YB - 20) / 2), int((YB + 270) / 2)]; g_ = F.copy(); F = facetado(pontas(F)); F[b_[2]:b_[3], b_[0]:b_[1]] = g_[b_[2]:b_[3], b_[0]:b_[1]]; F[:4] = 0; F[:, :4] = 0; F[:, -4:] = 0; _, lab = cv2.connectedComponents(F); F = (lab == lab[int(ey / 2), int(ex / 2)]).astype(np.uint8); sob = F > 0
    for i in range(AL): sob[:-1] |= sob[1:]
    topo = ~sob; M_ = sob & ~(F > 0)
def passa(m):
    """dá para ir a pé de toda sala a toda sala?"""
    _, lb = cv2.connectedComponents(cv2.erode(m, np.ones((25, 41), np.uint8))[::2, ::2]); vs = []
    for x, y in [pos[c] for c in tudo] + [tuple(f) for f in BOLSO]: jx, jy = int(x / 4), int(y / 4); s = lb[max(0, jy - 70):jy + 70, max(0, jx - 90):jx + 90]; vs.append(set(np.unique(s[s > 0]).tolist()))
    return bool(set.intersection(*vs))
# ---------------------------------------------------------------- lagoas
LAG = []; dM = cv2.distanceTransform(F, cv2.DIST_L2, 5) * 2
for c in tudo:
    if tipo[c] != 'lagoa' and not (RIOS_ and tipo[c] == 'chefe'): continue
    (x, y), (rx, ry) = pos[c], raio[c]; ax, ay = rx * r.uniform(.46, .54), ry * r.uniform(.42, .50); ay, y = (ry * .31, y - ry * .36) if tipo[c] == 'chefe' else (ay, y); ax = rx * .56 if tipo[c] == 'chefe' else ax; f = r.uniform(0, 6.28, 3); a = np.linspace(0, 2 * np.pi, 72, endpoint=False); k = 1 + .10 * np.sin(2 * a + f[0]) + .07 * np.sin(3 * a + f[1]) + .04 * np.sin(5 * a + f[2])
    l = np.stack([x + np.cos(a) * ax * k, y - ry * .10 + np.sin(a) * ay * k], 1); c0 = l.mean(0)          # nunca encosta na parede: sobra uma faixa de chão com pedras rasas em volta
    for i in range(len(l)):
        for _ in range(60):
            if dM[int(np.clip(l[i, 1] / 2, 0, h - 1)), int(np.clip(l[i, 0] / 2, 0, w - 1))] >= 74: break
            l[i] += (c0 - l[i]) * .04
    for i in (0, 1): l[:, i] = gaussian_filter1d(l[:, i], 1.6, mode='wrap')
    m = np.zeros((h, w), np.uint8); [cv2.fillPoly(m, [np.int32(q / 2)], 1) for q in LAG + [l]]; print('lagoa', 'passa' if passa(((F > 0) & (m == 0)).astype(np.uint8)) else 'FECHA O CAMINHO', 'margem', round(float(min(dM[int(q[1] / 2), int(q[0] / 2)] for q in l)))); LAG.append(l)
LAGC = [c for c in tudo if tipo[c] == 'lagoa' or (RIOS_ and tipo[c] == 'chefe')]
agua = np.zeros((h, w), np.uint8)
for p in LAG: cv2.fillPoly(agua, [np.int32(p / 2)], 1)
agua &= F
# ---------------------------------------------------------------- peças
T = {}
for l in ('', 'b', 'c', 'd', 'e', 'f', 'g', 'h'):         # folhas do andar: modelos diferentes da mesma peça (cogu, cogu2, cogu3)
    f = 'data/gruta_pecas_%d%s.json' % (PN, l)
    if os.path.exists(f): q = json.load(open(f)); T.update({n: [v * q['_e'] for v in m] for n, m in q.items() if n != '_e'})
sem_n = lambda n: n if n == 'samambaia2' else n.rstrip('0123456789')
ESC = 1.; BASE = dict(coluna=(.30, .11), ambarG=(.44, .17), ambarM=(.44, .17), ambarP=(.42, .18), carrinho=(.42, .20), musgo=(.44, .18), pedra=(.42, .17), cascalho=(0, 0), estal=(.44, .13), cogu=(.36, .10), tocha=(.20, .05), barril=(.45, .16), escora=(0, 0), tombado=(.42, .20), semroda=(.34, .14), quebrado=(.36, .15), tabuas=(.40, .14), samambaia=(.34, .12), samambaia2=(.36, .10), folhao=(.36, .13), flor=(.34, .10), moita=(.38, .13), raizes=(.26, .11), tronco=(.42, .17), cipo=(0, 0), veio=(0, 0), teia=(0, 0), teiachao=(0, 0), rocha=(.42, .17))
PISA = ('samambaia', 'samambaia2', 'folhao', 'flor', 'moita')          # planta não barra o Jin
EIXO = np.concatenate([np.array([cv[int(u)] * (1 - u % 1) + cv[min(11, int(u) + 1)] * (u % 1) for u in np.linspace(0, 11, 90)]) for cv in CAM.values()])
EIXO = EIXO[np.min([np.hypot((EIXO[:, 0] - pos[c][0]) / (raio[c][0] * .8), (EIXO[:, 1] - pos[c][1]) / (raio[c][1] * .8)) for c in tudo], 0) > 1]
def corpo(n, e): return BASE[sem_n(n)][0] * T[n][2] * ESC * e, BASE[sem_n(n)][1] * T[n][2] * ESC * e
sorte = np.random.default_rng(SEM + 5); usou = {}
def modelo(n):
    """um dos modelos da peça, sem repetir o último"""
    l = [k for k in T if sem_n(k) == n]; l = [k for k in l if k != usou.get(n)] or l; usou[n] = l[sorte.integers(len(l))]; return usou[n]
dF = cv2.distanceTransform(((F > 0) & (agua == 0)).astype(np.uint8), cv2.DIST_L2, 5) * 2; livre = ((F > 0) & (agua == 0)).astype(np.uint8); ocup = np.zeros((h, w), np.uint8); PC = []; marcos = [pos[c] for c in tudo] + [tuple(f) for f in BOLSO]
def anda(m):
    e = cv2.erode(m, np.ones((25, 41), np.uint8)); k, lb = cv2.connectedComponents(e[::2, ::2]); return lb
def ligado(m):
    lb = anda(m); vs = []
    for x, y in marcos:
        jx, jy = int(x / 4), int(y / 4); s = lb[max(0, jy - 70):jy + 70, max(0, jx - 90):jx + 90]; vs.append(set(np.unique(s[s > 0]).tolist()))
    return set.intersection(*vs) if vs else set()
# ---------------------------------------------------------------- trilhos dos mineiros: ligam as minas; em volta de lagoa e na entrada não passam
def liso_linha(l, s=9):
    l = np.array(l, float); c = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(l, axis=0).T))]); u = np.arange(0, c[-1], 8.); q = np.stack([np.interp(u, c, l[:, i]) for i in (0, 1)], 1); k = np.pad(q, ((60, 60), (0, 0)), mode='edge'); return np.stack([gaussian_filter1d(k[:, i], s * 2.2) for i in (0, 1)], 1)[60:-60]
def curva(a, b): return CAM[a, b] if (a, b) in CAM else CAM[b, a][::-1]
serve = lambda c: tipo[c] not in ('lagoa', 'entrada', 'campo', 'mirante'); TRI = []; run = []
for a, b in zip(cam_[:-1], cam_[1:]):
    if serve(a) and serve(b) and not RIOS_ and not FUN: run += list(curva(a, b)[(1 if run else 0):])
    elif run: TRI.append(run); run = []
if run: TRI.append(run)
for c in tudo:                                   # ramais que entram nas minas dos becos
    if tipo[c] == 'mina' and c not in cam_ and not RIOS_ and not FUN:
        for n in viz[c]:
            if serve(n): TRI.append(list(curva(n, c)))
TRI = [liso_linha(l) for l in TRI]; TRI = [l[10:-10] for l in TRI if len(l) > 60]
trava = np.zeros((h, w), np.uint8)
for l in TRI: cv2.polylines(trava, [np.int32(l / 2)], False, 1, 62)
# ---------------------------------------------------------------- riachos: [linha, meia largura]; quedas: [x, pé, largura]
RIO, QUEDA = [], []; rr_ = np.random.default_rng(SEM + 900)
if RIOS_:
    import gruta_agua as GA
    dentro = lambda k, p: cv2.pointPolygonTest(np.float32(LAG[k]), (float(p[0]), float(p[1])), False) >= 0
    def poe_rio(pts, l, balanco=9.):
        q = GA.fio(pts, rr_, balanco=balanco); u = np.arange(len(q)) * 8.; m = l * (1 + .13 * np.sin(u / 95 + rr_.uniform(0, 6)) + .07 * np.sin(u / 37 + rr_.uniform(0, 6))); RIO.append([q, m]); return q
    def pe_da_parede(x, y, larg):
        """sobe de (x, y) até a parede do norte; só serve parede reta e inteira na largura da queda"""
        ys = []
        for dx in np.linspace(-larg, larg, 7):
            jx = int((x + dx) / 2); jy = int(y / 2)
            if not (0 < jx < w) or not F[jy, jx]: return None
            col = np.where(F[:jy, jx] == 0)[0]
            if not len(col): return None
            k = col[-1]
            if not M_[max(0, k - 100):k, jx].all(): return None
            ys.append(k * 2)
        return max(ys) if np.ptp(ys) < 26 else None
    for k, c in enumerate(LAGC):                     # quedas que alimentam as lagoas
        l = LAG[k]; n_ = 3 if tipo[c] == 'chefe' else 1 + (k % 2); top = l[:, 1].min(); x0, x1 = l[:, 0].min(), l[:, 0].max(); feitas = []
        for u in rr_.permutation(np.linspace(.18, .82, 15)):
            if len(feitas) >= n_: break
            x = x0 + (x1 - x0) * u; lg = rr_.uniform(34, 46); perto_ = l[np.abs(l[:, 0] - x) < 40]
            if not len(perto_) or any(abs(x - q) < 190 for q in feitas): continue
            y = perto_[:, 1].min(); b = pe_da_parede(x, y - 4, lg + 12)
            if b is None or not 30 < y - b < 330: continue
            poe_rio([(x, b - 26), (x + rr_.uniform(-14, 14), (b + y) / 2), (x, y + 34)], lg, 4.); QUEDA.append([x, b, lg]); feitas.append(x)
    for (a, b), cv in CAM.items():                   # riachos que ligam duas lagoas, de um lado do túnel: sobra caminho seco do outro
        if a in LAGC and b in LAGC and len(RIO) < 60:
            ka, kb = LAGC.index(a), LAGC.index(b); u = np.linspace(0, 11, 200); q = np.stack([np.interp(u, np.arange(12), cv[:, i]) for i in (0, 1)], 1); i0 = max([i for i in range(200) if dentro(ka, q[i])] or [0]); i1 = min([i for i in range(200) if dentro(kb, q[i])] or [199]); q = q[max(0, i0 - 4):i1 + 5]
            if len(q) < 40: continue
            q = GA.fio(q, rr_, balanco=0, suave=10); t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; s = np.linspace(0, 1, len(q)); r_ = 46 * GA.liso(0, .22, s) * (1 - GA.liso(.78, 1, s)) * rr_.choice([-1, 1]); poe_rio(q + np.stack([-t[:, 1], t[:, 0]], 1) * r_[:, None], rr_.uniform(29, 35))
    for c in tudo:                                   # riachos que atravessam as outras salas: caem da parede e somem por baixo da rocha
        if tipo[c] in ('lagoa', 'chefe', 'entrada'): continue
        (x, y), (rx, ry) = pos[c], raio[c]
        for _ in range(60):
            xa, xb = x + rr_.uniform(-.6, .6) * rx, x + rr_.uniform(-.7, .7) * rx; lg = rr_.uniform(28, 36); b = pe_da_parede(xa, y, lg + 12)
            if b is None or y - b > ry * 1.5: continue
            col = np.where(F[int(y / 2):, int(xb / 2)] == 0)[0]
            if not len(col) or col[0] * 2 > ry * 1.6: continue
            f = y + col[0] * 2; poe_rio([(xa, b - 26), (xa, b + 60), ((xa + xb) / 2 + rr_.uniform(-60, 60), y), (xb, f - 70), (xb, f + 46)], lg); QUEDA.append([xa, b, lg]); break
    RM = np.zeros((h, w), np.uint8)
    for q, l in RIO: cv2.fillPoly(RM, [np.int32(GA.tira(q, l) / 2)], 1)
    trava |= cv2.dilate(RM, np.ones((17, 17), np.uint8)); print(len(LAG), 'lagoas', len(RIO), 'riachos', len(QUEDA), 'quedas')
if COL:          # no acampamento e no mirante quem põe as peças é o jogo
    cv2.ellipse(trava, (int(pos[CAMPO][0] / 2), int(pos[CAMPO][1] / 2)), (560, 400), 0, 0, 360, 1, -1); cv2.ellipse(trava, (int(pos[CHEFE][0] / 2), int(pos[CHEFE][1] / 2)), (110, 90), 0, 0, 360, 1, -1); trava[:int(pos[MIRA][1] / 2) + 60, int((pos[MIRA][0] - 760) / 2):int((pos[MIRA][0] + 760) / 2)] = 1
ocup |= trava
OCUPA = []; FOLGA_P, FOLGA_O = 16, 12          # folga da base até parede, beirada ou água; folga entre objetos (regras do Samuel)
def base(n, e):
    """meia largura e meia altura do que se vê da base (não só do que barra)"""
    rx, ry = corpo(n, e); L = T[n][2] * ESC * e; return max(rx, L * (.30 if sem_n(n) in ('cogu', 'flor') else .45)), max(ry, L * .13)
def cabe(n, x, y, e, folga=None):
    """a base inteira, com folga, em chão livre, e longe de todo objeto já posto"""
    a, b = base(n, e); fp = FOLGA_P if folga is None else folga
    for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (-.8, -.8), (.8, -.8), (-.8, .8), (.8, .8)):
        jx, jy = int((x + dx * a) / 2), int((y + dy * b) / 2)
        if not (0 < jx < w and 0 < jy < h) or dF[jy, jx] < fp: return False
    return all(np.hypot(x - q[0], (y - q[1]) * 1.6) >= a + q[2] + FOLGA_O for q in OCUPA)
def poe(n, x, y, e=1., vira=False, folga=16, testa=True):
    if any(abs(x - q[0]) < q[2] + 50 and -30 < y - q[1] < 120 for q in QUEDA): return False
    rx, ry = corpo(n, e); jx, jy = int(x / 2), int(y / 2)
    if rx > 38 and np.hypot(EIXO[:, 0] - x, (EIXO[:, 1] - y) * 1.3).min() < rx + 70: return False          # peça grande não fica na boca de um túnel
    if not cabe(n, x, y, e, 12 if folga < 10 else None) or trava[jy, jx]: return False
    if rx:
        Y1, Y2, X1, X2 = max(0, jy - 200), jy + 200, max(0, jx - 200), jx + 200; s = (slice(Y1, min(h, Y2)), slice(X1, min(w, X2))); m = np.zeros((s[0].stop - Y1, s[1].stop - X1), np.uint8); cv2.ellipse(m, (jx - X1, jy - Y1), (int(rx / 2) + 3, int(ry / 2) + 3), 0, 0, 360, 1, -1)
        if (m & trava[s]).any(): return False
        if sem_n(n) not in PISA:
            c = np.zeros_like(m); cv2.ellipse(c, (jx - X1, jy - Y1), (int(rx / 2) + 1, int(ry / 2) + 1), 0, 0, 360, 1, -1); ant = livre[s].copy(); livre[s] &= 1 - c
            if testa and not ligado(livre): livre[s] = ant; return False
    OCUPA.append((x, y, base(n, e)[0])); PC.append([n, round(float(x), 1), round(float(y), 1), round(float(e), 3), int(vira)]); return True
def perto_parede(c, n, e, quer, tent=170, norte=.7, alcance=1.15):
    """junto da parede (de preferência a do norte), espalhadas pela sala"""
    (x, y), (rx, ry) = pos[c], raio[c]; ok = 0; b_ = n; n = modelo(b_); R1, R2 = base(n, e)
    for _ in range(tent):
        if ok >= quer: break
        px, py = x + r.uniform(-1, 1) * rx * alcance, y + r.uniform(-1, 1) * ry * alcance; jx, jy = int(px / 2), int(py / 2)
        if not (0 < jx < w and 0 < jy < h) or not F[jy, jx]: continue
        if r.random() < norte:
            col = F[max(0, jy - 400):jy, jx][::-1]; z = np.argmin(col) if not col.all() else -1
            if z < 0: continue
            py = (jy - z) * 2 + R2 + r.uniform(18, 44)
        elif not 0 < dF[jy, jx] - R1 < 95: continue
        if poe(n, px, py, e * 1., r.random() < .5): ok += 1; n = modelo(b_); R1, R2 = base(n, e)
    return ok
if COL:
    for k, (x_, y_, rx_, ry_) in enumerate(PILAR):
        n = 'coluna%d' % (k % sum(q.startswith('coluna') for q in T) + 1); PC.append([n, round(float(x_), 1), round(float(y_), 1), round(float(r.uniform(.92, 1.08)), 3), int(r.random() < .5)]); a_, b_ = corpo(n, PC[-1][3]); OCUPA.append((x_, y_, a_)); cv2.ellipse(livre, (int(x_ / 2), int(y_ / 2)), (int(a_ / 2) + 1, int(b_ / 2) + 1), 0, 0, 360, 0, -1); cv2.ellipse(trava, (int(x_ / 2), int((y_ - 330) / 2)), (int(a_ / 2) + 20, 150), 0, 0, 360, 1, -1)          # nada importante escondido atrás dela
if GEL:          # salões com colunata: pares de colunas dos dois lados
    PILAR = []
    for c in tudo:
        if tipo[c] not in ('cristais', 'chefe'): continue
        (x, y), (rx, ry) = pos[c], raio[c]; lug = [(-.62, -.34), (.62, -.34), (-.62, .44), (.62, .44)] + ([(-.30, -.52), (.30, -.52)] if tipo[c] == 'chefe' else [])
        for k, (u, v) in enumerate(lug):
            n = 'coluna%d' % (1 + (k + tudo.index(c)) % 4)
            if poe(n, x + u * rx, y + v * ry, float(r.uniform(.66, .74)) * (1.15 if tipo[c] == 'chefe' else 1), bool(k % 2), 30): PILAR.append((x + u * rx, y + v * ry))
    print(len(PILAR), 'colunas nos salões')
rg = np.random.default_rng(SEM + 300); ord_ = iter([2, 5, 4, 7, 1, 6, 3, 8])
for lado in (-1, 1):
    for u in (222, 318, 414, 508):
        x = ex + lado * (u + rg.uniform(-8, 8)); x += 30 * (lado < 0 and u == 508); jx = int(x / 2); col = np.where(F[int(YB / 2):int(ey / 2), jx])[0]; n = 'rocha%d' % next(ord_)
        if not len(col): continue
        e = rg.uniform(.88, 1.04); y = YB + col[0] * 2 + 40 + rg.uniform(0, 8); PC.append([n, round(float(x), 1), round(float(y), 1), round(float(e), 3), int(rg.random() < .5)]); OCUPA.append((x, y, T[n][2] * e * .46)); cv2.ellipse(livre, (jx, int(y / 2)), (int(corpo(n, e)[0] / 2) + 1, int(corpo(n, e)[1] / 2) + 1), 0, 0, 360, 0, -1)
def mata(c, n, quer, e0, e1, tent=900):
    """cogumelos também no meio da sala, em moitas, sem fechar o caminho"""
    (x, y), (rx, ry) = pos[c], raio[c]; ok = 0
    for _ in range(tent):
        if ok >= quer: break
        a, q = r.uniform(0, 6.283), r.uniform(.05, .85) ** .5
        if poe(modelo(n), x + np.cos(a) * q * rx, y + np.sin(a) * q * ry, r.uniform(e0, e1), r.random() < .5): ok += 1
for c in tudo:
    t = tipo[c]
    if FUN and t in ('cogumelos', 'chefe', 'lagoa', 'vazia', 'curva'):
        g = dict(cogumelos=1., chefe=1.2, lagoa=.45, vazia=.4, curva=.2)[t]
        perto_parede(c, 'cogu', 1.45, round(4 * g), norte=.9); mata(c, 'cogu', 0 if t == 'chefe' else round(5 * g), .9, 1.3); perto_parede(c, 'cogu', .75, round(6 * g), norte=.3); perto_parede(c, 'raizes', .9, round(2 * g), norte=.9); perto_parede(c, 'tronco', 1.05, round(1.6 * g), norte=.4); perto_parede(c, 'musgo', .85, round(2 * g), norte=.7); perto_parede(c, 'folhao', 1., round(3 * g), norte=.3); perto_parede(c, 'samambaia2', 1., round(2 * g), norte=.4)
        if t == 'vazia': perto_parede(c, 'estal', .8, 1); perto_parede(c, 'pedra', .8, 2)
        if t == 'lagoa': perto_parede(c, 'samambaia', 1., 2, norte=.4); perto_parede(c, 'flor', 1., 1, norte=.3)
        continue
    if GEL and t in ('cristais', 'teia', 'chefe', 'lagoa', 'curva'):
        g = dict(cristais=1., chefe=1.5, teia=.55, lagoa=.5, curva=.25)[t]
        perto_parede(c, 'ambarG', 1.25 if t != 'curva' else .9, max(1, round(2.4 * g)), norte=.9); perto_parede(c, 'ambarM', 1.15, round(3.4 * g), norte=.6); perto_parede(c, 'ambarP', 1., round(4.5 * g), norte=.35); perto_parede(c, 'estal', .85, round(2 * g), norte=.7); perto_parede(c, 'pedra', .7, 1); perto_parede(c, 'cascalho', .6, 2)
        if t == 'lagoa': perto_parede(c, 'cogu', .7, 2, norte=.4); perto_parede(c, 'flor', 1., 3, norte=.3)
        continue
    if t == 'cristais': perto_parede(c, 'ambarG', r.uniform(.85, 1.), 1); perto_parede(c, 'ambarM', .95, 2); perto_parede(c, 'ambarP', .95, 3, norte=.4)
    elif t == 'lagoa': perto_parede(c, 'ambarM', .9, 1); perto_parede(c, 'cogu', .7, 3, norte=.4); perto_parede(c, 'ambarP', .9, 1); perto_parede(c, 'musgo', .7, 1); perto_parede(c, 'samambaia', 1., 2, norte=.4); perto_parede(c, 'flor', 1., 2, norte=.3); perto_parede(c, 'folhao', 1., 2, norte=.3); perto_parede(c, 'moita', .9, 1)
    elif t == 'mina': perto_parede(c, 'barril', .85, 2); perto_parede(c, 'carrinho', 1., 1, norte=.3); perto_parede(c, 'tocha', 1., 2); perto_parede(c, 'ambarM', .8, 1); perto_parede(c, 'cascalho', .7, 2); perto_parede(c, 'tabuas', .9, 1, norte=.4); perto_parede(c, ('tombado', 'semroda', 'quebrado')[tudo.index(c) % 3], 1., 1, norte=.3)
    elif t == 'cogumelos': perto_parede(c, 'cogu', .8, 3, norte=.5); perto_parede(c, 'cogu', .55, 3, norte=.2); perto_parede(c, 'musgo', .8, 1); perto_parede(c, 'folhao', 1.1, 3, norte=.3); perto_parede(c, 'tronco', 1., 1, norte=.4); perto_parede(c, 'samambaia', .9, 2, norte=.4)
    elif t == 'chefe': perto_parede(c, 'ambarG', 1., 2, norte=1); perto_parede(c, 'ambarM', 1., 4, norte=.5); perto_parede(c, 'estal', .8, 3, norte=.6)
    elif t == 'entrada':                        # como no desenho que o Samuel escolheu
        for n, x, y, e in (('ambarP', -250, -205, .85), ('ambarP', 262, -200, .85), ('ambarM', -385, -110, .85), ('ambarM', 392, -118, .8), ('ambarM', -500, 70, .7), ('ambarM', 505, 62, .7), ('ambarP', -330, 215, .75), ('ambarP', 345, 222, .75), ('carrinho', -225, -30, 1.05), ('barril', 250, -40, .7)):
            for k in range(30):
                if poe(modelo(n), x * (1 - k * .012) + ex, y + ey + k * 2, e, x > 0, 8): break
        for _ in range(16): poe(modelo('cascalho'), ex + r.uniform(-420, 420), ey + r.uniform(-120, 260), r.uniform(.3, .55), r.random() < .5)
    elif t == 'vazia': perto_parede(c, 'raizes', .85, 1, norte=.9); perto_parede(c, 'tronco', .95, 1, norte=.5); perto_parede(c, 'samambaia2', 1., 3, norte=.3); perto_parede(c, 'moita', .9, 1); perto_parede(c, 'estal', .7, 1); perto_parede(c, 'pedra', .7, 1); perto_parede(c, 'ambarP', .85, 1)
    else: perto_parede(c, 'ambarP', .9, 1); perto_parede(c, 'pedra', .55, 1); perto_parede(c, 'samambaia2', .9, 1, norte=.3)
for k, f in enumerate(BOLSO):
    c = ('b', k); pos[c], raio[c] = tuple(f), (210, 170); t = ('cogu', 'cogu', 'raizes', 'estal', 'musgo', 'cogu')[k % 6] if FUN else ('ambarM', 'cogu', 'barril', 'estal', 'musgo', 'carrinho')[k % 6]; perto_parede(c, t, 1.1 if FUN else .75, 1, norte=.8); perto_parede(c, 'cogu' if FUN else ('ambarP', 'cogu')[k % 2], .8, 1, norte=.3)
# nos túneis: um ponto de luz de vez em quando, encostado, e pedras; tochas dos mineiros no caminho certo
cam = cam_
certo = {frozenset(q) for q in zip(cam, cam[1:])}
for (a, b), cv in CAM.items():
    for i, t in enumerate((.36, .62)):
        p = cv[int(t * 11)]; n = ('cogu', 'cogu', 'cogu', 'cogu', 'ambarP')[r.integers(5)] if FUN else ('tocha' if frozenset((a, b)) in certo and i == 0 else ('ambarP', 'cogu', 'ambarP')[r.integers(3)]); e = dict(tocha=1., ambarP=.85, cogu=.6)[n]
        for _ in range(40):
            q = p + r.uniform(-130, 130, 2); jx, jy = int(q[0] / 2), int(q[1] / 2)
            if 0 < jx < w and 0 < jy < h and F[jy, jx] and dF[jy, jx] < (46 if n[:5] == 'tocha' else 112) and poe(modelo(n), *q, e, r.random() < .5, 10): break
    for _ in range(14):
        q = cv[r.integers(2, 10)] + r.uniform(-150, 150, 2); jx, jy = int(np.clip(q[0] / 2, 0, w - 1)), int(np.clip(q[1] / 2, 0, h - 1))
        if F[jy, jx] and dF[jy, jx] < 100 and poe(modelo(('cascalho', 'pedra')[int(r.random() < .3)]), *q, r.uniform(.4, .6), r.random() < .5, 8): break
for k, f in enumerate(BOLSO): perto_parede(('b', k), ('flor', 'moita', 'samambaia', 'tronco', 'folhao', 'raizes', 'samambaia2')[k % 7], .9, 1, norte=.4)
if COL:          # âmbar, cogumelos e mato no pé das colunas
    for k, (x_, y_, rx_, ry_) in enumerate(PILAR):
        for j, (n, e) in enumerate(((('ambarM', .9), ('cogu', .8), ('ambarP', .95), ('folhao', 1.))[k % 4], ('samambaia', .9), ('ambarP', .8), ('musgo', .7), ('flor', .9), ('cogu', .6))):
            for _ in range(60):
                a = r.uniform(.05, .95) * np.pi if j < 4 else r.uniform(0, 6.28)
                if poe(modelo(n), x_ + np.cos(a) * (rx_ + 62), y_ + np.sin(a) * 96, e, r.random() < .5): break
    for k in range(900):          # estalagmites do Samuel no chão livre, inteiras longe da parede
        if sum(sem_n(q[0]) == 'estal' for q in PC) >= 14: break
        x_, y_ = r.uniform(400, W - 400), r.uniform(500, H - 400); n = modelo('estal'); e = r.uniform(.5, .85); a_, b_ = int(T[n][2] * e / 4) + 8, int(T[n][3] * e / 2); jx, jy = int(x_ / 2), int(y_ / 2)
        if F[max(0, jy - b_ - 10):jy + 16, max(0, jx - a_):jx + a_].all(): poe(n, x_, y_, e, r.random() < .5)
# carrinhos largados ao lado dos trilhos
for k, l in enumerate(TRI):
    for j in range(max(1, len(l) // 170)):
        for _ in range(60):
            i = int(r.integers(10, len(l) - 10)); t = l[i + 5] - l[i - 5]; n_ = np.array([-t[1], t[0]]) / (np.hypot(*t) + 1e-9) * r.choice([-1, 1]); q = l[i] + n_ * r.uniform(66, 112)
            if poe(('tombado', 'quebrado', 'tabuas', 'semroda')[(k + j) % 4], *q, r.uniform(.85, 1.), r.random() < .5, 0): break
# mato nos túneis
for (a, b), cv in CAM.items():
    for t_ in range(3):
        for _ in range(30):
            q = cv[r.integers(2, 10)] + r.uniform(-150, 150, 2); jx, jy = int(np.clip(q[0] / 2, 0, w - 1)), int(np.clip(q[1] / 2, 0, h - 1))
            if F[jy, jx] and dF[jy, jx] < 100 and poe(('samambaia2', 'moita', 'samambaia', 'flor', 'samambaia2', 'folhao')[int(r.integers(6))], *q, r.uniform(.6, .85), r.random() < .5, 2): break
# cipós pendurados na beirada das paredes ao norte
for _ in range(400):
    if sum(p[0] == 'cipo' for p in PC) >= 16: break
    x = r.uniform(300, W - 300); jx = int(x / 2); col = F[:, jx]; z = np.where((col[1:] == 1) & (col[:-1] == 0))[0]
    if not len(z): continue
    y = int(z[r.integers(len(z))]); m = [np.where((F[1:, jx + d] == 1) & (F[:-1, jx + d] == 0))[0] for d in (-46, 46)]
    if abs(x - ex) < 760 or any(not len(k) or np.abs(k - y).min() > 7 for k in m) or any(p[0] == 'cipo' and np.hypot(p[1] - x, p[2] - y * 2) < 700 for p in PC): continue
    e = r.uniform(.62, .78); PC.append(['cipo', round(x, 1), round(y * 2 - AL * 2 + 2 + T['cipo'][3] * e * .5, 1), round(e, 3), int(r.random() < .5)])
# escoras dos mineiros: onde o túnel corre em pé e tem a largura do vão
ESC_ = []
for (a, b), cv in CAM.items():
    for u in np.linspace(2, 9, 40):
        p = cv[int(u)] * (1 - u % 1) + cv[int(u) + 1] * (u % 1); v = cv[int(u) + 1] - cv[int(u)]; jx, jy = int(p[0] / 2), int(p[1] / 2)
        if abs(v[1]) < abs(v[0]) * 1.5 or not F[jy, jx] or any(np.hypot(*(np.array(q[:2]) - p)) < 900 for q in ESC_) or np.hypot(p[0] - ex, p[1] - ey) < 800: continue
        li = F[jy, :jx][::-1]; ld = F[jy, jx:]; x1, x2 = (jx - np.argmin(li)) * 2, (jx + np.argmin(ld)) * 2; e = (x2 - x1 - 14) / T['escora'][2]; xm = (x1 + x2) / 2
        if not .60 < e < 1.02 or any(abs(q[1] - xm) < 190 and -120 < p[1] - q[2] < 230 for q in PC): continue
        ESC_.append((xm, p[1], e)); PC.append(['escora', round(float(xm), 1), round(float(p[1]), 1), round(float(e), 3), 0]); break
# veios de âmbar brotando da parede
VEIO = []
for c in tudo:
    n_v = (dict(cristais=5, lagoa=4, chefe=7, teia=3, curva=1) if GEL else dict(cristais=3, lagoa=2, chefe=4, mina=1, cogumelos=1, vazia=1)).get(tipo[c], 0) * (not FUN); (x, y), (rx, ry) = pos[c], raio[c]
    for _ in range(200):
        if n_v <= 0: break
        px = x + r.uniform(-1, 1) * rx * .95; jx = int(px / 2); col = np.where((F[1:, jx] == 1) & M_[:-1, jx])[0]
        if not len(col): continue
        k = col[np.argmin(np.abs(col * 2 - (y - ry)))] * 2
        if abs(k - (y - ry)) > ry * .7: continue
        py = k - r.uniform(106, 128)
        if any(abs(q[0] - px) < q[2] + 60 and abs(q[1] - k) < 160 for q in QUEDA): continue
        if any(np.hypot(q[0] - px, q[1] - py) < 230 for q in VEIO) or any(abs(q[1] - px) < 100 and 0 < q[2] - k < 90 and T[q[0]][3] > 120 for q in PC) or not M_[int(py / 2) - 44:int(py / 2) + 46, jx - 34:jx + 34].all(): continue
        n = modelo('veio'); e = float(r.uniform(.84, 1.)); VEIO.append([round(float(px), 1), round(float(py), 1), round(.55 + T[n][3] * e / 260, 2), round(float(k), 1)]); PC.append([n, round(float(px), 1), round(float(py), 1), round(e, 3), int(r.random() < .5)]); n_v -= 1
if GEL:          # teias na parede do norte, e as grandes esticadas no chão das salas das aranhas
    TEI = []
    for c in tudo:
        n_t = dict(teia=5, chefe=6, cristais=2, curva=1, lagoa=1).get(tipo[c], 0); (x, y), (rx, ry) = pos[c], raio[c]
        for _ in range(260):
            if n_t <= 0: break
            px = x + r.uniform(-1, 1) * rx * .97; jx = int(np.clip(px / 2, 60, w - 60)); col = np.where((F[1:, jx] == 1) & M_[:-1, jx])[0]
            if not len(col): continue
            k = col[np.argmin(np.abs(col * 2 - (y - ry)))] * 2
            if abs(k - (y - ry)) > ry * .8 or any(np.hypot(q[0] - px, q[1] - k) < 190 for q in TEI) or any(np.hypot(q[0] - px, q[3] - k) < 120 for q in VEIO) or not M_[int(k / 2) - 92:int(k / 2) - 20, jx - 58:jx + 58].all(): continue
            TEI.append((px, k)); PC.append(['teia%d' % r.integers(1, 5), round(float(px), 1), round(float(k - r.uniform(96, 116)), 1), round(float(r.uniform(.82, 1.05)), 3), int(r.random() < .5)]); n_t -= 1
        if tipo[c] in ('teia', 'chefe'): PC.append(['teiachao1', round(float(x), 1), round(float(y + 30), 1), round(float(rx / 560) * 1.25, 3), int(r.random() < .5)])
    print(len(TEI), 'teias na parede')
ESTACA = []
for _ in range(9000):
    if len(ESTACA) >= 150: break
    x, y = r.uniform(0, w - 1), r.uniform(0, h - 1); i, j = int(y), int(x)
    if not F[i, j] or agua[i, j] or trava[i, j] or not 10 < dF[i, j] < 24 or not M_[max(0, i - 34):i, max(0, j - 16):j + 16].any() or np.hypot(x * 2 - ex, y * 2 - YB) < 740 or any(np.hypot(q[0] - x * 2, q[1] - y * 2) < 170 for q in ESTACA) or any(np.hypot(q[0] - x * 2, (q[1] - y * 2) * 1.6) < q[2] + 42 for q in OCUPA) or not cv2.erode(F[i - 4:i + 60, j - 1:j + 2], np.ones((1, 1), np.uint8))[8:].all(): continue
    ESTACA.append((x * 2, y * 2 + 6, r.uniform(58, 112), r.uniform(18, 27), int(r.integers(1 << 30))))
    if r.random() < .6: ESTACA.append((x * 2 + r.choice([-1, 1]) * r.uniform(26, 36), y * 2 + r.uniform(8, 16), r.uniform(26, 50), r.uniform(9, 14), int(r.integers(1 << 30))))
ESTACA.sort(key=lambda q: q[1]); TIRA_ = ESTACA; ESTACA = []          # as pontas pintadas ficavam por cima da parede e da borda (Samuel, 31/12): saíram; estalagmite agora é peça com sombra, em chão livre
T['archote'] = T['tocha'][:3] + [T['tocha'][3] * .46]; BASE['archote'] = (0, 0)
for q in PC:
    if q[0] != 'tocha': continue
    col = M_[:int(q[2] / 2), int(q[1] / 2)][::-1]; k = int(np.argmax(col))
    if col.any() and k < 75: q[0] = 'archote'; q[2] = round(q[2] - k * 2 - 92, 1)
ruim = [q[0] for q in PC if sem_n(q[0]) not in ('cipo', 'archote', 'escora', 'veio', 'rocha', 'teia', 'teiachao') and min(dF[int(np.clip((q[2] + dy * base(q[0], q[3])[1]) / 2, 0, h - 1)), int(np.clip((q[1] + dx * base(q[0], q[3])[0]) / 2, 0, w - 1))] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx * dy == 0) < 11]
perto_ = sum(np.hypot(a[0] - b[0], (a[1] - b[1]) * 1.6) < a[2] + b[2] + FOLGA_O - .5 for i, a in enumerate(OCUPA) for b in OCUPA[:i]); print('conferência:', len(ruim), 'invadindo parede,', perto_, 'encostados um no outro')
print(sum(q[0] == 'archote' for q in PC), 'archotes', len(ESTACA), 'estalagmites'); print(len(ESC_), 'escoras', len(VEIO), 'veios'); print(len(PC), 'peças', {n: sum(p[0] == n for p in PC) for n in T})
if COL: MIRY = float(np.where(F[:int(pos[MIRA][1] / 2), int(pos[MIRA][0] / 2)] == 0)[0].max() * 2 + 2); print('pé da parede do mirante', MIRY)
# pedras grandes encostadas na parede da entrada, dos dois lados da escada
GRANDES = []; rg = np.random.default_rng(SEM + 301)
def planta():
    v = np.zeros((h // 4, w // 4, 3), np.uint8); v[:] = 22; v[M_[::4, ::4]] = (70, 62, 80); v[F[::4, ::4] > 0] = (120, 112, 118); v[agua[::4, ::4] > 0] = (170, 150, 40)
    for l in TRI: cv2.polylines(v, [np.int32(l / 8)], False, (60, 100, 150), 2)
    if RIOS_:
        v[(RM[::4, ::4] > 0) & (F[::4, ::4] > 0)] = (220, 200, 90); [cv2.circle(v, (int(x / 8), int(y / 8)), 6, (255, 255, 255), -1) for x, y, _ in QUEDA]
    for n, x, y, e, _ in PC: cv2.circle(v, (int(x / 8), int(y / 8)), 5 if n[-1] in 'GM' else 3, dict(am=(40, 170, 250), co=(200, 220, 60), to=(60, 90, 255)).get(n[:2], (200, 200, 200)), -1)
    for c in tudo: cv2.putText(v, tipo[c][:4], (int(pos[c][0] / 8) - 14, int(pos[c][1] / 8)), 0, .4, (255, 255, 255), 1, cv2.LINE_AA)
    cv2.imwrite('/tmp/gruta_%d.png' % N, v)
planta()
if '--planta' in sys.argv: sys.exit()
if '--dados' in sys.argv:          # só o json, com os blocos que já existem
    VAO = np.array([(ex + 96 * c, YB - 2 - 196 * s) for c, s in [(np.sign(np.cos(a)) * abs(np.cos(a)) ** .55, abs(np.sin(a)) ** .80) for a in np.linspace(0, np.pi, 40)]]); x0, y0 = np.floor(VAO.min(0) - 10); x1, y1 = np.ceil(VAO.max(0) + 6); bx0, by0, bx1, by1, ARCO = x0, y0, x1, y1, [int(ex - 280), int(YB - 345)]; BLO = [[int(v) for v in os.path.basename(f)[2:-5].split('_')] for f in glob.glob('assets/cavernas/a%d/b_*.webp' % N)]
    cx, cy = pos[CHEFE]; extra = dict(arte=str(PN), fungo=True) if FUN else dict(arte=str(PN), gelo=True) if GEL else dict(arte=str(PN), campo=[*pos[CAMPO]], mirante=[pos[MIRA][0], MIRY], desce=[*pos[CHEFE]], colunas=[[round(float(v), 1) for v in q] for q in PILAR]) if COL else {} if not RIOS_ else dict(arte=str(PN), rios=[dict(p=np.round(q[::2], 1).ravel().tolist(), l=np.round(l[::2], 1).tolist()) for q, l in RIO], quedas=[[round(float(v), 1) for v in q] for q in QUEDA]); cy += raio[CHEFE][1] * .28 if RIOS_ else 0; PC = [q for q in PC if not RIOS_ or q[0].startswith('cipo') or np.hypot((q[1] - cx) / (raio[CHEFE][0] * .80), (q[2] - cy) / (raio[CHEFE][1] * .60)) > 1 or q[2] < LAG[-1][:, 1].min()]; json.dump(dict(w=W, h=H, s=4, vao=[float(bx0), float(by0), float(bx1 - bx0), float(by1 - by0)], arco=ARCO, sw=W // 4, sh=H // 4, blocos=BLO, pecas=PC, veios=VEIO, lagoas=[np.round(l, 1).ravel().tolist() for l in LAG], entrada=[round(ex, 1), round(YB + 96, 1)], porta=[round(ex, 1), round(YB, 1)], chefe=[round(cx, 1), round(cy, 1)], salas=[[tipo[c], round(pos[c][0], 1), round(pos[c][1], 1), round(raio[c][0]), round(raio[c][1])] for c in tudo], **extra), open('data/gruta_%d.json' % N, 'w')); sys.exit()
# ---------------------------------------------------------------- luz (1/16): penumbra quente perto do âmbar e das tochas, verde-água nos cogumelos e lagoas
l1, l2 = H // 16, W // 16; L = np.zeros((l1, l2, 3), np.float32) + np.float32([.33, .39, .43] if FUN else [.50, .60, .78] if GEL else [.72, .70, .78]); yy, xx = np.mgrid[0:l1, 0:l2].astype(np.float32) * 16 + 8
LUZ = dict(ambarG=(520, (1., .68, .36), 1.), ambarM=(410, (1., .68, .36), .92), ambarP=(270, (1., .68, .36), .8), tocha=(420, (1., .62, .32), .95), archote=(440, (1., .60, .30), 1.), cogu=(330 if FUN else 230, (.22, .95, .72) if FUN else (.30, .85, .85), .62 if FUN else .55), carrinho=(200, (1., .68, .36), .4), tombado=(150, (1., .68, .36), .3), folhao=(170, (.30, .90, .75), .42), flor=(180, (.45, .75, 1.), .45))
if GEL: LUZ.update({k: (LUZ[k][0] * 1.1, (.42, .80, 1.), LUZ[k][2] * .9) for k in ('ambarG', 'ambarM', 'ambarP')})
for n, x, y, e, _ in PC:
    if sem_n(n) in LUZ: R_, c, k = LUZ[sem_n(n)]; y = y + 130 if n == 'archote' else y; d = np.hypot(xx - x, (yy - y + 10) * 1.3) / (R_ * (.6 + .4 * e)); L += (np.exp(-d * d * 2.1) * k)[..., None] * np.float32(c)
for x, y, e, k in VEIO: d = np.hypot(xx - x, (yy - k - 30) * 1.3) / 260; L += (np.exp(-d * d * 2.1) * .62)[..., None] * np.float32((.42, .80, 1.) if GEL else (1., .68, .36))
for l in LAG: c = l.mean(0); d = np.hypot((xx - c[0]) / 520, (yy - c[1]) / 340); L += (np.exp(-d * d * 1.6) * .20)[..., None] * np.float32([.25, .75, .95])
for x, y, l in QUEDA: d = np.hypot((xx - x) / 250, (yy - y + 20) / 210); L += (np.exp(-d * d * 1.6) * .34)[..., None] * np.float32([.45, .85, 1.])
if COL:
    for (x_, y_), rx_, ry_, k_, c_ in ((pos[CAMPO], 1500, 1050, .30, (1., .74, .44)), ((pos[MIRA][0], MIRY + 60), 1000, 420, .42, (1., .72, .42)), (pos[CHEFE], 560, 400, .22, (1., .74, .44))): d = np.hypot((xx - x_) / rx_, (yy - y_) / ry_); L += (np.exp(-d * d * 1.7) * k_)[..., None] * np.float32(c_)
if RIOS_: L *= np.float32([.90, 1.02, 1.10])
if FUN: L *= np.float32([.86, 1.06, .98])
d = np.hypot((xx - ex) / 330, (yy - YB - 150) / 420); L += (np.exp(-d * d * 1.5) * (.30 if RIOS_ or FUN else .85))[..., None] * np.float32([.85, 1., .80])
L = L / (1 + .22 * L.max(2, keepdims=True)); L = np.clip(L / 1.02, 0, 1); cv2.imwrite('assets/cavernas/a%d_luz.webp' % N, np.uint8(L * 255)[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 101])
LUX = L
def div(x, y): return np.maximum(LUX[int(np.clip(y / 16, 0, l1 - 1)), int(np.clip(x / 16, 0, l2 - 1))], .3)
_T = dict(ambarG=(500, (1., .62, .30), 1.05, 110), ambarM=(410, (1., .62, .30), .95, 80), ambarP=(290, (1., .62, .30), .85, 50), tocha=(420, (1., .54, .24), 1., 140), archote=(430, (1., .52, .22), 1.05, 60), cogu=(330 if FUN else 250, (.14, .82, .62) if FUN else (.18, .72, .80), .85, 70), flor=(190, (.35, .62, 1.), .6, 60), folhao=(190, (.18, .80, .66), .6, 40), carrinho=(190, (1., .62, .30), .4, 70))
if GEL: _T.update({k: (_T[k][0], (.34, .74, 1.), _T[k][2], _T[k][3]) for k in ('ambarG', 'ambarM', 'ambarP')})
_l = [(x, y + (110 if n == 'archote' else 6), _T[sem_n(n)][3] * e + (50 if n == 'archote' else 0), _T[sem_n(n)][0] * (.6 + .4 * e), _T[sem_n(n)][1], _T[sem_n(n)][2]) for n, x, y, e, _ in PC if sem_n(n) in _T and n != 'carrinho2'] + [(x, k + 22, k - y, 250, (.34, .74, 1.) if GEL else (1., .60, .28), .8) for x, y, e, k in VEIO] + [(ex, YB + 200, 260, 520, (.86, 1., .78), .3 if RIOS_ or FUN else .9)]
umido = np.clip(.30 + .8 * G.ruido(h, w, 180, SEM + 60, 2), 0, .85)
for l in LAG: cv2.circle(q := np.ascontiguousarray(umido), tuple(int(v) for v in l.mean(0) / 2), 260, .75, -1); umido = q
umido = cv2.GaussianBlur(umido, (0, 0), 40); PAR = GR.Ardosia(F, topo, AL, GR.Luzes(_l), SEM, umido, LUX); json.dump(PAR.frente(W, H, BL), open('data/gruta_frente_%d.json' % N, 'w'), separators=(',', ':'))
if '--encontros' in sys.argv:          # onde duas cavernas se encostam: os 8 lugares com mais encontro
    q_ = cv2.boxFilter(PAR.muda.astype(np.float32), -1, (640, 420), normalize=False); np.savez_compressed('/tmp/enc_%d.npz' % N, F=F, muda=PAR.muda, face=PAR.FACE)
    for _ in range(8): i_ = np.unravel_index(q_.argmax(), q_.shape); print('encontro', i_[1] * 2, i_[0] * 2, int(q_.max())); cv2.circle(q_, (int(i_[1]), int(i_[0])), 700, 0, -1)
    sys.exit()
# ---------------------------------------------------------------- colisão: 1 ponto = 4 px, bit = sólido
sol = 1 - F
for q in ESTACA: cv2.ellipse(sol, (int(q[0] / 2), int(q[1] / 2) - 1), (int(q[3] * .42), 4), 0, 0, 360, 1, -1)
for p in GRANDES: cv2.fillPoly(sol, [np.int32(np.stack([p[:, 0], np.maximum(p[:, 1], p[:, 1].mean())], 1) / 2)], 1)
sol = cv2.dilate(sol, np.ones((3, 19), np.uint8)); sol = (sol[::2, ::2] > 0); open('data/gruta_%d.bin' % N, 'wb').write(gzip.compress(np.packbits(sol, axis=1, bitorder='little').tobytes(), 9, mtime=0))
# ---------------------------------------------------------------- pintura
class Rocha(G.Macico):
    def _topo(s, rgb, a, verde, f, *_): a[f] = 1
_bl = P.bloco
def quente(J, pts, tom, sem, topo=.36, alto=0., musgo=0., corte=None, contorno=True):
    """bloco da borda no tom de terra da Colina"""
    q = J.recorte(pts)
    if q is None: return
    sj = q[0]; an = J.rgb[sj].copy(); _bl(J, pts, tom - .05, sem, topo, alto, musgo, corte, contorno); v = J.rgb[sj]; m = (np.abs(v - an).max(2) > 0)[..., None]; J.rgb[sj] = np.where(m & (v[..., 1:2] <= v[..., :1] * 1.02), v * np.array([1.02, .90, .78], np.float32), v)
P.bloco = quente
class Pintor(P.Pintor):
    def _gramado(s, *a): pass
    def _topo(s, J, f, k, alto, n1, n2, n3, xx, yy):
        d = cv2.distanceTransform(np.pad(f, 1, mode='edge').astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]; yi, xi = np.where(f); D = d[yi, xi]; X, Y = xx[yi, xi] / 2 + s.M.x0, yy[yi, xi] / 2 + s.M.y0
        c = np.zeros((len(yi), 3), np.float32) + np.array([13, 10, 18], np.float32); q = D < 120
        if q.any(): p = s.rocha(X[q], Y[q], s.M.sem + 31); e = np.exp(-np.maximum(0, D[q] - 6) / 26)[:, None]; c[q] = c[q] * (1 - e) + P.cor(np.clip(.34 + p * .8, 0, 1)) * np.array([1.1, 1., .9]) * .8 * e
        J.rgb[yi, xi] = c; J.a[yi, xi] = 1; return np.zeros_like(f)
    def _pedras_da_borda(s, k):
        f = cv2.resize(s.suave[k], (s.W, s.H), interpolation=cv2.INTER_LINEAR) > .5; cs, _ = cv2.findContours(f.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); r = np.random.default_rng(s.M.sem + 500); fu, fr = [], []
        for c in cs:
            p = c[:, 0].astype(np.float64)
            if len(p) < 120: continue
            fora = (p[:, 0] < 3) | (p[:, 0] > s.W - 4) | (p[:, 1] < 3) | (p[:, 1] > s.H - 4); q = np.stack([gaussian_filter1d(p[:, i], 7, mode='wrap') for i in (0, 1)], 1); t = np.roll(q, -5, 0) - np.roll(q, 5, 0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; nn = np.stack([-t[:, 1], t[:, 0]], 1)
            am = np.clip(np.round(p + nn * 5).astype(int), 0, [s.W - 1, s.H - 1])[~fora]
            if not len(am): continue
            nn = -nn if f[am[:, 1], am[:, 0]].mean() > .5 else nn; i, L_ = 0, len(q)
            while i < L_ - 8:
                sul = nn[min(L_ - 1, i + 14), 1] > .35; L = int(r.choice([22, 30, 38, 50, 64], p=[.18, .27, .27, .18, .1])); j = min(L_ - 1, i + L); g = np.arange(i, j + 1); i = j
                if len(g) < 9 or fora[g].any(): continue
                u = np.linspace(0, len(g) - 1, 6).round().astype(int); A0, n = q[g[u]], nn[g[u]]; ar = np.array([.86, 1., 1.02, 1.02, 1., .86])
                if sul: de, fo = r.uniform(9, 14), r.uniform(20, 40); A = A0 - n * (de * ar * r.uniform(.92, 1.08, 6))[:, None]; B = A0 + (n * .2 + [0, .8]) * (fo * ar * r.uniform(.94, 1.06, 6))[:, None]; tp = .28 + de / (de + fo) * .45
                else: de, fo = r.uniform(9, 13), r.uniform(3, 6); A = A0 - n * (de * ar * r.uniform(.88, 1.12, 6))[:, None]; B = A0 + n * (fo * ar * r.uniform(.88, 1.12, 6))[:, None]; tp = .66
                pts = np.concatenate([A, B[::-1]]); ct = pts.mean(0); pts = ct + (pts - ct) * (1 - .7 / max(12, L)); (fr if sul else fu).append((pts, .60 + r.normal(0, .05), int(r.integers(1 << 30)), tp, r.random()))
        return fu + fr
def per(n, e, s, oit=3):
    """ruído que emenda nas bordas"""
    r = np.random.default_rng(s); o = np.zeros((n, n), np.float32); am = tot = 1.; tot = 0
    for i in range(oit): g = max(3, int(n / e * 2 ** i)); a = r.uniform(-1, 1, (g, g)).astype(np.float32); a = np.pad(a, 3, mode='wrap'); q = (np.arange(n) / n * g + 2.5).astype(np.float32); o += am * cv2.remap(a, np.tile(q[None], (n, 1)), np.tile(q[:, None], (1, n)), cv2.INTER_CUBIC); tot += am; am *= .5
    return o / tot * 1.6
def chao(n=1536):
    n1, n2, n3 = per(n, 380, SEM + 1), per(n, 100, SEM + 2), per(n, 30, SEM + 3, 2); r = np.random.default_rng(SEM); gx, gy = 19, 29; p = np.stack([((np.arange(gx)[None] + (np.arange(gy) % 2 * .5)[:, None] if 0 else np.arange(gx)[None] + np.zeros((gy, 1))) + r.uniform(-.42, .42, (gy, gx))).ravel() / gx, ((np.arange(gy)[:, None] + np.zeros((1, gx))) + r.uniform(-.42, .42, (gy, gx))).ravel() / gy], 1) * n
    Q = np.concatenate([p + [a * n, b * n] for a in (-1, 0, 1) for b in (-1, 0, 1)]); id_ = np.tile(np.arange(len(p)), 9); yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); K = np.array([1 / 80, 1 / 53]); d, i = cKDTree(Q * K).query(np.stack([(xx + 9 * n2).ravel(), (yy + 9 * n2).ravel()], 1) * K, k=2, p=2, workers=-1)
    f = (d[:, 1] - d[:, 0]) * 26; ox, oy = (xx.ravel() - Q[i[:, 0], 0]) / 80, (yy.ravel() - Q[i[:, 0], 1]) / 53; s = .54 + r.normal(0, .035, len(p))[id_[i[:, 0]]] - .05 * oy - .03 * ox + .05 * n1.ravel(); s -= .13 * (1 - liso(.3, 1.5, f)); s += .05 * liso(1.5, 2.2, f) * (1 - liso(2.2, 3.6, f)) * (ox + oy < 0)
    c = P.cor(s).reshape(n, n, 3) * .62 + PAL[4] * .38 * np.array([1.04, .98, 1.0]); t = liso(.05, .35, n1 + .35 * n2)[..., None]; return c * (1 - .5 * t) + (np.array([88, 75, 66]) + np.array([12, 10, 8]) * n3[..., None]) * .5 * t
Q = [cv2.IMWRITE_WEBP_QUALITY, 90]; os.makedirs('assets/cavernas/a%d' % N, exist_ok=True); RESTO = float(os.environ.get('RESTO', 0))          # RESTO=hora (epoch): aproveita os blocos feitos depois dela e só faz o que falta, com um processo
'--prova' in sys.argv or '--dados' in sys.argv or RESTO or [os.remove(f) for f in glob.glob('assets/cavernas/a%d/b_*' % N)]
_ch = GR.chao(1536, SEM) if '--dados' not in sys.argv else None; _ch = None if _ch is None else np.clip(_ch * (np.array([.86, .97, 1.05]) if RIOS_ else np.array([.66, .77, .76]) if FUN else np.array([.74, .92, 1.16]) if GEL else 1.), 0, 255); _ch is None or cv2.imwrite('assets/cavernas/a%d_chao.webp' % N, np.uint8(_ch)[..., ::-1], Q)
import gc; del lab, sob, ocup, F_; gc.collect(); M = Rocha('gruta', 0, 0, w, h, [AL], SEM); M.fecha([topo]); print('pintando...', flush=True); p = Pintor(M)
# ---------------------------------------------------------------- a boca: degraus de laje, pedras empilhadas, raízes
def escada(): return []          # a escada, a mureta e o arco são a1_fachada.webp (tools/arte_gruta_sprites.py)
VAO = np.array([(ex + 96 * c, YB - 2 - 196 * s) for c, s in [(np.sign(np.cos(a)) * abs(np.cos(a)) ** .55, abs(np.sin(a)) ** .80) for a in np.linspace(0, np.pi, 40)]])
def boca(): return []          # o arco virou camada própria (boca_camadas, no fim): fica por cima da paisagem
def ramo(q, x, y, x2, y2, l, L, nivel=0):
    """raiz de (x, y) a (x2, y2): sai junto do tronco, abre e afina, soltando ramos que caem"""
    n = 34; t = np.linspace(0, 1, n); an = np.stack([gaussian_filter1d(np.cumsum(q.normal(0, 1, n)), 2.4) for _ in (0, 1)], 1); an -= an[:1] * (1 - t[:, None]) + an[-1:] * t[:, None]; am = (3.4 if nivel else 5.5); px = x + (x2 - x) * t ** (1.25 if not nivel else 1) + an[:, 0] * am; py = y + (y2 - y) * t ** (.82 if not nivel else 1) + an[:, 1] * am * .5; L.append((np.stack([px, py], 1), l, q.random()))
    k = (4, 1, 0)[nivel]
    for u in np.linspace(.32 if not nivel else .4, .94, k) + q.uniform(-.05, .05, k): i = int(np.clip(u, 0, .97) * n); c = q.uniform(60, 150) * (.55 if nivel else 1); ramo(q, px[i], py[i], px[i] + np.sign(x2 - x) * q.uniform(-.35, .55) * c, py[i] + c, l * (1 - .62 * u) * .62, L, nivel + 1)
def raizes(): return []          # sem raízes na entrada (Samuel, 29/12, 18h53)
# segunda camada de rocha, mais escura, por trás do paredão em volta da entrada
FUNDO2 = []; q_ = np.random.default_rng(SEM + 350)
def _massas():
    X_ = np.arange(-636, 637, 6.); yr = []
    for dx in X_:
        col = np.where(M_[:int((ey + 120) / 2), int(np.clip((ex + dx) / 2, 0, w - 1))])[0]; yr.append(col[0] * 2 if len(col) else np.nan)
    yr = np.array(yr); ok = ~np.isnan(yr); yr = np.interp(X_, X_[ok], yr[ok]); fora = ~ok; yr = np.where(fora, yr + 1.6 * np.maximum(0, np.abs(X_) - np.abs(X_[ok]).max()), yr); f_ = np.sqrt(np.clip(1 - (X_ / 700) ** 2, .02, 1)); e_ = np.interp(610, X_, yr) - 60; k_ = np.sqrt(1 - (610 / 700) ** 2); cr = YB - 372 + (e_ - (YB - 372)) * (1 - f_) / (1 - k_); cr = np.minimum(cr, yr - 66); cr = gaussian_filter1d(cr, 7); ba = np.where(np.abs(X_) < 175, YB - 60, yr + 26)
    lados = [-575.]
    while lados[-1] < 480: lados.append(lados[-1] + q_.uniform(92, 146))
    lados.append(590.)
    L = []
    for v in lados:
        yt, yb_ = np.interp(v, X_, cr) - q_.uniform(4, 20), np.interp(v, X_, ba) + 14; t = np.linspace(0, 1, 9); dx = np.interp(t, np.linspace(0, 1, 5), np.concatenate([[0], q_.normal(0, 7, 3), [q_.normal(0, 5)]])); L.append(np.stack([ex + v + dx, yt + (yb_ - yt) * t], 1))
    for a, b in zip(L, L[1:]):
        u = np.array([0, q_.uniform(.16, .30), q_.uniform(.42, .60), q_.uniform(.80, .93), 1]); x = a[0, 0] + (b[0, 0] - a[0, 0]) * u; y = np.interp(x - ex, X_, cr) + np.array([0, q_.uniform(2, 14), q_.uniform(4, 18), q_.uniform(-2, 12), 0]); y[0], y[-1] = a[0, 1], b[0, 1] + q_.uniform(6, 20); d_ = b.copy(); d_[0, 1] = y[-1]; FUNDO2.append(dict(esq=a, dir=d_, topo=np.stack([x, y], 1), sem=int(q_.integers(1 << 30))))
_massas(); FUNDO2.sort(key=lambda m: -abs(m['topo'][2, 0] - ex))
FUNDO, FRENTE, RAIZES = [('grande', g, .50 + rg.normal(0, .04), int(rg.integers(1 << 30)), .30, .66 if rg.random() < .55 else 0) for g in GRANDES], escada() + boca(), raizes()
def veste(J, pts, sem, musgo):
    """lascas da mesma rocha da parede e, no alto da pedra, uma capa de musgo"""
    q = J.recorte(pts)
    if q is None: return
    sj, sc, m, (bx, by) = q; hh, ww = m.shape; Y, X = np.mgrid[0:hh, 0:ww].astype(np.float32); g = p.rocha((X.ravel() + bx) / 2, (Y.ravel() + by) / 2, SEM + 31).reshape(hh, ww); d = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5); k = m * liso(3, 9, d)
    c = J.rgb[sj] * (1 + (np.clip(g, -.22, .2) * .85 * k)[sc][..., None])
    if musgo > 0:
        o = sem % 97; v = Y / hh + .055 * np.sin(X * .13 + o) + .04 * np.sin(X * .31 - o) + .03 * np.sin(X * .71 + Y * .2); w = ((1 - liso(.24 * musgo + .06, .24 * musgo + .15, v)) * m * liso(.5, 2.5, d))[sc][..., None] * .92; lu = (.62 + .5 * (1 - v) + .16 * np.sin(X * .9 + 2 * np.sin(Y * .7)) * np.sin(Y * 1.1 + o))[sc][..., None]; c = c * (1 - w) + np.array([66, 100, 42]) * lu * w
    J.rgb[sj] = np.clip(c, 0, 255)
def degrau(J, cx, a, b, m, tom, sem):
    if b < J.y0 - 8 or a > J.y0 + J.h + 8: return
    q = np.random.default_rng(sem); n = int(q.integers(2, 5)); u = np.concatenate([[-m], np.sort(q.uniform(-m * .72, m * .72, n - 1)), [m]]); k = a + (b - a) * .60; mk = lambda p, c, o=1.: (lambda z: J.mistura(z[0], z[2][z[1]] * o, np.array(c, np.float32)) if z else None)(J.recorte(np.array(p, float)))
    mk([(cx - m, a - 1), (cx + m, a - 1), (cx + m, b + 3), (cx - m, b + 3)], GR.TRACO)
    for i in range(n):
        x0, x1 = cx + u[i] + .9, cx + u[i + 1] - .9; f = q.uniform(.90, 1.08); d1, d2, d3 = q.normal(0, 1.1, 3); g = np.array([150, 146, 148]) * f; e = np.array([84, 81, 90]) * f
        mk([(x0, k - 1), (x1, k - 1), (x1 - 1, b + d2 * .5), ((x0 + x1) / 2, b + 1 + d3 * .4), (x0 + 1, b + d1 * .5)], e); mk([(x0, b - 5), (x1, b - 5), (x1, b + 1), (x0, b + 1)], e * .62, .8)
        mk([(x0, a + .5), (x1, a + .5), (x1, k + d1), (x0 + (x1 - x0) * .6, k + 1 + d2), (x0, k + d3)], g); mk([(x0, a + .5), (x1, a + .5), (x1, a + 5), (x0, a + 5)], g * .72, .9); c = x0 + (x1 - x0) * q.uniform(.25, .75); mk([(c, a + 5), (x1, a + 5), (x1, k + d1 - 1), (c - 9, k)], g * .93); mk([(x0, k - 2.4 + d3), (x0 + (x1 - x0) * .6, k - 1.4 + d2), (x1, k - 2.4 + d1), (x1, k + d1), (x0 + (x1 - x0) * .6, k + 1 + d2), (x0, k + d3)], g * 1.24)
        if q.random() < .34:
            c = q.uniform(x0 + 14, max(x0 + 15, x1 - 14)); z = q.uniform(12, 22); mk([(c - z, k + q.uniform(-4, 0)), (c - z * .6, k - 8), (c + z * .2, k - 11), (c + z * .8, k - 7), (c + z, k - 1), (c + z * .5, k + 5), (c + z * .1, k + 2), (c - z * .4, k + 6)], (72, 100, 42)); mk([(c - z * .7, k - 4), (c - z * .3, k - 8), (c + z * .5, k - 8), (c + z * .7, k - 4), (c, k - 3)], (106, 136, 52))
def trilho(J, l, chao, sem):
    """dormentes de madeira velha e dois trilhos de ferro, com falhas; o chão da vista é achatado (0,72)"""
    if not ((l[:, 0] > J.x0 - 90) & (l[:, 0] < J.x0 + J.w + 90) & (l[:, 1] > J.y0 - 90) & (l[:, 1] < J.y0 + J.h + 90)).any(): return
    A_ = .72; t = np.gradient(l, axis=0); t[:, 1] /= A_; t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; n = np.stack([-t[:, 1], t[:, 0] * A_], 1); tt = np.stack([t[:, 0], t[:, 1] * A_], 1); q = np.random.default_rng(sem); mk = lambda pts, cor, op=1.: (lambda z: J.mistura(z[0], z[2][z[1]] * chao[z[0]] * op, np.array(cor, np.float32)) if z else None)(J.recorte(np.array(pts)))
    falha = np.zeros(len(l), bool); i = 40
    while i < len(l) - 30:
        i += int(q.integers(60, 170)); falha[i:i + int(q.integers(5, 14))] = True
    for i in range(3, len(l) - 3, 5):              # um dormente a cada 40 px
        z = q.random(4); g = q.normal(0, .045); some = z[0] < (.45 if falha[i] else .07); c, d, e = l[i] + q.normal(0, 1.2, 2), n[i] * np.cos(g) + tt[i] * np.sin(g), tt[i] * np.cos(g) - n[i] * np.sin(g)
        if some: continue
        a, b = 47 + z[1] * 7, 47 + z[2] * 7; lg = 8.5 + z[3] * 2; P4 = np.array([c - d * a - e * lg, c + d * b - e * lg, c + d * b + e * lg, c - d * a + e * lg]); k = q.uniform(.78, 1.12); mk(P4 + [3, 5], (14, 11, 16), .55); mk(c + (P4 - c) * 1.03 + [0, 1.4], (30, 20, 17)); mk(c + (P4 - c) * [.985, .95], np.array([98, 70, 50]) * k)
        for o in (-.45, .1, .55): u = c + e * lg * o; mk([u - d * a * .93, u + d * b * .9, u + d * b * .9 + e * 1.3, u - d * a * .93 + e * 1.3], np.array([66, 46, 34]) * k, .8)
        cima = P4[np.argsort(P4[:, 1])[:2]]; mk([cima[0], cima[1], cima[1] + [0, 2.2], cima[0] + [0, 2.2]], np.array([142, 108, 78]) * k, .7)
    for lado in (-1, 1):
        r_ = l + n * 31 * lado; i = 0
        while i < len(l):
            if falha[i] and (i // 7 + lado) % 3 == 0: i += 1; continue
            j = i
            while j < len(l) and not (falha[j] and (j // 7 + lado) % 3 == 0): j += 1
            s_ = r_[i:j]; i = j
            if len(s_) < 4: continue
            for i0 in range(0, len(s_) - 1, 40):
                s2 = s_[i0:i0 + 42]; ns = n[:1] * 0 + np.gradient(s2, axis=0); ns = np.stack([-ns[:, 1], ns[:, 0]], 1); ns /= np.hypot(ns[:, 0], ns[:, 1])[:, None] + 1e-9; fx = lambda w_, dy, cor, op=1.: mk(np.concatenate([s2 - ns * w_, (s2 + ns * w_)[::-1]]) + [0, dy], cor, op)
                fx(3.6, 3.4, (13, 10, 15), .6); fx(4.0, 0, (26, 22, 27)); fx(2.7, -.6, (104, 96, 100)); fx(1.0, -1.7, (184, 174, 166), .9)
def poe_raiz(J, pts, l, k):
    c = (np.linspace(1, .24, len(pts)) * np.clip(np.linspace(.25, 7, len(pts)), 0, 1))[:, None] * l * np.array([1, 0])
    for dx, f, cor in ((1.6, 1.15, (26, 16, 13)), (0, 1., (96, 63, 42) if k < .6 else (80, 53, 37)), (-1.2, .36, (140, 98, 64))):
        q = J.recorte(np.concatenate([pts - c * f, (pts + c * f)[::-1]]) + [dx, 0])
        if q: J.mistura(q[0], q[2][q[1]] * (1 if f > .5 else .75), np.array(cor, np.float32))
def pedra_nova(J, pts, sm, mg, alt=1.):
    b = pts.max(0); c = pts.mean(0); u = cv2.approxPolyDP(np.float32(c + (pts - c) * 1.05), 1.8, True)[:, 0].astype(float); GR.bloco(J.rgb, J.a, J.x0, J.y0, u, sm, None, mg * .8, PAR.luz.em(c[0], b[1] + 8, 20, alt > 1), div(*c))
# decalques do chão: musgo, terra e sombra ao pé das paredes; margem das lagoas
kS = np.zeros((h, w), np.float32); c_ = np.full(w, 1e4, np.float32)
for i in range(h - 1, -1, -1): c_ = np.where(F[i] > 0, c_ + 2, 0); kS[i] = c_          # quanto falta para a beirada de baixo
n1, n2, n3 = G.ruido(h, w, 95, SEM + 21), G.ruido(h, w, 26, SEM + 22), G.ruido(h, w, 8, SEM + 23, 2); dis = cv2.distanceTransform(F, cv2.DIST_L2, 5) * 2; margem = []
TUFO = []; q_ = np.random.default_rng(SEM + 77)
for _ in range(16000):
    x, y = q_.uniform(0, w - 1), q_.uniform(0, h - 1); i, j = int(y), int(x)
    if F[i, j] and not agua[i, j] and not trava[i, j] and 4 < dis[i, j] < 60 and n1[i, j] + .6 * n2[i, j] > -.05: TUFO.append((x * 2, y * 2, int(q_.integers(1 << 30)), q_.uniform(.7, 1.15)))
TUFO = [q for q in TUFO if kS[int(q[1] / 2), int(q[0] / 2)] > 44 and dis[int(q[1] / 2), int(q[0] / 2)] > 10]; TUFO.sort(key=lambda q: q[1]); print(len(TUFO), 'tufos')
for k, l in enumerate(LAG):
    q = np.random.default_rng(SEM + 70 + k); per_ = np.concatenate([l, l[:1]]); cs = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(per_, axis=0).T))]); x = 0
    while x < cs[-1] - 12:
        L = q.uniform(24, 52); m = x + L / 2; i = min(len(l) - 1, int(np.searchsorted(cs, m)) - 1); u = (m - cs[i]) / max(1, cs[i + 1] - cs[i]); c = per_[i] * (1 - u) + per_[i + 1] * u; t = per_[i + 1] - per_[i]
        if not F[int(min(h - 1, c[1] / 2 + 3)), int(c[0] / 2)]: x += L * .92; continue
        margem.append((c, P.torto(c[0], c[1] - 3, L * .56, q.uniform(10, 17), q, 9, 2.6, np.arctan2(t[1], t[0]) * .8 if abs(t[1]) < abs(t[0]) * 2 else 0), .52 + q.normal(0, .05), int(q.integers(1 << 30)), q.random())); x += L * .92
# pedrinhas soltas na faixa entre a água e a parede
for k, l in enumerate(LAG):
    q = np.random.default_rng(SEM + 170 + k); c = l.mean(0)
    for _ in range(46):
        o = l[q.integers(len(l))]; v = (o - c) / (np.hypot(*(o - c)) + 1e-6); p_ = o + v * q.uniform(16, 52) + q.normal(0, 6, 2)
        if 16 < dis[int(np.clip(p_[1] / 2, 0, h - 1)), int(np.clip(p_[0] / 2, 0, w - 1))]: z = q.uniform(4, 11); margem.append((p_, P.torto(p_[0], p_[1], z * 1.25, z, q, 8, 2.6), .5, int(q.integers(1 << 30)), 1))
BEIRA = []
for k, (q, l) in enumerate(RIO): bx_, by_, bo_ = GA.beirada(GA.tira(q, l), SEM + 950 + k); BEIRA.append((bx_, by_, np.round(np.clip(bo_ * np.float32([1, 1, 1, 255]), 0, 255)).astype(np.uint8))); gc.collect()
if RIOS_:
    _lm = np.zeros((H, W), np.uint8); [cv2.fillPoly(_lm, [np.int32(l)], 255) for l in LAG]; _ld = np.clip(cv2.distanceTransform(255 - _lm, cv2.DIST_L2, 5) / 46, 0, 1) ** 1.3; _rm = np.zeros((H, W), np.uint8); [cv2.fillPoly(_rm, [np.int32(GA.tira(q, l - 2))], 255) for q, l in RIO]
margem = []          # a beirada das lagoas agora é tools/arte_gruta_lagos.py (lajes e paredinha até a água)
margem.sort(key=lambda q: q[0][1]); BLO = []; tam = 0
up = lambda a, y, x: cv2.resize(a[y // 2:(y + BL) // 2, x // 2:(x + BL) // 2], (BL, BL), interpolation=cv2.INTER_LINEAR)
PV = [int(v) for v in sys.argv[sys.argv.index('--prova') + 1:][:4]] if '--prova' in sys.argv else None          # --prova x y w h: só um pedaço, montado como no jogo, em /tmp/gruta_prova.png
if PV: tela = np.zeros((H, W, 3), np.uint8)
def um_bloco(xy):
    x, y = xy; f = 'assets/cavernas/a%d/b_%d_%d.webp' % (N, x, y)
    if RESTO and os.path.exists(f) and os.path.getmtime(f) > RESTO: return [x, y, os.path.getsize(f)]
    s = (slice(max(0, y // 2 - 80), (y + BL) // 2 + 80), slice(max(0, x // 2 - 40), (x + BL) // 2 + 40))
    if not F[s].any() and not M_[s].any(): return None                                 # rocha preta: não precisa de arte
    C_, A_ = PAR.janela(x, y, BL, BL)
    if abs(x + BL / 2 - ex) < 1100 and y < ey:
        vz = (np.abs(C_ - GR.BREU).max(-1) < 3) & (A_ > .9); C2, A2 = C_.copy(), np.ones_like(A_)
        for m_ in FUNDO2: GR.massa(C2, A2, x, y, m_, div(*m_['topo'].mean(0)) * .92)
        vz = cv2.GaussianBlur(vz.astype(np.float32), (0, 0), .6)[..., None]; C_ = C_ * (1 - vz) + C2 * vz
    for q in ESTACA: GR.estaca(C_, A_, x, y, *q[:4], np.random.default_rng(q[4]), PAR.luz.em(q[0], q[1], 40, True), div(q[0], q[1]))
    im, a = C_, A_[..., None]; N1, N2, N3, d, ks = (up(v, y, x) for v in (n1, n2, n3, dis, kS))
    g = N1 * .7 + N2 * .45 + .10 * N3; mu = (liso(-.35 if FUN else -.15, .5, g) * (.56 if FUN else .50) * np.exp(-np.maximum(0, d - 14) / 46) * (d > 0))[..., None]; som = (1 - (1 - .60 * np.exp(-np.maximum(d, 0) / 26)) * (1 - .55 * np.exp(-np.maximum(ks, 0) / 40)))[..., None] * (d > 0)[..., None]
    c1 = np.array([28, 50, 42] if FUN else [44, 74, 36]) + np.array([16, 24, 10]) * N3[..., None]; a1 = mu; c1 = c1 * (1 - som) + np.array([14, 11, 18]) * som; a1 = som + a1 * (1 - som); c1 = np.where(mu > 0, c1, np.array([14, 11, 18]))
    ao = a + a1 * (1 - a); co = (im * a + c1 * a1 * (1 - a)) / np.maximum(ao, 1e-4)
    J = P.Janela(x, y, BL, BL); J.rgb, J.a = co.astype(np.float32), ao[..., 0].astype(np.float32)
    ch_ = np.clip(up(F.astype(np.float32), y, x), 0, 1) * (1 - np.clip(A_, 0, 1))
    for k_, l in enumerate(TRI): trilho(J, l, ch_, SEM + 400 + k_)
    for c, pts, tom, sm, mg in margem:
        if x - 60 < c[0] < x + BL + 60 and y - 40 < c[1] < y + BL + 40: P.Pintor._sombra(p, J, pts / 2); pedra_nova(J, pts, sm, .7 if mg < .3 else 0)
    if RIOS_:
        dn, rm_ = _lm[y:y + BL, x:x + BL] > 0, _rm[y:y + BL, x:x + BL] > 0; rm_ &= ch_ > .5; k_ = np.where(rm_ | dn, .35, 1.)[..., None] if rm_.any() or dn.any() else None
        if k_ is not None: J.a = np.where(ch_ > .5, J.a * k_[..., 0], J.a)
        for bi, (bx, by, bo) in enumerate(BEIRA):
            a0, a1, b0, b1 = max(x, bx), min(x + BL, bx + bo.shape[1]), max(y, by), min(y + BL, by + bo.shape[0])
            if a0 >= a1 or b0 >= b1: continue
            s = (slice(b0 - y, b1 - y), slice(a0 - x, a1 - x)); q = bo[b0 - by:b1 - by, a0 - bx:a1 - bx].astype(np.float32) * np.float32([1, 1, 1, 1 / 255]) * (ch_[s] * ~dn[s])[..., None]; q[..., 3] *= np.where(rm_[s] & (q[..., 3] < .85), _ld[y:y + BL, x:x + BL][s], 1); outra = np.zeros((b1 - b0, a1 - a0), np.uint8)
            for oi, (oq, ol) in enumerate(RIO):          # onde dois riachos se juntam, a beirada de um não corta o outro
                if oi != bi: cv2.fillPoly(outra, [np.int32(GA.tira(oq, ol - 3) - [a0, b0])], 1)
            q = q * (outra == 0)[..., None]; som_ = np.maximum(div((a0 + a1) / 2, (b0 + b1) / 2), .5) * 0 + 1; al_ = J.a[s][..., None]; n_ = q[..., 3:] + al_ * (1 - q[..., 3:]); J.rgb[s] = (q[..., :3] * som_ + J.rgb[s] * al_ * (1 - q[..., 3:])) / np.maximum(n_, 1e-3); J.a[s] = n_[..., 0]
    for tx, ty, sm, e in TUFO: GR.tufo(J, tx, ty, np.random.default_rng(sm), e) if x - 40 < tx < x + BL + 40 and y - 40 < ty < y + BL + 40 else None
    if abs(x + BL / 2 - ex) < 1100 and y < ey + 200:
        for pts, l, k in RAIZES: poe_raiz(J, pts, l, k)
        for tp, pts, tom, sm, tpo, mg in FUNDO + FRENTE:
            if tp == 'degrau': degrau(J, *pts, tom, sm); continue
            if tp == 'mureta': GR.bisel(J.rgb, J.a, J.x0, J.y0, pts, sm, (112, 108, 116), mg, canto=4.); continue
            P.Pintor._sombra(p, J, pts / 2); pedra_nova(J, pts, sm, mg, 1.7 if tpo == .30 else 1.)
    o = np.dstack([np.clip(J.rgb, 0, 255)[..., ::-1], J.a * 255]).round().astype(np.uint8)
    if o[..., 3].max() < 6 or (o[..., 3].min() > 250 and o[..., :3].max() < 28): return None
    f = 'assets/cavernas/a%d/b_%d_%d.webp' % (N, x, y); cv2.imwrite(f, o, Q); return [x, y, os.path.getsize(f)]
import multiprocessing as mp
if '--paredes' in sys.argv:          # imagem do andar inteiro só com paredes, bordas e arco: sem chão, sem objetos, luz neutra, fundo transparente -> /tmp/paredes_N.png
    PAR.luz = GR.Luzes([]); PAR.div = np.ones_like(LUX); PAR.SS = 1
    def so_parede(xy):
        x, y = xy; s = (slice(max(0, y // 2 - 60), (y + BL) // 2 + 60), slice(max(0, x // 2 - 60), (x + BL) // 2 + 60))
        if not F[s].any() and not M_[s].any() and not (abs(x + BL / 2 - ex) < 1100 and y < ey): return None
        C, A_ = PAR.janela(x, y, BL, BL); vz = cv2.GaussianBlur(((np.abs(C - GR.BREU).max(-1) < 3) & (A_ > .9)).astype(np.float32), (0, 0), .6); o = A_ * (1 - vz)
        if abs(x + BL / 2 - ex) < 1100 and y < ey:
            C2, A2 = np.zeros_like(C), np.zeros_like(A_)
            for m_ in FUNDO2: GR.massa(C2, A2, x, y, m_)
            A2 = A2 * vz; n = o + A2 * (1 - o); C = (C * o[..., None] + C2 * (A2 * (1 - o))[..., None]) / np.maximum(n, 1e-3)[..., None]; o = n
        return (x, y, np.dstack([np.clip(C, 0, 255)[..., ::-1], o * 255]).round().astype(np.uint8)) if o.max() > .02 else None
    cv2.setNumThreads(1); T_ = np.zeros((H, W, 4), np.uint8)
    with mp.get_context('fork').Pool(2, maxtasksperchild=4) as pool:
        for k_, z in enumerate(pool.imap_unordered(so_parede, [(x, y) for y in range(0, H, BL) for x in range(0, W, BL)])):
            if z: T_[z[1]:z[1] + BL, z[0]:z[0] + BL] = z[2]
            if k_ % 30 == 29: print('paredes', k_ + 1, flush=True)
    T_[T_[..., 3] == 0] = 0; cv2.imwrite('/tmp/paredes_%d.png' % N, T_, [cv2.IMWRITE_PNG_COMPRESSION, 6]); print('FEITO'); sys.exit()
del yy, xx; gc.collect(); cv2.setNumThreads(1); fila = [(x, y) for y in range(0, H, BL) for x in range(0, W, BL) if not PV or not (x + BL <= PV[0] or x >= PV[0] + PV[2] or y + BL <= PV[1] or y >= PV[1] + PV[3])]
if os.environ.get('SO_PONTAS'):          # refaz só os blocos que tinham pontas pintadas; os outros ficam como estão
    refaz = {(x, y) for x, y in fila if any(x - 40 < q[0] + d < x + BL + 40 and y - 20 < q[1] + e < y + BL + 20 for q in TIRA_ for d in (-q[3], q[3]) for e in (-q[2], 14))}; print(len(refaz), 'blocos com pontas', flush=True)
    for x, y in refaz:
        f = 'assets/cavernas/a%d/b_%d_%d.webp' % (N, x, y)
        if os.path.exists(f) and os.path.getmtime(f) < float(os.environ['SO_PONTAS']): os.remove(f)
with mp.get_context('fork').Pool(int(os.environ.get('PROC', 1 if RESTO else 2)), maxtasksperchild=2) as pool:
    for k_, z in enumerate(pool.imap(um_bloco, fila, 1)):
        if z: BLO.append(z[:2]); tam += z[2]
        if k_ % 20 == 19: print(k_ + 1, 'de', len(fila), flush=True)
cv2.setNumThreads(0)
# a boca em camadas: paisagem recortada pela abertura, arco de blocos por cima (em contraluz) e, à parte, o fio de luz das quinas de dentro
def boca_camadas():
    ss = 3; x0, y0 = np.floor(VAO.min(0) - 10); x1, y1 = np.ceil(VAO.max(0) + 6); bw, bh = int((x1 - x0) * ss), int((y1 - y0) * ss); q = np.random.default_rng(SEM + 340); m = np.zeros((bh, bw), np.uint8); cv2.fillPoly(m, [np.int32((VAO - [x0, y0]) * ss)], 255, cv2.LINE_AA); m = cv2.dilate(m, np.ones((39, 31), np.uint8)); m[int((YB - 1 - y0) * ss):] = 0          # entra um pouco por baixo do arco
    v = np.linspace(0, 1, bh)[:, None, None]; c = np.array([222, 240, 250]) * (1 - v) + np.array([255, 252, 226]) * v + np.zeros((bh, bw, 1)); X = np.arange(bw)
    def morro(c, y, amp, ond, cor, cor2, arv=0):
        f = q.uniform(0, 6.28, 3); l = bh * y + amp * bh * (np.sin(X / bw * ond + f[0]) + .4 * np.sin(X / bw * ond * 2.3 + f[1])); Y = np.arange(bh)[:, None]; g = np.clip((Y - l[None]) / (bh * .22), 0, 1)[..., None]; k = np.clip(Y - l[None] + .5, 0, 1)[..., None]; c = c * (1 - k) + (np.array(cor) * (1 - g) + np.array(cor2) * g) * k; c = np.ascontiguousarray(c)
        for _ in range(arv):
            a = int(q.uniform(0, bw)); r_ = q.uniform(8, 17); tm = np.array(cor2) * .86
            for z in range(5): cv2.circle(c, (int(a + q.normal(0, r_ * .8)), int(l[a] - r_ * .3 + q.normal(0, r_ * .3))), int(r_ * q.uniform(.5, .8)), (tm * (1.0 + .10 * (z > 2))).tolist(), -1, cv2.LINE_AA)
        return c
    for a, b, r_ in ((.24, .20, 30), (.70, .28, 24), (.48, .13, 20)):
        for z in range(5): c = np.ascontiguousarray(c); cv2.circle(c, (int(bw * a + (z - 2) * r_ * .9), int(bh * b + abs(z - 2) * r_ * .25)), int(r_ * (1 - .14 * abs(z - 2))), (255, 255, 252), -1, cv2.LINE_AA)
    c = morro(c, .36, .030, 6, (188, 212, 200), (206, 226, 196)); c = morro(c, .45, .026, 5, (164, 200, 150), (192, 220, 150), 7); c = morro(c, .55, .022, 4.4, (178, 214, 116), (150, 194, 92), 6); c = morro(c, .68, .024, 3.6, (188, 220, 108), (140, 186, 76), 2); c = morro(c, .83, .014, 4, (164, 206, 86), (104, 156, 58)); c = np.ascontiguousarray(c)
    for _ in range(520):
        a = int(q.uniform(0, bw)); b = int(bh * (1 - .20 * q.random() ** 1.6)); g_ = q.uniform(8, 26) * (.5 + .7 * b / bh); cv2.line(c, (a, b), (int(a + q.normal(0, g_ * .3)), int(b - g_)), [(134, 184, 72), (92, 146, 52), (178, 216, 98)][q.integers(3)], 2, cv2.LINE_AA)
    Y, X_ = np.mgrid[0:bh, 0:bw]; k = np.exp(-(((X_ - bw / 2) / (bw * .42)) ** 2 + ((Y - bh * .30) / (bh * .36)) ** 2))[..., None] * .42; c = c * (1 - k) + np.array([255, 253, 236]) * k
    cv2.imwrite('assets/cavernas/a%d_boca.webp' % N, np.dstack([np.clip(c, 0, 255)[..., ::-1], m]).astype(np.uint8), Q)
    return x0, y0, x1, y1, [int(ex - 280), int(YB - 345)]
bx0, by0, bx1, by1, ARCO = boca_camadas()
if PV:
    x0, y0, pw, ph = PV; c0 = cv2.imread('assets/cavernas/a%d_chao.webp' % N); v = c0[np.ix_(np.arange(y0, y0 + ph) % 1536, np.arange(x0, x0 + pw) % 1536)].astype(np.float32)
    ag = cv2.resize(agua, (W, H))[y0:y0 + ph, x0:x0 + pw, None]; v = v * (1 - ag) + np.array([62, 44, 16]) * ag; v[cv2.resize(F, (W, H))[y0:y0 + ph, x0:x0 + pw] == 0] = GR.BREU[::-1]
    for x, y in BLO:
        b = cv2.imread('assets/cavernas/a%d/b_%d_%d.webp' % (N, x, y), -1); a0, a1, b0, b1 = max(x0, x), min(x0 + pw, x + BL), max(y0, y), min(y0 + ph, y + BL); b = b if b.shape[2] == 4 else np.dstack([b, np.full(b.shape[:2], 255, np.uint8)]); q = b[b0 - y:b1 - y, a0 - x:a1 - x].astype(np.float32); s = (slice(b0 - y0, b1 - y0), slice(a0 - x0, a1 - x0)); v[s] = v[s] * (1 - q[..., 3:] / 255) + q[..., :3] * q[..., 3:] / 255
    lu = cv2.resize(LUX, (W, H), interpolation=cv2.INTER_LINEAR)[y0:y0 + ph, x0:x0 + pw, ::-1]; v = v * lu; fo = {}
    for l in ('', 'b', 'c', 'd', 'e', 'f', 'g'): j = json.load(open('data/gruta_pecas_%d%s.json' % (PN, l))); fo.update({n: (cv2.imread('assets/cavernas/pecas_%d%s.webp' % (PN, l), -1), m, j['_e']) for n, m in j.items() if n != '_e'})
    a = cv2.imread('assets/cavernas/a%d_boca.webp' % N, -1); a = cv2.resize(a, None, fx=1 / 3, fy=1 / 3, interpolation=cv2.INTER_AREA)
    for im_, ox, oy in ((a, bx0, by0), (cv2.resize(cv2.imread('assets/cavernas/a%d_pilha.webp' % PN, -1), (560, 700), interpolation=cv2.INTER_AREA), *ARCO), (cv2.resize(cv2.imread('assets/cavernas/a%d_fachada.webp' % PN, -1), (560, 700), interpolation=cv2.INTER_AREA), *ARCO), (cv2.resize(cv2.imread('assets/cavernas/a%d_musgo.webp' % PN, -1), (560, 700), interpolation=cv2.INTER_AREA), *ARCO)):
        ox, oy = int(ox) - x0, int(oy) - y0; a0, a1, b0, b1 = max(0, ox), min(pw, ox + im_.shape[1]), max(0, oy), min(ph, oy + im_.shape[0])
        if a0 < a1 and b0 < b1: q = im_[b0 - oy:b1 - oy, a0 - ox:a1 - ox].astype(np.float32); s = (slice(b0, b1), slice(a0, a1)); v[s] = v[s] * (1 - q[..., 3:] / 255) + q[..., :3] * q[..., 3:] / 255
    fo['archote'] = (fo['tocha'][0], fo['tocha'][1][:3] + [int(fo['tocha'][1][3] * .46)], fo['tocha'][2])
    for n, x, y, e, vi in sorted(PC, key=lambda q: (sem_n(q[0]) not in ('cipo', 'cascalho', 'archote', 'veio'), q[2])):
        a, m, k = fo[n]; k *= e; b = cv2.resize(a[m[1]:m[1] + m[3], m[0]:m[0] + m[2]], None, fx=k, fy=k, interpolation=cv2.INTER_AREA).astype(np.float32); b = b[:, ::-1] if vi else b; hh, ww = b.shape[:2]; c = BASE[sem_n(n)]; ry = c[1] * ww; X_, Y_ = int(x - ww / 2) - x0, int(y - hh + (ry + 5 if c[0] else (hh * .5 if sem_n(n) in ('cipo', 'cascalho', 'archote', 'veio') else ww * .1))) - y0
        a0, a1, b0, b1 = max(0, X_), min(pw, X_ + ww), max(0, Y_), min(ph, Y_ + hh)
        if a0 >= a1 or b0 >= b1: continue
        q = b[b0 - Y_:b1 - Y_, a0 - X_:a1 - X_]; t = div(x, y)[::-1] * 1.1 + .08; t = t * .5 + .5 if n[:2] in ('am', 'co', 'to', 'fl', 'fo', 'ar', 've') else t; s = (slice(b0, b1), slice(a0, a1)); v[s] = v[s] * (1 - q[..., 3:] / 255) + q[..., :3] * np.minimum(t, 1) * q[..., 3:] / 255
    cv2.imwrite('/tmp/gruta_prova.png', np.clip(v, 0, 255)); sys.exit()
cx, cy = pos[CHEFE]; extra = dict(arte=str(PN), fungo=True) if FUN else dict(arte=str(PN), gelo=True) if GEL else dict(arte=str(PN), campo=[*pos[CAMPO]], mirante=[pos[MIRA][0], MIRY], desce=[*pos[CHEFE]], colunas=[[round(float(v), 1) for v in q] for q in PILAR]) if COL else {} if not RIOS_ else dict(arte=str(PN), rios=[dict(p=np.round(q[::2], 1).ravel().tolist(), l=np.round(l[::2], 1).tolist()) for q, l in RIO], quedas=[[round(float(v), 1) for v in q] for q in QUEDA]); cy += raio[CHEFE][1] * .28 if RIOS_ else 0; PC = [q for q in PC if not RIOS_ or q[0].startswith('cipo') or np.hypot((q[1] - cx) / (raio[CHEFE][0] * .80), (q[2] - cy) / (raio[CHEFE][1] * .60)) > 1 or q[2] < LAG[-1][:, 1].min()]; json.dump(dict(w=W, h=H, s=4, vao=[float(bx0), float(by0), float(bx1 - bx0), float(by1 - by0)], arco=ARCO, sw=W // 4, sh=H // 4, blocos=BLO, pecas=PC, veios=VEIO, lagoas=[np.round(l, 1).ravel().tolist() for l in LAG], entrada=[round(ex, 1), round(YB + 96, 1)], porta=[round(ex, 1), round(YB, 1)], chefe=[round(cx, 1), round(cy, 1)], salas=[[tipo[c], round(pos[c][0], 1), round(pos[c][1], 1), round(raio[c][0]), round(raio[c][1])] for c in tudo], **extra), open('data/gruta_%d.json' % N, 'w')); print(len(BLO), 'blocos', tam // 1024, 'KB')
