#!/usr/bin/env python3
"""Recorte exato dos cristais soltos (Catarata e caverna), pela linha escura do desenho, no lugar do grabCut que comia as pontas e deixava restos do fundo entre elas.
Cristal: polígono na unidade da arte, cor da pintura limpa. Pedra da base: o recorte que já existia (sem a grama pintada), só dentro do contorno dela.
Uso: python3 tools/arte_cristais.py pasta_com_catarata.png_original   (a saída de arte_catarata.py, antes do `monta`)"""
import sys, json, cv2, numpy as np
from os.path import dirname, abspath
R = dirname(dirname(abspath(__file__))) + "/"; A = R + "assets/catarata/"; K = 1.5
C = {"catarata": {
  "c1": ([(562, 1097), (568.3, 1073), (579.5, 1079.5), (575.7, 1052), (603, 1019.3), (630, 1050), (630.6, 1074.5), (641, 1065), (649.3, 1089.5), (641.5, 1112), (641, 1130), (606, 1147), (573, 1122)], [(545, 1180), (545, 1138), (566, 1116.5), (571, 1116.5), (606, 1147), (641, 1110), (652, 1112), (668, 1140), (668, 1180)]),
  "c2": ([(1119.3, 1174), (1123.7, 1158.3), (1134, 1166), (1131.8, 1139), (1154.5, 1112.8), (1176.2, 1139), (1174.8, 1159), (1184.3, 1152.3), (1190.2, 1171), (1183, 1187), (1172, 1206), (1152, 1212), (1132, 1199), (1125, 1188)], [(1098, 1242), (1098, 1210), (1115, 1189.5), (1125, 1186), (1152, 1212), (1182, 1184), (1192, 1187), (1203, 1214), (1203, 1242)]),
  "c3": ([(1956.3, 1080), (1964.5, 1056.6), (1974, 1065), (1972.3, 1032), (2000.7, 998.3), (2026.5, 1032), (2024.5, 1058), (2037.8, 1045.8), (2045.8, 1073), (2034, 1099), (2027, 1110), (1997, 1128), (1978, 1110), (1966, 1101)], [(1938, 1158), (1938, 1120), (1955, 1100.5), (1967, 1099), (1997, 1128), (2034, 1098), (2038, 1096), (2048, 1103), (2062, 1125), (2062, 1158)])},
 "caverna": {
  "c1": ([(385.5, 1141), (394, 1108), (406, 1116.5), (402.5, 1078), (441, 1031), (478.5, 1075), (478, 1106), (494.5, 1095.5), (505, 1127), (493, 1160), (490, 1178), (470, 1184), (447, 1204), (425, 1192), (402, 1177)], [(360, 1250), (360, 1205), (388, 1167), (399, 1166), (447, 1204), (492, 1160), (500, 1160), (520, 1180), (526, 1199), (548, 1197), (576, 1222), (576, 1250)]),
  "c2": ([(1894, 1194), (1903, 1169), (1915, 1178), (1914, 1140), (1947, 1098.5), (1978, 1138), (1977, 1167), (1991, 1156), (2000, 1184), (1990, 1212), (1984, 1232), (1966, 1232), (1942, 1246), (1925, 1236), (1908, 1222)], [(1866, 1292), (1866, 1250), (1892, 1216), (1904, 1212), (1942, 1246), (1988, 1210), (2002, 1212), (2018, 1240), (2018, 1292)]),
  "c3": ([(2146.5, 1080), (2158, 1044), (2172, 1055), (2170.5, 1004), (2215, 948.5), (2253, 1000), (2252, 1040), (2275, 1024.5), (2285, 1066), (2266, 1106), (2256, 1126), (2240, 1128), (2207, 1156), (2185, 1140), (2164, 1122)], [(2122, 1190), (2122, 1150), (2144, 1120), (2164, 1118), (2207, 1156), (2262, 1108), (2278, 1112), (2298, 1150), (2298, 1190)])}}
def poli(P, x, y, w, h, s=8):
    m = np.zeros((h * s, w * s), np.uint8); cv2.fillPoly(m, [np.int32(np.round((np.float32(P) * K - (x, y)) * s))], 255); return cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
J = json.load(open(R + "data/catarata_arte.json"))
for sala, L in C.items():
    g = cv2.imread((sys.argv[1] if sala == "catarata" else A) + "/" + sala + ".png").astype(np.float32)
    for n, (cr, pe) in L.items():
        i = J[sala]["pedacos"][n]; p = A + f"{sala}_{n}.png"; o = cv2.imread(p, -1).astype(np.float32); x, y = round(i["x"] * K), round(i["y"] * K); P = np.float32(cr + pe) * K; a0 = np.floor(np.minimum(P.min(0), (x, y))).astype(int) - 3; b0 = np.ceil(np.maximum(P.max(0), (x + o.shape[1], y + o.shape[0]))).astype(int) + 3; a0 = np.maximum(a0, 0); b0 = np.minimum(b0, (g.shape[1], g.shape[0])); w, h = b0 - a0
        q = np.zeros((h, w, 4), np.float32); q[y - a0[1]:y - a0[1] + o.shape[0], x - a0[0]:x - a0[0] + o.shape[1]] = o; k = poli(cr, *a0, w, h); r = np.minimum(poli(pe, *a0, w, h), q[..., 3] / 255)
        cor = g[a0[1]:b0[1], a0[0]:b0[0]]; na = cv2.GaussianBlur((k > .98).astype(np.uint8), (1, 1), 0); d, lb = cv2.distanceTransformWithLabels(1 - na, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); ys, xs = np.nonzero(na); t = np.zeros(lb.max() + 1, int); t[lb[ys, xs]] = np.arange(len(ys)); cor = np.where((k > .98)[..., None], cor, cor[ys[t[lb]], xs[t[lb]]])      # a beira leva a cor do traço, nunca a do fundo
        al = k + r * (1 - k); c = (cor * k[..., None] + q[..., :3] * (r * (1 - k))[..., None]) / np.maximum(al, 1e-3)[..., None]; ys, xs = np.nonzero(al > .02); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        cv2.imwrite(p, np.uint8(np.clip(np.dstack([c, al * 255]), 0, 255))[y0:y1, x0:x1]); i["x"], i["y"] = (a0[0] + x0) / K, (a0[1] + y0) / K
json.dump(J, open(R + "data/catarata_arte.json", "w"), default=float)


def terra():
    """terra remexida com capim na beira, por baixo dos cristais da trilha"""
    import cv2, numpy as np, os
    R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
    rg = np.random.default_rng(12); W, H = 320, 150
    def r(c): a = rg.random((int(H / c) + 3, int(W / c) + 3)).astype(np.float32); return np.clip(cv2.resize(a, (W, H), interpolation=cv2.INTER_CUBIC), 0, 1)
    def liso(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); ro = np.hypot((xx - W / 2) / (W * .43), (yy - H / 2) / (H * .40))
    a = liso(1.12, .62, ro + (r(20) - .5) * .5 + (r(7) - .5) * .3)
    c = np.float32([20, 32, 60]) * (.62 + .55 * r(7) + .35 * r(3))[..., None]
    so = liso(.95, .3, ro) * .6; c = c * (1 - so[..., None])
    cv2.imwrite(R + "assets/catarata/p_cristal_terra.png", np.uint8(np.clip(np.dstack([c, a * .95 * 255]), 0, 255)))
