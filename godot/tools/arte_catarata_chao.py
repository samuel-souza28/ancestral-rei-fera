#!/usr/bin/env python3
"""Chão da Catarata de Cristal com a receita do Bosque. 1) `molde`: da pintura sai onde há grama e terra -> /tmp/catchao/bioma.bin e mapa.png;
2) `godot -- --catchao=/tmp/catchao` pinta os blocos com ground_paint.gdshader; 3) `monta`: junta em assets/catarata/catarata_chao.png,
recorta as pedras da pintura (assets/catarata/catarata_r*.png, data/catarata_arte.json) e espalha capim e plantas (data/catarata_capim.json)."""
import os, sys, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = "/tmp/catchao/"; os.makedirs(D, exist_ok=True); E = .88
el = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
im = cv2.imread(R + "/tools/catarata/catarata.jpg"); H, W = im.shape[:2]; GW, GH = round(W * E), round(H * E)
def pol(*Q):
    m = np.zeros((H, W), np.uint8)
    for P in Q: cv2.fillPoly(m, [np.int32(P)], 1)
    return m
def grande(m, n, val):                                        # tira manchas menores que n
    k, l, st, _ = cv2.connectedComponentsWithStats((m == val).astype(np.uint8))
    for i in range(1, k):
        if st[i, 4] < n: m[l == i] = 1 - val
    return m
# pé do paredão (daí para baixo é gramado do Bosque) e as rochas dos cristais, que ficam por cima dele
PE_E = [(0, 712), (60, 706), (240, 698), (400, 676), (460, 668), (560, 642), (720, 626), (766, 624), (900, 632), (930, 636), (934, 654), (900, 672), (840, 690), (560, 720), (300, 810), (0, 830)]
PE_D = [(1722, 650), (1760, 640), (1880, 626), (1945, 626), (2080, 650), (2140, 655), (2330, 692), (2400, 700), (2576, 748), (2576, 820), (2300, 800), (2100, 760), (1960, 690), (1812, 690), (1790, 670), (1728, 664)]
ROCHAS = [[(18, 812), (20, 765), (34, 712), (48, 690), (58, 640), (192, 640), (202, 690), (216, 714), (224, 750), (244, 786), (242, 802), (200, 806), (175, 812), (158, 816), (95, 816)], [(230, 714), (238, 680), (256, 668), (262, 620), (362, 620), (368, 670), (386, 712), (384, 720), (352, 724), (346, 742), (316, 743), (288, 734), (284, 716)],
          [(456, 666), (468, 640), (477, 625), (510, 611), (541, 621), (561, 646), (579, 659), (590, 672), (582, 683), (555, 681), (545, 687), (480, 681)], [(552, 628), (561, 596), (572, 580), (600, 566), (690, 566), (713, 598), (728, 628), (724, 638), (690, 648), (668, 655), (610, 655), (604, 646), (575, 650), (556, 640)],
          [(1692, 650), (1696, 620), (1711, 580), (1735, 562), (1840, 556), (1864, 580), (1874, 625), (1870, 641), (1850, 648), (1822, 654), (1800, 664), (1768, 660), (1745, 657)], [(1844, 656), (1855, 629), (1875, 614), (1896, 614), (1914, 629), (1926, 655), (1916, 666), (1874, 668)],
          [(1946, 657), (1950, 630), (1964, 612), (1985, 598), (2050, 596), (2068, 610), (2082, 640), (2090, 660), (2078, 666), (2050, 670), (2030, 670), (2000, 674), (1988, 666)], [(2108, 742), (2110, 712), (2128, 686), (2150, 667), (2165, 638), (2300, 638), (2324, 670), (2344, 705), (2346, 723), (2322, 730), (2292, 736), (2287, 757), (2264, 778), (2200, 781), (2160, 766)],
          [(2400, 772), (2408, 745), (2430, 717), (2455, 703), (2520, 703), (2547, 719), (2562, 754), (2566, 767), (2532, 774), (2527, 792), (2512, 804), (2453, 800), (2438, 777)], [(2088, 758), (2092, 748), (2108, 744), (2124, 756), (2122, 766), (2094, 766)]]
FLORES = [(572, 623, 13), (601, 626, 13), (585, 645, 14), (594, 652, 13), (2251, 752, 11), (2300, 730, 18), (2316, 716, 12), (2336, 730, 14), (168, 1132, 15), (204, 1114, 13), (236, 1134, 11)]
def verde(q):                                                 # planta pintada: folhas e capim
    h, s, _ = cv2.split(cv2.cvtColor(q, cv2.COLOR_BGR2HSV)); return ((h > 21) & (h < 86) & (s > 66)).astype(np.uint8)
def suave(q):                                                 # também os fios claros e as manchas de musgo desbotadas
    h, s, _ = cv2.split(cv2.cvtColor(q, cv2.COLOR_BGR2HSV)); return ((h > 25) & (h < 80) & (s > 36)).astype(np.uint8)
def cristal(q):                                               # os cristais nunca são tocados pela limpeza
    h, s, v = cv2.split(cv2.cvtColor(q, cv2.COLOR_BGR2HSV)); m = ((h > 88) & (h < 135) & (s > 62) & (v > 105)).astype(np.uint8); m = grande(cv2.morphologyEx(m, cv2.MORPH_OPEN, el(7)), 1500, 1); return cv2.dilate(cv2.morphologyEx(m, cv2.MORPH_CLOSE, el(31)), el(9))
def seca(q, lim=None, chao=None):                                        # tira o capim pintado de cima de uma pedra recortada e fecha os dentes que ele deixava no contorno
    q = cv2.copyMakeBorder(q, 20, 20, 20, 20, cv2.BORDER_REPLICATE); q[:20, :, 3] = q[-20:, :, 3] = 0; q[:, :20, 3] = q[:, -20:, 3] = 0; a = (q[..., 3] > 127).astype(np.uint8); b = cv2.morphologyEx(cv2.copyMakeBorder(a, 30, 30, 30, 30, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, el(31)); b = (cv2.GaussianBlur(b.astype(np.float32), (0, 0), 4) > .5).astype(np.uint8)[30:-30, 30:-30]; c = q[..., :3].copy(); cz = cristal(c); b |= a & cz
    if lim is not None: b &= cv2.copyMakeBorder(lim, 20, 20, 20, 20, cv2.BORDER_CONSTANT)
    v = cv2.dilate(suave(c) & b, el(7)) | (b & (1 - cv2.erode(a, el(3)))); v &= cv2.dilate(b, el(5)) & (1 - cz); fora = 1 - cv2.dilate(b, el(3)); k = cv2.inpaint(c, v | (fora & cv2.dilate(b, el(25))), 5, cv2.INPAINT_TELEA); vs = cv2.GaussianBlur(v.astype(np.float32), (0, 0), 1)[..., None]; c = np.uint8(c * (1 - vs) + k * vs)
    li = (b - cv2.erode(b, np.ones((3, 3), np.uint8), iterations=2)) & (1 - cz)
    if chao is not None: li &= cv2.copyMakeBorder(chao, 20, 20, 20, 20, cv2.BORDER_REPLICATE)
    n = np.maximum(cv2.GaussianBlur(b * 255, (0, 0), 1.0), q[..., 3] * b); bo = cv2.GaussianBlur(li.astype(np.float32), (0, 0), .9)[..., None] * .85; c = np.uint8(c * (1 - bo) + np.float32([50, 44, 42]) * bo)      # contorno escuro, como no resto da pintura
    return np.dstack([c, n])[20:-20, 20:-20]
def rochas(G, g):                                                # rochas e cristais do pé do paredão, sem as plantas da pintura
    m = np.zeros(G.shape[:2], np.uint8); a = m.copy()
    for x, y, r in FLORES: cv2.circle(m, (round(x * 1.5), round(y * 1.5)), round(r * 1.5), 1, -1)
    q = cv2.inpaint(G, m, 7, cv2.INPAINT_TELEA)
    for P in ROCHAS: cv2.fillPoly(a, [np.int32(np.float32(P) * 1.5)], 1)
    lim = a.copy(); a &= 1 - cv2.dilate(verde(cv2.GaussianBlur(q, (0, 0), 1)), el(3)); a = grande(grande(cv2.morphologyEx(a, cv2.MORPH_OPEN, el(7)), 500, 1), 60, 0); z = slice(790, 1240); gg = cv2.dilate(cv2.resize(g, G.shape[1::-1], interpolation=cv2.INTER_NEAREST), el(9)); gg &= 1 - cv2.dilate(np.uint8(gg == 0), el(3)) | 1; r = np.zeros(G.shape[:2] + (4,), np.uint8); r[z] = seca(np.dstack([q, a * 255])[z], lim[z], gg[z]); return q, r
def limpa(G, g):                                              # base sem planta nenhuma perto do chão: parede de pedra no lugar das folhas, pedra ou água no lugar do capim da beira
    q = G.astype(np.float32); H_, W_ = G.shape[:2]
    D_ = [([(0, 600), (40, 620), (56, 730), (0, 730)], (0, -175)), ([(196, 620), (262, 620), (262, 722), (196, 722)], (6, -190)), ([(362, 610), (480, 600), (484, 700), (376, 710)], (20, -150)), ([(498, 528), (604, 528), (604, 590), (566, 660), (490, 650)], (-60, -140)),
        ([(1642, 540), (1714, 548), (1714, 664), (1640, 664)], (250, -180)), ([(1864, 532), (1954, 532), (1960, 650), (1864, 650)], (0, -140)), ([(2070, 580), (2150, 580), (2156, 676), (2070, 676)], (0, -130)), ([(2314, 620), (2424, 610), (2428, 716), (2330, 716)], (10, -130)), ([(2534, 670), (2580, 670), (2580, 770), (2550, 770)], (-6, -140))]
    cz = cristal(G)
    for P, (dx, dy) in D_:
        m = np.zeros((H_, W_), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(P) * 1.5)], 1); src = cv2.warpAffine(G, np.float32([[1, 0, -dx * 1.5], [0, 1, -dy * 1.5]]), (W_, H_), borderMode=cv2.BORDER_REFLECT).astype(np.float32); ci = src.mean(2); k = cv2.GaussianBlur(m.astype(np.float32), (0, 0), 9)[..., None]; k = k * (1 - cv2.GaussianBlur(cz.astype(np.float32), (0, 0), 1.5)[..., None])
        k = k * (.7 if dx == 250 else 1); q = q * (1 - k) + src * (.95 if dx == 250 else .86) * k
    q = np.uint8(np.clip(q, 0, 255)); yy = np.arange(H_)[:, None]; gg = cv2.resize(g, (W_, H_), interpolation=cv2.INTER_NEAREST); r = suave(q) & (1 - gg) & (yy > 555 * 1.5) & cv2.dilate(gg, el(161)); hq, sq, vq = cv2.split(cv2.cvtColor(G, cv2.COLOR_BGR2HSV)); xx = np.arange(W_)[None]; fio = (hq > 19) & (hq < 62) & (sq > 44) & ((hq > 27) | (xx < 2000)); r = np.where((yy > 1350) & ((xx < 2100) | (hq > 27)), (r | (fio & (1 - gg) & cv2.dilate(gg, el(121)))).astype(np.uint8), cv2.morphologyEx(r, cv2.MORPH_OPEN, el(3))).astype(np.uint8); r = cv2.dilate(r, el(9)) & (1 - cz); cv2.circle(r, (3594, 1017), 24, 1, -1); cv2.fillPoly(r, [np.int32(np.float32([(734, 614), (738, 572), (770, 566), (773, 598), (764, 616)]) * 1.5)], 1)
    fl = np.zeros((H_, W_), np.uint8); cv2.fillPoly(fl, [np.int32(np.float32([(836, 560), (905, 565), (950, 580), (950, 650), (900, 644), (836, 632)]) * 1.5)], 1); r |= fl & cv2.dilate((cv2.cvtColor(G, cv2.COLOR_BGR2GRAY) > 150).astype(np.uint8), el(9)); r |= gg & cv2.dilate(1 - gg, el(101))
    p = cv2.inpaint(cv2.resize(q, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA), cv2.resize(r, None, fx=.5, fy=.5, interpolation=cv2.INTER_NEAREST), 5, cv2.INPAINT_TELEA); k = cv2.GaussianBlur(r.astype(np.float32), (0, 0), 1.5)[..., None]; q = q * (1 - k) + cv2.resize(p, (W_, H_), interpolation=cv2.INTER_CUBIC) * k
    ms = cv2.GaussianBlur((suave(G) & (yy < 830)).astype(np.float32), (0, 0), 1.5)[..., None]; li = cv2.cvtColor(G, cv2.COLOR_BGR2GRAY)[..., None] / 255.; q = q * (1 - ms * .75) + (np.float32([8, 26, 10]) + li ** 1.2 * np.float32([44, 142, 62])) * ms * .75      # o musgo do alto fica no verde do Bosque
    return np.uint8(np.clip(q, 0, 255))
def molde():
    h, s, v = cv2.split(cv2.cvtColor(cv2.bilateralFilter(im, 7, 30, 5), cv2.COLOR_BGR2HSV))
    Z = pol([(0, 800), (90, 812), (250, 806), (262, 738), (390, 744), (470, 690), (560, 690), (600, 652), (742, 632), (772, 606), (905, 596), (955, 640), (960, 680), (850, 700), (700, 745), (560, 860), (540, 930), (600, 985), (690, 1000), (735, 1060), (770, 1110), (880, 1140), (1010, 1160), (1180, 1172), (1330, 1162), (1440, 1168), (1530, 1178), (1590, 1204), (1625, 1238), (1690, 1340), (1770, 1449), (0, 1449)],
            [(1650, 610), (1710, 650), (1830, 668), (1950, 660), (2100, 700), (2110, 735), (2320, 775), (2420, 770), (2576, 800), (2576, 1449), (2150, 1449), (1900, 1240), (1780, 1130), (1800, 1080), (1960, 1000), (2100, 880), (1900, 740), (1660, 660)])
    g = (((h >= 8) & (h <= 52) & (s > 72) & (v > 78)) & (Z > 0)).astype(np.uint8); g = cv2.morphologyEx(cv2.morphologyEx(g, cv2.MORPH_CLOSE, el(9)), cv2.MORPH_OPEN, el(7))
    g |= pol([(0, 850), (120, 850), (300, 1000), (300, 1160), (330, 1200), (600, 1300), (600, 1449), (0, 1449)], [(96, 846), (100, 824), (122, 814), (150, 826), (154, 848)], [(1935, 1030), (1960, 1000), (2000, 990), (2060, 990), (2060, 1060), (1940, 1060)], [(2476, 806), (2576, 806), (2576, 900), (2476, 870)], [(540, 1000), (670, 1000), (710, 1172), (540, 1180)], [(1085, 1186), (1215, 1186), (1215, 1244), (1085, 1244)],
             [(1430, 1172), (1530, 1182), (1590, 1208), (1626, 1242), (1600, 1262), (1430, 1240)], [(1560, 1250), (1628, 1236), (1694, 1336), (1600, 1350)], [(1874, 1206), (1960, 1196), (2010, 1275), (1928, 1296)], [(1946, 1040), (2060, 1000), (2070, 1160), (1880, 1160), (1880, 1100)], [(2262, 790), (2436, 790), (2436, 864), (2262, 864)], [(2030, 716), (2130, 740), (2130, 776), (2030, 756)], [(2280, 1200), (2576, 1080), (2576, 1449), (2300, 1449)], [(1540, 1380), (1630, 1380), (1630, 1440), (1540, 1440)])
    g &= 1 - pol([(1630, 1232), (1874, 1198), (1926, 1296), (1696, 1340)]); g = grande(grande(g, 700, 0), 1500, 1)
    g |= pol(PE_E, PE_D) & (1 - pol([(770, 560), (905, 560), (905, 629), (770, 629)]))
    vd = verde(im); perto = cv2.dilate(g, el(33)); yy = np.arange(H)[:, None]; g2 = cv2.morphologyEx(cv2.morphologyEx(g | (vd & perto & (yy > 640)), cv2.MORPH_CLOSE, el(9)), cv2.MORPH_OPEN, el(27)); g2 = cv2.GaussianBlur(g2.astype(np.float32), (0, 0), 3) > .5; g2 = g2.astype(np.uint8); g = grande(g2 & (1 - pol([(1630, 1232), (1874, 1198), (1926, 1296), (1696, 1340)])), 700, 0)
    t = ((h < 24) & (s > 72) & (v > 135)).astype(np.uint8); t = cv2.morphologyEx(cv2.morphologyEx(t, cv2.MORPH_CLOSE, el(25)), cv2.MORPH_OPEN, el(25)); t |= pol([(0, 1272), (110, 1252), (180, 1212), (300, 1206), (330, 1300), (230, 1340), (150, 1376), (0, 1449)], [(840, 1230), (930, 1230), (930, 1300), (840, 1300)], [(1560, 1262), (1640, 1248), (1694, 1322), (1600, 1326)], [(1880, 1214), (1960, 1214), (1996, 1262), (1926, 1278)])
    np.savez_compressed(D + "molde.npz", g=g, t=t)
    x = 1 - cv2.GaussianBlur(t.astype(np.float32), (0, 0), 9); nx, ny = 5 * 128 + 8, 3 * 128 + 8                       # grade de 4 px do mundo, a partir de (-14, -14)
    mx, my = np.meshgrid((np.arange(nx) * 4 - 14) / E, (np.arange(ny) * 4 - 14) / E); x = cv2.remap(x, np.float32(mx), np.float32(my), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
    rg = np.random.default_rng(9); r = lambda k: cv2.resize(rg.random((ny // k + 2, nx // k + 2)).astype(np.float32), (nx, ny), interpolation=cv2.INTER_CUBIC) - .5
    b = np.clip(.34 + .30 * (x * 2.3 - .65) + r(5) * .13 + r(14) * .46 * np.clip(x * 2 - .8, 0, 1), 0, 1); b.astype(np.float32).tofile(D + "bioma.bin")
    o = im.copy(); o[g > 0] = (o[g > 0] * .4 + np.array([40, 150, 30]) * .6).astype(np.uint8); o[(t & g) > 0] = (im[(t & g) > 0] * .4 + np.array([10, 25, 130]) * .6).astype(np.uint8); cv2.imwrite(D + "mapa.png", o)
# pedras da pintura: contorno por fora, meio da base e raios da colisão no mundo (0 = fora do caminho)
PEDRAS = {"r1": ([(92, 1010), (178, 1008), (212, 1040), (246, 1108), (234, 1138), (150, 1150), (90, 1146)], (172, 1136), 60, 17), "r2": ([(232, 1068), (262, 1064), (296, 1100), (282, 1118), (232, 1116)], (264, 1110), 25, 8),
    "r4": ([(1430, 1174), (1474, 1170), (1526, 1200), (1524, 1232), (1434, 1232)], (1479, 1222), 37, 11), "r5": ([(642, 1134), (672, 1130), (704, 1152), (698, 1172), (646, 1172)], (673, 1164), 24, 8), "r6": ([(390, 1392), (430, 1366), (500, 1366), (560, 1410), (568, 1449), (384, 1449)], (480, 1470), 0, 0),
    "r7": ([(1548, 1384), (1590, 1380), (1626, 1412), (1616, 1436), (1552, 1436)], (1587, 1424), 32, 10), "r8": ([(2266, 830), (2300, 772), (2330, 758), (2400, 764), (2440, 830), (2412, 862), (2330, 858)], (2348, 846), 70, 19), "r9": ([(2032, 716), (2060, 702), (2100, 728), (2094, 748), (2036, 746)], (2065, 740), 27, 9),
    "r11": ([(1884, 1106), (1906, 1096), (1932, 1112), (1926, 1132), (1888, 1130)], (1909, 1124), 17, 6), "r12": ([(88, 820), (120, 804), (158, 822), (156, 850), (92, 850)], (124, 842), 27, 8), "r14": ([(160, 1222), (185, 1212), (218, 1232), (212, 1256), (164, 1254)], (189, 1248), 22, 7)}
def recorta(g, P, K):                                         # g: pintura ampliada K vezes
    P = np.float32(P) * K; a0 = np.maximum(np.floor(P.min(0)).astype(int) - 2, 0); b0 = np.minimum(np.ceil(P.max(0)).astype(int) + 3, (g.shape[1], g.shape[0])); s = 30
    y0, y1, x0, x1 = max(a0[1] - s, 0), min(b0[1] + s, g.shape[0]), max(a0[0] - s, 0), min(b0[0] + s, g.shape[1]); c = g[y0:y1, x0:x1]; mm = np.zeros(c.shape[:2], np.uint8); cv2.fillPoly(mm, [np.int32(P - (x0, y0))], 1)
    h, sa, v = cv2.split(cv2.cvtColor(c, cv2.COLOR_BGR2HSV)); cinza = (sa < 72) & (v < 235); gc = np.where(mm > 0, np.where(cinza, 3, 2), 0).astype(np.uint8); d = cv2.erode(mm, np.ones((9, 9))); gc[(d > 0) & (cv2.erode(cinza.astype(np.uint8), np.ones((9, 9))) > 0)] = 1
    cv2.grabCut(c, gc, None, np.zeros((1, 65)), np.zeros((1, 65)), 5, cv2.GC_INIT_WITH_MASK); z = np.isin(gc, (1, 3)).astype(np.uint8); z = cv2.morphologyEx(cv2.morphologyEx(z, cv2.MORPH_CLOSE, el(11)), cv2.MORPH_OPEN, el(9)); z = grande(z, 600, 0); k, l, st, _ = cv2.connectedComponentsWithStats(z); z = (l == 1 + st[1:, 4].argmax()).astype(np.float32)
    a = cv2.GaussianBlur(z, (0, 0), 1.1); ys, xs = np.where(a > .02); X0, X1, Y0, Y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    return np.dstack([c, a * 255])[Y0:Y1, X0:X1].astype(np.uint8), (x0 + X0) / K, (y0 + Y0) / K
def capim(g, t):                                              # tufos altos em moitas, mais na beira do paredão, do caminho e do lago; e as plantas do Bosque
    rg = np.random.default_rng(23); livre = g & (1 - t); dp = cv2.distanceTransform(1 - (t & g), cv2.DIST_L2, 5); db = cv2.distanceTransform(cv2.copyMakeBorder(g, 0, 1, 0, 0, cv2.BORDER_REPLICATE), cv2.DIST_L2, 5)[:-1]; T, F, C = [], [], []
    obs = [(b[0] * E, b[1] * E, rx) for _, b, rx, ry in PEDRAS.values() if rx] + [(605 * E, 1160 * E, 46), (1152 * E, 1224 * E, 40), (2000 * E, 1138 * E, 46), (1160 * E, 1400 * E, 90)]
    def bom(x, y, pc, pb): return 4 < x < GW - 4 and 4 < y < GH - 2 and livre[int(y), int(x)] and dp[int(y), int(x)] > pc and db[int(y), int(x)] > pb and all(((x - a) / (r + 8)) ** 2 + ((y - b) / (r * .5 + 6)) ** 2 > 1 for a, b, r in obs)
    n = 0
    while len(C) < 74 and n < 90000:
        n += 1; x, y = rg.uniform(0, GW), rg.uniform(560, GH)
        if not bom(x, y, 14, 5): continue
        beira = min(dp[int(y), int(x)], db[int(y), int(x)] * 1.4)
        if rg.random() > np.exp(-(beira / 34) ** 2) + .10 or any((x - a) ** 2 + ((y - b) * 1.6) ** 2 < 58 ** 2 for a, b in C): continue
        C.append((x, y)); gr = rg.random() < .55; e0 = rg.uniform(1.35, 1.85) if gr else rg.uniform(.95, 1.2)
        for k in range(rg.integers(3, 8)):
            a, b = x + rg.normal(0, 21 * e0 ** .5), y + rg.normal(0, 8 * e0 ** .5); e = e0 * rg.uniform(.72, 1.05)
            if bom(a, b, 9 * e, 2) and all(0 <= int(a + u * e) < GW and g[int(b - w), int(a + u * e)] for u in (-15, -8, 0, 8, 15) for w in (0, 5)): T.append([76000 + round(a), round(b), int(rg.integers(0, 5) if e > .9 else rg.integers(3, 7)), round(rg.uniform(0, 6.28), 2), round(e, 2)])
    n = 0
    while len(F) < 120 and n < 60000:
        n += 1; x, y = rg.uniform(0, GW), rg.uniform(560, GH)
        if bom(x, y, 16, 20) and not any((x - q[0] + 76000) ** 2 + ((y - q[1]) * 1.7) ** 2 < 46 ** 2 for q in F): F.append([76000 + round(x), round(y), int(rg.choice([4, 5, 6, 7, 5, 7, 0, 1, 2, 3, 8, 10])), 0, round(rg.uniform(.85, 1.35), 2), round(rg.uniform(0, 16), 2), round(rg.uniform(.7, 1.3), 2), int(rg.integers(0, 2)), 0])
    n = 0; R0 = []
    while len(R0) < 170 and n < 60000:                         # capim rasteiro
        n += 1; x, y = rg.uniform(0, GW), rg.uniform(560, GH)
        if bom(x, y, 6, 18) and not any((x - q[0] + 76000) ** 2 + ((y - q[1]) * 1.7) ** 2 < 34 ** 2 for q in R0): R0.append([76000 + round(x), round(y), int(rg.integers(0, 178)), 1, round(rg.uniform(.85, 1.3), 2), round(rg.uniform(0, 8), 2), round(rg.uniform(.85, 1.2), 2), int(rg.integers(0, 2)), 0])
    F += R0
    T += [[76000 + x, y, v, f_, e] for x, y, v, f_, e in ((1474, 1190, 5, .4, .95), (1488, 1199, 6, 2.1, .9), (1739, 1152, 5, 1.2, .95), (1752, 1160, 6, 3.3, 1.0)) if g[y - 2, x]]      # capim baixo nas duas pontas da viga
    json.dump({"tufts": T, "plantas": F}, open(R + "/data/catarata_capim.json", "w")); print(len(C), "moitas", len(T), "tufos", len(F), "plantas")
def ponte(G):                                                 # a ponte vira peça: contorno limpo, tábuas inteiras nas pontas (cópias das boas, apoiadas na terra) e pregos
    Q = np.float32; X0, Y0, X1, Y1 = 2260, 1740, 3080, 2060; S = 4
    def masc(P):
        m = np.zeros(((Y1 - Y0) * S, (X1 - X0) * S), np.uint8); cv2.fillPoly(m, [np.int32((Q(P) - (X0, Y0)) * S)], 255, cv2.LINE_AA); return cv2.resize(m, (X1 - X0, Y1 - Y0), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255
    f = G[Y0:Y1, X0:X1].astype(np.float32); B = [(2442, 1867), (2448, 1861), (2484, 1856), (2491, 1862), (2551, 1970), (2552, 1984), (2509, 1991), (2505, 1977)]; Z = [(2843, 1812), (2848, 1808), (2882, 1801), (2888, 1807), (2971, 1904), (2970, 1914), (2928, 1922), (2925, 1912)]
    corpo = masc([(2446, 1862), (2484, 1856), (2490, 1861), (2494, 1855), (2527, 1850), (2533, 1855), (2538, 1848), (2576, 1843), (2583, 1849), (2623, 1839), (2628, 1843), (2632, 1839), (2670, 1834), (2673, 1838), (2676, 1830), (2714, 1824), (2719, 1829), (2723, 1822), (2754, 1817), (2759, 1823), (2764, 1817), (2800, 1811), (2845, 1808), (2882, 1801), (2888, 1807), (2971, 1904), (2970, 1914), (2952, 1927), (2800, 1957), (2600, 1987), (2548, 1998), (2508, 2001)])
    c, a = f.copy(), corpo.copy()
    vg = np.maximum(masc([(2352, 1888), (2446, 1866), (2510, 1994), (2414, 2008)]), masc([(2880, 1806), (2926, 1799), (3008, 1900), (2960, 1914)])); c = c * (1 - vg) + Q([30, 42, 60]) * vg * (1 - corpo) + c * vg * corpo; a = np.maximum(a, vg)
    for P, dx, dy, lz in ((Z, 43, -7, .97), (B, -96, 18, .95), (B, -48, 9, 1.03)):
        m = masc(P); T = Q([[1, 0, dx], [0, 1, dy]]); q = cv2.warpAffine(f, T, (X1 - X0, Y1 - Y0)) * lz; m = cv2.warpAffine(m, T, (X1 - X0, Y1 - Y0))[..., None]; c = c * (1 - m) + q * m; a = np.maximum(a, m)
    c = np.clip(c, 0, 255).astype(np.uint8); ps = [((2468, 1874), (2527, 1963)), ((2513, 1868), (2575, 1956)), ((2560, 1861), (2623, 1947)), ((2609, 1857), (2671, 1941)), ((2653, 1851), (2717, 1934)), ((2697, 1844), (2764, 1925)), ((2741, 1836), (2811, 1917)), ((2783, 1829), (2858, 1906)), ((2826, 1825), (2899, 1899)), ((2868, 1816), (2942, 1897))]
    ps = [((ps[0][0][0] - k * 48, ps[0][0][1] + 9 * k), (ps[0][1][0] - k * 48, ps[0][1][1] + 9 * k)) for k in (2, 1)] + ps + [((2911, 1809), (2985, 1890))]
    for pr in ps:
        for (x, y) in pr:
            for u in (-10, 10):
                p = (round((x + u - X0) * 16), round((y - u * .15 - Y0) * 16)); cv2.circle(c, (p[0] + 6, p[1] + 10), 40, (52, 74, 100), -1, cv2.LINE_AA, 4); cv2.circle(c, p, 34, (38, 44, 54), -1, cv2.LINE_AA, 4); cv2.circle(c, (p[0] - 9, p[1] - 11), 11, (140, 150, 160), -1, cv2.LINE_AA, 4)
    # viga: feita com a madeira das próprias tábuas (veio, cor da face e da testa, contorno). Acaba em diagonal na beira da terra, à esquerda, e num corte leve onde começa a terra, à direita
    xs = np.arange(X0, X1).astype(np.float32); topo = 1993 - (xs - 2510) * .1625; YY = np.arange(Y0, Y1)[:, None].astype(np.float32); d = YY - topo[None]; HF, HT = 15., 11.; VD = 2945 - np.clip(d, 0, 26) * .27; esq = 2519 + np.clip(d, 0, 26) * .95
    dentro = np.clip(xs[None] - esq, 0, 1) * np.clip(VD - xs[None], 0, 1); larg, passo = 118., 96.; soma = np.zeros(f.shape, np.float32); peso = np.zeros(d.shape, np.float32); eixos = [ps[k] for k in (5, 8, 3, 10, 6, 9)]
    for n in range(6):                                         # trechos de tábuas diferentes, emendados sem costura ao longo da viga
        (tx, ty), (bx, by) = eixos[n]; L = np.hypot(bx - tx, by - ty); ux, uy = (bx - tx) / L, (by - ty) / L; u = xs[None] - (2512 + n * passo) + 0 * d; w = np.clip((u + 10) / 20, 0, 1) * np.clip((larg - 12 - u) / 20, 0, 1); v = (d - HF / 2) * 1.5; v = np.where(d > HF, (d - HF - HT / 2) * 1.5, v); q = 4 + np.clip(u, 0, 110) / 110 * (L - 10)
        px, py = tx + ux * q - v * .97 - X0, ty + uy * q + v * .24 - Y0; am = cv2.remap(f, np.float32(px), np.float32(py), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); soma += am * w[..., None]; peso += w
    mad = soma / np.maximum(peso, 1e-3)[..., None]; testa = np.median(np.float32([f[int(b_[1] - Y0 + 15) + o_, int(b_[0] - X0) + e_] for _, b_ in ps[3:10] for o_ in (-1, 0, 1) for e_ in range(-8, 14, 3)]), 0); face = np.median(mad[(d > 2) & (d < HF - 2) & (dentro > .9)], 0); LI = Q((30, 42, 60))
    viga = np.where((d < HF)[..., None], mad * .97, mad * (testa / face)); traço = np.maximum.reduce([np.clip(1.9 - np.abs(d + .6), 0, 1), np.clip(1.5 - np.abs(d - HF), 0, 1) * .85, np.clip(1.9 - np.abs(d - HF - HT), 0, 1), np.clip(2.4 - np.abs(xs[None] - esq - 1.5), 0, 1), np.clip(2.2 - np.abs(xs[None] - VD + 1.8), 0, 1) + 0 * d])
    viga = viga * (1 - traço[..., None]) + LI * traço[..., None]; viga = cv2.GaussianBlur(np.float32(viga), (0, 0), .55)
    viga *= (1 - .52 * np.exp(-np.maximum(xs[None] - esq, 0) / 20) - .52 * np.exp(-np.maximum(VD - xs[None], 0) / 20))[..., None]      # as pontas somem na sombra da terra
    al = a[..., 0]; cor = c.astype(np.float32); al = al * (1 - np.clip(d - 3, 0, 1) * np.clip(2545 - xs, 0, 1)); k = (np.clip(d + 2.5, 0, 1) * np.clip(HF + HT + 2 - d, 0, 1) * dentro)[..., None]; cor = cor * (1 - k) + viga * k; al = np.maximum(al * (1 - np.clip(d - 3, 0, 1)), k[..., 0])
    fr = np.clip(d + 9, 0, 1) * np.clip(2 - d, 0, 1) * np.clip(xs[None] - 2540, 0, 1) * np.clip(VD - xs[None], 0, 1); fr = fr * (1 - al); cor = cor + (LI - cor) * (fr / np.maximum(al + fr, 1e-3))[..., None]; al = al + fr      # sem fresta entre a viga e as tábuas
    som = np.clip(1 - np.maximum(d, 0) / 8, 0, 1) * .42 * k[..., 0]; cor *= 1 - som[..., None]                       # sombra das tábuas em cima da viga
    pg = np.uint8(np.clip(cor, 0, 255))
    for x in (2580, 2664, 2748, 2832, 2914):
        p = (round((x - X0) * 16), round((1993 - (x - 2510) * .1625 + 8 - Y0) * 16)); cv2.circle(pg, (p[0] + 6, p[1] + 10), 38, (52, 74, 100), -1, cv2.LINE_AA, 4); cv2.circle(pg, p, 32, (38, 44, 54), -1, cv2.LINE_AA, 4); cv2.circle(pg, (p[0] - 9, p[1] - 11), 11, (140, 150, 160), -1, cv2.LINE_AA, 4)
    cor = pg.astype(np.float32); terra_ = np.clip((xs[None] - 2412) / 14, 0, 1) * np.clip(esq + 1 - xs[None], 0, 1) + np.clip(xs[None] - VD, 0, 1) * np.clip((3012 - xs[None]) / 14, 0, 1); s_ = np.clip(1 - np.maximum(d, 0) / 16, 0, 1) * .66 * terra_ * (d > -16)      # sombra das tábuas na terra, dos dois lados
    db = d - HF - HT; ag = np.clip(db + 1, 0, 1) * np.clip(1 - np.maximum(db, 0) / 26, 0, 1) ** 1.4 * .62 * np.clip((xs[None] - esq - 6) / 16, 0, 1) * np.clip((VD - 2 - xs[None]) / 16, 0, 1); s_ = cv2.GaussianBlur(np.float32(np.maximum(s_, ag)), (0, 0), 1.2) * (1 - al)      # e da viga na água: a ponte fica acima dela
    cor = cor * al[..., None] + Q((26, 24, 14)) * s_[..., None]; al = al + s_; cor /= np.maximum(al, 1e-3)[..., None]
    c = np.uint8(np.clip(cor, 0, 255)); a = al[..., None]
    cv2.imwrite(R + "/assets/catarata/catarata_ponte.png", np.dstack([c, np.uint8(a * 255)])); return X0 / 1.5, Y0 / 1.5
# água que desce na boca da caverna e escorre até o lago, no risco do Samuel (px da arte). A pintura é a da água de dentro da caverna
CORTINA = [(843, 411), (826, 428), (812, 452), (806, 490), (806, 545), (811, 580), (807, 600), (799, 614), (820, 622), (852, 626), (884, 621), (903, 611), (908, 580), (912, 555), (915, 520), (910, 498), (903, 468), (895, 441), (880, 424), (862, 414)]
REGATO = [(803, 604), (798, 622), (808, 640), (806, 662), (812, 680), (827, 694), (834, 706), (828, 722), (833, 738), (870, 742), (948, 716), (944, 704), (931, 690), (937, 670), (935, 655), (924, 645), (911, 632), (902, 618), (902, 604)]
def regato():
    C = cv2.imread(R + "/tools/catarata/caverna.jpg").astype(np.float32); Q = np.float32; rg = np.random.default_rng(12)
    def fig(nome, P, x0, y0, x1, y1, cor, q, dx, dy, esp, al):
        z = cv2.resize(np.uint8(np.clip(cor, 0, 255)), None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC); cv2.imwrite(R + f"/assets/catarata/{nome}.png", np.dstack([z, np.uint8(np.clip(cv2.resize(al, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC), 0, 1) * 255)]))
        F = np.dstack([q, .5 + .5 * dy, .5 + .5 * dx, esp]) * 255; cv2.imwrite(R + f"/assets/catarata/{nome}_fluxo.png", cv2.resize(cv2.GaussianBlur(np.float32(F), (0, 0), 3), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).round().astype(np.uint8)); return [x0, y0, x1 - x0, y1 - y0]
    def masc(P, x0, y0, x1, y1, bl):
        m = np.zeros(((y1 - y0) * 4, (x1 - x0) * 4), np.uint8); cv2.fillPoly(m, [np.int32((Q(P) - (x0, y0)) * 4)], 255); return cv2.GaussianBlur(cv2.resize(m, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA).astype(np.float32) / 255, (0, 0), bl)
    # cortina
    x0, y0, x1, y1 = 786, 400, 930, 640; X, Y = np.meshgrid(np.arange(x0, x1, dtype=np.float32), np.arange(y0, y1, dtype=np.float32)); v = np.clip((Y - 412) / 194, 0, 1.12); u = np.clip((X - np.interp(Y, [411, 452, 490, 620], [838, 812, 804, 800])) / np.interp(Y, [411, 440, 500, 620], [44, 84, 108, 104]), -.12, 1.12)
    v = np.abs((Y - 412) / 194); u = np.clip(u, .07, .93); sy = 594 + v * 200; sx = np.interp(sy, [572, 640, 800], [110, 104, 100]) + u * (np.interp(sy, [572, 640, 750, 830], [176, 194, 204, 207]) - np.interp(sy, [572, 640, 800], [110, 104, 100])); cor = cv2.remap(C, np.float32(sx), np.float32(sy), cv2.INTER_CUBIC)
    pe = 613 + 9 * np.cos((X - 852) / 34); fo = np.clip((Y - pe + 26) / 22, 0, 1); es = cv2.remap(C, np.float32(96 + (X - x0) * 1.02), np.float32(828 + (Y - pe) * 1.25), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); cor = cor * (1 - fo[..., None]) + es * fo[..., None]
    lum = cv2.cvtColor(np.uint8(np.clip(cor, 0, 255)), cv2.COLOR_BGR2GRAY) / 255.; al = masc(CORTINA, x0, y0, x1, y1, 1.3); bol = masc([(794, 612), (808, 603), (900, 602), (910, 612), (900, 626), (852, 634), (806, 627)], x0, y0, x1, y1, 3.5); al = np.maximum(al * (.56 + .32 * lum), bol * .92) * np.clip((Y - 409) / 10, 0, 1)
    B = {"cortina": fig("cortina", CORTINA, x0, y0, x1, y1, cor, 1 - np.clip((Y - pe + 8) / 12, 0, 1), 0 * X, .55 + 0 * X, np.exp(-((Y - pe - 1) / 11) ** 2), al)}
    # regato
    x0, y0, x1, y1 = 786, 596, 962, 756; X, Y = np.meshgrid(np.arange(x0, x1, dtype=np.float32), np.arange(y0, y1, dtype=np.float32)); cor = cv2.remap(C, np.float32(196 + (X - x0) * .95), np.float32(846 + (Y - y0) * .80), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT)
    bd = np.interp(X, [800, 860, 950], [712, 694, 676]); cai = np.clip((Y - bd) / 10, 0, 1) * (1 - np.clip((Y - bd - 26) / 12, 0, 1)); qd = cv2.remap(C, np.float32(112 + (X - 810) * .72), np.float32(650 + (Y - bd) * 1.6), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REFLECT); cor = cor * (1 - .75 * cai[..., None]) + qd * .75 * cai[..., None]
    m = masc(REGATO, x0, y0, x1, y1, 1.0); dist = cv2.distanceTransform((m > .5).astype(np.uint8), cv2.DIST_L2, 5) + cv2.GaussianBlur(rg.normal(0, 1, m.shape).astype(np.float32), (0, 0), 4) * 7
    fio = np.exp(-((dist - 3.2) / 1.5) ** 2) * (m > .3) * np.clip((bd - Y + 30) / 20, 0, 1); cor = cor * (1 - .55 * fio[..., None]) + Q([236, 240, 226]) * .55 * fio[..., None]; al = m * (.62 + .26 * np.clip(dist / 14, 0, 1)) * np.clip((754 - Y) / 24, 0, 1); al = np.maximum(al, m * cai * .86)
    dx = np.interp(Y, [600, 640, 690, 740], [.02, .22, .30, .12]); dy = .55 + .25 * cai; esp = .75 * np.exp(-(((X - 852) / 60) ** 2 + ((Y - 618) / 13) ** 2)) + .8 * np.exp(-((Y - bd - 32) / 10) ** 2)
    B["regato"] = fig("regato", REGATO, x0, y0, x1, y1, cor, cai * .8, dx, dy, np.clip(esp, 0, 1), al); return B
def boca(base, a, c):                                         # da pedra para a terra sem corte: lajes que avançam em línguas, terra e capim ralos por cima; leito de pedra por baixo do regato
    C = cv2.imread(R + "/assets/catarata/caverna.png")[1290:1590, 1390:1810].astype(np.float32); al_ = base[int(596 * 1.5):int(622 * 1.5), 800 * 3 // 2:890 * 3 // 2].reshape(-1, 3).astype(np.float32); C = (C - C.reshape(-1, 3).mean(0)) * 1.35 + al_.mean(0) * np.float32([.97, .95, .93]); x0, y0 = 1090, 892; h, w = C.shape[:2]
    m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.int32(np.float32([(772, 606), (800, 603), (900, 606), (944, 626), (962, 650), (950, 676), (905, 690), (850, 706), (815, 712), (786, 712), (752, 704), (742, 650), (752, 620)]) * 1.5 - (x0, y0))], 255); k = cv2.GaussianBlur(m, (0, 0), 7).astype(np.float32)[..., None] / 255; base = base.copy(); z = base[y0:y0 + h, x0:x0 + w]; z[:] = np.uint8(np.clip(z * (1 - k) + C * k, 0, 255))
    X, Y = np.meshgrid(np.arange(GW) / E, np.arange(GH) / E); rg = np.random.default_rng(31); r = lambda q, s_: cv2.resize(rg.random((GH // q + 2, GW // q + 2)).astype(np.float32), (GW, GH), interpolation=cv2.INTER_CUBIC) * s_ - s_ / 2
    topo = np.interp(X, [735, 770, 850, 930, 950], [628, 632, 636, 640, 646]); p = (Y - topo) / 34 + r(16, .85) + r(6, .30); p = np.where((X > 742) & (X < 960) & (Y < 700), p, 9); s_ = np.zeros((GH, GW), np.uint8); cv2.fillPoly(s_, [np.int32(np.float32(REGATO) * E)], 1)
    ds = cv2.distanceTransform(1 - s_, cv2.DIST_L2, 5); dr = ds / 22 + r(16, .5); k = np.clip(np.minimum(p, dr) / 1.15, 0, 1).astype(np.float32); zona = (X > 730) & (X < 972) & (Y < 712); sua = cv2.GaussianBlur(k, (0, 0), 5); sua = sua * sua * (3 - 2 * sua); k = np.where(zona, sua, 1).astype(np.float32); k = np.where(ds < 5, k * np.clip(ds / 5, 0, 1), k)      # esfumado, sem pontos
    af = cv2.GaussianBlur((a > 0).astype(np.float32), (0, 0), 1.6); af = np.where(k > .995, (a > 0).astype(np.float32), np.minimum(af, 1) * k); am = 1 - np.clip((k - .15) / .85, 0, 1); b1, b2 = cv2.GaussianBlur(c, (0, 0), 1.6).astype(np.float32), cv2.GaussianBlur(c, (0, 0), 4).astype(np.float32)      # os fios do capim e os grãos da terra também se desfazem
    w1 = np.clip(am * 2.2, 0, 1)[..., None]; w2 = np.clip(am * 2 - .8, 0, 1)[..., None]; c = np.uint8(np.clip((c * (1 - w1) + b1 * w1) * (1 - w2) + b2 * w2, 0, 255)); return base, af, c, s_
def monta():
    m = np.load(D + "molde.npz"); g = cv2.warpAffine(m["g"] * 255, np.float32([[E, 0, 0], [0, E, 0]]), (GW, GH)); g = (cv2.GaussianBlur(g, (0, 0), 1.6) > 127).astype(np.uint8)
    c = np.vstack([np.hstack([cv2.imread(D + f"chao_{x}_{y}.png") for x in range(5)]) for y in range(3)])[:GH, :GW]
    G0 = cv2.imread(R + "/assets/catarata/catarata.png"); rq, rr = rochas(G0, m["g"]); ra = rr[..., 3]; y0, y1 = 790, 1240; cv2.imwrite(R + "/assets/catarata/catarata_rochas.png", rr[y0:y1]); cv2.imwrite(R + "/assets/catarata/catarata.png", limpa(G0, m["g"])); rw = cv2.warpAffine(ra, np.float32([[E / 1.5, 0, 0], [0, E / 1.5, 0]]), (GW, GH), flags=cv2.INTER_AREA)
    som = cv2.GaussianBlur(np.maximum(255 - g * 255, rw), (0, 0), 9).astype(np.float32) / 255; som = np.roll(som, 7, 0) * np.clip((900 * E - np.arange(GH)) / 60, 0, 1)[:, None]; c = np.uint8(c * (1 - .55 * np.clip(som * 1.5, 0, 1))[..., None])      # sombra no pé do paredão e das rochas
    for n in ("c1", "c2", "c3"):
        z = R + f"/assets/catarata/catarata_{n}.png"; cv2.imwrite(z, seca(cv2.imread(z, -1)))
    fio = (c[..., 1].astype(int) > 74) & (c[..., 1].astype(int) > c[..., 2] * 1.4); a = g.copy()                         # as pontas do capim passam da beira
    for _ in range(6): a |= ((np.roll(a, -1, 0) > 0) & fio).astype(np.uint8)
    bs, af, c, sr = boca(cv2.imread(R + "/assets/catarata/catarata.png"), a, c); a = (af > .6).astype(np.uint8); cv2.imwrite(R + "/assets/catarata/catarata.png", bs); g = g & a
    cv2.imwrite(R + "/assets/catarata/catarata_chao.png", np.dstack([c, np.uint8(af * 255)])); cv2.imwrite(D + "g.png", g * 255)
    G = cv2.imread(R + "/assets/catarata/catarata.png"); J = json.load(open(R + "/data/catarata_arte.json")); J["catarata"]["pedras"] = {}
    J["catarata"].update(regato()); J["catarata"]["ponte"] = ponte(G0); J["catarata"]["rochas"] = [0, y0 / 1.5]
    for n, (P, b, rx, ry) in PEDRAS.items():
        q, x, y = recorta(G0, P, 1.5)
        if n == "r1": q[..., :3] = rq[round(y * 1.5):round(y * 1.5) + q.shape[0], round(x * 1.5):round(x * 1.5) + q.shape[1]]
        q = seca(q); cv2.imwrite(R + f"/assets/catarata/catarata_{n}.png", q); J["catarata"]["pedras"][n] = {"x": x, "y": y, "base": b, "r": [rx, ry]}
    json.dump(J, open(R + "/data/catarata_arte.json", "w"))
    K = cv2.imread(R + "/assets/catarata/caverna.png"); P = np.float32([(397, 781), (402, 766), (414, 742), (430, 737), (460, 738), (475, 745), (493, 774), (488, 783), (438, 801), (410, 791)]) * 1.5; a0 = P.min(0).astype(int) - 3; b0 = P.max(0).astype(int) + 4       # pedra solta da caverna, da própria pintura
    q = K[a0[1]:b0[1], a0[0]:b0[0]]; mm = np.zeros((q.shape[0] * 4, q.shape[1] * 4), np.uint8); cv2.fillPoly(mm, [np.int32((P - a0) * 4)], 255); mm = cv2.GaussianBlur(mm, (0, 0), 5); cv2.imwrite(R + "/assets/catarata/p_rocha_c.png", np.dstack([q, cv2.resize(mm, (q.shape[1], q.shape[0]), interpolation=cv2.INTER_AREA)]))
    capim(g & (cv2.dilate(sr, el(25)) == 0) & (cv2.dilate(rw, el(7)) < 90), cv2.warpAffine(m["t"], np.float32([[E, 0, 0], [0, E, 0]]), (GW, GH), flags=cv2.INTER_NEAREST))
    o = cv2.resize(G, (GW, GH), interpolation=cv2.INTER_AREA); o[a > 0] = c[a > 0]                                       # amostra
    A = cv2.imread(R + "/assets/catarata/catarata_agua.png", -1); fx, fy, _, _ = J["catarata"]["agua"]; o = cv2.resize(G, (GW, GH), interpolation=cv2.INTER_AREA)
    def poe(q, x, y, e):
        q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); x, y = round(x * E), round(y * E); w = o[y:y + q.shape[0], x:x + q.shape[1]]; q = q[:w.shape[0], :w.shape[1]]; k = q[..., 3:] / 255.; w[:] = q[..., :3] * k + w * (1 - k)
    poe(A, fx, fy, E); poe(cv2.imread(R + "/assets/catarata/catarata_leito.png", -1), *J["catarata"]["leito"], E / 1.5); o = np.uint8(o * (1 - af[..., None]) + c * af[..., None]); poe(rr[y0:y1], 0, y0 / 1.5, E / 1.5); poe(cv2.imread(R + "/assets/catarata/catarata_ponte.png", -1), *J["catarata"]["ponte"], E / 1.5)
    for n in ("regato", "cortina"): poe(cv2.imread(R + f"/assets/catarata/{n}.png", -1), *J["catarata"][n][:2], E / 2)
    cv2.imwrite(D + "agua.png", A)
    for z in ("pedras", "pedacos"):
        for n, i in J["catarata"][z].items():
            q = cv2.imread(R + f"/assets/catarata/catarata_{n}.png", -1); q = cv2.resize(q, None, fx=E / 1.5, fy=E / 1.5, interpolation=cv2.INTER_AREA); x, y = round(i["x"] * E), round(i["y"] * E); w = o[y:y + q.shape[0], x:x + q.shape[1]]; q = q[:w.shape[0], :w.shape[1]]; k = q[..., 3:] / 255.; w[:] = q[..., :3] * k + w * (1 - k)
    cv2.imwrite(D + "amostra.png", o)
if __name__ == "__main__":
    globals()[sys.argv[1]]()
