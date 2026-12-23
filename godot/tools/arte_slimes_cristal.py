#!/usr/bin/env python3
"""Slimes da Catarata de Cristal, a partir da slime de âmbar (assets/mon/slimeambar_r*.png):
slimecristal = a mesma, em gelo azul-ciano; geleiacristal = a grande, corpo facetado e cristais saindo dele.
Também os efeitos de gelo (assets/vfx/vfx_gelo*.png, do espinho de pedra do chefe). Uso: arte_slimes_cristal.py modelo.pth"""
import os, sys, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; sys.path.insert(0, R + "tools/restaura")
from sr import sessao, x4
G = lambda a, s: cv2.GaussianBlur(np.float32(a), (0, 0), s)
def rampa(x, pts):
    xs = [p[0] for p in pts]; return np.dstack([np.interp(x, xs, [p[1][k] for p in pts]) for k in range(3)])
CIANO = [(0, (18, 10, 4)), (.16, (74, 44, 14)), (.30, (140, 96, 30)), (.42, (196, 152, 54)), (.55, (232, 204, 110)), (.75, (250, 240, 196)), (1, (255, 255, 250))]
ANIL = [(0, (26, 8, 8)), (.16, (92, 30, 24)), (.30, (164, 68, 44)), (.42, (220, 112, 66)), (.55, (246, 160, 104)), (.72, (255, 210, 172)), (.88, (255, 240, 226)), (1, (255, 255, 255))]
def cristal(i, gelo=CIANO):
    b, g, r = [i[..., k].astype(np.float32) for k in range(3)]
    h, s, v = cv2.split(cv2.cvtColor(i[..., :3], cv2.COLOR_BGR2HSV)); h = h.astype(np.float32); s = s / 255.; v = v / 255.
    am = np.clip((25.5 - h) / 3, 0, 1) * np.clip((s - .42) / .15, 0, 1) * (h > 5); ve = ((h < 5) | (h > 165)) & (s > .5); lu = (r * .35 + g * .5 + b * .15) / 255
    cr = rampa(v * .5 + lu * .5, [(0, (40, 14, 8)), (.35, (170, 70, 20)), (.55, (236, 130, 40)), (.72, (255, 190, 96)), (.88, (255, 232, 186)), (1, (255, 255, 255))])
    da = rampa(lu, [(0, (60, 30, 16)), (.2, (238, 190, 140)), (.4, (255, 236, 210)), (1, (255, 255, 255))])
    o = rampa(lu, gelo) * (1 - am[..., None]) + cr * am[..., None]; o = np.where(ve[..., None], da, o)
    return np.dstack([np.clip(o, 0, 255).astype(np.uint8), i[..., 3]])
L = [cv2.imread(R + f"assets/mon/slimeambar_r{r}.png", -1) for r in range(6)]
for r, i in enumerate(L): cv2.imwrite(R + f"assets/mon/slimecristal_r{r}.png", cristal(i))
# ---------- a geleia grande ----------
S = sessao(sys.argv[1]); C, K = 96, 2.5; N = int(C * K); AA = 4
rg = np.random.default_rng(21)
PT = np.float32([[.50, .10], [.24, .24], [.78, .22], [.40, .36], [.63, .40], [.12, .56], [.90, .55], [.30, .66], [.52, .74], [.74, .70], [.07, .92], [.27, .98], [.50, 1.04], [.73, .99], [.95, .93]]); TOM = rg.uniform(-1, 1, len(PT)); INC = rg.uniform(-1, 1, (len(PT), 2))
def prisma(im, x, y, comp, larg, ang, alfa=1.0):
    """um cristal: base em (x, y), aponta para ang (graus, 0 = para cima)"""
    a = np.radians(ang); ux, uy = np.sin(a), -np.cos(a); vx, vy = np.cos(a), np.sin(a)
    p = lambda t, s: ((x + ux * comp * t + vx * larg * s) * AA, (y + uy * comp * t + vy * larg * s) * AA)
    f = lambda pts, cor: cv2.fillPoly(im, [np.int32([p(*q) for q in pts])], (*cor, int(255 * alfa)), cv2.LINE_AA)
    f([(-.05, -.56), (.74, -.60), (1.06, .02), (.72, .60), (-.05, .56)], (86, 34, 18))
    f([(0, -.44), (.72, -.48), (.70, -.12), (0, -.10)], (255, 214, 164)); f([(0, -.10), (.70, -.12), (.69, .20), (0, .20)], (250, 168, 92)); f([(0, .20), (.69, .20), (.70, .48), (0, .44)], (206, 104, 44))
    f([(.72, -.48), (.99, .02), (.70, -.12)], (255, 246, 228)); f([(.70, -.12), (.99, .02), (.69, .20)], (255, 208, 150)); f([(.69, .20), (.99, .02), (.70, .48)], (226, 132, 64))
    f([(.10, -.34), (.60, -.38), (.58, -.27), (.10, -.24)], (255, 252, 244))
# atrás do corpo: x (0..1 da largura), altura de onde nasce (0 topo, 1 chão), comprimento e largura (px), ângulo
TRAS = [(.50, .34, 66, 23, 3), (.30, .42, 52, 19, -23), (.71, .42, 55, 20, 25), (.14, .66, 38, 15, -47), (.87, .66, 39, 15, 48), (.40, .34, 40, 14, -10), (.61, .34, 43, 14, 14)]
FRENTE = [(.10, .97, 23, 11, -34), (.23, 1.0, 16, 8, -14), (.90, .97, 25, 11, 36), (.78, 1.0, 17, 8, 15)]
# as estacas ficam guardadas no corpo e só brotam no quadro de ataque
CRESCE = {(3, 3): .30, (3, 4): .62, (3, 5): 1.25, (3, 6): 1.5, (3, 7): 1.35, (3, 8): .62}
def compoe(b, f):
    a = f[..., 3:] / 255.; ab = b[..., 3:] / 255.; o = a + ab * (1 - a)
    return np.dstack([(f[..., :3] * a + b[..., :3] * ab * (1 - a)) / np.maximum(o, 1e-4), o * 255]).astype(np.float32)
def quadro(r, k, i):
    q = cristal(i, ANIL); al = q[..., 3]
    ch = cv2.inpaint(q[..., :3], np.uint8(al < 128) * 255, 3, cv2.INPAINT_TELEA)
    g = cv2.resize(x4(S, ch), (N, N), interpolation=cv2.INTER_AREA).astype(np.float32)
    a = np.clip((G(cv2.resize(np.float32(al > 128), (N, N), interpolation=cv2.INTER_CUBIC), 1.1) - .34) / .32, 0, 1)
    _, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(a > .5)); m = lb == 1 + st[1:, 4].argmax(); ys, xs = np.nonzero(m)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max(); w, h = x1 - x0, y1 - y0
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); u, v = (xx - x0) / w, (yy - y0) / h
    vivo = not (r == 5 and k >= 3)
    if vivo and not (r == 3 and k == 7):                      # faces do cristal no corpo, que espremem junto com ele
        d = np.stack([(u - p[0]) ** 2 * 1.9 + (v - p[1]) ** 2 * .75 + ((u - p[0]) * p[2] + (v - p[1]) * p[3]) * .05 for p in np.column_stack([PT, INC])]); o = np.argsort(d, 0)[:2]
        d1, d2 = np.sqrt(np.maximum(np.take_along_axis(d, o, 0), 0)); q1 = o[0]; bo = np.clip(1 - (d2 - d1) * 26, 0, 1)
        nx, ny = INC[q1][..., 0], INC[q1][..., 1]; luz = np.clip(.5 - .42 * nx * .7 - .55 * ny + (.5 - v) * .5 - (u - .42) * .45, 0, 1)
        dt = cv2.distanceTransform(np.uint8(m), cv2.DIST_L2, 5); den = np.clip((dt - 5) / 6, 0, 1)[..., None]
        fac = rampa(.10 + luz * .72 + TOM[q1] * .09, ANIL); g2 = g * (1 - .56) + fac * .56
        g2 = g2 * (1 - bo[..., None] * .42) + np.float32([255, 240, 214]) * bo[..., None] * .42
        nu = np.exp(-(((u - .5) / .30) ** 2 + ((v - .62) / .30) ** 2))[..., None]; g2 = g2 + (np.float32([255, 226, 170]) - g2) * nu * .22     # luz de dentro
        g = g * (1 - den) + g2 * den
    corpo = np.dstack([np.clip(g, 0, 255), a * 255])
    if not vivo: return corpo
    e = CRESCE.get((r, k), 0.0)
    if e == 0: return corpo
    t = np.zeros((N * AA, N * AA, 4), np.uint8); f = t.copy(); lg = w / 135.
    def lado(x, y):                                     # segue a beirada do corpo na altura de onde o cristal nasce
        l = np.nonzero(m[int(np.clip(y0 + h * min(y, .93), 0, N - 1))])[0]; me = (x0 + x1) / 2; mw = (l[-1] - l[0]) / 2 if len(l) else w / 2; cm = (l[0] + l[-1]) / 2 if len(l) else me
        return cm + (x - .5) * 2 * mw * (.93 if y > .5 else 1.0) if y > .5 else me + (x - .5) * w * .94
    for x, y, c, la, an in TRAS: prisma(t, lado(x, y), y0 + h * y, c * e * (.85 + .15 * lg), la * (.55 + .45 * min(e, 1.3)), an * (1 + (e - 1) * .25))
    for x, y, c, la, an in FRENTE: prisma(f, lado(x, y), y0 + h * y - 1, c * e, la * min(1, .4 + .6 * e), an)
    t, f = [cv2.resize(z, (N, N), interpolation=cv2.INTER_AREA) for z in (t, f)]
    return compoe(compoe(t.astype(np.float32), corpo), f.astype(np.float32))
for r, i in enumerate(L):
    n = i.shape[1] // C
    cv2.imwrite(R + f"assets/mon/geleiacristal_r{r}.png", np.uint8(np.clip(np.hstack([quadro(r, k, i[:, k * C:k * C + C]) for k in range(n)]), 0, 255)))
D = json.load(open(R + "data/mon_sheets.json")); am = D["slimeambar"]
D["slimecristal"] = json.loads(json.dumps(am)); g = json.loads(json.dumps(am)); g.update(cell=N, ground=int(84 * K), cx=N // 2); g["anims"]["Attack"]["fps"] = 9; g["anims"]["Run"]["fps"] = 9; g["anims"]["Walk"]["fps"] = 8; D["geleiacristal"] = g
json.dump(D, open(R + "data/mon_sheets.json", "w"), separators=(",", ":"))
# ---------- efeitos de gelo ----------
V = json.load(open(R + "data/vfx.json")); M = V.get("meta", V)
for novo, de in (("geloAviso", "bCrackWarn"), ("geloCaco", "bShatter"), ("geloAnel", "bRing")):
    e = cv2.imread(R + f"assets/vfx/vfx_{de}.png", -1); lu = (e[..., :3] @ np.float32([.114, .587, .299])) / 255
    cv2.imwrite(R + f"assets/vfx/vfx_{novo}.png", np.dstack([np.uint8(rampa(np.clip(lu * (.62 if novo == "geloAnel" else 1.35) + .04, 0, 1), CIANO)), e[..., 3]])); M[novo] = {**M[de], "id": "gelo"}
json.dump(V, open(R + "data/vfx.json", "w"), separators=(",", ":"))
# o estilhaço que a slime ciano atira: um cristal deitado, apontando para a direita
z = np.zeros((N * AA, N * AA, 4), np.uint8); prisma(z, 30, 40, 46, 17, 90); z = cv2.resize(z, (N, N), interpolation=cv2.INTER_AREA)[24:56, 24:84]
cv2.imwrite(R + "assets/vfx/gelo_estilhaco.png", z)
# espinhos que brotam do chão: três moitas de cristal com a base quebrada
for q, ps in enumerate(([(60, 104, 66, 21, 2), (42, 106, 44, 16, -20), (79, 106, 48, 16, 22), (29, 108, 24, 11, -40), (92, 108, 26, 11, 42)], [(57, 104, 74, 22, -6), (77, 106, 46, 17, 18), (38, 107, 34, 14, -30), (92, 109, 20, 10, 48)], [(64, 104, 58, 20, 9), (46, 105, 62, 18, -12), (85, 107, 32, 13, 34), (30, 109, 22, 10, -46)])):
    z = np.zeros((120 * AA, 120 * AA, 4), np.uint8)
    for x, y, c, la, an in sorted(ps, key=lambda k: -k[2]): prisma(z, x, y, c, la, an)
    rr = np.random.default_rng(q)
    for _ in range(9):                                          # terra gelada levantada
        x, y, t = rr.uniform(24, 98), rr.uniform(104, 112), rr.uniform(3, 6.5); pt = np.float32([[x + t * np.cos(a) * 1.3, y + t * .7 * np.sin(a)] for a in np.sort(rr.uniform(0, 6.28, 6))])
        cv2.fillPoly(z, [np.int32(pt * AA)], (96, 66, 44, 255), cv2.LINE_AA); cv2.fillPoly(z, [np.int32((pt * [1, .92] + [0, 7.4]) * AA)], (226, 196, 164, 255), cv2.LINE_AA)
    cv2.imwrite(R + f"assets/vfx/gelo_espinho_{q}.png", cv2.resize(z, (120, 120), interpolation=cv2.INTER_AREA))
