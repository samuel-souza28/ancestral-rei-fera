#!/usr/bin/env python3
"""Porta dupla da Torre com profundidade: vão na grossura da parede, folhas recuadas que abrem para dentro, o salão de verdade
lá dentro e a luz que ele joga na pedra à noite. Rodar depois de arte_torre.py e arte_interior.py. Também monta a corrente do lustre."""
import json, math, os
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(RAIZ + "/tools/arte_torre.py").read().split("# ================================================================ Torre e porta dupla")[0]
g = {"__file__": RAIZ + "/tools/arte_torre.py"}; exec(src, g)
CX, TOP, BOT, HW, ARC, X0, Y0, w, h, P, surf, arr, cairo, ESC = [g[k] for k in "CX TOP BOT HW ARC X0 Y0 w h P surf arr cairo ESC".split()]
hi, mh, M = g["hi"], g["mh"], g["M"]; S = 4; E2 = ESC * 2; SAI = RAIZ + "/assets/torre/"; INT = SAI + "interior/"
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); xx += X0; yy += Y0
Z0 = 62; ANG = math.radians(82)                             # as folhas ficam no fundo da grossura da parede


def curva_arco(z, n=40, m=8):
    ps = [(CX - HW, BOT - (BOT - ARC) * i / m) for i in range(m)] + [(CX + HW * math.cos(t), ARC - (ARC - TOP) * math.sin(t)) for t in np.linspace(math.pi, 0, n)] + [(CX + HW, ARC + (BOT - ARC) * i / m) for i in range(1, m + 1)]
    return [P(x, y, z) for x, y in ps]
def poligono(ps):
    s, c = surf(); [c.line_to(*q) for q in ps]; c.close_path(); c.set_source_rgb(1, 1, 1); c.fill(); return cv2.resize(arr(s)[..., 3], (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
FORA, FUNDO = curva_arco(0), curva_arco(Z0); MF = poligono(FUNDO); MO = M.astype(np.float32) / 255
# ---------------------------------------------------------------- grossura da parede e soleira
r = np.random.default_rng(4); s, c = surf(); c.set_source_rgb(.15, .13, .15); c.paint(); c.set_line_join(cairo.LINE_JOIN_ROUND)
def q(ps, cor, lin=1.2): c.new_path(); [c.line_to(*p) for p in ps]; c.close_path(); c.set_source_rgb(*cor); c.fill_preserve(); c.set_source_rgb(.15, .125, .135); c.set_line_width(lin); c.stroke()
n = len(FORA); i = 0
while i < n - 1:
    k = min(n - 1, i + int(r.choice([2, 3])) if (i < 8 or i > n - 10) else i + int(r.choice([5, 6]))); mx = (FORA[i][0] + FORA[k][0]) / 2; t = r.uniform(.92, 1.08) * (1.0 if mx > CX else .80); alto = (FORA[i][1] + FORA[k][1]) / 2 < ARC
    q(FORA[i:k + 1] + FUNDO[i:k + 1][::-1], tuple(np.array((.47, .44, .43)) * t * (.62 if alto else 1))); i = k
bz = [P(CX - HW - 6 + 2 * (HW + 6) * v, BOT, 0) for v in (0, .22, .5, .74, 1)]; bf = [P(CX - HW - 6 + 2 * (HW + 6) * v, BOT, Z0) for v in (0, .22, .5, .74, 1)]
for a in range(4): q([bz[a], bz[a + 1], bf[a + 1], bf[a]], tuple(np.array((.53, .495, .455)) * r.uniform(.94, 1.06)))
q([(CX - HW - 6, BOT - 4), (CX + HW + 6, BOT - 4), (CX + HW + 6, BOT + 8), (CX - HW - 6, BOT + 8)], (.44, .40, .38))
JAMBA = cv2.resize(arr(s)[..., :3], (w, h), interpolation=cv2.INTER_AREA).astype(np.float32); JAMBA *= (1 + (cv2.GaussianBlur(r.normal(0, 1, (h, w)).astype(np.float32), (0, 0), 2)) * .22)[..., None]
df = cv2.distanceTransform((MO > .5).astype(np.uint8), cv2.DIST_L2, 5); som_arco = 1 - .50 * np.exp(-np.clip(yy - (TOP + (ARC - TOP) * (1 - np.sqrt(np.clip(1 - ((xx - CX) / HW) ** 2, 0, 1)))), 0, 999) / 26)      # sombra do arco
# ---------------------------------------------------------------- o salão visto da porta
sal = cv2.imread(RAIZ + "/tools/torre/interior/salao.jpg").astype(np.float32); est = cv2.imread(INT + "estante_porta.png", -1).astype(np.float32)
e = cv2.resize(est, (75, 157), interpolation=cv2.INTER_AREA); a = e[..., 3:] / 255; z = sal[106:263, 635:710]; z[:] = z * (1 - a) + e[..., :3] * a
MG = (16, 10)                                               # sobra (px da Torre) para o fundo se mexer
IW, IH = w + 2 * MG[0], h + 2 * MG[1]; cw = 372; ch = cw * IH / IW; cx0, cy0 = 672 - cw / 2, 58
MI = np.float32([[cw / (IW * E2), 0, cx0], [0, cw / (IW * E2), cy0]]); tam = (int(round(IW * E2)), int(round(IH * E2)))
dentro = cv2.warpAffine(sal, MI, tam, flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP); dentro = dentro + (dentro - cv2.GaussianBlur(dentro, (0, 0), 1.2)) * .5
v, u = np.mgrid[0:tam[1], 0:tam[0]].astype(np.float32); u = u / tam[0] * 2 - 1; v = v / tam[1]
luz = .50 + .62 * np.exp(-((np.abs(u) - .62) / .42) ** 2 - ((v - .60) / .30) ** 2) + .34 * np.exp(-(u / .5) ** 2 - ((v - .80) / .22) ** 2) + .22 * np.exp(-(u / .8) ** 2 - ((v - .25) / .2) ** 2)
luz *= (.55 + .45 * liso(0, .22, v)); dentro = np.clip(dentro * luz[..., None] * np.float32([.80, .98, 1.16]), 0, 255); cv2.imwrite(SAI + "porta_dentro.png", dentro.astype(np.uint8))
# ---------------------------------------------------------------- folhas
def folha(lado, ang):
    hx = CX + lado * HW; ux, uz = hx - lado * HW * math.cos(ang), HW * math.sin(ang) + Z0; f = lambda x, y, z: (P(x, y, z)[0] - X0, P(x, y, z)[1] - Y0)
    so = np.float32([[(hx - X0) * 3, 0], [(CX - X0) * 3, 0], [(CX - X0) * 3, h * 3], [(hx - X0) * 3, h * 3]]); K = 3
    ds = np.float32([f(hx, Y0, Z0), f(ux, Y0, uz), f(ux, Y0 + h, uz), f(hx, Y0 + h, Z0)]) * K; m = mh.copy(); lim = int(round((CX - X0) * 3))
    if lado < 0: m[:, lim:] = 0
    else: m[:, :lim] = 0
    t = cv2.warpPerspective(np.dstack([hi, m]).astype(np.uint8), cv2.getPerspectiveTransform(so, ds), (w * K, h * K), flags=cv2.INTER_LINEAR).astype(np.float32); al = t[..., 3:] / 255
    pm = cv2.resize(t[..., :3] * al, (w, h), interpolation=cv2.INTER_AREA); al = cv2.resize(al, (w, h), interpolation=cv2.INTER_AREA)[..., None]; hx2, fx2 = f(hx, 0, Z0)[0] + X0, f(ux, 0, uz)[0] + X0
    d = np.clip(np.abs(xx - hx2) / max(1, abs(fx2 - hx2)), 0, 1)[..., None]; k = ang / ANG
    # grossura da folha: a quina da ponta, clara do lado da luz
    quina = np.exp(-((xx - fx2) / 1.6) ** 2)[..., None] * al
    luzf = pm * (1 - .34 * k + .30 * k * d) * (1 + k * d * np.float32([-.05, .10, .26])); return luzf + quina * k * np.float32([30, 62, 100]), al, fx2
N = 16; COL = 8
def quadro(k):
    """BGRA: vão da parede e folhas; o buraco é transparente, com a sombra das folhas"""
    ang = ANG * k; A = np.zeros((h, w), np.float32); C = np.zeros((h, w, 3), np.float32); b = cv2.GaussianBlur((1 - MF), (0, 0), 7) * .62 + .10 * (1 - k)
    A[:] = np.clip(b, 0, .8) * MF
    for lado in (-1, 1):
        cor, al, fx = folha(lado, ang); so = np.clip(1 - np.abs(xx - fx) / 15, 0, 1) * .50 * MF; A = np.maximum(A, so * (1 - al[..., 0])); al1 = al[..., 0] * MF; C = C * (1 - al1[..., None]) + cor * MF[..., None]; A = A * (1 - al1) + al1
    quente = (k * .75 * liso(26, 0, df - 0) + 0)[..., None]; J = JAMBA * som_arco[..., None] * (.62 + .30 * k) * (1 + np.float32([.0, .13, .30]) * k * liso(0, 9, df)[..., None])
    if k < 1: C = C * (1 - .30 * (1 - k) * np.exp(-np.clip(cv2.distanceTransform((MF > .5).astype(np.uint8), cv2.DIST_L2, 5), 0, 99) / 9))[..., None]      # porta fechada: funda no arco
    C = C + J * (1 - MF)[..., None]; A = A * MF + (1 - MF); return C, A * MO
def reduz(C, A, e): t = (int(round(w * e)), int(round(h * e))); f = cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC; return cv2.resize(C, t, interpolation=f), np.clip(cv2.resize(A, t, interpolation=f), 0, 1)
lw, lh = int(round(w * E2)), int(round(h * E2)); fs = np.zeros((lh * 2, lw * COL, 4), np.uint8); bw, bh = int(round(w * ESC)), int(round(h * ESC)); br = np.zeros((bh * 2, bw * COL, 3), np.uint8)
IN1 = cv2.resize(dentro, (IW, IH), interpolation=cv2.INTER_AREA)[MG[1]:MG[1] + h, MG[0]:MG[0] + w]
for i in range(N):
    k = i / (N - 1); C, A = quadro(k); c2, a2 = reduz(C, A, E2); c2 = c2 + (c2 - cv2.GaussianBlur(c2, (0, 0), 1.1)) * .45; Y, X = (i // COL) * lh, (i % COL) * lw
    fs[Y:Y + lh, X:X + lw] = np.dstack([np.clip(c2 / np.maximum(a2, 1e-3)[..., None], 0, 255), a2 * 255]).astype(np.uint8)
    # à noite: só o que a luz do salão alcança (soma por cima da escuridão)
    vis = (1 - A) * MO; G = IN1 * np.float32([.50, .84, 1.12]) * vis[..., None] + C * MO[..., None] * k * (.62 * (1 - MF) + .38 * MF)[..., None] * np.float32([.38, .78, 1.2]); G = cv2.resize(np.clip(G, 0, 255), (bw, bh), interpolation=cv2.INTER_AREA); Y, X = (i // COL) * bh, (i % COL) * bw; br[Y:Y + bh, X:X + bw] = G
cv2.imwrite(SAI + "porta_folhas.png", fs); cv2.imwrite(SAI + "porta_brilho.png", br)
# ---------------------------------------------------------------- a luz do salão na pedra de fora: a própria arte da Torre, acesa
T = cv2.imread(SAI + "torre.png", -1).astype(np.float32); inf = json.load(open(RAIZ + "/data/torre_arte.json")); sx, sy = inf["cx"], inf["soleira"]; hw = HW * ESC
L0, L1, T0, T1 = int(sx - 215), int(sx + 215), int(sy - 235), int(min(T.shape[0], sy + 215)); q_ = T[T0:T1, L0:L1]; Y, X = np.mgrid[T0:T1, L0:L1].astype(np.float32); dx, dy = X - sx, Y - sy
larg = hw * (.94 + np.clip(dy, 0, 999) / 185); poca = liso(1.35, .55, np.abs(dx) / larg) * liso(-12, 6, dy) * np.exp(-np.clip(dy, 0, 999) / 105) * 1.15
ya = np.where(dy < -(BOT - ARC) * ESC, (dy + (BOT - ARC) * ESC) / ((ARC - TOP) * ESC), 0); ro = np.where(ya < 0, np.hypot(dx / hw, ya), np.abs(dx) / hw); aro = np.exp(-np.clip(ro - 1, 0, 9) / .13) * (dy < 8) * .62
f = np.clip(poca + aro, 0, 1.15)[..., None]; L = q_[..., :3] * q_[..., 3:] / 255 * f * np.float32([.34, .80, 1.25]); cv2.imwrite(SAI + "porta_luz.png", np.clip(L, 0, 255).astype(np.uint8))
json.dump({"quadros": N, "colunas": COL, "folha": [lw, lh], "brilho": [bw, bh], "porta": [(X0 - (CX - inf["cx"] / ESC)) * ESC, inf["porta"][1], w * ESC, h * ESC], "dentro": [IW * ESC, IH * ESC], "sobra": [MG[0] * ESC, MG[1] * ESC], "luz": [L0, T0, L1 - L0, T1 - T0]}, open(RAIZ + "/data/porta.json", "w"), indent=1)
# ---------------------------------------------------------------- corrente do lustre: os mesmos elos, repetidos
lu = cv2.imread(INT + "lustre.png", -1); x0, x1 = 104, 128; f0 = lu[:80, x0:x1].astype(np.float32); f0 = f0[..., :3] * f0[..., 3:] / 255 + f0[..., 3:]
err = {p: float(np.abs(f0[24:24 + 22] - f0[24 + p:24 + p + 22]).mean()) for p in range(20, 29)}; p = min(err, key=err.get); print("passo da corrente", p, err)
elo = lu[24:24 + p, x0:x1]; NE = 16; tira = np.vstack([elo] * NE); cv2.imwrite(INT + "corrente.png", tira)
lim = lu.copy(); lim[:24, :, 3] = 0; lim[:24] = 0; cv2.imwrite(INT + "lustre_corpo.png", lim)
json.dump({"passo": p, "elos": NE, "x": x0, "corte": 24, "w": x1 - x0}, open(RAIZ + "/data/corrente.json", "w"))
