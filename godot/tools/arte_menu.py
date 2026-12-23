#!/usr/bin/env python3
"""Menu vivo (Gemini, tools/menu) -> assets/menu/vivo: paisagem.png + paisagem_m.png (R janelas da torre, G água, B copas que balançam),
gramado.png (a colina da frente, com fios de grama na borda), tufos.png (grama na frente dos dois), jin.png, lobo.png, nuvem_0..3.png, folha.png.
O modelo realesr-animevideov3.pth (argumento 1) fica fora do repositório."""
import os, sys, math, cv2, numpy as np, cairocffi as C
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, R + "/tools/restaura"); from sr import sessao, x4
T = R + "/tools/menu/"; O = R + "/assets/menu/vivo/"; os.makedirs(O, exist_ok=True); S = sessao(sys.argv[1]); rg = np.random.RandomState(4)


def recorta(im, ini=40, fim=215):
    p = im.astype(np.float32); b, g, r = p[..., 0], p[..., 1], p[..., 2]; k = np.minimum(r, b) - g
    a = 1 - np.clip((k - ini) / (fim - ini), 0, 1); A = a[..., None]
    c = np.where(A > .03, (p - (1 - A) * np.float32([255, 0, 255])) / np.maximum(A, .03), 0); c = np.clip(c, 0, 255)
    beira = cv2.dilate((a < .98).astype(np.uint8), np.ones((7, 7))) > 0; teto = c[..., 1] * 1.12 + 10
    for i in (0, 2): c[..., i] = np.where(beira & (np.minimum(c[..., 0], c[..., 2]) > teto), np.minimum(c[..., i], teto), c[..., i])
    # a cor da borda avança para fora, para o filtro não puxar preto
    m = (a > .6).astype(np.float32); f = c * m[..., None]; bl = cv2.GaussianBlur(f, (0, 0), 4) / np.maximum(cv2.GaussianBlur(m, (0, 0), 4), 1e-3)[..., None]
    c = np.where((a < .6)[..., None], bl, c); return np.clip(c, 0, 255), a


def grava(n, c, a): cv2.imwrite(O + n + ".png", np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8))


# ---- paisagem
# a segunda pintura (a da Torre reta e pequena no pico), ampliada; a primeira (paisagem.jpg) ficou guardada
W, H = 2576, 1449; e = W / 1344; im = cv2.resize(x4(S, cv2.imread(T + "gramado.jpg")), (W, H), interpolation=cv2.INTER_AREA); c, a = recorta(im); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
bo = (cv2.dilate((a < .97).astype(np.uint8), np.ones((9, 9))) > 0) & (yy < H * .60)            # sem fio roxo na borda das serras e na ponta da Torre
c[..., 2] = np.where(bo, np.minimum(c[..., 2], c[..., 1] * 1.03 + 3), c[..., 2]); c[..., 0] = np.where(bo, np.minimum(c[..., 0], c[..., 1] * 1.10 + 6), c[..., 0])
a[int(H * .60):] = 1; grava("paisagem", c, a)
b, g, r = [c[..., i] for i in range(3)]; X, Y = xx / e, yy / e        # daqui em diante, em px da pintura
jan = ((r - b) > 55) & (r > 120) & (X > 1098) & (X < 1144) & (Y > 250) & (Y < 310); jan = cv2.GaussianBlur(cv2.morphologyEx(jan.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3))).astype(np.float32), (0, 0), 1.3)
dom = np.clip((1 - np.hypot((X - 1121) / 16, (Y - 236) / 16)) * 4, 0, 1) * (Y < 238); jan = np.maximum(jan, dom * .55)
hs = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV); pol = np.zeros((H, W), np.uint8)
cv2.fillPoly(pol, [(np.float32([(676, 456), (742, 466), (738, 482), (806, 506), (778, 530), (934, 550), (880, 574), (690, 590), (738, 612), (640, 648), (515, 664), (515, 640), (640, 608), (640, 584), (488, 562), (488, 544), (640, 530), (768, 512), (640, 492), (650, 478)]) * e).astype(np.int32)], 1)
ag = (((b - r) > 6) | ((hs[..., 1] < 60) & (hs[..., 2] > 140))) & (pol > 0) & (b > g - 14); ag = cv2.morphologyEx(cv2.morphologyEx(ag.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((13, 13))), cv2.MORPH_OPEN, np.ones((5, 5)))
nn, l, st, _ = cv2.connectedComponentsWithStats(ag); ag = np.isin(l, [i for i in range(1, nn) if st[i, 4] > 1200]); ag = cv2.GaussianBlur(ag.astype(np.float32), (0, 0), 2.0)
cop = np.zeros((H, W), np.float32)
for x, y, rx, ry in ((200, 563, 60, 60), (127, 535, 32, 90), (60, 580, 95, 65), (310, 572, 28, 55), (395, 600, 60, 45), (1090, 665, 68, 68), (880, 680, 50, 38), (1290, 610, 68, 58), (1235, 585, 42, 85), (1150, 590, 34, 60), (1190, 685, 85, 75), (960, 650, 75, 55), (1270, 705, 85, 65), (820, 650, 34, 50), (800, 575, 45, 18), (530, 572, 38, 16)):
    cop = np.maximum(cop, np.clip((1 - np.hypot((X - x) / rx, (Y - y) / ry)) * 2.2, 0, 1))
cop = cv2.GaussianBlur(cop, (0, 0), 14); cv2.imwrite(O + "paisagem_m.png", cv2.resize(np.dstack([cop, ag, jan]) * 255, (W, H)).astype(np.uint8))

# ---- gramado da frente
im = cv2.imread(T + "gramado.jpg"); Y0 = 596; E = 2.6; k = x4(S, im[Y0:]); GW, GH = int(1344 * E), int((756 - Y0) * E); k = cv2.resize(k, (GW, GH), interpolation=cv2.INTER_AREA)
CT = np.float32([(0, 640), (46, 634), (96, 638), (161, 637), (185, 629), (246, 629), (331, 632), (385, 638), (423, 645), (473, 648), (519, 657), (577, 667), (631, 680), (672, 688), (749, 694), (826, 703), (903, 716), (980, 733), (1041, 747), (1085, 760), (1344, 800)])
linha = np.interp(np.arange(GW) / E, CT[:, 0], CT[:, 1]); linha = cv2.GaussianBlur(((linha - Y0) * E).reshape(1, -1).astype(np.float32), (0, 0), 25)[0]
gy = np.mgrid[0:GH, 0:GW][0]; ga = np.clip((gy - linha[None]) / 5 + .5, 0, 1).astype(np.float32); fundo = k.copy()


def fios(alt, larg, base, n, hmin, hmax, tons, dens=lambda x: 1.):
    """fios de grama afinados, com a cor da pintura no pé"""
    s = C.ImageSurface(C.FORMAT_ARGB32, larg, alt); q = C.Context(s); o = sorted(rg.uniform(0, larg, n), key=lambda v: rg.rand())
    for x in o:
        if rg.rand() > dens(x): continue
        y = base(x) + rg.uniform(1, 9); h = rg.uniform(hmin, hmax) * (.6 + .8 * rg.rand() ** 2); v = rg.normal(0.12, .35) * h; e = rg.uniform(1.6, 3.2); t = tons(x, y) * rg.uniform(.74, 1.16)
        q.move_to(x - e, y); q.curve_to(x - e * .7 + v * .15, y - h * .5, x + v * .5, y - h * .85, x + v, y - h); q.curve_to(x + v * .5 + e, y - h * .8, x + e + v * .15, y - h * .45, x + e, y); q.close_path()
        gr = C.LinearGradient(x, y, x + v, y - h); t0 = np.clip(t * .80 / 255, 0, 1); t1 = np.clip(t * 1.22 / 255 + np.float32([0, .02, .01]), 0, 1)
        gr.add_color_stop_rgb(0, *map(float, t0[::-1])); gr.add_color_stop_rgb(1, *map(float, t1[::-1])); q.set_source(gr); q.fill()
    z = np.frombuffer(s.get_data(), np.uint8).reshape(alt, larg, 4).astype(np.float32); return z


bl = cv2.GaussianBlur(k, (0, 0), 9)
grava("gramado", np.where((ga < .02)[..., None], bl, fundo), ga)      # o chão: parado, sem os fios (eles são o capim, que balança)
# capim: três faixas de fios em cinza (a cor vem do chão, pelos vértices), com o pé na base da faixa
TW, TH = 1400, 112
for v in range(3):
    f = fios(TH, TW, lambda x: TH - 4, 560, 34, 92, lambda x, y: np.float32([150, 172, 164]), lambda x: min(1, x / 40, (TW - x) / 40) * (.62 + .38 * math.sin(x * (.019 + .006 * v) + v * 2)))
    fa = f[..., 3] / 255; c = f[..., :3] / np.maximum(fa, .004)[..., None]; c = np.where((fa < .02)[..., None], np.float32([150, 172, 164]), c); fa = fa * np.clip((TH - np.mgrid[0:TH, 0:TW][0]) / 14., 0, 1); grava("capim_%d" % v, c, fa)
import json
filas = []
for n, (dy, alt) in enumerate(((3, 40), (16, 46), (36, 54), (62, 62), (94, 72), (132, 84), (176, 96), (226, 108), (282, 122), (346, 138))):     # quanto abaixo da beira, e altura dos fios, em px do gramado
    col = []
    for x in range(0, GW + 1, 40):
        q = min(x, GW - 1); y = linha[q] + dy; iy = int(min(y + 6, GH - 1)); b, g, r = [float(t) for t in bl[iy, q]]
        verde = np.clip((g - r * .98) / 14., 0, 1) * np.clip((g - b * 1.05) / 18., 0, 1)            # nem na trilha nem nas pedras
        col.append([x / GW, float(y) / GH, round(r / 255, 3), round(g / 255, 3), round(b / 255, 3), round(float(verde) if y < GH + 30 else 0., 3)])
    filas.append({"alt": alt / GW, "cols": col})
json.dump(filas, open(R + "/data/menu_capim.json", "w"))
# ruído que se repete (névoa e sombra das nuvens), estrela, lua e via láctea: prontos em imagem, para o celular não calcular ponto a ponto
def liso(n, s0):
    z = np.zeros((n, n), np.float32); am = 0.
    for o, w in ((s0, .5), (s0 * 2, .28), (s0 * 4, .15), (s0 * 8, .07)):
        g = rg.rand(o, o).astype(np.float32); g = np.pad(g, 3, mode="wrap"); e = n // o; q = cv2.resize(g, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC)[3 * e:3 * e + n, 3 * e:3 * e + n]; z += q * w; am += w
    z /= am; return np.clip((z - z.min()) / (z.max() - z.min()), 0, 1)
r1 = liso(256, 4); r2 = liso(256, 8); r3 = liso(256, 16); cv2.imwrite(O + "ruido.png", (np.dstack([r3, r2, r1]) * 255).astype(np.uint8))
v, u = np.mgrid[0:288, 0:512].astype(np.float32); u /= 512; v /= 288; fx = np.exp(-((v - .12 - u * .32 + .05 * np.sin(u * 7)) / .12) ** 2); nn = cv2.resize(np.tile(r2, (2, 2)), (512, 288)); via = fx * (.25 + .9 * nn)
cv2.imwrite(O + "via.png", (np.clip(via, 0, 1) * 255).astype(np.uint8))
v, u = np.mgrid[0:64, 0:64].astype(np.float32); u = (u - 31.5) / 4; v = (v - 31.5) / 4; es = np.exp(-(u * u + v * v) * 1.3) + .5 * (np.exp(-np.abs(u) * 3.2 - np.abs(v) * .62) + np.exp(-np.abs(v) * 3.2 - np.abs(u) * .62)); es *= np.clip((8 - np.hypot(u, v)) / 3, 0, 1); grava("estrela", np.full((64, 64, 3), 255.), es)
v, u = np.mgrid[0:256, 0:256].astype(np.float32); d = np.hypot(u - 127.5, v - 127.5); mr = cv2.resize(r1, (512, 512))[60:316, 90:346]; mr = np.clip((mr - .34) / .24, 0, 1)[..., None]; mr = mr * mr * (3 - 2 * mr)
lu = np.float32([230, 191, 168]) * (1 - mr) + np.float32([255, 250, 247]) * mr; lu = lu * (1 - .24 * np.clip((np.hypot(u - 96, v - 96) - 30) / 110, 0, 1))[..., None]; grava("lua", lu, np.clip((121 - d) / 2.5, 0, 1))

# ---- os dois
im = cv2.imread(T + "sentados.jpg"); c, a = recorta(im)
for n, x0, y0, x1, y1 in (("jin", 300, 160, 1320, 1320), ("lobo", 1400, 160, 2130, 1390)):
    q, z = c[y0:y1, x0:x1], a[y0:y1, x0:x1]; e = .62; t = (int((x1 - x0) * e), int((y1 - y0) * e)); grava(n, cv2.resize(q, t, interpolation=cv2.INTER_AREA), cv2.resize(z, t, interpolation=cv2.INTER_AREA)); print(n, t)

# ---- nuvens soltas, dos picos do mar de nuvens
for i, (n, x, y, w, h) in enumerate((("nuvens_2", 600, 0, 700, 390), ("nuvens_1", 240, 0, 700, 290), ("nuvens_2", 1180, 90, 800, 300), ("nuvens_1", 960, 0, 700, 270))):
    p = cv2.imread(R + "/assets/torre/%s.png" % n, -1).astype(np.float32); q = p[y:y + h, x:x + w]; v, u = np.mgrid[0:h, 0:w].astype(np.float32); u = u / w * 2 - 1; v = v / h
    nz = cv2.resize(rg.rand(7, 13).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); lado = np.clip((1 - np.abs(u) ** 2.2 - .16 + (nz - .5) * .5) * 2.4, 0, 1); pe = np.clip((.80 - v + (nz - .5) * .30 - .25 * np.abs(u)) * 3.2, 0, 1)
    grava("nuvem_%d" % i, q[..., :3], q[..., 3] / 255 * lado * pe)

# ---- logo e folha sem serrilhado
for n, o, e in (("logo", "logo", .5), ("leaf_item", "folha", 1), ("leaf", "pata", 1)):
    p = cv2.imread(R + "/tools/menu/%s_antes.png" % n, -1); h, w = p.shape[:2]; al = p[..., 3].astype(np.float32); m = (al > 128).astype(np.float32); f = p[..., :3].astype(np.float32); d = cv2.GaussianBlur(f * m[..., None], (0, 0), 3) / np.maximum(cv2.GaussianBlur(m, (0, 0), 3), 1e-3)[..., None]; f = np.where(m[..., None] > 0, f, d)
    t = (int(w * e), int(h * e)); f2 = cv2.resize(np.clip(f, 0, 255).astype(np.uint8), t, interpolation=cv2.INTER_AREA); a2 = cv2.resize(p[..., 3], t, interpolation=cv2.INTER_AREA)
    F = x4(S, f2); A = x4(S, cv2.merge([a2] * 3))[..., 0]; t = (w, h) if n == "logo" else (w * 2, h * 2)
    if o == "folha":                       # sem o contorno preto de escada: a borda recua e fica lisa
        F = cv2.resize(F, t, interpolation=cv2.INTER_AREA); A = cv2.resize(A, t, interpolation=cv2.INTER_AREA) / 255; cla = cv2.GaussianBlur((F.max(-1) > 120).astype(np.float32) * A, (0, 0), 4.5); cla = np.clip((cla - .30) * 7, 0, 1)
        m = (F.max(-1) > 95).astype(np.float32) * (A > .5); d = cv2.GaussianBlur(F * m[..., None], (0, 0), 5) / np.maximum(cv2.GaussianBlur(m, (0, 0), 5), 1e-3)[..., None]; mm = cv2.GaussianBlur(m, (0, 0), 1.2)[..., None]; bor = np.clip((1 - cv2.GaussianBlur(cla, (0, 0), 3)) * 1.6, 0, 1)[..., None]
        grava(o, (F * mm + d * (1 - mm)) * (1 - .55 * bor), cla); continue
    F = cv2.resize(F, t, interpolation=cv2.INTER_AREA); A = cv2.GaussianBlur(cv2.resize(A, t, interpolation=cv2.INTER_AREA) / 255, (0, 0), 2.6); A = np.clip((A - .5) * 3.2 + .5, 0, 1)   # contorno liso
    grava(o, F, A)

# ---- fundo desfocado da tela de carregamento
p = cv2.imread(O + "paisagem.png", -1).astype(np.float32); q = p[..., 3:] / 255; v = np.linspace(0, 1, H)[:, None, None]; ceu = np.float32([92, 44, 22]) * (1 - v) + np.float32([150, 96, 84]) * v
q = (ceu * (1 - q) + p[..., :3] * np.float32([.80, .56, .46]) * q); cv2.imwrite(O + "borrado.png", cv2.resize(cv2.GaussianBlur(q, (0, 0), 26), (280, 158), interpolation=cv2.INTER_AREA))
