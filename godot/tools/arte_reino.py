#!/usr/bin/env python3
"""Reino nobre visto do mirante (folhas do Gemini: tools/torre/reino.jpg e reino_pecas.jpg).
Grava assets/torre/reino.png (paisagem), reino_agua.png (máscara do rio e do mar), castelo.png, castelo_noite.png, moinho.png,
pas.png e data/reino.json (luzes da noite, lugares das peças). Uso: python3 tools/arte_reino.py"""
import json, os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import agua_reino  # noqa: E402
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = R + "/assets/torre/"
S = 1.1                                    # px do mundo por ponto da arte
AR = np.array([226, 204, 178], np.float32)      # ar da distância (BGR)


def liso(p, q, v):
    t = np.clip((v - p) / (q - p), 0, 1)
    return t * t * (3 - 2 * t)


def chave(i):
    f = i.astype(np.float32)
    b, g, r = f[..., 0], f[..., 1], f[..., 2]
    e = np.minimum(r, b) - g
    fu = (e > 150).astype(np.uint8)
    pe = cv2.dilate(fu, np.ones((9, 9), np.uint8)) > 0
    a = np.where(pe, 1 - np.clip((e - 26) / 150, 0, 1), 1.)
    a[fu > 0] = 0
    x = np.maximum(e, 0) * pe
    f[..., 0] -= x
    f[..., 2] -= x
    su = (cv2.dilate(fu, np.ones((15, 15), np.uint8)) > 0) & (e > 12) & (a > 0) & (g > r * .35)       # grama da beira tingida de rosa
    lum = .35 * r + .55 * g + .1 * b
    for c, k in ((2, .80), (1, 1.05), (0, .42)):
        f[..., c] = np.where(su & (np.arange(i.shape[0])[:, None] > 280), lum * k, f[..., c])
    pt = (cv2.dilate(fu, np.ones((13, 13), np.uint8)) > 0) & (a > 0) & (b < r + 22)            # contorno rosado das torres (menos o azul das bandeiras)
    f[..., 2] = np.where(pt, np.minimum(f[..., 2], f[..., 1] * 1.22 + 6), f[..., 2])
    f[..., 0] = np.where(pt, np.minimum(f[..., 0], f[..., 1] * 1.04 + 3), f[..., 0])
    a = a * (1 - liso(34, 60, e))                    # restinho de magenta preso em vãos estreitos
    return np.clip(f, 0, 255), a


def grava(nome, f, a, k, ar=0.):
    n = (max(1, round(f.shape[1] * k)), max(1, round(f.shape[0] * k)))
    s = cv2.resize(a.astype(np.float32), n, interpolation=cv2.INTER_AREA)[..., None]
    c = cv2.resize((f * a[..., None]).astype(np.float32), n, interpolation=cv2.INTER_AREA) / np.maximum(s, 1e-4)
    c = c * (1 - ar) + AR * ar
    v = (s[..., 0] < .03).astype(np.float32)
    bl = cv2.GaussianBlur(c * (1 - v[..., None]), (0, 0), 2) / np.maximum(cv2.GaussianBlur(1 - v, (0, 0), 2), 1e-3)[..., None]
    c = np.where(v[..., None] > 0, bl, c)
    cv2.imwrite(SAI + nome + ".png", np.dstack([np.clip(c, 0, 255), s * 255]).round().astype(np.uint8))
    return n


# ---------------------------------------------------------------- paisagem
im = cv2.imread(R + "/tools/torre/reino.jpg")
_, a = chave(im)
topo = int(np.where((a > .98).mean(1) > .98)[0][0]) + 2
t = im[topo:]
h, w = t.shape[:2]
f = t.astype(np.float32)
yy = np.arange(h, dtype=np.float32)[:, None]
rio, rc, rs = agua_reino.rio(t)
mar = np.zeros((h, w), np.uint8)
cv2.fillPoly(mar, [np.array([(0, 0), (372, 2), (368, 12), (300, 34), (190, 50), (0, 58)])], 1)
mar = cv2.GaussianBlur(mar.astype(np.float32), (0, 0), 1.2)
xx = np.arange(w, dtype=np.float32)[None]
fm = 2 * np.pi * (yy / (1.2 + yy * .05) + .25 * np.sin(xx * .05 + yy * .4))         # ondas do mar, mais juntas ao longe
ag = np.dstack([np.where(rio > mar, rs, np.sin(fm)) * .5 + .5, np.where(rio > mar, rc, np.cos(fm)) * .5 + .5, np.maximum(rio, mar * .75)]).astype(np.float32)
W, H = round(w * S), round(h * S)
G = cv2.resize(t, (W, H), interpolation=cv2.INTER_LANCZOS4).astype(np.float32)
G = np.clip(G * 1.4 - cv2.GaussianBlur(G, (0, 0), 1.3) * .4, 0, 255)
hz = (1 - liso(0, 230, np.arange(H, dtype=np.float32)))[:, None, None]
G = G + (AR - G) * hz * .50                       # ar claro perto do horizonte, para emendar com as serras
G = np.clip(G * 1.03 + 3, 0, 255)
A = np.broadcast_to(liso(0, 26, np.arange(H, dtype=np.float32))[:, None], (H, W))
cv2.imwrite(SAI + "reino.png", np.dstack([G, A * 255]).round().astype(np.uint8))
cv2.imwrite(SAI + "reino_agua.png", (cv2.resize(ag, (W, H), interpolation=cv2.INTER_LINEAR) * 255).round().clip(0, 255).astype(np.uint8))
# ---------------------------------------------------------------- peças
p = cv2.imread(R + "/tools/torre/reino_pecas.jpg")
pf, pa = chave(p)
KC = .37
dia, noi = (slice(0, 512), slice(0, 512)), (slice(0, 512), slice(512, 1024))
(dx, dy), resp = cv2.phaseCorrelate((pa[dia] * 255).astype(np.float32), (pa[noi] * 255).astype(np.float32))
print("castelo: desvio", dx, dy)
al = lambda q: cv2.warpAffine(q.astype(np.float32), np.float32([[1, 0, -dx], [0, 1, -dy]]), (512, 512), borderMode=cv2.BORDER_REPLICATE)
nf, na = al(pf[noi]), al(pa[noi])
nc = grava("castelo", pf[dia], pa[dia], KC * 2, .10)
grava("castelo_noite", nf, na, KC * 2, .04)
KM = .10
moi = (slice(560, 985), slice(105, 400))
pas = (slice(558, 980), slice(558, 980))
nm = grava("moinho", pf[moi], pa[moi], KM * 2, .10)
grava("pas", pf[pas], pa[pas], KM * 2, .06)
# ---------------------------------------------------------------- luzes: janelas do castelo e das casas
cst = [455 * S - 256 * KC, (398 - topo) * S - 400 * KC]            # canto do castelo na paisagem (o chão dele sobre a colina)
# janelas do castelo: as acesas da versão noturna, uma por uma, com a forma delas
cor = nf[..., 2] - nf[..., 0]
jan = ((nf[..., 2] > 165) & (cor > 55) & (nf[..., 1] > 95) & (nf[..., 2] > nf[..., 1] + 8) & (na > .9)).astype(np.uint8)
tel = cv2.morphologyEx(((cor > 25) & (nf[..., 2] < 190)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))   # telhados ficam de fora
jan &= 1 - tel
n, lj, st, ce = cv2.connectedComponentsWithStats(cv2.dilate(jan, np.ones((2, 2), np.uint8)))
JC = []
fica = np.zeros_like(jan, np.float32)
for i in range(1, n):
    x, y, l, al_, ar_ = st[i]
    if ar_ < 5 or y > 396 or l > 26 or al_ > 30:                 # reflexos no fosso e restos fora
        continue
    fica[lj == i] = 1
    JC.append([int(x) - 2, int(y) - 2, int(l) + 4, int(al_) + 4])
fica = np.clip(cv2.GaussianBlur(fica, (0, 0), .7) * 1.25, 0, 1)
lu = np.clip(nf * 1.12 + np.array([0, 14, 28]), 0, 255)
E2 = KC * 4                                          # recorte das janelas em resolução alta
nl = (round(512 * E2), round(512 * E2))
cv2.imwrite(SAI + "castelo_janelas.png", np.dstack([cv2.resize(lu.astype(np.float32), nl, interpolation=cv2.INTER_CUBIC), cv2.resize(fica, nl, interpolation=cv2.INTER_CUBIC) * 255]).clip(0, 255).round().astype(np.uint8))
print(len(JC), "janelas no castelo")
# casas: paredes claras; dentro delas, os pontinhos escuros são as janelas de verdade
U = 4
gr = cv2.resize(t, None, fx=U, fy=U, interpolation=cv2.INTER_CUBIC)
hs = cv2.cvtColor(gr, cv2.COLOR_BGR2HSV).astype(np.float32)
lb = cv2.cvtColor(gr, cv2.COLOR_BGR2LAB).astype(np.float32)
claro = lb[..., 0] - cv2.GaussianBlur(lb[..., 0], (0, 0), 22)          # mais clara que o entorno
par = ((lb[..., 0] > 158) & (claro > 14) & (lb[..., 1] > 119) & (hs[..., 1] < 92) & (lb[..., 2] < 151)).astype(np.uint8)       # creme ou cinza, nunca verde
zona = np.zeros((h, w), np.uint8)
pol = lambda q: np.array([(260 + x / 4, 100 + y / 4) for x, y in q]).round().astype(np.int32)       # medido na ampliação de 4x
cv2.fillPoly(zona, [pol([(75, 440), (120, 345), (250, 285), (400, 240), (530, 235), (1010, 235), (1200, 255), (1370, 330), (1490, 410), (1410, 484), (1330, 506), (1205, 540), (1010, 578), (830, 580),
    (640, 574), (490, 560), (395, 552), (235, 535), (110, 484)])], 1)
cv2.fillPoly(zona, [pol([(1105, 318), (1185, 372), (1235, 368), (1205, 425), (1125, 478), (1040, 498), (1035, 470), (1120, 440), (1180, 402), (1150, 368), (1090, 330)])], 0)       # rua
ca_ = cv2.imread(SAI + "castelo.png", -1)[..., 3]
ca_ = cv2.resize(ca_, None, fx=.5 / S, fy=.5 / S, interpolation=cv2.INTER_AREA)
x_, y_ = round(cst[0] / S), round(cst[1] / S)
zz_ = zona[y_:y_ + ca_.shape[0], x_:x_ + ca_.shape[1]]
zz_[cv2.dilate(ca_, np.ones((3, 3), np.uint8)) > 25] = 0                    # o castelo tapa
VIL = [(328, 326, 40, 11), (1085, 442, 56, 14), (1010, 300, 26, 6), (752, 485, 28, 8), (205, 610, 62, 22), (1145, 580, 48, 14)]
for cx, cy, rx, ry in VIL:
    cv2.ellipse(zona, (cx, cy - topo), (rx, ry), 0, 0, 360, 2, -1)
zg = cv2.resize(zona, (w * U, h * U), interpolation=cv2.INTER_NEAREST)
par &= (zg > 0).astype(np.uint8)
par = cv2.morphologyEx(par, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
cheia = cv2.morphologyEx(par, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
vg = cv2.GaussianBlur(hs[..., 2], (0, 0), 1)
esc = cv2.morphologyEx(vg, cv2.MORPH_BLACKHAT, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
n, lp, sp, cp = cv2.connectedComponentsWithStats(cheia)
r = np.random.default_rng(4)
L = []
for i in range(1, n):
    x, y, l, al_, ar_ = sp[i]
    if ar_ < 70 or l < 7 or al_ < 7:
        continue
    zz = zg[int(cp[i][1]), int(cp[i][0])]
    m = lp[y:y + al_, x:x + l] == i
    dt = cv2.distanceTransform(np.pad(m, 1).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]
    dentro = dt > min(3.5, dt.max() * .6)                 # longe da beira do telhado
    e_ = np.where(dentro, esc[y:y + al_, x:x + l] * np.clip(dt / 5, .4, 1), 0)
    postas = 0
    lim = 1 + int(ar_ > 380) + int(ar_ > 900)
    while postas < lim:
        j = np.unravel_index(e_.argmax(), e_.shape)
        if e_[j] < 9:
            break
        L.append([x + j[1], y + j[0]])
        cv2.circle(e_, (int(j[1]), int(j[0])), 9, 0, -1)
        postas += 1
    if postas == 0 and dentro.any():                      # parede lisa: a janela fica no meio dela
        d = cv2.distanceTransform(np.pad(m, 1).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]
        j = np.unravel_index(d.argmax(), d.shape)
        L.append([x + j[1], y + j[0]])
L = [q for q in L if r.random() < .86]                    # nem toda casa está acordada
esc_ = lambda y: .75 + .75 * y / 260.                      # janela maior nas casas mais perto
L = [[round(x / U * S, 2), round(y / U * S, 2), round(float(esc_(y / U) * r.uniform(.9, 1.15)), 2)] for x, y in L]
print(len(L), "janelas nas casas")
moinhos = [[x * S, (y - topo) * S, k] for x, y, k in ((905, 506, .92), (238, 452, .80), (1000, 385, .55), (420, 560, 1.1))]
json.dump({"w": W, "h": H, "castelo": [round(c, 1) for c in cst], "luzes": L, "janelas": JC, "kc": KC, "folha": E2, "moinhos": moinhos, "eixo": [(197 - 105) * KM * 2, (697 - 560) * KM * 2], "moinho": list(nm), "pe": [(255 - 105) * KM * 2, (945 - 560) * KM * 2]}, open(R + "/data/reino.json", "w"))
# conferência ampliada
z4 = lambda i, k, kk: cv2.resize(i, None, fx=kk, fy=kk, interpolation=cv2.INTER_CUBIC)
v = np.clip(G * .38 + np.array([22, 12, 5]), 0, 255)
v = cv2.resize(v, None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC)
c = cv2.imread(SAI + "castelo.png", -1).astype(np.float32)
c = cv2.resize(c, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
x, y = round(cst[0] * 4), round(cst[1] * 4)
z = v[y:y + c.shape[0], x:x + c.shape[1]]
z[:] = z * (1 - c[..., 3:] / 255) + (c[..., :3] * .38) * c[..., 3:] / 255
c = cv2.imread(SAI + "castelo_janelas.png", -1).astype(np.float32)
z = v[y:y + c.shape[0], x:x + c.shape[1]]
z[:] = z * (1 - c[..., 3:] / 255) + c[..., :3] * c[..., 3:] / 255
for X, Y, s in L:
    cv2.rectangle(v, (round((X - s * .5) * 4), round((Y - s * .7) * 4)), (round((X + s * .5) * 4), round((Y + s * .7) * 4)), (110, 200, 255), -1)
cv2.imwrite("/home/claude/torre/reino_v.png", v[60 * 4:310 * 4, 285 * 4:715 * 4].clip(0, 255).astype(np.uint8))
cv2.imwrite("/home/claude/torre/par.png", (gr * (.35 + .65 * cheia[..., None]))[int(100 * 4):int(285 * 4), 260 * 4:650 * 4].astype(np.uint8))
cv2.imwrite("/home/claude/torre/reino_v2.png", v[85 * 4:320 * 4, 1100 * 4:1300 * 4].clip(0, 255).astype(np.uint8))
