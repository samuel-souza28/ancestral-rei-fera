# Cabeças do Jin (cinco direções, paradas) recortadas para servir de molde dos cidadãos. Entrada: idle_first (4, 3, 2, 1, 0) ampliado 4x em fundo magenta.
# Saída: tools/reino_povo/cabecas_jin.png, 5 colunas x 3 linhas (normal, pisca, fala), 460 x 380 cada.
import cv2, sys, numpy as np
o = cv2.imread(sys.argv[1]); W, H = 460, 380
FUNDO = [[(60, 285), (110, 285), (150, 312), (178, 336), (205, 345), (232, 347), (262, 345), (290, 336), (312, 305), (345, 290), (420, 270)],
         [(20, 285), (90, 300), (108, 338), (150, 352), (188, 330), (205, 352), (240, 362), (282, 356), (308, 335), (322, 300), (400, 275)],
         [(20, 278), (100, 300), (160, 322), (205, 312), (222, 332), (262, 341), (300, 339), (328, 312), (345, 280), (400, 240)],
         [(40, 268), (100, 300), (140, 326), (200, 326), (260, 326), (300, 322), (335, 300), (352, 262), (420, 230)],
         [(40, 275), (110, 295), (160, 318), (200, 326), (240, 329), (290, 326), (330, 315), (365, 290), (430, 262)]]
def suave(P): return np.array(P, np.int32)
def recorta(d):
    c = o[:H, d * 1024 + 280:d * 1024 + 740].copy(); b, g, r = [c[..., k].astype(int) for k in range(3)]; mag = (r > 140) & (b > 140) & (g < 120)
    dentro = np.zeros((H, W), np.uint8); cv2.fillPoly(dentro, [suave([(0, 0)] + FUNDO[d] + [(W, 0)])], 1)
    m = ((~mag) & (dentro > 0)).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(m); m = (l == 1 + st[1:, 4].argmax()).astype(np.uint8)
    n, l, st, _ = cv2.connectedComponentsWithStats(1 - m)
    for k in range(1, n):
        if st[k, 4] < 400: m[l == k] = 1
    a = np.clip((cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.8) - .5) / .3, 0, 1); roxo = (np.minimum(r, b) - g > 26) & (m > 0); c[roxo] = (28, 30, 48)
    return c, (a * 255).astype(np.uint8)
OLHO = [[(195, 270, 25), (271, 270, 23)], [(229, 276, 28), (306, 270, 16)], [(293, 258, 17)]]; BOCA = [(233, 318), (277, 334), (302, 317)]
SS = 4
def traco(c, P, cor, e):
    g = cv2.resize(c, None, fx=SS, fy=SS, interpolation=cv2.INTER_CUBIC); cv2.polylines(g, [(np.array(P) * SS).astype(np.int32)], False, cor, e * SS, cv2.LINE_AA); return cv2.resize(g, (W, H), interpolation=cv2.INTER_AREA)
def arco(x, y, w, h, n=16): return [(x - w + 2 * w * i / n, y + h * (1 - (2 * i / n - 1) ** 2)) for i in range(n + 1)]
L = [[], [], []]
for d in range(5):
    c, a = recorta(d); pele = tuple(int(v) for v in np.median(c[290:325, [215, 235, 255, 225, 240][d]:[250, 275, 290, 260, 250][d]].reshape(-1, 3), 0))
    n = c.copy()
    if d < 3: n = traco(n, arco(*BOCA[d], [13, 11, 8][d], 4), (50, 50, 90), 3)
    if d == 1: n[326:346, 236:276] = cv2.GaussianBlur(np.full((20, 40, 3), pele, np.uint8), (0, 0), 1); n = traco(c, arco(262, 335, 13, 4), (50, 50, 90), 3)
    p = n.copy(); f = n.copy()
    if d < 3:
        for x, y, w in OLHO[d]:
            t = p.copy(); cv2.ellipse(t, (x, y), (w + 4, 27), 0, 0, 360, pele, -1); mk = np.zeros((H, W), np.float32); cv2.ellipse(mk, (x, y), (w + 4, 27), 0, 0, 360, 1, -1); hair = (c.max(2) < 150) & (np.mgrid[:H, :W][0] < y - 14); mk[hair] = 0; mk = cv2.GaussianBlur(mk, (0, 0), 2)[..., None]; p = (t * mk + p * (1 - mk)).astype(np.uint8); p = traco(p, arco(x, y + 6, w - 3, 8), (22, 22, 34), 5)
        x, y = BOCA[d] if d != 1 else (262, 335); cv2.ellipse(f, (x, y + 1), ([10, 9, 6][d], 8), 0, 0, 360, (40, 30, 110), -1, cv2.LINE_AA); cv2.ellipse(f, (x, y + 1), ([10, 9, 6][d], 8), 0, 0, 360, (30, 26, 50), 2, cv2.LINE_AA)
    for k, q in enumerate((n, p, f)): L[k].append(np.dstack([q, a]))
cv2.imwrite('tools/reino_povo/cabecas_jin.png', np.vstack([np.hstack(x) for x in L]))
