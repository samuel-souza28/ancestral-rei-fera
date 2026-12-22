#!/usr/bin/env python3
"""O que se vê da Torre por fora, em volta e embaixo da cúpula do laboratório: terraço com guarda-corpo, laje, apoios, parede e
janelas de bronze. Pedra tirada da arte da Torre (tools/torre/torre.jpg); aro, vão e vidro das janelas e os balaústres são montados
em camadas de profundidade no cilindro, nas proporções da arte. Grava assets/torre/interior/torre_abaixo.png."""
import json, os
import cairocffi as cairo
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src = open(RAIZ + "/tools/arte_torre.py").read().split("# ================================================================ porta dupla")[0]
amb = {"__file__": RAIZ + "/tools/arte_torre.py"}; exec(src, amb); tor = amb["im"].astype(np.float32)
X0, Y0, W, H = -60, 300, 2700, 1780                         # canto e tamanho da folha, em px da arte do laboratório
CX, K, ES = 1288.5, .474, 1.9
R_PISO, R_TER, R_PAR = 1075, 1290, 1120                     # piso da cúpula, terraço e parede da Torre
C_PISO, C_TER = 870, 1062                                   # altura do meio de cada um
rng = np.random.default_rng(8)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx += X0; yy += Y0
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def ruido(e, s):
    g = np.random.default_rng(s).random((int(H / e) + 3, int(W / e) + 3)).astype(np.float32)
    return cv2.resize(g, (W + int(e), H + int(e)), interpolation=cv2.INTER_CUBIC)[:H, :W]


def nitido(u): return np.clip(u + (u - cv2.GaussianBlur(u, (0, 0), 1.6)) * .7, 0, 255)


# ---------------------------------------------------------------- pedra da arte, desenrolada
def desenrola(rx, ry, y0, alt, graus, es=ES, cx=724.5):
    f = np.radians(graus); yv = np.arange(int(alt * es)) / es
    mx = np.repeat((cx + rx * np.sin(f))[None], len(yv), 0).astype(np.float32); my = (y0 + yv[:, None] - ry * (1 - np.cos(f))[None]).astype(np.float32)
    return cv2.remap(tor, mx, my, cv2.INTER_LANCZOS4), mx, my
vai_volta = lambda g, r, e=ES: np.concatenate([np.linspace(-g, g, int(2 * np.radians(g) * r * e), endpoint=False), np.linspace(g, -g, int(2 * np.radians(g) * r * e), endpoint=False)])


TRACO = (.165, .141, .149)                                  # cor do contorno do sprite
def traco_mao(k, w, cor, var=.34, macio=.30):
    """passa o traço no caminho atual do contexto k como no sprite: engrossa, afina, treme um pouco e tem a borda macia"""
    cam = k.copy_path_flat(); k.new_path(); subs = []; pts = []
    for t, q in cam:
        if t == cairo.PATH_MOVE_TO:
            if len(pts) > 1: subs.append(pts)
            pts = [q]
        elif t == cairo.PATH_LINE_TO: pts.append(q)
        elif t == cairo.PATH_CLOSE_PATH and pts: pts.append(pts[0]); subs.append(pts); pts = []
    if len(pts) > 1: subs.append(pts)
    cor = tuple(cor) + ((1.,) if len(cor) == 3 else ()); k.set_line_cap(cairo.LINE_CAP_ROUND)
    for ps in subs:
        ps = np.float64(ps); d = np.hypot(*np.diff(ps, axis=0).T); keep = np.r_[True, d > 1e-6]; ps = ps[keep]; d = d[d > 1e-6]
        if not len(d): continue
        L = np.r_[0, d.cumsum()]; n = max(2, int(L[-1] / (w * 1.1)) + 1); u = np.linspace(0, L[-1], n); X, Y = np.interp(u, L, ps[:, 0]), np.interp(u, L, ps[:, 1])
        r = np.random.default_rng(int(abs(ps[0].sum() * 13 + L[-1] * 7)) % 99991); a = r.uniform(0, 7, 6); z = u / w; fecha_ = np.hypot(*(ps[0] - ps[-1])) < 1e-6
        o = (np.sin(z * .23 + a[0]) + .7 * np.sin(z * .51 + a[1]) + .45 * np.sin(z * 1.1 + a[2])) / 1.6; e = w * (1 + var * o); m = w * .13 * (np.sin(z * .31 + a[3]) + .6 * np.sin(z * .83 + a[4]))
        if fecha_: j = np.clip(np.minimum(u, L[-1] - u) / (w * 5), 0, 1); e = w + (e - w) * j; m = m * j
        X += m; Y += m * np.cos(a[5])
        for g, al in (((1.75, macio), (1., 1.)) if macio else ((1., 1.),)):
            if al < 1: k.push_group()
            k.set_source_rgba(*cor[:3], 1 if al < 1 else cor[3])
            for i in range(n - 1): k.set_line_width(float((e[i] + e[i + 1]) / 2 * g)); k.move_to(X[i], Y[i]); k.line_to(X[i + 1], Y[i + 1]); k.stroke()
            if al < 1: k.pop_group_to_source(); k.paint_with_alpha(al * cor[3])


def parede(larg, alt):
    """pedras em fileiras, no tamanho, nas cores e no traço da arte da Torre"""
    sfp = cairo.ImageSurface(cairo.FORMAT_ARGB32, larg, alt); p = cairo.Context(sfp); p.set_line_join(cairo.LINE_JOIN_ROUND); r = np.random.default_rng(21)
    p.set_source_rgb(.20, .18, .20); p.paint()
    cores = [(141, 131, 120), (133, 125, 118), (126, 121, 119), (146, 134, 119), (122, 116, 117), (131, 122, 124), (152, 141, 128)]; cores = [tuple(v / 255 for v in q) for q in cores]
    def pedra(x0, y0, x1, y1):
        kx, ky = x1 - x0, y1 - y0; cx_, cy_ = np.minimum(r.uniform(.02, .085, 4) * kx * r.choice([1, 1, 1, 2.2], 4), 34), r.uniform(.05, .17, 4) * ky; j = lambda e=5.: r.uniform(-e, e)
        v = [(x0 + cx_[0], y0 + j(3)), ((x0 + x1) / 2 + j(20), y0 + j(4)), (x1 - cx_[1], y0 + j(3)), (x1 + j(2), y0 + cy_[1]), (x1 + j(2), y1 - cy_[2]), (x1 - cx_[2], y1 + j(3)), ((x0 + x1) / 2 + j(20), y1 + j(4)), (x0 + cx_[3], y1 + j(3)), (x0 + j(2), y1 - cy_[3]), (x0 + j(2), y0 + cy_[0])]
        def cam():
            p.new_path(); n = len(v)
            for i in range(n):
                a, q, z = np.array(v[i - 1]), np.array(v[i]), np.array(v[(i + 1) % n]); l0, l1 = np.hypot(*(a - q)), np.hypot(*(z - q)); e = min(9., l0 * .4, l1 * .4); A, B = q + (a - q) / l0 * e, q + (z - q) / l1 * e
                p.line_to(*A); p.curve_to(*(A * .4 + q * .6), *(B * .4 + q * .6), *B)
            p.close_path()
        c0 = np.array(cores[r.integers(len(cores))]) * r.uniform(.93, 1.09); cam(); p.set_source_rgb(*np.clip(c0, 0, 1)); p.fill(); p.save(); cam(); p.clip()
        def mancha(mx, my, rx, ry, cor, al):                 # mancha de contorno quebrado e seco
            t = np.linspace(0, 2 * np.pi, 15)[:-1]; e = r.uniform(.72, 1.22, 14); p.new_path(); [p.line_to(mx + rx * q * np.cos(w), my + ry * q * np.sin(w)) for w, q in zip(t, e)]; p.close_path(); p.set_source_rgba(*np.clip(cor, 0, 1), al); p.fill()
        mancha(x0 + kx * r.uniform(.25, .5), y0 + ky * r.uniform(.15, .4), kx * r.uniform(.26, .44), ky * r.uniform(.26, .42), c0 * 1.13 + (.008, .004, -.004), .85)
        mancha(x0 + kx * r.uniform(.6, .95), y0 + ky * r.uniform(.65, 1.), kx * r.uniform(.30, .5), ky * r.uniform(.25, .45), c0 * .84 + (-.004, 0, .014), .85)
        if r.random() < .6: mancha(x0 + kx * r.uniform(.1, .9), y0 + ky * r.uniform(.2, .9), kx * r.uniform(.10, .2), ky * r.uniform(.12, .24), c0 * r.choice([.90, 1.08]), .8)
        def risca(ps, cor, w): p.new_path(); p.move_to(*ps[0]); [p.line_to(*z) for z in ps[1:]]; p.set_source_rgba(*cor); p.set_line_width(w); p.stroke()
        risca([v[7], v[6], v[5], v[4], v[3]], (.21, .19, .24, .42), 13); risca([v[8], v[9], v[0], v[1], v[2]], (.72, .68, .61, .42), 8)
        p.restore(); cam(); traco_mao(p, 4.4, TRACO, .42, .0)
        if r.random() < .20:                                 # trinca
            a = r.uniform(.3, .7); X = x0 + a * kx; Y = y0 + 2; pts = [(X, Y)]
            for _ in range(5): X += r.uniform(-9, 13); Y += ky * r.uniform(.08, .16); pts.append((X, Y))
            risca(pts, (.185, .165, .185, .9), 2.6)
    y = -20.
    while y < alt:
        hf = r.uniform(86, 116); x = -r.uniform(0, 130)
        while x < larg:
            l = r.uniform(118, 236)
            if l < 160 and r.random() < .16: m = y + hf * r.uniform(.42, .58); pedra(x + 3, y + 3, x + l - 3, m - 2); pedra(x + 3, m + 2, x + l - 3, y + hf - 3)
            else: pedra(x + 1, y + 1 + r.uniform(-2, 2), x + l - 1, y + hf - 1 + r.uniform(-2, 2))
            x += l
        y += hf
    q = np.frombuffer(sfp.get_data(), np.uint8).reshape(alt, larg, 4)[..., :3].astype(np.float32)
    n = lambda e, k: cv2.resize(np.random.default_rng(k).random((int(alt / e) + 3, int(larg / e) + 3)).astype(np.float32), (larg, alt), interpolation=cv2.INTER_CUBIC)
    q = cv2.GaussianBlur(q, (0, 0), .8) * (1 + (n(4, 1) - .5) * .06 + (n(150, 3) - .5) * .12)[..., None]
    escuro = 1 - np.clip(q.mean(2) / 90, 0, 1)                # musgo que nasce nas juntas
    mg = liso(.88, .97, n(130, 4) * .72 + n(12, 5) * .26 + escuro * .24)[..., None]; q = q * (1 - mg) + np.float32([44, 98, 82]) * (.65 + .8 * n(4, 6))[..., None] * mg
    return np.clip(q, 0, 255)


tela = np.zeros((H, W, 4), np.float32)


def poe(cor, a):
    a = a[..., None].astype(np.float32); al = tela[..., 3:] / 255
    f = a + al * (1 - a); tela[..., :3] = (cor * a + tela[..., :3] * al * (1 - a)) / np.maximum(f, 1e-4); tela[..., 3:] = f * 255


def no_cilindro(tex, R, cy, desl=0.):
    """tex desce a partir da linha da frente do círculo (R, cy)"""
    s = (xx - CX) / R; ok = np.abs(s) < 1; f = np.arcsin(np.clip(s, -1, 1)); y = yy - (cy + R * K * np.cos(f))
    q = cv2.remap(np.hstack([tex, tex[:, :4]]), ((f * R + desl) % tex.shape[1]).astype(np.float32), np.clip(y, 0, tex.shape[0] - 1).astype(np.float32), cv2.INTER_LINEAR)
    return q, ok * np.clip(y + .5, 0, 1) * np.clip(tex.shape[0] - y - .5, 0, 1), f, y


# luz medida no sprite (faces de pé): quente e clara à esquerda, neutra no meio, metade do brilho e azulada à direita. Ganhos R, G, B
LUZ_F = np.radians([-90, -62, -36, -14, 6, 20, 36, 60, 90])
LUZ_G = np.float32([(.60, .60, .62), (.90, .885, .87), (1.05, 1.035, .99), (1.00, 1.00, .985), (.90, .925, .955), (.76, .79, .88), (.585, .625, .755), (.50, .545, .69), (.40, .44, .58)])
def ganho(f): return np.stack([np.interp(f, LUZ_F, LUZ_G[:, i]) for i in range(3)], -1).astype(np.float32)
def luz(f): return ganho(f)[..., ::-1]
def aplaina(u, e=150):
    """tira da textura a luz que ela já trazia do sprite; fica só a pintura da pedra"""
    n = u.shape[1]; q = np.hstack([u, u, u]); m = cv2.GaussianBlur(cv2.blur(q, (1, u.shape[0] * 2)), (0, 0), e)[:, n:2 * n]; return np.clip(u * (np.float32([118, 126, 135]) / np.maximum(m, 20)), 0, 255)


# ---------------------------------------------------------------- desenho em perspectiva
sf = None; c = None
def abre():
    global sf, c
    sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H); c = cairo.Context(sf); c.translate(-X0, -Y0); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND)
def fecha(pinta=.5):
    q = np.frombuffer(sf.get_data(), np.uint8).reshape(H, W, 4).astype(np.float32); q = cv2.GaussianBlur(q, (0, 0), .75); a = q[..., 3] / 255
    v = 1 + pinta * ((ruido(26, 61) - .5) * .30 + (ruido(5, 62) - .5) * .14 + (ruido(80, 63) - .5) * .22)
    poe(np.clip(q[..., :3] / np.maximum(a, 1e-3)[..., None] * v[..., None], 0, 255), a)
TIN = TRACO
def P3(f, R, cy, b=0.): return CX + R * np.sin(f), cy + R * K * np.cos(f) + b
def pol(ps, cor, lin=3.4, tin=TIN):
    c.new_path(); c.move_to(*ps[0]); [c.line_to(*q) for q in ps[1:]]; c.close_path(); c.set_source_rgb(*cor); c.fill_preserve()
    if lin: traco_mao(c, lin, tin)
    c.new_path()
def clar(f): return float(luz(np.float32([f]))[0].mean())
def tom(f, k=1.): return tuple(np.clip(np.float32([.540, .500, .468]) * ganho(f) * k, 0, 1).tolist())
def caixa(f, cy, d0, d1, larg, b0, b1, k=1., afina=1.):
    """bloco no círculo: d0..d1 raio, larg ao longo dele, b0 (topo) .. b1 (pé); afina: largura do pé"""
    def q(a, R, b): u = np.array(P3(f, R, cy, b)); return (u[0] + a * np.cos(f), u[1] - a * K * np.sin(f))
    h = larg / 2; faces = []
    for (a0, r0), (a1, r1), nf in (((-h, d1), (h, d1), f), ((h, d1), (h, d0), f + np.pi / 2), ((h, d0), (-h, d0), f + np.pi), ((-h, d0), (-h, d1), f - np.pi / 2)):
        if np.cos(nf) > .02: faces.append((np.cos(nf), a0, r0, a1, r1, nf))
    for _, a0, r0, a1, r1, nf in sorted(faces):
        pol([q(a0, r0, b0), q(a1, r1, b0), q(a1 * afina, r1, b1), q(a0 * afina, r0, b1)], tom(np.arctan2(np.sin(nf), np.cos(nf)), k * .93))
    pol([q(-h, d0, b0), q(h, d0, b0), q(h, d1, b0), q(-h, d1, b0)], tom(-.5, 1.16 * k * (.78 + .22 * clar(f))))


# peças traçadas por cima do sprite da Torre (medidas tiradas dele): balaústre, poste de frente, poste da curva e apoios
EP = 2.43                                                   # tamanho das peças: mesma proporção altura x espaço do sprite
def rgb(r, g, b, k=1.): k = np.broadcast_to(np.float32(k), 3); return tuple(float(min(1., v / 255 * q)) for v, q in zip((r, g, b), k))
def forma(pts, cor, lin=0, tin=TIN):
    """pts: lista de pontos; um grupo de 3 é curva"""
    c.new_path(); c.move_to(*pts[0])
    for q in pts[1:]: c.curve_to(*q[0], *q[1], *q[2]) if isinstance(q[0], tuple) else c.line_to(*q)
    c.close_path()
    if isinstance(cor, tuple): c.set_source_rgba(*cor)
    else: c.set_source(cor)
    c.fill_preserve()
    if lin: traco_mao(c, lin, tin)
    c.new_path()
def liso_(pts, w, cor): c.new_path(); [c.line_to(*q) for q in pts]; c.set_source_rgba(*cor); c.set_line_width(w); c.stroke()
def traco(pts, w, cor=TIN):
    if len(cor) == 4 and cor[3] < .5: return liso_(pts, w, cor)              # sombra ou luz: sem tremor
    c.new_path(); [c.line_to(*q) for q in pts]; traco_mao(c, w, cor)
def deitado(x0, x1, cores): g = cairo.LinearGradient(x0, 0, x1, 0); [g.add_color_stop_rgb(o, *q) for o, q in cores]; return g
def coloca(x, y, e, espelha=False): c.save(); c.translate(x, y); c.scale(-e if espelha else e, e)


def desenha_balaustre(x, y, alt, k, luz_dir=0):
    coloca(x, y, alt / 192); c.scale(.87, 1); c.translate(0, -192)
    g = lambda a, b: deitado(-44, 44, [(0, rgb(98, 88, 88, k)), (.26, rgb(134, 122, 115, k * a)), (.46, rgb(168, 153, 141, k * a)), (.68, rgb(124, 113, 109, k)), (1, rgb(82, 74, 80, k * b))])
    corpo = [(-25, 34), ((-31, 58), (-43, 86), (-40, 114)), ((-37, 130), (-32, 138), (-28, 148)), (28, 148), ((32, 138), (37, 130), (39, 112)), ((43, 86), (31, 58), (25, 34))]
    forma(corpo, g(1., 1.), 8)
    forma([(-14, 52), ((-24, 80), (-24, 104), (-16, 128)), ((-6, 134), (4, 128), (6, 112)), ((9, 86), (4, 62), (0, 50))], (*rgb(196, 180, 163, k), .42))
    forma([(16, 46), ((28, 74), (32, 104), (20, 138)), (30, 138), ((40, 110), (38, 74), (27, 44))], (*rgb(84, 74, 80, k), .40))
    forma([(-34, 146), (34, 146), (39, 160), (46, 176), ((47, 186), (45, 190), (40, 191)), (-40, 191), ((-45, 190), (-47, 186), (-46, 176)), (-39, 160)], g(1.02, .95), 8)
    forma([(-32, 153), (18, 154), (26, 170), (-36, 172)], (*rgb(188, 172, 157, k), .50))
    forma([(-44, -14), (44, -14), (44, 16), ((43, 26), (38, 30), (32, 34)), (-32, 34), ((-38, 30), (-43, 26), (-44, 16))], g(.90, .9), 8)
    forma([(-36, 6), (6, 6), (4, 22), (-32, 22)], (*rgb(176, 160, 147, k), .35)); c.restore()


MEIA_CAPA = 41
def bloco(f, meio_r, larg, b0, b1, k, trinca=False, canto=11., pe=True):
    """bloco de pedra preso ao círculo do guarda-corpo: gira com a curva, então o corrimão entra e sai pelo meio dos lados"""
    def q(a, d, b): x, y = P3(f, R_G + d, C_TER, b); return (float(x + a * np.cos(f)), float(y - a * K * np.sin(f)))
    mix = lambda A, B, t: tuple(A[i] * (1 - t) + B[i] * t for i in range(2)); h = larg / 2; m = meio_r; faces = []
    for (a0, d0), (a1, d1), n in (((-h, m), (h, m), f), ((h, m), (h, -m), f + np.pi / 2), ((h, -m), (-h, -m), f + np.pi), ((-h, -m), (-h, m), f - np.pi / 2)):
        if np.cos(n) > .03: faces.append((np.cos(n), (a0, d0), (a1, d1), n))
    todos = np.float32([q(a, d, b) for a in (-h, h) for d in (-m, m) for b in (b0, b1)]); casco = [tuple(map(float, v[0])) for v in cv2.convexHull(todos)]
    def contorno():                                         # cantos arredondados, como no sprite
        c.new_path()
        for i, v in enumerate(casco):
            a, z = casco[i - 1], casco[(i + 1) % len(casco)]; e0, e1 = np.hypot(v[0] - a[0], v[1] - a[1]), np.hypot(z[0] - v[0], z[1] - v[1]); r = min(canto, e0 * .42, e1 * .42)
            p0, p1 = mix(v, a, r / max(e0, 1e-3)), mix(v, z, r / max(e1, 1e-3)); c.line_to(*p0); c.curve_to(*mix(p0, v, .6), *mix(p1, v, .6), *p1)
        c.close_path()
    c.save(); contorno(); c.clip()
    for cn, A, B, n in sorted(faces):
        t = (np.sin(n) + 1) / 2; t = float(liso(.22, .62, t)); cor = rgb(*[142 * (1 - t) + 95 * t, 131 * (1 - t) + 87 * t, 122 * (1 - t) + 90 * t], k)
        A0, B0, A1, B1 = q(*A, b0), q(*B, b0), q(*A, b1), q(*B, b1); forma([A0, B0, B1, A1], (*cor,))
        if abs(B0[0] - A0[0]) > 16:                         # luz pintada na face
            z = lambda u, v: mix(mix(A0, B0, u), mix(A1, B1, u), v); forma([z(.10, .10), z(.52, .10), z(.44, .86), z(.10, .90)], (*rgb(166, 153, 139, k), .40)); forma([mix(A0, A1, .80), mix(B0, B1, .80), B1, A1], (*rgb(84, 74, 78, k), .30))
            if trinca and cn > .6: traco([z(.30, .26), z(.40, .44), z(.58, .56), z(.66, .74)], 2.2, (.36, .28, .26, .9))
    kt = .80 + .20 * np.float32(k); T = [q(-h, -m, b0), q(h, -m, b0), q(h, m, b0), q(-h, m, b0)]; forma(T, (*rgb(190, 175, 157, kt),))
    g = tuple(sum(v[i] for v in T) / 4 for i in range(2)); forma([mix(v, g, .20) for v in T], (*rgb(204, 190, 173, kt), .60))
    for cn, A, B, n in faces:                               # arestas: luz pintada e um fio castanho, sem linha preta
        liso_([q(*A, b0 + 1.5), q(*B, b0 + 1.5)], 2., (.40, .33, .30, .34)); liso_([q(*A, b0 - 1.), q(*B, b0 - 1.)], 3., (*rgb(218, 204, 186, .30 + .70 * np.float32(k)), .70))
    if len(faces) == 2:
        com = [v for v in (faces[0][1], faces[0][2]) if v in (faces[1][1], faces[1][2])]
        if com: V = com[0]; liso_([q(*V, b0 + 3), q(*V, b1 - 3)], 3.2, (*rgb(200, 186, 168, .22 + .78 * np.float32(k)), .55)); W = q(*V, b0); c.new_path(); c.arc(*W, 4.5, 0, 7); c.set_source_rgba(*rgb(226, 213, 195, .30 + .70 * np.float32(k)), .65); c.fill()
    c.restore()
    if pe: contorno(); traco_mao(c, 5., TIN)
    else:                                                   # coluna: sem linha embaixo, onde encontra o pé
        baixo = [v for v in casco if any(np.hypot(v[0] - q(a, d, b1)[0], v[1] - q(a, d, b1)[1]) < .5 for a in (-h, h) for d in (-m, m))]; esq, dir_ = min(casco), max(casco)
        for v in (esq, dir_): lado = [u for u in casco if abs(u[0] - v[0]) < .6]; y0_, y1_ = min(u[1] for u in lado), max(u[1] for u in lado); c.new_path(); c.move_to(v[0], y0_); c.line_to(v[0], y1_); traco_mao(c, 5., TIN)


def desenha_poste(f, parte, k):
    if parte == "corpo": bloco(f, 37, 74, -22, 2, k); bloco(f, 28, 56, ALTO + FACE, -20, k, True, 3., False)
    else: bloco(f, MEIO + 13, 2 * MEIA_CAPA, ALTO - 15, ALTO + FACE + 13, k)         # maior que o corrimão: sobra uma moldura em volta do encaixe


def desenha_apoio(f, k):
    """apoio de pedra preso à parede redonda: a base e o bloco de cima acompanham a curva da Torre"""
    h = 37; A = lambda a, d, b: P3(f + a / R_PAR, R_PAR + d, C_TER, b); aa = np.linspace(-h, h, 9); ld = 1 if f < 0 else -1      # lado que se vê: o do meio da Torre
    v = np.linspace(0, 1, 15); perfil = [(66 - 30 * float(liso(0, .95, t)) + 4 * np.sin(t * np.pi), 174 + 126 * t) for t in v]                       # voluta
    a, b, d = rgb(130, 121, 116, k), rgb(106, 98, 97, k), rgb(64, 57, 67, k)
    c.save(); lado = [A(ld * h, 0, 176)] + [A(ld * h, *q) for q in perfil] + [A(ld * h, 0, 300)]
    som_ = [(x + 16, y + 12) for x, y in [A(q, 34, 300) for q in aa] + [A(h, 0, 300), A(h, 0, 150)]]; forma(som_ + [A(-h, 20, 170)], (.13, .11, .16, .30))
    fr = lambda i, j: [A(q, *perfil[i]) for q in aa] + [A(q, *perfil[j]) for q in aa[::-1]]
    forma(lado, (*d,))
    for i in range(14): t = i / 13; forma(fr(i, 14), (*np.clip(np.float32(b) * (.74 + .34 * min(1, t * 2.6) - .10 * max(0, t - .6)), 0, 1).tolist(),))
    z = lambda u0, u1, i0, i1: [A(-h + 2 * h * u0, *perfil[i]) for i in range(i0, i1)] + [A(-h + 2 * h * u1, *perfil[i]) for i in range(i1 - 1, i0 - 1, -1)]
    forma(z(.12, .52, 4, 13), (*rgb(128, 119, 115, k), .38)); liso_([A(ld * h, *q) for q in perfil], 2.4, (*rgb(150, 140, 133, k), .55))
    sil = [A(-ld * q, *perfil[0]) for q in (h,)] + [A(-ld * h, *q) for q in perfil] + [A(q, *perfil[-1]) for q in (aa if ld > 0 else aa[::-1])] + [A(ld * h, 0, 300), A(ld * h, 0, 176)]; c.new_path(); [c.line_to(*q) for q in sil]; traco_mao(c, 4.8, TIN)
    # bloco de cima
    D, H = 82, 4; ab = np.linspace(-h - H, h + H, 9); L_ = ld * (h + H); forma([A(L_, 0, 92), A(L_, D, 92), A(L_, D, 180), A(L_, 0, 180)], (*rgb(80, 72, 79, k),)); forma([A(q, D, 92) for q in ab] + [A(q, D, 180) for q in ab[::-1]], (*a,))
    forma([A(q, D, 168) for q in ab] + [A(q, D, 180) for q in ab[::-1]], (*rgb(88, 80, 83, k), .55)); liso_([A(L_, D, 100), A(L_, D, 178)], 2.6, (*rgb(166, 154, 145, k), .60))
    c.new_path(); [c.line_to(*q) for q in [A(-L_, D, 92), A(-L_, D, 180)] + [A(q, D, 180) for q in (ab if ld > 0 else ab[::-1])] + [A(L_, 0, 180), A(L_, 0, 92)]]; traco_mao(c, 4.8, TIN); c.restore()


R_G = R_TER - 46; ALTO, FACE, MEIO = -192, 34, 38            # raio, altura do corrimão, frente e meia largura
POSTES = [(i + .5) * 2 * np.pi / 7 for i in range(7)]; POSTES = [float(np.arctan2(np.sin(f), np.cos(f))) for f in POSTES]
def onda(n, s, k=6):
    r = np.random.default_rng(s); u = np.linspace(0, 1, n); return sum(np.sin(u * 2 * np.pi * i * r.uniform(.8, 1.3) + r.uniform(0, 7)) / i ** .75 for i in range(1, k)) / 2.2


nrm = lambda f: float(np.arctan2(np.sin(f), np.cos(f)))
def guarda_corpo():
    pecas = [(P3(f, R_G, C_TER)[1], "p", f) for f in POSTES]
    for f in POSTES:
        for i in range(1, 9): g = f + i / 9 * 2 * np.pi / 7; pecas.append((P3(g, R_G, C_TER)[1], "b", float(np.arctan2(np.sin(g), np.cos(g)))))
    # sombra de cada pé na neve
    abre()
    for _, t, f in pecas:
        x, y = P3(f, R_G, C_TER); c.save(); c.translate(x + 16, y - 4); c.scale(44 if t == "p" else 30, 11); c.new_path(); c.arc(0, 0, 1, 0, 7); c.restore(); c.set_source_rgba(.38, .47, .62, .5); c.fill()
    fecha(0)
    abre(); sombra = lambda f: (.14 + .88 * ganho(f if np.cos(f) > 0 else nrm(np.pi - f))) * (.84 if np.cos(f) < 0 else 1.)
    for y, t, f in sorted(pecas):
        x = P3(f, R_G, C_TER)[0]
        if t == "b": desenha_balaustre(x, y, -ALTO - FACE - 4, sombra(f))
        else: desenha_poste(f, "corpo", sombra(f))
    fecha(.22)
    # De trás para a frente: poste, trecho de corrimão, poste... Assim o corrimão sai pela frente da face do bloco que se vê
    # e entra por trás do bloco seguinte. Nunca desenhar todos os blocos por cima do corrimão.
    L = 2 * np.pi / 7; d = MEIA_CAPA / R_G
    def trecho(f0):
        f1 = f0 + L; m = np.cos(f0 + L / 2); a = f0 + (d if m > np.cos(f0) else 0); b = f1 - (d if m > np.cos(f1) else 0); T = np.linspace(a, b, 121)
        for frente_, R in ((False, R_G - MEIO), (True, R_G + MEIO)):
            fs = np.array([v for v in T if (np.cos(v) > 0) == frente_])
            if len(fs) < 3: continue
            for i in range(0, len(fs) - 1, 5):
                g = fs[i:i + 7]; f = nrm(g[len(g) // 2]); pol([P3(v, R, C_TER, ALTO) for v in g] + [P3(v, R, C_TER, ALTO + FACE) for v in g[::-1]], rgb(138, 127, 121, sombra(f)), 0)
            traco([P3(v, R, C_TER, ALTO + FACE - 7) for v in fs], 9, (.16, .13, .16, .28)); traco([P3(v, R, C_TER, ALTO + FACE) for v in fs], 5.)
        for i in range(0, len(T) - 1, 5):
            g = T[i:i + 7]; f = nrm(g[len(g) // 2]); pol([P3(v, R_G - MEIO, C_TER, ALTO) for v in g] + [P3(v, R_G + MEIO, C_TER, ALTO) for v in g[::-1]], rgb(190, 175, 157, .80 + .20 * sombra(f)), 0)
        for fr_, R, outra in ((True, R_G + MEIO, R_G - MEIO), (False, R_G - MEIO, R_G + MEIO)):
            fs = [v for v in T if (np.cos(v) > 0) == fr_]
            if len(fs) < 3: continue
            liso_([P3(v, R, C_TER, ALTO + 1.5) for v in fs], 2.2, (.36, .29, .27, .50)); liso_([P3(v, R, C_TER, ALTO - 1.5) for v in fs], 3., (*rgb(216, 202, 183, .80 + .20 * sombra(f0 + L / 2)), .70)); traco([P3(v, outra, C_TER, ALTO) for v in fs], 4.6)
        for p, e, s_ in ((f0, a, 1), (f1, b, -1)):          # encaixe: o perfil do corrimão marcado na face do bloco
            if m <= np.cos(p): continue
            R = R_G + MEIO if np.cos(e) > 0 else R_G - MEIO
            for w, al in ((20, .13), (11, .20)):             # sombra do bloco sobre o corrimão
                z = e + s_ * w / 2 / R_G; c.set_line_cap(cairo.LINE_CAP_BUTT); traco([P3(z, R_G - MEIO, C_TER, ALTO), P3(z, R_G + MEIO, C_TER, ALTO)], w, (.12, .09, .13, al)); traco([P3(z, R, C_TER, ALTO), P3(z, R, C_TER, ALTO + FACE)], w * abs(np.cos(e)), (.12, .09, .13, al)); c.set_line_cap(cairo.LINE_CAP_ROUND)
            traco([P3(e, R_G - MEIO, C_TER, ALTO), P3(e, R_G + MEIO, C_TER, ALTO)], 5.); traco([P3(e, R, C_TER, ALTO), P3(e, R, C_TER, ALTO + FACE)], 5.)
    def neve(k, f):
        trechos = [(.10, .60), (.72, .90)] if k % 3 == 0 else ([(.10, .90)] if k % 3 == 1 else [(.12, .34), (.44, .90)])
        for j, (u0, u1) in enumerate(trechos):
            m = 420; u = np.linspace(0, 1, m); fs = f + L * (u0 + (u1 - u0) * u); env = np.clip(np.minimum(u, 1 - u) * 7, 0, 1) ** .6; sd = 100 + k * 10 + j
            dentro = -MEIO + 4 + (1 - env) * MEIO * .9 + 5 * np.abs(onda(m, sd)); fora = MEIO * (.55 + .55 * env) + 11 * onda(m, sd + 1); fora = np.maximum(np.minimum(fora, MEIO + 2), dentro + 2)
            pinga = liso(MEIO - 14, MEIO, fora) * (6 + 34 * np.clip(onda(m, sd + 2, 9), 0, 1.3) ** 1.5) * env; costas = np.cos(fs) < 0
            cima = [P3(g, R_G + q, C_TER, ALTO - 9 * e) for g, q, e in zip(fs, dentro, env)]
            baixo = [P3(g, R_G + (q if not b else min(q, MEIO)), C_TER, ALTO + (0 if b else z)) for g, q, z, b in zip(fs, fora, pinga, costas)]
            claro = [P3(g, R_G + q - 9 - 7 * abs(o), C_TER, ALTO - 9 * e + (0 if b else z * .45)) for g, q, z, b, o, e in zip(fs, fora, pinga, costas, onda(m, sd + 3), env)]
            e = .62 + .38 * clar(nrm(fs[m // 2]))
            pol(cima + baixo[::-1], tuple(np.float32((.655, .722, .782)) * (.55 + .45 * e)), 0); pol(cima + claro[::-1], tuple(np.float32((.915, .938, .952)) * (.40 + .60 * e)), 0); liso_(cima, 2.4, (*TIN, .34 if np.cos(fs[m // 2]) > .75 else .49))
    ordem = [(np.cos(f), 0, k, f) for k, f in enumerate(POSTES)] + [(np.cos(f + L / 2), 1, k, f) for k, f in enumerate(POSTES)]
    for _, t, k, f in sorted(ordem):
        abre()
        if t == 0: desenha_poste(f, "topo", sombra(f)); fecha(.22)
        else: trecho(f); fecha(.22); abre(); neve(k, f); fecha(.22)


# ================================================================ montagem, de trás para a frente
dT = np.hypot((xx - CX) / R_TER, (yy - C_TER) / (R_TER * K)); frente = yy >= C_TER
ang = np.degrees(np.arctan2((yy - C_TER) / K, xx - CX))
# piso do terraço com neve
pd = np.float32([146, 152, 158]) * (.84 + .24 * ruido(60, 41) + .10 * ruido(7, 42))[..., None]
j = np.minimum(np.abs((ang / 6) % 1 - .5) * 6 * 20, np.abs(dT - .915) * R_TER * .6); pd = np.where((j < 1.7)[..., None], np.float32([84, 90, 97]), pd)
dentro = np.hypot((xx - CX) / R_PISO, (yy - C_TER) / (R_PISO * K))
nv = ruido(120, 43) * .62 + .22 * ruido(26, 44) + .30 * np.exp(-np.clip(dentro - 1, 0, 9) / .07) + .32 - .34 * liso(.975, 1.0, dT)
kn = liso(.56, .585, nv)[..., None]; t1 = ruido(150, 45) * .7 + ruido(38, 46) * .3; nb = np.float32([241, 238, 232]) * np.ones((H, W, 1), np.float32)
for lim, cor in ((.47, (226, 215, 202)), (.60, (203, 186, 164))): kk = liso(lim, lim + .02, t1)[..., None]; nb = nb * (1 - kk) + np.float32(cor) * kk
nb = nb * (1 - liso(.10, .95, (xx - CX) / R_TER)[..., None] * np.float32([.06, .13, .19])); nb = nb * (1 - .16 * np.exp(-np.clip(dentro - 1, 0, 9) / .035))[..., None]
pd = pd * (1 - kn) + nb * kn; pd *= (.86 + .14 * np.clip(np.cos(np.radians(ang) - np.pi / 2 + .3), 0, 1))[..., None]
# parede da Torre
ALT = 960; muro = parede(int(np.pi * R_PAR) + 4, ALT)
q, a, f, h = no_cilindro(muro, R_PAR, C_TER, np.pi * R_PAR / 2); lim = 109 + 80 * np.cos(f) + 92 + 14 * np.sin(f * 21) + 9 * np.sin(f * 47 + 1); som = np.float32([.64, .56, .55]) + np.float32([.36, .44, .45]) * liso(-9, 9, h - lim)[..., None] * (.88 + .12 * liso(0, 90, h - lim))[..., None]
poe(q * luz(f) * som, a)
# uma cinta mais abaixo, como na arte
cinta, _, _ = desenrola(306, 97, 640 + 655 / 1.6 - 2, 50, vai_volta(58, 306)); cinta = aplaina(nitido(cinta))
CB = C_TER + 505; RC = R_PAR + 62; d = np.hypot((xx - CX) / RC, (yy - CB) / (RC * K)); ia = np.hypot((xx - CX) / R_PAR, (yy - CB) / (R_PAR * K))
tp = np.float32([150, 156, 162]) * (.86 + .24 * ruido(50, 71))[..., None]; k2 = liso(.60, .68, ruido(90, 72) * .8 + .2 * ruido(20, 73))[..., None]; tp = tp * (1 - k2) + nb * k2 / (.35 + .65 * luz(np.arcsin(np.clip((xx - CX) / RC, -1, 1)))) * .92
poe(tp * np.where(((np.abs((np.degrees(np.arctan2((yy - CB) / K, xx - CX)) / 6) % 1 - .5) * 6 * 20 < 2.4) & (k2[..., 0] < .5)) | (d > .996) | (ia < 1.004), .35, 1)[..., None] * luz(np.arcsin(np.clip((xx - CX) / RC, -1, 1))), ((d < 1) & (ia > 1) & ((yy > CB) | (np.abs(xx - CX) > R_PAR))).astype(np.float32)); q, a, f, h = no_cilindro(cinta, RC, CB, cinta.shape[1] / 4); poe(q * luz(f), a)
# janelas: aro que salta, vão e vidro no fundo
JAN = []; RJ = 122; BRZ = (.227, .122, .055)
def janela(f, alt):
    cy = C_TER + alt
    def base(d): x, y = P3(f, R_PAR + d, cy); return cairo.Matrix(np.cos(f), -K * np.sin(f), 0, 1, x, y)
    def nivel(d): c.restore(); c.save(); c.transform(base(d))
    def disco(r, cor, lin=0, tin=(.20, .10, .06)):
        c.new_path(); c.arc(0, 0, r, 0, 2 * np.pi); c.set_source_rgba(*cor); c.fill_preserve()
        if lin: c.set_source_rgb(*tin); c.set_line_width(lin); c.stroke()
        c.new_path()
    e = .52 + .60 * ganho(f) / ganho(-.4); br = lambda r, g, b, k=1.: (*[float(min(1, v * q * k)) for v, q in zip((r, g, b), e)], 1)
    def grad(k0, k1):
        g = cairo.LinearGradient(-80, -90, 80, 95); g.add_color_stop_rgba(0, *br(.78, .56, .37, k0)); g.add_color_stop_rgba(.5, *br(.62, .42, .27)); g.add_color_stop_rgba(1, *br(.41, .26, .18, k1)); return g
    def cunhas(d, face):
        for i in range(4):
            t = i * np.pi / 2; c.save(); c.rotate(t); c.new_path(); c.move_to(87, -13); c.line_to(127, -18); c.line_to(127, 18); c.line_to(87, 13); c.close_path()
            if face: c.set_source_rgba(*br(.67, .47, .31, (1.12, .92, .86, 1.04)[i])); c.fill_preserve(); traco_mao(c, 3.6, BRZ); c.move_to(93, -8); c.line_to(122, -12); c.set_source_rgba(1, .82, .55, .5); c.set_line_width(2.5); c.stroke()
            else: c.set_source_rgba(*br(.40, .23, .13)); c.fill()
            c.restore()
    c.save()
    for i, s in enumerate((20, 15, 10)):                    # sombra na pedra
        nivel(0); c.translate(12 + i * 2, 16 + i * 2); disco(RJ + s - 6, (.05, .04, .08, .16))
    nivel(0); disco(RJ + 3, (.18, .09, .055, 1)); cunhas(0, False)
    SALTA = 20
    for d in range(0, SALTA, 1): nivel(d); disco(RJ, br(.44, .26, .15, .75 + .4 * d / SALTA)); cunhas(d + 6, False)
    nivel(SALTA); c.new_path(); c.arc(0, 0, RJ, 0, 2 * np.pi); c.set_source(grad(1.12, 1)); c.fill_preserve(); traco_mao(c, 4.6, BRZ)
    for r, cor, w in ((RJ - 6, (1, .84, .56, .55), 3), (RJ - 17, (.26, .14, .08, .8), 2.6), (RJ - 20, (1, .80, .52, .28), 2)): c.new_path(); c.arc(0, 0, r, (np.pi * .95 if w == 3 else 0), (np.pi * 1.6 if w == 3 else 2 * np.pi)); c.set_source_rgba(*cor); c.set_line_width(w); c.stroke()
    c.new_path(); c.arc(0, 0, RJ - 10, .1, 1.4); c.set_source_rgba(.22, .11, .06, .45); c.set_line_width(8); c.stroke()
    # vão: do aro para dentro da parede
    c.new_path(); c.arc(0, 0, 91, 0, 2 * np.pi); m = c.get_matrix(); caminho = c.copy_path(); c.clip()
    FUNDO = -10
    c.set_source_rgba(*br(.30, .17, .10)); c.paint()
    def dn(d): c.set_matrix(cairo.Matrix(1, 0, 0, 1, -X0, -Y0)); c.transform(base(d))
    for d in range(SALTA, FUNDO, -1): dn(d); k = (d - FUNDO) / (SALTA - FUNDO); disco(91, br(.46, .27, .16, .42 + .72 * k))
    dn(FUNDO); disco(89, (.17, .085, .05, 1))
    g = cairo.RadialGradient(-8, -10, 6, 0, 0, 86); g.add_color_stop_rgb(0, .99, .86, .50); g.add_color_stop_rgb(.45, .97, .76, .38); g.add_color_stop_rgb(1, .86, .57, .27)
    c.new_path(); c.arc(0, 0, 80, 0, 2 * np.pi); c.set_source(g); c.fill()
    r = np.random.default_rng(int(1000 + f * 100))
    for i in range(12): c.save(); c.translate(r.uniform(-55, 55), r.uniform(-55, 55)); c.rotate(-.7); c.scale(r.uniform(10, 24), r.uniform(4, 9)); c.new_path(); c.arc(0, 0, 1, 0, 7); c.restore(); c.set_source_rgba(*((1, .95, .66, .22) if i % 2 else (.80, .42, .14, .16))); c.fill()
    for passo, cor, w in ((0, (.17, .085, .05), 0), (1, None, 0)):       # chumbos saltados: sombra e metal
        for dz in ([FUNDO] if passo == 0 else range(FUNDO + 1, FUNDO + 9)):
            dn(dz)
            if passo == 0: c.translate(3, 4)
            col = cor if passo == 0 else br(.50, .30, .17, .8 + .5 * (dz - FUNDO) / 9)[:3]
            c.set_source_rgba(*col, .55 if passo == 0 else 1)
            for i in range(8): t = i * np.pi / 4; c.new_path(); c.move_to(42 * np.cos(t), 42 * np.sin(t)); c.line_to(84 * np.cos(t), 84 * np.sin(t)); c.set_line_width(8); c.stroke()
            c.new_path(); c.arc(0, 0, 40, 0, 7); c.set_line_width(9); c.stroke(); c.new_path(); c.arc(0, 0, 83, 0, 7); c.set_line_width(9); c.stroke()
    dn(FUNDO + 9); c.set_source_rgba(1, .80, .50, .75); c.new_path(); c.arc(0, 0, 42, np.pi, 1.6 * np.pi); c.set_line_width(2.4); c.stroke()
    # sombra do aro sobre o vidro
    c.set_matrix(cairo.Matrix(1, 0, 0, 1, -X0, -Y0)); c.transform(base(SALTA)); c.new_path(); c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
    for i in range(5): c.arc(0, 0, 130, 0, 2 * np.pi); c.new_sub_path(); c.arc(5 + i * 2.2, 6 + i * 2.6, 90, 0, 2 * np.pi); c.set_source_rgba(.14, .05, .02, .13); c.fill()
    c.set_fill_rule(cairo.FILL_RULE_WINDING); c.restore(); c.reset_clip(); c.save(); c.transform(base(SALTA)); c.new_path(); c.arc(0, 0, 91, 0, 2 * np.pi); traco_mao(c, 3.6, BRZ); c.restore()
    c.save(); c.transform(base(SALTA + 7)); cunhas(0, True); c.restore()
    x, y = P3(f, R_PAR + FUNDO, cy); JAN.append([round(float(x), 1), round(float(y), 1), round(float(np.cos(f)), 3)])
abre()
for f in sorted((-1.22, 1.22, -.61, .61, 0.), key=lambda v: -abs(v)): janela(f, 318)
fecha(.35)
# apoios de pedra do sprite, sob a laje
abre()
for f in sorted((-.915, -.765, -.407, -.2033, .2033, .407, .765, .915), key=lambda v: -abs(v)): desenha_apoio(f, .12 + .90 * ganho(f))
fecha(.25)
# laje da arte, terraço, guarda-corpo de trás, base da cúpula e guarda-corpo da frente
laje, _, _ = desenrola(347, 108, 640 + 148 / 1.6, 44, vai_volta(50, 347, EP), EP); laje = aplaina(nitido(laje))
poe(pd, np.clip((1 - dT) * 500 + 2.5, 0, 1)); poe(np.float32([48, 46, 48]) * np.ones_like(pd), np.clip(3 - np.abs(dT - 1) * 700, 0, 1) * ~frente)
q, a, f, h = no_cilindro(muro[300:300 + C_TER - C_PISO + 6], R_PISO, C_PISO, 700); s2 = (1 - .5 * np.exp(-h / 24) - .25 * np.exp(-np.clip(C_TER - C_PISO - h, 0, 999) / 18))[..., None]
poe(q * luz(f) * s2 * 1.05, a * (yy > C_PISO))
q, a, f, h = no_cilindro(laje, R_TER, C_TER, laje.shape[1] / 4); poe(q * luz(f), a); abre(); c.new_path(); [c.line_to(*P3(v, R_TER - 2, C_TER, laje.shape[0])) for v in np.linspace(-1.54, 1.54, 300)]; traco_mao(c, 5.6, TIN); fecha(0)
guarda_corpo()
ax = np.abs(xx - CX); tela[..., 3] *= np.clip(R_TER - 3 - ax, 0, 1); beira = (ax > R_TER - 8) & (yy > C_TER - 8) & (yy < C_TER + 112); tela[beira, :3] = (44, 38, 42)
S = RAIZ + "/assets/torre/interior/"; cv2.imwrite(S + "torre_abaixo.png", np.clip(tela, 0, 255).astype(np.uint8))
arq = RAIZ + "/data/interior_arte.json"; info = json.load(open(arq)); info["torre_abaixo"] = {"x": X0, "y": Y0, "w": W, "h": H, "janelas": JAN}; json.dump(info, open(arq, "w"), indent=1)
lb = cv2.imread(S + "laboratorio.png", -1).astype(np.float32); v = np.zeros((Y0 + H, W, 3), np.float32); v[:] = (222, 196, 168)
for im, x, y in ((tela, 0, Y0), (lb, -X0, 0)):
    z = v[y:y + im.shape[0], x:x + im.shape[1]]; a = im[..., 3:] / 255; z[:] = z * (1 - a) + im[..., :3] * a
cv2.imwrite("/tmp/lab_torre.png", np.clip(v, 0, 255).astype(np.uint8)); cv2.imwrite("/tmp/lab.jpg", cv2.resize(v, None, fx=.62, fy=.62, interpolation=cv2.INTER_AREA))
