#!/usr/bin/env python3
"""Interior da Torre Ancestral: recorta as folhas do Gemini (tools/torre/interior), troca a Terra por Gaia no globo e no
mapa, separa as asas da coruja e abre o vidro da cúpula. Grava assets/torre/interior/ e data/interior_arte.json."""
import json, os
import cairocffi as cairo
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = RAIZ + "/tools/torre/interior/"; S = RAIZ + "/assets/torre/interior/"
os.makedirs(S, exist_ok=True)
rng = np.random.default_rng(5)
info = {}
le = lambda n: cv2.imread(F + n).astype(np.float32)


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def ruido(h, w, e, s):
    g = np.random.default_rng(s).random((int(h / e) + 3, int(w / e) + 3)).astype(np.float32)
    return cv2.resize(g, (w + int(e), h + int(e)), interpolation=cv2.INTER_CUBIC)[:h, :w]


def tira_magenta(im):
    b, g, r = im[..., 0], im[..., 1], im[..., 2]
    m = np.minimum(r, b) - g
    a = 1 - liso(40, 205, m)
    M = np.float32([255, 0, 255])
    c = np.where(a[..., None] > .02, (im - (1 - a[..., None]) * M) / np.maximum(a[..., None], .02), im)
    e = cv2.dilate((a < .98).astype(np.uint8), np.ones((5, 5))) > 0          # beirada: sem resto de rosa
    lim = c[..., 1] * 1.12 + 6
    for k in (0, 2):
        c[..., k] = np.where(e & (m > 6), np.minimum(c[..., k], lim), c[..., k])
    a = liso(.12, .92, a)
    return np.dstack([np.clip(c, 0, 255), a * 255])


def maior(p):
    n, l, st, _ = cv2.connectedComponentsWithStats((p[..., 3] > 25).astype(np.uint8))
    if n > 2:
        k = 1 + int(np.argmax(st[1:, 4])); p[..., 3] *= cv2.dilate((l == k).astype(np.uint8), np.ones((3, 3)))
    return p


def grava(n, p, **k):
    p = maior(p)
    a = p[..., 3] > 10; ys, xs = np.where(a.any(1))[0], np.where(a.any(0))[0]
    y0, y1, x0, x1 = ys[0], ys[-1] + 1, xs[0], xs[-1] + 1
    q = p[y0:y1, x0:x1]
    cv2.imwrite(S + n + ".png", np.clip(q, 0, 255).astype(np.uint8))
    info[n] = {"w": int(x1 - x0), "h": int(y1 - y0), **k}
    return x0, y0


# ---------------------------------------------------------------- mapa de Gaia, em pergaminho
def mapa_gaia(W=900, H=620):
    v = np.zeros((H, W, 3), np.float32); v[:] = (158, 198, 218)
    v *= (.93 + .14 * ruido(H, W, 90, 1) + .05 * ruido(H, W, 9, 2))[..., None]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    costa = 175 + 60 * (ruido(H, 1, 90, 3)[:, :1] - .5) * 2 + 46 * (ruido(H, W, 34, 4) - .5) * 2 + .10 * yy
    leste = 850 + 60 * (ruido(H, W, 60, 5) - .5) * 2
    norte = 34 + 40 * (ruido(H, W, 60, 6) - .5) * 2; sul = 575 + 40 * (ruido(H, W, 50, 7) - .5) * 2
    terra = (xx > costa) & (xx < leste) & (yy > norte) & (yy < sul)
    for x, y, r in ((95, 150, 22), (70, 300, 28), (120, 430, 17), (60, 520, 14)):
        terra |= np.hypot(xx - x, (yy - y) * 1.2) < r + 12 * (ruido(H, W, 14, 8) - .5)
    t = cv2.GaussianBlur(terra.astype(np.float32), (0, 0), 1.2)[..., None]
    cor = np.zeros_like(v); cor[:] = (112, 158, 184)
    def mancha(x, y, rx, ry, c, f):
        k = (1 - liso(.7, 1.1, np.hypot((xx - x) / rx, (yy - y) / ry) + .5 * (ruido(H, W, 30, int(x)) - .5)))[..., None] * f
        cor[:] = cor * (1 - k) + np.float32(c) * k
    mancha(420, 330, 230, 190, (104, 158, 150), .8)        # campos
    mancha(620, 200, 130, 90, (58, 130, 206), .95)         # Bosque de Âmbar
    mancha(780, 90, 120, 90, (150, 156, 160), .8); mancha(420, 70, 260, 45, (150, 156, 160), .7)
    d = yy - (560 - (xx - 430) * .62)                      # a grande muralha e o reino desconhecido
    k = (liso(0, 26, d) * .75)[..., None]; cor[:] = cor * (1 - k) + np.float32([78, 74, 92]) * k
    v = v * (1 - t) + cor * (.94 + .12 * ruido(H, W, 16, 9))[..., None] * t
    borda = cv2.morphologyEx(terra.astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((3, 3)))
    v[borda > 0] = (44, 66, 92)
    v = v.copy(); tin = (40, 58, 84)
    def mont(x, y, s):
        p = np.int32([[x - s, y + s * .7], [x, y - s], [x + s, y + s * .7]]); cv2.fillPoly(v, [p], (170, 184, 196)); cv2.polylines(v, [p], False, tin, 2, cv2.LINE_AA)
        cv2.line(v, (int(x), int(y - s)), (int(x + s * .3), int(y + s * .3)), tin, 1, cv2.LINE_AA)
    for x, y, s in ((260, 78, 17), (300, 62, 21), (345, 80, 17), (520, 66, 18), (565, 80, 15), (690, 70, 20), (735, 95, 24), (800, 120, 22), (820, 200, 20), (790, 250, 17), (830, 310, 18)): mont(x, y, s)
    rio = np.int32([[770, 130], [745, 190], [752, 260], [700, 320], [610, 345], [545, 330], [500, 390], [470, 450], [400, 500], [330, 575]])
    cv2.polylines(v, [rio], False, (150, 112, 74), 6, cv2.LINE_AA)
    for i in range(9):                                     # muralha com torres
        x = 440 + i * 48; y = 560 - (x - 430) * .62
        if i: cv2.line(v, (int(x - 48), int(y + 30)), (int(x), int(y)), (66, 80, 100), 7, cv2.LINE_AA)
        cv2.rectangle(v, (int(x - 6), int(y - 13)), (int(x + 6), int(y + 7)), (96, 112, 130), -1); cv2.rectangle(v, (int(x - 6), int(y - 13)), (int(x + 6), int(y + 7)), tin, 1)
    def castelo(x, y, s):
        for dx, h in ((-1.1, 1.2), (0, 1.9), (1.1, 1.2)):
            cv2.rectangle(v, (int(x + dx * s - s * .4), int(y - h * s)), (int(x + dx * s + s * .4), int(y)), (176, 196, 208), -1); cv2.rectangle(v, (int(x + dx * s - s * .4), int(y - h * s)), (int(x + dx * s + s * .4), int(y)), tin, 2)
            cv2.fillPoly(v, [np.int32([[x + dx * s - s * .6, y - h * s], [x + dx * s, y - h * s - s * .9], [x + dx * s + s * .6, y - h * s]])], (52, 92, 170))
        cv2.line(v, (int(x - s * 1.5), int(y)), (int(x + s * 1.5), int(y)), tin, 2)
    castelo(400, 270, 21)
    cv2.rectangle(v, (752, 96), (770, 150), (176, 186, 196), -1); cv2.rectangle(v, (752, 96), (770, 150), tin, 2); cv2.ellipse(v, (761, 96), (12, 13), 0, 180, 360, (214, 190, 130), -1); cv2.ellipse(v, (761, 96), (12, 13), 0, 180, 360, tin, 2)
    for x, y in ((520, 430), (545, 440), (533, 452)): cv2.fillPoly(v, [np.int32([[x - 9, y], [x, y - 10], [x + 9, y]])], (54, 84, 160)); cv2.rectangle(v, (x - 7, y), (x + 7, y + 8), (170, 190, 204), -1)
    for i in range(46):
        a = rng.uniform(0, 6.3); q = rng.random() ** .5; x, y = int(620 + 105 * q * np.cos(a)), int(200 + 66 * q * np.sin(a)); cv2.circle(v, (x, y), 6, (40, 112, 196), -1, cv2.LINE_AA); cv2.circle(v, (x, y), 6, (36, 62, 100), 1, cv2.LINE_AA)
    c = (110, 545); [cv2.line(v, c, (int(c[0] + 34 * np.cos(q)), int(c[1] + 34 * np.sin(q))), tin, 2, cv2.LINE_AA) for q in np.arange(0, 6.28, np.pi / 4)]; cv2.circle(v, c, 20, tin, 2, cv2.LINE_AA)
    return v


G = mapa_gaia()
cv2.imwrite("/tmp/gaia_mapa.png", G)
# ---------------------------------------------------------------- salão
a = le("pecas_salao.jpg"); Hh, Ww = a.shape[:2]; yy, xx = np.mgrid[0:Hh, 0:Ww].astype(np.float32)
# mapa sobre a mesa
q = np.float32([[84, 133], [192, 111], [261, 166], [139, 197]])
m = np.zeros((Hh, Ww), np.uint8); cv2.fillPoly(m, [np.int32(q * 16)], 255, cv2.LINE_AA, 4)
for p0, p1 in (((67, 129), (133, 196)), ((198, 97), (269, 153))): cv2.line(m, p0, p1, 0, 17, cv2.LINE_AA)
cv2.circle(m, (221, 178), 25, 0, -1, cv2.LINE_AA); cv2.circle(m, (238, 160), 10, 0, -1, cv2.LINE_AA)
papel = (a[..., 2] > a[..., 0] + 14) & (a.mean(2) > 118); m = (m * papel).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((5, 5)))
P = cv2.getPerspectiveTransform(np.float32([[0, 0], [900, 0], [900, 620], [0, 620]]), q)
w = cv2.warpPerspective(cv2.GaussianBlur(G, (0, 0), 1.6), P, (Ww, Hh), flags=cv2.INTER_AREA); k = cv2.GaussianBlur(m, (0, 0), .8).astype(np.float32)[..., None] / 255
a = a * (1 - k) + (w * 1.02) * k
# globo
cx, cy, R = 433.5, 161., 75.5
u, vv = (xx - cx) / R, (yy - cy) / R; rr = u * u + vv * vv; z = np.sqrt(np.clip(1 - rr, 0, 1))
an = np.radians(-20); u2, v2 = u * np.cos(an) - vv * np.sin(an), u * np.sin(an) + vv * np.cos(an)
lon = np.arctan2(u2, z); lat = np.arcsin(np.clip(v2, -1, 1))
g = cv2.remap(cv2.GaussianBlur(G, (0, 0), 1.8), (470 + lon * 330).astype(np.float32), (310 + lat * 235).astype(np.float32), cv2.INTER_AREA, borderMode=cv2.BORDER_REFLECT)
gr = np.minimum(np.abs(((lon * 3.8) + 50) % 1 - .5), np.abs(((lat * 3.8) + 50) % 1 - .5)); g = g * (1 - .13 * (gr < .02))[..., None]
g = g * (.62 + .42 * np.clip(z * .75 - u * .22 - vv * .34, 0, 1.1))[..., None]
m = (rr < 1).astype(np.uint8) * 255
anel = ((xx - 433.5) / 100) ** 2 + ((yy - 164) / 34.) ** 2; dentro = ((xx - 433.5) / 96) ** 2 + ((yy - 160) / 24.5) ** 2
m[(anel < 1.02) & (dentro > 1) & (yy > 160)] = 0
cv2.polylines(m, [np.int32([[446, 74], [470, 82], [488, 97], [503, 118], [512, 140], [516, 156]])], False, 0, 15, cv2.LINE_AA)
cv2.polylines(m, [np.int32([[484, 192], [480, 212], [470, 228], [455, 240], [434, 249]])], False, 0, 15, cv2.LINE_AA)
latao = (a[..., 2] - a[..., 0] > 78) & (a.mean(2) < 150) & (yy > 176) & (np.abs(yy - 190) < 16); m[latao] = 0
k = cv2.GaussianBlur(m, (0, 0), .7).astype(np.float32)[..., None] / 255; a = a * (1 - k) + g * k
T = tira_magenta(a)
cel = lambda x0, y0, x1, y1: T[y0:y1, x0:x1].copy()
grava("mesa_mapas", cel(20, 60, 315, 350)); grava("globo", cel(320, 50, 560, 350)); grava("telescopio", cel(565, 50, 800, 350))
grava("pergaminhos", cel(815, 70, 1030, 345)); grava("livros", cel(1040, 90, 1320, 340)); grava("redoma", cel(60, 400, 270, 712)); grava("lustre", cel(800, 395, 1065, 690))
ox, oy = grava("coruja_dorme", cel(320, 395, 500, 715)); info["coruja_dorme"]["pe"] = [418 - 320 - int(ox), 690 - 395 - int(oy)]
# coruja acordada: corpo e quatro asas
Z = lambda p: np.float32([[x / 3.4 + 520, y / 3.4 + 390] for x, y in p])
asas = {"e1": ([(5, 110), (330, 100), (385, 170), (425, 232), (462, 262), (470, 330), (440, 372), (385, 374), (335, 384), (285, 408), (180, 470), (5, 500)], (452, 300)),
        "e2": ([(292, 408), (340, 384), (385, 374), (440, 372), (478, 380), (452, 428), (430, 470), (412, 498), (385, 520), (330, 560), (230, 660), (150, 660), (150, 560)], (455, 402)),
        "d1": ([(676, 262), (700, 222), (735, 128), (1000, 128), (1000, 480), (860, 440), (800, 395), (770, 372), (735, 388), (680, 384), (660, 330)], (684, 300)),
        "d2": ([(672, 386), (735, 388), (770, 396), (812, 470), (860, 640), (780, 640), (700, 540), (612, 496), (630, 460), (652, 420)], (662, 412))}
cor = T.copy(); todo = np.zeros((Hh, Ww), np.uint8)
caixa = (520, 392, 815, 712)
for n, (p, piv) in asas.items():
    mk = np.zeros((Hh, Ww), np.uint8); cv2.fillPoly(mk, [np.int32(Z(p) * 16)], 255, cv2.LINE_AA, 4)
    todo = np.maximum(todo, mk)
    # a raiz da asa entra um pouco por baixo do corpo
    raiz = np.zeros((Hh, Ww), np.uint8); q = Z([piv])[0]; cv2.circle(raiz, (int(q[0]), int(q[1])), 9, 255, -1, cv2.LINE_AA)
    pt = T.copy(); pt[..., 3] *= np.maximum(mk, raiz).astype(np.float32) / 255
    c = pt[caixa[1]:caixa[3], caixa[0]:caixa[2]]; c[..., 3] *= 1; x0, y0 = grava("coruja_" + n, c)
    info["coruja_" + n].update(canto=[int(x0), int(y0)], pivo=[float(q[0] - caixa[0] - x0), float(q[1] - caixa[1] - y0)])
cor[..., 3] *= 1 - todo.astype(np.float32) / 255
c = cor[caixa[1]:caixa[3], caixa[0]:caixa[2]]; x0, y0 = grava("coruja_corpo", c)
info["coruja_corpo"].update(canto=[int(x0), int(y0)], pe=[676 - caixa[0], 692 - caixa[1]], olhos=[[float(v[0] - caixa[0]), float(v[1] - caixa[1])] for v in Z([(535, 188), (643, 188)])])
# estantes soltas e o livro voador (6 poses, 3 cores de capa)
E2 = tira_magenta(le("estantes_livros.jpg"))
for n, r in {"estante_vazia": (50, 55, 350, 482), "estante_cheia": (365, 55, 665, 482), "baixa_vazia": (680, 255, 978, 482), "baixa_cheia": (995, 255, 1292, 482)}.items():
    grava(n, E2[r[1]:r[3], r[0]:r[2]].copy())
poses = [(65, 530, 212, 702), (245, 522, 390, 706), (408, 540, 622, 696), (632, 550, 856, 686), (864, 542, 1072, 694), (1080, 532, 1306, 686)]
fo = np.zeros((3 * 190, 6 * 240, 4), np.float32)
for i, r in enumerate(poses):
    q = maior(E2[r[1]:r[3], r[0]:r[2]].copy()); al = q[..., 3] > 10; ys, xs = np.where(al.any(1))[0], np.where(al.any(0))[0]; q = q[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
    h, w = q.shape[:2]; x0, y0 = i * 240 + (240 - w) // 2, (190 - h) // 2
    hsv = cv2.cvtColor(q[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV)
    verm = ((hsv[..., 0] < 8) | (hsv[..., 0] > 168)) & (hsv[..., 1] > 105)
    kv = cv2.GaussianBlur(verm.astype(np.float32), (0, 0), .8)[..., None]
    for c, (hue, sat, val) in enumerate(((None, 1, 1), (106, .72, .92), (52, .62, .82))):
        z = q.copy()
        if hue is not None:
            t = hsv.astype(np.float32).copy(); t[..., 0] = hue; t[..., 1] *= sat; t[..., 2] *= val
            z[..., :3] = q[..., :3] * (1 - kv) + cv2.cvtColor(t.clip(0, 255).astype(np.uint8), cv2.COLOR_HSV2BGR) * kv
        fo[c * 190 + y0:c * 190 + y0 + h, x0:x0 + w] = z
cv2.imwrite(S + "livro_voador.png", fo.clip(0, 255).astype(np.uint8)); info["livro_voador"] = {"w": 240, "h": 190}
# estante que esconde a porta: só a frente, endireitada
e = T[375:722, 1090:1285].copy(); h, w0 = e.shape[:2]
M = np.float32([[1, 0, -8], [-.215, 1, 30]]); e = cv2.warpAffine(e, M, (146, h + 30), flags=cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0))
ye, xe = np.mgrid[0:e.shape[0], 0:146].astype(np.float32); topo = 42 + 72 - 72 * np.sqrt(np.clip(1 - ((xe - 72.5) / 73) ** 2, 0, 1))
e[..., 3] *= liso(-1, 1, ye - topo); grava("estante_porta", e)
# salão: o nicho vira uma peça à parte (fica por cima da estante que desliza)
s = le("salao.jpg"); hs, ws = s.shape[:2]                        # as beiradas somem no escuro liso do jogo
ys, xs = np.mgrid[0:hs, 0:ws].astype(np.float32); d = np.minimum(np.minimum(xs, ws - 1 - xs) / 40, np.minimum(ys / 14, (hs - 1 - ys) / 34))
k = liso(0, 1, d)[..., None]; s = s * k + np.float32([20, 24, 28]) * (1 - k)
g2 = cv2.resize(s, None, fx=1.8, fy=1.8, interpolation=cv2.INTER_LANCZOS4); g2 = g2 + (g2 - cv2.GaussianBlur(g2, (0, 0), 1.6)) * .55
cv2.imwrite(S + "salao.png", np.clip(g2, 0, 255).astype(np.uint8)); info["salao"] = {"w": g2.shape[1], "h": g2.shape[0]}
# ---------------------------------------------------------------- laboratório
T = tira_magenta(le("pecas_laboratorio.jpg"))
for n, r in {"mesa": (80, 20, 395, 260), "livro": (490, 30, 850, 252), "livro_fechado": (960, 20, 1245, 252), "varinha": (110, 265, 360, 495), "bancada_pocoes": (500, 255, 845, 512), "bancada_ervas": (930, 255, 1280, 512),
             "caldeirao": (130, 505, 350, 752), "cristal": (590, 510, 750, 748), "armario": (960, 505, 1255, 752)}.items():
    grava("lab_" + n, cel(*r))
im = le("laboratorio.jpg"); H, W = im.shape[:2]
yl, xl = np.mgrid[0:H, 0:W].astype(np.float32)
# o assoalho da direita vira o espelho do da esquerda: some o alçapão antigo, que abria para fora da Torre
esp = im[:, np.clip(2577 - np.arange(W), 0, W - 1)]
piso = yl - (856 - 451 * np.sqrt(np.clip(1 - ((xl - 1288.5) / 1062) ** 2, 0, 1)))
k = (liso(4, 12, piso) * (xl > 1288) * np.where((xl > 2296) & (yl < 885), 0, 1))[..., None]
im = im * (1 - k) + esp * k
# alçapão novo, inteiro dentro do piso: entra pelo lado do meio da sala e os degraus descem por dentro da Torre
AL = [np.float32(q) for q in ((1672, 1082), (1872, 1000), (2095, 1130), (1893, 1215))]      # esquerda, cima, direita, baixo


def alcapao(im):
    """tudo tirado da escada do sprite do salão (degraus, espelhos, parede e traço), encaixado na perspectiva do alçapão"""
    from traco import traco_mao
    sal = le("salao.jpg"); at = lambda *ps: np.float32([[1080 + x / 6, 330 + y / 6] for x, y in ps])
    # degraus do sprite: [piso: fundo esq, fundo dir, frente dir, frente esq], [espelho: cima esq, cima dir, baixo dir, baixo esq]
    DEG = [(at((40, 335), (675, 190), (760, 262), (108, 392)), at((108, 392), (760, 262), (760, 360), (108, 478))),
           (at((110, 480), (760, 360), (835, 440), (165, 545)), at((165, 545), (835, 440), (835, 522), (165, 628))),
           (at((-52, 196), (575, 22), (675, 98), (38, 248)), at((38, 248), (675, 98), (675, 190), (38, 330)))]
    TRC = (37 / 255, 32 / 255, 25 / 255); desce = np.float32([0, 1]); out = im.copy()
    def cola(q, dst, ganho=1., espelha=False):
        """leva o quadrilátero q do sprite para dst, com um fio de sobra para o traço original vir junto"""
        nonlocal out
        q = q[[1, 0, 3, 2]] if espelha else q; dst = np.float32(dst); m = dst.mean(0); A = cv2.getPerspectiveTransform(q, dst)
        x0, y0 = np.floor(dst.min(0) - 6).astype(int); x1, y1 = np.ceil(dst.max(0) + 6).astype(int); Tm = np.float32([[1, 0, -x0], [0, 1, -y0], [0, 0, 1]])
        w = cv2.warpPerspective(sal, Tm @ A, (x1 - x0, y1 - y0), flags=cv2.INTER_CUBIC); w = w + (w - cv2.GaussianBlur(w, (0, 0), 1.6)) * .22
        mk = np.zeros((y1 - y0, x1 - x0), np.uint8); d = dst + (dst - m) / np.maximum(np.linalg.norm(dst - m, axis=1, keepdims=True), 1) * 1.2; cv2.fillPoly(mk, [np.int32((d - (x0, y0)) * 16)], 255, cv2.LINE_AA, 4)
        a = mk.astype(np.float32)[..., None] / 255; z = out[y0:y1, x0:x1]; z[:] = z * (1 - a) + np.clip(w * ganho, 0, 255) * a
    def risca(linhas):
        nonlocal out
        sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(sf)
        for ps, w, al in linhas: c.new_path(); [c.line_to(*map(float, q)) for q in ps]; traco_mao(c, w, (*TRC, al), .30, .12)
        q = np.frombuffer(sf.get_data(), np.uint8).reshape(H, W, 4).astype(np.float32); q = cv2.GaussianBlur(q, (0, 0), .6); a = q[..., 3:] / 255; out = out * (1 - a) + q[..., :3]
    som = np.zeros((H, W), np.float32); cv2.fillPoly(som, [np.int32([q + (5, 20) for q in AL])], 1); som = cv2.GaussianBlur(som, (0, 0), 9)[..., None] * .38; out = out * (1 - som)
    m = sum(AL) / 4; E, T, D, B = [q + (m - q) * .20 for q in AL]; v = D - T; larg = E - T
    antes = out.copy(); mk = np.zeros((H, W), np.uint8); cv2.fillPoly(mk, [np.int32(np.float32([E, T, D, B]) * 16)], 255, cv2.LINE_AA, 4); vao = mk.astype(np.float32)[..., None] / 255
    out = out * (1 - vao) + np.float32([16, 18, 20]) * vao
    # parede de pedra do salão no lado do fundo, à direita
    cola(np.float32([(1092, 128), (1226, 222), (1226, 338), (1092, 244)]), [T, D, D + desce * 215, T + desce * 215], .80)
    n, ALT = 6, 23; linhas = []
    for i in range(n):                                      # cada degrau inteiro, encostado na parede, por cima dela
        y = 2 + i * ALT; p0, p1 = T + v * (i / n) + desce * y, T + v * ((i + 1) / n) + desce * y; pi, es = DEG[i % 3]; k = 1.04 - .075 * i
        cola(es, [p1 + larg, p1, p1 + desce * ALT, p1 + larg + desce * ALT], k); cola(pi, [p0 + larg, p0, p1, p1 + larg], k)
        linhas += [([p0 + larg, p0, p1, p1 + desce * ALT], 1.9, .95), ([p1 + larg + desce * ALT, p1 + desce * ALT], 1.8, .95)]
    risca(linhas)
    yg, xg = np.mgrid[0:H, 0:W].astype(np.float32); e0, e1 = (E + T) / 2, (D + B) / 2; u = ((xg - e0[0]) * (e1 - e0)[0] + (yg - e0[1]) * (e1 - e0)[1]) / ((e1 - e0) ** 2).sum()
    esc = (1 - .66 * liso(.18, 1.0, u))[..., None]; bei = np.zeros((H, W), np.float32); cv2.polylines(bei, [np.int32([E, T, D])], False, 1, 16); bei = 1 - .42 * np.clip(cv2.GaussianBlur(bei, (0, 0), 7) * 1.6, 0, 1)[..., None]      # sombra da borda no primeiro degrau
    out = antes * (1 - vao) + out * esc * bei * vao
    # borda: os mesmos blocos dos degraus
    for a, b, i0, i1, d, k, esp in ((AL[0], AL[1], E, T, 1, 1.08, False), (AL[2], AL[1], D, T, 2, .98, True), (AL[0], AL[3], E, B, 0, 1.02, False), (AL[3], AL[2], B, D, 1, 1.08, True)):
        cola(DEG[d][0], [a, b, i1, i0], k)
    for a, b, d in ((AL[0], AL[3], 0), (AL[3], AL[2], 1)): cola(DEG[d][1], [a, b, b + desce * 19, a + desce * 19], .98)
    fr = desce * 19; risca([([E, T, D, B, E], 1.8, .95), ([AL[3], AL[3] + fr], 1.7, .9)] + [([AL[i], q], 1.4, .8) for i, q in enumerate((E, T, D, B))]
          + [([AL[0], AL[1], AL[2], AL[2] + fr, AL[3] + fr, AL[0] + fr, AL[0]], 2.3, 1.)])
    return out


im = alcapao(im)
b, g, r = im[..., 0], im[..., 1], im[..., 2]
yl, xl = np.mgrid[0:H, 0:W].astype(np.float32)
mur = 856 - 567 * np.sqrt(np.clip(1 - ((xl - 1288) / 1089) ** 2, 0, 1)) - 5
acima = (yl < mur) | (np.abs(xl - 1288) > 1082) & (yl < 700)
fora = liso(14, 34, b - r) * liso(118, 150, g)
bron = liso(8, 30, r - b)
arm = np.maximum(bron, (1 - liso(95, 140, (r + g + b) / 3)) * cv2.dilate((bron > .5).astype(np.float32), np.ones((9, 9))))        # armação de bronze e traço
nc, lc, sc, _ = cv2.connectedComponentsWithStats(((arm > .3) & acima).astype(np.uint8))          # tracinhos soltos do contorno do vidro
arm = np.where(acima & np.isin(lc, np.where(sc[:, 4] < 900)[0]), 0, arm)
dens = cv2.blur((bron > .5).astype(np.float32), (27, 27)); arm = np.where(acima & (dens < .10), 0, arm)
perto = yl > mur - 62                                          # junto da mureta: só o que é mesmo azulado
az = np.where(acima, (1 - arm) * np.where(perto, liso(9, 20, b - r), 1), fora * (cv2.dilate((cv2.morphologyEx((fora > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((9, 9)))), np.ones((9, 9)))))
luz = np.clip((im.mean(2) - 200) / 55, 0, 1)
dentro = np.zeros((H, W), np.uint8); cv2.fillPoly(dentro, [np.int32([[1288 + 1050 * np.cos(t), 745 - 735 * np.sin(t)] for t in np.linspace(0, np.pi, 80)])], 1)
vidro = np.where((dentro > 0) & acima, np.clip(cv2.GaussianBlur(luz, (0, 0), 6) * .42 + .03, 0, .36), 0)
al = (1 - az) + az * vidro
c = np.where(az[..., None] > .5, np.float32([255, 252, 246]), im)
bei = (az > .02) & (az <= .5); c[bei] = np.minimum(im[bei], im[bei][:, 2:3] * 1.0 + 4)
lb = np.dstack([c, al * 255])
cv2.imwrite(S + "laboratorio.png", np.clip(lb, 0, 255).astype(np.uint8)); info["laboratorio"] = {"w": W, "h": H}
antes = json.load(open(RAIZ + "/data/interior_arte.json")) if os.path.exists(RAIZ + "/data/interior_arte.json") else {}
if "torre_abaixo" in antes: info["torre_abaixo"] = antes["torre_abaixo"]       # tools/arte_torre_abaixo.py
json.dump(info, open(RAIZ + "/data/interior_arte.json", "w"), indent=1)
# folha de conferência
v = np.zeros((1500, 1900, 3), np.uint8); v[:] = (90, 120, 90); x = y = hm = 0
for n in sorted(info):
    if n in ("salao", "laboratorio"): continue
    q = cv2.imread(S + n + ".png", -1).astype(np.float32); hh, ww = q.shape[:2]
    if x + ww > 1900: x, y, hm = 0, y + hm + 6, 0
    if y + hh < 1500: v[y:y + hh, x:x + ww] = v[y:y + hh, x:x + ww] * (1 - q[..., 3:] / 255) + q[..., :3] * q[..., 3:] / 255
    x += ww + 8; hm = max(hm, hh)
cv2.imwrite("/tmp/pecas.jpg", v)
f = np.zeros_like(lb[..., :3]); f[:] = (60, 60, 200);
