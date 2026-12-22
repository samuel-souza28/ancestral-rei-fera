#!/usr/bin/env python3
"""Jardim escondido e colina (atrás da porta branca). Recorta as folhas do Gemini (tools/torre/jardim), abre o céu da colina, separa a
água do laguinho e planta as flores só na grama, do vermelho ao violeta. Grava assets/torre/interior/j_*.png e data/jardim_arte.json."""
import json, os
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = RAIZ + "/tools/torre/jardim/"; S = RAIZ + "/assets/torre/interior/j_"
info = {}
le = lambda n: cv2.imread(F + n).astype(np.float32)
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
nitido = lambda u, s=1.6, k=.55: np.clip(u + (u - cv2.GaussianBlur(u, (0, 0), s)) * k, 0, 255)
grava = lambda n, p: cv2.imwrite(S + n + ".png", np.clip(p, 0, 255).astype(np.uint8))


def tira_magenta(im, a0=40, a1=205):
    b, g, r = im[..., 0], im[..., 1], im[..., 2]
    m = np.minimum(r, b) - g; a = 1 - liso(a0, a1, m); M = np.float32([255, 0, 255])
    c = np.where(a[..., None] > .02, (im - (1 - a[..., None]) * M) / np.maximum(a[..., None], .02), im)
    e = cv2.dilate((a < .98).astype(np.uint8), np.ones((7, 7))) > 0; lim = c[..., 1] * 1.05 + 4
    for k in (0, 2): c[..., k] = np.where(e & (m > 5) & (np.minimum(r, b) > g + 5), np.minimum(c[..., k], lim), c[..., k])
    return np.dstack([np.clip(c, 0, 255), liso(.15, .92, a) * 255])


# ---------------------------------------------------------------- peças
T = tira_magenta(le("flores.jpg")); T[..., 3] = 255 * liso(.42, .95, T[..., 3] / 255)
FOLHA = {**{"f%d" % i: (45 + 182 * i, 55, 212 + 182 * i, 220) for i in range(7)}, "baixo": (40, 330, 445, 470), "medio": (470, 290, 872, 470), "alto": (900, 255, 1300, 470),
         "flor": (52, 505, 204, 705), "botao": (222, 512, 352, 705), "arbusto": (376, 545, 572, 705), "capim": (582, 532, 760, 700), "pedra0": (770, 552, 936, 704), "pedra1": (952, 558, 1118, 704), "pedra2": (1132, 566, 1300, 704)}
for n, (x0, y0, x1, y1) in FOLHA.items():
    q = T[y0:y1, x0:x1].copy(); nn, l, st, _ = cv2.connectedComponentsWithStats((q[..., 3] > 25).astype(np.uint8))
    bom = np.isin(l, [i for i in range(1, nn) if st[i, 4] > 14]); q[..., 3] *= cv2.dilate(bom.astype(np.uint8), np.ones((3, 3)))
    ys, xs = np.where(bom.any(1))[0], np.where(bom.any(0))[0]; q = q[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
    mx = int(q.shape[1] * .12) + 4; q = cv2.copyMakeBorder(q, 6, 1, mx, mx, cv2.BORDER_CONSTANT)      # folga para balançar sem cortar
    grava(n, q); info["j_" + n] = {"w": q.shape[1], "h": q.shape[0], "folga": mx}
# ---------------------------------------------------------------- jardim
j = le("jardim.jpg"); HJ, WJ = j.shape[:2]; g = nitido(cv2.resize(j, None, fx=1.8, fy=1.8, interpolation=cv2.INTER_LANCZOS4)); grava("jardim", g); info["j_jardim"] = {"w": g.shape[1], "h": g.shape[0]}
AG = (672, 329, 111, 37); x0, x1, y0, y1 = [int(v * 1.8) for v in (AG[0] - 118, AG[0] + 118, AG[1] - 42, AG[1] + 42)]
a = g[y0:y1, x0:x1]; yy, xx = np.mgrid[y0:y1, x0:x1] / 1.8; d = np.hypot((xx - AG[0]) / AG[2], (yy - AG[1]) / AG[3]); grava("agua", np.dstack([a, 255 * liso(1.0, .93, d)])); info["j_agua"] = {"x": x0 / 1.8, "y": y0 / 1.8, "w": x1 - x0, "h": y1 - y0}
# ---------------------------------------------------------------- colina
c = tira_magenta(le("colina.jpg"), 30, 190); HC, WC = c.shape[:2]
nn, l, st, _ = cv2.connectedComponentsWithStats((c[..., 3] > 25).astype(np.uint8)); c[..., 3] *= cv2.dilate((l == 1 + st[1:, 4].argmax()).astype(np.uint8), np.ones((3, 3)))
grava("colina", c); al = c[..., 3] > 128; cont = [int(al[:, min(x, WC - 1)].argmax()) for x in range(0, WC + 16, 16)]; info["j_colina"] = {"w": WC, "h": HC, "contorno": cont}
# ---------------------------------------------------------------- pedras pintadas no cenário: a mesma pintura vira peça, para o Jin passar por trás
PEDRAS = {  # nome: (imagem, px da textura por px da arte, contorno por fora do traço)
    "p_colina": (c, 1., [(924, 790), (924, 772), (931, 746), (936, 703), (941, 697), (974, 671), (983, 668), (992, 669), (1026, 691), (1033, 701), (1039, 737), (1045, 754), (1049, 782), (1044, 800), (1010, 806), (985, 806), (950, 810), (930, 802)]),
    "p_0": (g, 1.8, [(137, 281), (139, 275), (146, 273), (151, 261), (156, 258), (181, 249), (194, 255), (200, 268), (212, 270), (217, 278), (228, 278), (233, 285), (224, 288), (200, 286), (150, 285)]),
    "p_1": (g, 1.8, [(960, 499), (979, 477), (1015, 465), (1036, 469), (1046, 478), (1059, 497), (1054, 513), (1020, 522), (990, 515), (965, 503)]),
    "p_2": (g, 1.8, [(345, 535), (353, 526), (364, 521), (378, 525), (389, 538), (387, 547), (370, 547), (348, 540)]),
    "p_3": (g, 1.8, [(1070, 484), (1077, 476), (1089, 474), (1099, 478), (1105, 487), (1101, 494), (1080, 495), (1072, 490)]),
    "p_4": (g, 1.8, [(451, 265), (456, 256), (466, 251), (479, 255), (484, 262), (477, 268), (458, 268)]),
    "p_5": (g, 1.8, [(1150, 285), (1157, 272), (1172, 267), (1183, 272), (1190, 282), (1188, 288), (1172, 292), (1158, 290)]),
}
for n, (im, k, p) in PEDRAS.items():
    p = np.float32(p) * k; x0, y0 = np.floor(p.min(0)).astype(int) - 2; x1, y1 = np.ceil(p.max(0)).astype(int) + 3
    m = np.zeros(((y1 - y0) * 4, (x1 - x0) * 4), np.uint8); cv2.fillPoly(m, [np.int32((p - (x0, y0)) * 4)], 255); m = cv2.resize(m, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA)
    grava(n, np.dstack([im[y0:y1, x0:x1, :3], m])); info["j_" + n] = {"x": x0 / k, "y": y0 / k, "w": int(x1 - x0), "h": int(y1 - y0), "k": k}
# ---------------------------------------------------------------- onde plantar


def grama(im, corte):
    hsv = cv2.cvtColor(cv2.GaussianBlur(im[..., :3], (0, 0), corte).astype(np.uint8), cv2.COLOR_BGR2HSV); return (hsv[..., 0] > 30) & (hsv[..., 0] < 62) & (hsv[..., 1] > 88)


def planta(m, espaco, n, r, evita, margem, denso):
    H, W = m.shape; livre = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5); ps = []
    ys, xs = np.where(livre > margem); o = r.permutation(len(xs))
    for i in o:
        x, y = float(xs[i]), float(ys[i])
        if any(((x - e[0]) / e[2]) ** 2 + ((y - e[1]) / e[3]) ** 2 < 1 for e in evita): continue
        s = espaco * denso(x, y)
        if all(((x - q[0]) ** 2 + ((y - q[1]) * 1.9) ** 2) > s * s for q in ps): ps.append((x, y))
        if len(ps) >= n: break
    return ps


r = np.random.default_rng(14)
m = grama(j, 5); m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_OPEN, np.ones((9, 9))); m[:232] = 0; m[578:] = 0
yy, xx = np.mgrid[0:HJ, 0:WJ]; m[((xx - 672) / 610.) ** 2 + ((yy - 400) / 196.) ** 2 > 1] = 0; m[yy > 548 + 0 * xx] = 0
ev = [(671, 330, 170, 76), (330, 262, 62, 34), (1085, 285, 66, 30), (1012, 492, 66, 34), (367, 534, 34, 18), (178, 270, 50, 26), (470, 262, 26, 14), (840, 371, 26, 14)]
canteiros = [("medio", 238, 400, .54), ("alto", 440, 548, .56), ("medio", 700, 556, .60), ("alto", 905, 540, .52), ("medio", 1158, 396, .50), ("baixo", 500, 268, .50), ("baixo", 860, 288, .50)]
fl = [[n, x, y, e] for n, x, y, e in canteiros]; ev += [(x, y - 8, 190 * e / 1.25 + 18, 20) for n, x, y, e in canteiros]
borda = lambda x, y: .82 if y > 470 or x < 300 or x > 1060 else 1.25
for x, y in planta(m, 62, 74, r, ev, 9, borda):
    k = int(np.clip(round((x - 105) / (1165 - 105) * 6 + r.normal(0, .35)), 0, 6)); fl.append(["f%d" % k, x, y, float(r.uniform(.36, .50))])
info["flores_jardim"] = [[n, round(x, 1), round(y, 1), round(e, 3), int(r.integers(2))] for n, x, y, e in fl]
# colina: dentro do murinho e na encosta, deixando livre o meio (Júpiter e o Lobo) e o caminho
m = grama(c, 9) & al; m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_OPEN, np.ones((15, 15))); m[1400:] = 0
yy, xx = np.mgrid[0:HC, 0:WC]; topo = ((xx - 1268) / 790.) ** 2 + ((yy - 812) / 196.) ** 2 < 1; enc = (yy > 830 + 345 * np.sqrt(np.clip(1 - ((xx - 1268) / 880.) ** 2, 0, 1)) + 50) & (xx > 170) & (xx < 2360); m = m * (topo | enc); m[:735, 780:1800] = 0          # a vista de Gaia fica aberta
ev = [(985, 800, 150, 60), (1420, 760, 400, 92), (1270, 900, 210, 180), (1300, 1150, 200, 90), (1540, 1150, 120, 50), (1980, 1290, 90, 44), (2280, 1140, 110, 60)]
canteiros = [("medio", 690, 905, .62), ("medio", 1880, 905, .62), ("alto", 620, 1290 - 120, .62), ("alto", 1960, 1215, .62), ("medio", 1560, 1360, .62)]
fl = [[n, x, y, e] for n, x, y, e in canteiros]; ev += [(x, y - 16, 200 * e / .62 + 30, 40) for n, x, y, e in canteiros]
for x, y in planta(m, 128, 62, r, ev, 16, lambda x, y: 1.0 if y > 1000 else .92):
    k = int(np.clip(round((x - 300) / 1950 * 6 + r.normal(0, .35)), 0, 6)); fl.append(["f%d" % k, x, y, float(r.uniform(.36, .50))])
info["flores_colina"] = [[n, round(x, 1), round(y, 1), round(e, 3), int(r.integers(2))] for n, x, y, e in fl]
json.dump(info, open(RAIZ + "/data/jardim_arte.json", "w"))
print(len(info["flores_jardim"]), len(info["flores_colina"]))


def mostra(base, fl, esc, nome, f):
    v = cv2.resize(base, None, fx=esc, fy=esc, interpolation=cv2.INTER_CUBIC)
    if v.shape[2] == 4: a = v[..., 3:] / 255; v = v[..., :3] * a + np.float32([225, 200, 170]) * (1 - a)
    for n, x, y, e, fx in sorted(fl, key=lambda q: q[2]):
        p = cv2.imread(S + n + ".png", -1).astype(np.float32); p = cv2.resize(p, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); h, w = p.shape[:2]; X, Y = int(x * esc - w / 2), int(y * esc - h + 4)
        X0, Y0 = max(X, 0), max(Y, 0); p = p[Y0 - Y:, X0 - X:][:v.shape[0] - Y0, :v.shape[1] - X0]; z = v[Y0:Y0 + p.shape[0], X0:X0 + p.shape[1]]; a = p[..., 3:] / 255; z[:] = z * (1 - a) + p[..., :3] * a
    cv2.imwrite(nome, cv2.resize(v, None, fx=f, fy=f, interpolation=cv2.INTER_AREA))


if __name__ == "__main__" and os.environ.get("VER"):
    mostra(j, info["flores_jardim"], 1.25, "/tmp/j1.jpg", 1.); mostra(c, info["flores_colina"], .62, "/tmp/j2.jpg", 1.)
