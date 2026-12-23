#!/usr/bin/env python3
"""Catarata de Cristal e a caverna atrás da queda (Gemini, tools/catarata) -> assets/catarata e data/catarata_arte.json.
Cenários ampliados 1,5x; *_agua.png = a pintura da água (pedras apagadas, alfa = onde há água); *_fluxo.png = correnteza (R, G direção; B queda; A espuma);
*_luz.png = só os cristais, para brilhar por cima da escuridão; peças e pedaços da pintura que cobrem o Jin. Argumento: o modelo .pth (fora do repositório)."""
import os, sys, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R + "/tools/restaura"); from sr import sessao, x4
T = R + "/tools/catarata/"; O = R + "/assets/catarata/"; S = sessao(sys.argv[1]); K = 1.5; info = {}
le = lambda n: cv2.imread(T + n)
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def grava(n, *c): cv2.imwrite(O + n + ".png", np.clip(np.dstack(c) if len(c) > 1 else c[0], 0, 255).astype(np.uint8))
def pol(P, H, W, k=1.):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(P) * k * 16)], 255, cv2.LINE_AA, 4); return m.astype(np.float32) / 255


POCAS = [[(656, 732), (690, 716), (740, 706), (780, 702), (792, 695), (850, 692), (912, 698), (916, 712), (935, 720), (995, 733), (990, 742), (926, 754), (920, 770), (880, 776), (830, 773), (812, 762), (790, 755), (700, 748), (662, 742)],
         [(660, 1148), (690, 1134), (740, 1120), (760, 1102), (830, 1098), (890, 1102), (920, 1116), (930, 1138), (985, 1146), (1022, 1158), (1024, 1172), (985, 1186), (920, 1200), (880, 1213), (840, 1212), (800, 1200), (745, 1196), (715, 1178), (710, 1160)],
         [(1604, 1181), (1625, 1170), (1650, 1168), (1674, 1174), (1682, 1181), (1660, 1190), (1630, 1193), (1610, 1188)], [(1014, 739), (1030, 733), (1056, 733), (1068, 739), (1052, 746), (1028, 746)]]
CR = {"catarata": [(123, 640, 100, 150), (310, 620, 66, 102), (645, 517, 78, 115), (1788, 497, 88, 128), (2015, 558, 62, 96), (2232, 588, 98, 148), (2483, 662, 78, 116), (605, 1078, 50, 70), (1153, 1158, 42, 54), (1999, 1060, 50, 72)],
      "caverna": [(445, 440, 98, 150), (633, 380, 72, 114), (835, 288, 108, 170), (1282, 300, 188, 240), (1588, 268, 114, 176), (1787, 345, 78, 120), (2045, 402, 104, 162), (2255, 620, 84, 126), (443, 1118, 64, 92), (1945, 1170, 56, 76), (2215, 1050, 74, 104)]}
for nome in ("catarata", "caverna"):
    im = le(nome + ".jpg"); H, W = im.shape[:2]; g = cv2.resize(x4(S, im), None, fx=K / 4, fy=K / 4, interpolation=cv2.INTER_AREA); grava(nome, g)
    hsv = cv2.cvtColor(im, cv2.COLOR_BGR2HSV).astype(np.float32); h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); f = im.astype(np.float32)
    # ---- brilho dos cristais
    m = np.zeros((H, W), np.uint8); el = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
    for x, y, rx, ry in CR[nome]:                              # o contorno de cada cristal (grabCut), com as faces brancas da ponta
        x0, y0, x1, y1 = max(x - rx - 20, 0), max(y - ry - 20, 0), min(x + rx + 20, W), min(y + ry + 20, H); c = im[y0:y1, x0:x1]; X, Y = xx[y0:y1, x0:x1] - x, yy[y0:y1, x0:x1] - y
        az = c[..., 0].astype(int) - c[..., 2]; q = (az > 45) & (v[y0:y1, x0:x1] > 150) & (h[y0:y1, x0:x1] > 93) & (h[y0:y1, x0:x1] < 128)
        gm = np.where(q, cv2.GC_PR_FGD, cv2.GC_PR_BGD).astype(np.uint8); gm[(X / (rx + 8)) ** 2 + (Y / (ry + 8)) ** 2 > 1.25] = 0; gm[((X / (rx * .42)) ** 2 + (Y / (ry * .62)) ** 2 < 1) & q] = 1
        cv2.grabCut(c, gm, None, np.zeros((1, 65)), np.zeros((1, 65)), 6, cv2.GC_INIT_WITH_MASK); a = gm & 1
        a |= ((v[y0:y1, x0:x1] > 190) & (az > 4) & (np.abs(X) < rx * .98) & (Y < ry * .25) & (Y > -ry * 1.02)).astype(np.uint8)
        if nome == "caverna" and x == 445: a[(Y > ry * .42) & (np.abs(X) > rx * (.98 - .62 * (Y / ry - .3)))] = 0
        a = cv2.morphologyEx(cv2.morphologyEx(a, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); _, l, st, _ = cv2.connectedComponentsWithStats(a); a = (l == 1 + st[1:, 4].argmax()).astype(np.uint8)
        ct, _ = cv2.findContours(a, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(m[y0:y1, x0:x1], ct, -1, 1, -1)
    m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2)
    luz = f * np.float32([1., .92, .72]) * m[..., None]; halo = cv2.GaussianBlur(luz, (0, 0), 14) * .85; grava(nome + "_luz", cv2.resize(np.minimum(luz * .8 + halo, 255), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA))
    info[nome] = {"cristais": CR[nome]}
    # ---- água
    dx = np.zeros((H, W), np.float32); dy = np.zeros((H, W), np.float32); q = np.zeros((H, W), np.float32); esp = np.zeros((H, W), np.float32)
    if nome == "catarata":
        queda = pol([(985, 78), (1130, 88), (1400, 92), (1632, 84), (1646, 300), (1652, 640), (1700, 712), (1660, 745), (1300, 770), (940, 745), (905, 712), (950, 640), (962, 330)], H, W)
        ped = np.maximum(pol([(1126, 88), (1150, 66), (1180, 68), (1202, 84), (1196, 130), (1172, 200), (1152, 232), (1136, 200)], H, W), pol([(1502, 250), (1520, 290), (1526, 350), (1512, 400), (1500, 470), (1486, 420), (1480, 340), (1488, 290)], H, W))
        rio = pol([(1130, -5), (1540, -5), (1560, 40), (1632, 70), (1632, 100), (985, 95), (1010, 66), (1120, 30)], H, W)
        zona = pol([(690, 745), (860, 690), (1760, 690), (1930, 745), (1925, 800), (2068, 890), (2055, 935), (1960, 1000), (1830, 1070), (1800, 1140), (1890, 1205), (1960, 1310), (2130, 1449), (1700, 1449), (1690, 1330), (1620, 1240), (1580, 1185), (1400, 1165), (1180, 1185), (760, 1110), (690, 1010), (600, 985), (560, 905), (590, 840), (690, 790)], H, W)
        agua = ((h > 78) & (h < 122) & (s > 42)) | ((v > 205) & (s < 70)); lago = cv2.morphologyEx((agua & (zona > .5)).astype(np.uint8), cv2.MORPH_CLOSE, el(31)); lago = cv2.morphologyEx(lago, cv2.MORPH_OPEN, el(21)); ct, _ = cv2.findContours(lago, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); lago[:] = 0; cv2.drawContours(lago, ct, -1, 1, -1); lago = (cv2.GaussianBlur(lago.astype(np.float32), (0, 0), 6) > .5).astype(np.float32)
        for P in ([(1626, 1226), (1862, 1192), (1900, 1300), (1690, 1350)], [(1430, 1172), (1465, 1118), (1535, 1118), (1604, 1176), (1612, 1222), (1560, 1200), (1500, 1184)], [(1090, 1172), (1150, 1100), (1214, 1172)]): lago = np.maximum(lago, (pol(P, H, W) > .5).astype(np.float32))      # por baixo da ponte, da samambaia pintada e do cristal também corre água
        alfa = np.maximum(np.maximum(queda, rio) * (1 - cv2.dilate(ped, np.ones((5, 5)))), cv2.GaussianBlur(cv2.erode(lago, np.ones((5, 5))), (0, 0), 2.))
        limpa = cv2.inpaint(im, (cv2.dilate(ped, np.ones((13, 13))) > .1).astype(np.uint8), 9, cv2.INPAINT_TELEA)
        bb = cv2.bilateralFilter(im, 9, 30, 7).astype(int); pd = ((bb[..., 0] - bb[..., 2] < 26) & (bb.max(2) < 196) & (alfa > .03) & (yy > 740)).astype(np.uint8); pd = cv2.morphologyEx(cv2.morphologyEx(pd, cv2.MORPH_OPEN, el(5)), cv2.MORPH_CLOSE, el(15))      # pedras dentro d'água: saem da pintura que corre e voltam paradas (leito)
        pd &= (pol([(1590, 1216), (1960, 1180), (2010, 1290), (1670, 1356)], H, W) < .5) & (pol([(1420, 1180), (1460, 1105), (1545, 1105), (1612, 1165), (1622, 1225), (1500, 1200)], H, W) < .5) & (pol([(1080, 1180), (1150, 1090), (1224, 1180)], H, W) < .5)
        for x, y, rx, ry in ((690, 968, 24, 13), (1877, 1001, 44, 22), (1800, 1013, 28, 13), (1722, 1069, 38, 19), (1720, 1115, 40, 17), (1637, 1186, 26, 15), (1795, 1391, 29, 18)): cv2.ellipse(pd, (x, y), (rx, ry), 0, 0, 360, 1, -1)
        cv2.fillPoly(pd, [np.int32([(806, 1034), (960, 1050), (1070, 1072), (1108, 1120), (1104, 1158), (900, 1148), (786, 1112)])], 1); pd &= cv2.dilate(((h > 21) & (h < 60) & (s > 64)).astype(np.uint8), el(7)) == 0; leito = np.minimum(cv2.GaussianBlur(pd.astype(np.float32), (0, 0), 2.2), (yy > 740))
        fora = ((cv2.erode(alfa, np.ones((7, 7))) < .9) & (yy > 760)).astype(np.uint8); suja = np.maximum(np.maximum(fora, cv2.dilate(pd, el(13))), cv2.dilate(np.maximum(pol([(1590, 1216), (1960, 1180), (2010, 1290), (1670, 1356)], H, W), np.maximum(pol([(1420, 1200), (1460, 1105), (1545, 1105), (1612, 1165), (1622, 1225)], H, W), pol([(1080, 1190), (1150, 1090), (1224, 1190)], H, W))), el(5)).astype(np.uint8))
        suja |= cv2.dilate(((((h > 21) & (h < 76) & (s > 66)) | ((h > 20) & (h < 62) & (s > 40))) & (yy > 880) & (cv2.dilate((alfa < .5).astype(np.uint8), el(61)) > 0)).astype(np.uint8), el(7))      # fios de capim pintados na beira
        lp = cv2.inpaint(cv2.resize(limpa, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA), cv2.dilate(cv2.resize(suja, None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST), np.ones((3, 3), np.uint8)), 6, cv2.INPAINT_TELEA); ms = cv2.GaussianBlur(suja.astype(np.float32), (0, 0), 2.5)[..., None]; limpa = (limpa * (1 - ms) + cv2.resize(lp, (W, H), interpolation=cv2.INTER_CUBIC) * ms).astype(np.uint8)
        L0, L1, L2, L3 = 640, 900, 2140, H; lt = cv2.resize(leito[L1:L3, L0:L2], None, fx=K, fy=K, interpolation=cv2.INTER_CUBIC); q0 = g[round(L1 * K):round(L1 * K) + lt.shape[0], L0 * 3 // 2:L0 * 3 // 2 + lt.shape[1]]; grava("catarata_leito", q0, lt[:q0.shape[0]] * 255); info[nome]["leito"] = [L0, L1]
        lx, ly = xx - 1300, (yy - 620) * 1.5; n = np.hypot(lx, ly) + 1; vx, vy = lx / n, ly / n                               # da queda para fora
        ox, oy = 1735 - xx, 1170 - yy; no = np.hypot(ox, oy) + 1; ko = np.exp(-(no / 330) ** 2); vx, vy = vx * (1 - ko) + ox / no * ko, vy * (1 - ko) + oy / no * ko
        fr = liso(1120, 1210, yy); vx, vy = vx * (1 - fr) + .55 * fr, vy * (1 - fr) + .83 * fr; mg = .16 + .34 * np.exp(-((yy - 700) / 120) ** 2) + .30 * ko + .55 * fr; dx, dy = vx * mg, vy * mg
        kq = liso(60, 110, yy) * (1 - liso(655, 735, yy)) * (np.abs(xx - 1305) < 365); kr = 1 - liso(60, 110, yy); dx = dx * (1 - kq) * (1 - kr); dy = dy * (1 - kq) * (1 - kr) + kq + .30 * kr; q = kq
        esp = np.exp(-(((xx - 1300) / 400) ** 4 + ((yy - 712) / 62) ** 2))
    else:
        queda = pol([(104, 540), (165, 548), (196, 620), (208, 720), (222, 800), (330, 830), (300, 900), (180, 930), (90, 880), (76, 760), (92, 640)], H, W); lago = np.maximum(pol([(96, 850), (250, 790), (420, 815), (480, 870), (430, 940), (330, 980), (200, 1000), (120, 930)], H, W),
              (((xx - 1725) / 286) ** 2 + ((yy - 852) / 128) ** 2 < 1).astype(np.float32)); alfa = np.maximum(cv2.GaussianBlur(queda, (0, 0), 3), cv2.GaussianBlur(lago, (0, 0), 7)); limpa = im; info[nome]["pocas"] = POCAS
        for P in POCAS: alfa = np.maximum(alfa, cv2.GaussianBlur(pol(P, H, W), (0, 0), 2.2))
        sj = ((cv2.erode(alfa, np.ones((9, 9))) < .92)).astype(np.uint8); lp = cv2.inpaint(cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA), cv2.dilate(cv2.resize(sj, None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST), np.ones((3, 3), np.uint8)), 5, cv2.INPAINT_TELEA); ms = cv2.GaussianBlur(sj.astype(np.float32), (0, 0), 2)[..., None]; limpa = (im * (1 - ms) + cv2.resize(lp, (W, H), interpolation=cv2.INTER_CUBIC) * ms).astype(np.uint8)      # só água na textura que corre: nenhuma pedra desce com ela
        kq = (1 - liso(790, 850, yy)) * (xx < 240) * liso(530, 560, yy); lx, ly = xx - 150, (yy - 850) * 1.6; n = np.hypot(lx, ly) + 1; per = (xx < 700); dx = np.where(per, lx / n * .30, .05) * (1 - kq); dy = np.where(per, ly / n * .30, .03) * (1 - kq) + kq; q = kq; esp = np.exp(-(((xx - 170) / 110) ** 2 + ((yy - 855) / 40) ** 2))
    ys, xs = np.where(alfa > .02); x0, x1, y0, y1 = max(0, xs.min() - 8), min(W, xs.max() + 9), max(0, ys.min() - 8), min(H, ys.max() + 9); A = np.dstack([limpa, alfa * 255])[y0:y1, x0:x1]; grava(nome + "_agua", A)
    F = np.dstack([q, .5 + .5 * dy, .5 + .5 * dx, esp]) * 255; F = cv2.GaussianBlur(F.astype(np.float32), (0, 0), 6)[y0:y1, x0:x1]; grava(nome + "_fluxo", cv2.resize(F, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)); info[nome]["agua"] = [int(x0), int(y0), int(x1 - x0), int(y1 - y0)]
    info[nome]["tam"] = [W, H]
    # ---- pedaços da pintura que ficam na ordem do Jin (contorno por fora do traço; meio da base)
    PD = {"catarata": {"c1": ((605, 1160), [(551, 1152), (550, 1128), (574, 1100), (561, 1072), (572, 1050), (584, 1040), (603, 1016), (624, 1040), (632, 1062), (650, 1068), (646, 1098), (662, 1124), (658, 1156), (610, 1170)]),
        "c2": ((1152, 1224), [(1103, 1222), (1102, 1200), (1124, 1176), (1118, 1155), (1134, 1132), (1155, 1110), (1174, 1132), (1190, 1152), (1184, 1178), (1200, 1198), (1196, 1226), (1150, 1234)]),
        "c3": ((2000, 1138), [(1945, 1136), (1943, 1110), (1962, 1094), (1954, 1062), (1974, 1030), (1999, 996), (2024, 1030), (2044, 1052), (2038, 1090), (2054, 1112), (2052, 1142), (2000, 1148)]),
        "pinho_e": ((42, 1188), [(-2, 850), (18, 830), (38, 768), (52, 830), (74, 868), (68, 890), (98, 925), (90, 945), (126, 972), (112, 990), (140, 1030), (122, 1052), (148, 1104), (92, 1112), (62, 1130), (60, 1192), (18, 1192), (22, 1130), (-2, 1124)]),
        "pinho_b": ((318, 1470), [(316, 1212), (332, 1268), (350, 1296), (342, 1312), (372, 1344), (362, 1362), (404, 1406), (392, 1452), (232, 1452), (238, 1402), (274, 1362), (264, 1342), (292, 1304), (300, 1262)]),
        "pinho_d": ((2396, 1470), [(2395, 1228), (2412, 1290), (2432, 1322), (2424, 1340), (2448, 1376), (2440, 1396), (2466, 1430), (2466, 1452), (2316, 1452), (2350, 1396), (2342, 1378), (2370, 1330), (2378, 1290)]),
        "pinho_e2": ((2546, 1470), [(2546, 1092), (2560, 1150), (2578, 1180), (2578, 1452), (2464, 1452), (2478, 1390), (2492, 1330), (2486, 1300), (2514, 1240), (2510, 1210), (2534, 1150)])},
          "caverna": {"c1": ((445, 1228), [(368, 1222), (368, 1198), (392, 1174), (384, 1130), (400, 1112), (404, 1072), (441, 1030), (482, 1070), (486, 1108), (502, 1104), (504, 1140), (490, 1172), (524, 1190), (574, 1212), (572, 1240), (510, 1244), (440, 1240)]),
        "c2": ((1945, 1276), [(1872, 1262), (1874, 1236), (1900, 1214), (1894, 1184), (1914, 1160), (1920, 1126), (1946, 1096), (1974, 1126), (1980, 1160), (1998, 1156), (1996, 1190), (1990, 1214), (2016, 1240), (2012, 1272), (1946, 1286)]),
        "c3": ((2210, 1172), [(2130, 1164), (2132, 1136), (2156, 1112), (2146, 1066), (2170, 1040), (2176, 986), (2214, 950), (2252, 988), (2256, 1034), (2282, 1026), (2284, 1066), (2262, 1108), (2292, 1140), (2290, 1168), (2210, 1184)])}}[nome]
    info[nome]["pedacos"] = {}
    for n, (base, P) in PD.items():
        P = np.float32(P) * K; a0 = np.maximum(np.floor(P.min(0)).astype(int) - 2, 0); b0 = np.minimum(np.ceil(P.max(0)).astype(int) + 3, (g.shape[1], g.shape[0])); mm = np.zeros(((b0[1] - a0[1]) * 4, (b0[0] - a0[0]) * 4), np.uint8); cv2.fillPoly(mm, [np.int32((P - a0) * 4)], 255); mm = cv2.resize(mm, (b0[0] - a0[0], b0[1] - a0[1]), interpolation=cv2.INTER_AREA)
        ps = 30; y0, y1, x0, x1 = max(a0[1] - ps, 0), min(b0[1] + ps, g.shape[0]), max(a0[0] - ps, 0), min(b0[0] + ps, g.shape[1]); gc = np.zeros((y1 - y0, x1 - x0), np.uint8); dn = gc[a0[1] - y0:b0[1] - y0, a0[0] - x0:b0[0] - x0]; dn[mm > 128] = 3; dn[cv2.erode(mm, np.ones((41, 41)) if "pinho" not in n else np.ones((31, 31))) > 128] = 1
        cv2.grabCut(np.clip(g[y0:y1, x0:x1], 0, 255).astype(np.uint8), gc, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); z = np.isin(gc, (1, 3)).astype(np.uint8); z = cv2.morphologyEx(cv2.morphologyEx(z, cv2.MORPH_CLOSE, el(9)), cv2.MORPH_OPEN, el(5)); mm = np.minimum(mm, cv2.GaussianBlur(z.astype(np.float32) * 255, (0, 0), 1.1)[a0[1] - y0:b0[1] - y0, a0[0] - x0:b0[0] - x0])
        grava("%s_%s" % (nome, n), g[a0[1]:b0[1], a0[0]:b0[0]], mm); info[nome]["pedacos"][n] = {"x": a0[0] / K, "y": a0[1] / K, "base": base}
# ---- peças soltas
im = x4(S, le("pecas.jpg")); im = cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); b, gg, r = im[..., 0], im[..., 1], im[..., 2]; k = np.minimum(r, b) - gg; a = 1 - np.clip((k - 34) / 175, 0, 1); A = a[..., None]
c = np.clip(np.where(A > .03, (im - (1 - A) * np.float32([255, 0, 255])) / np.maximum(A, .03), 0), 0, 255); bo = cv2.dilate((a < .98).astype(np.uint8), np.ones((9, 9))) > 0; lim = c[..., 1] * 1.08 + 6
for i in (0, 2): c[..., i] = np.where(bo & (np.minimum(c[..., 0], c[..., 2]) > lim), np.minimum(c[..., i], lim), c[..., i])
a = np.clip((a - .15) / .75, 0, 1); info["pecas"] = {}
for i, n in enumerate(("cristal_g", "cristal_m", "cristal_p", "cristal_f", "rocha_g", "rocha_m", "pinheiro_neve", "pinheiro", "cesto", "samambaia", "moita", "tronco")):
    x, y = (i % 4) * 672, (i // 4) * 504; qa, qc = a[y:y + 504, x:x + 672].copy(), c[y:y + 504, x:x + 672]; nn, l, st, _ = cv2.connectedComponentsWithStats((qa > .1).astype(np.uint8)); qa *= np.isin(l, [j for j in range(1, nn) if st[j, 4] > 60]); ys, xs = np.where(qa > .1); f = 26 if n in ("samambaia", "moita", "pinheiro", "pinheiro_neve") else 2
    qa, qc = [cv2.copyMakeBorder(z[ys.min():ys.max() + 1, xs.min():xs.max() + 1], 4, 0, f, f, cv2.BORDER_REPLICATE if z.ndim == 3 else cv2.BORDER_CONSTANT) for z in (qa, qc)]; grava("p_" + n, qc, qa * 255); info["pecas"][n] = [qa.shape[1], qa.shape[0]]
json.dump(info, open(R + "/data/catarata_arte.json", "w")); print(info["pecas"], info["catarata"]["agua"], info["caverna"]["agua"])
