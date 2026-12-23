#!/usr/bin/env python3
"""Plantas dos lugares fechados e do jardim, vistas de cima -> assets/hud/mapas/{salao,lab,jardim,colina,caverna}.webp. O piso é a pintura da própria sala
"deitada" (a elipse da perspectiva vira círculo: y do mapa = (y da arte - cy) * ky, a mesma conta de MapaLugar.SALAS); paredes, móveis e luzes por cima.
Uso: python3 tools/mapa_de_dentro.py [salao lab jardim colina caverna]"""
import sys
from mapa_de_cima import *
import mapa_de_cima as mc
# nome: cy, ky, janela (x0, y0, largura, altura, na unidade da arte com o y já esticado), largura da imagem
S = {"salao": (484, 2.27, (-828, -760, 3000, 1500), 2100), "lab": (870, 2.3, (-1212, -1250, 5000, 2500), 2300), "jardim": (332, 2.4, (-930, -800, 3200, 1650), 2300),
     "colina": (816, 3.0, (-1632, -1150, 5800, 3150), 2400), "caverna": (900, 2.0, (-1000, -1080, 4600, 2380), 2300)}
class Mapa:
    def __init__(s, nome, arte):
        s.n = nome; s.cy, s.ky, (s.x0, s.y0, W, H), larg = S[nome]; s.E = larg / W; s.w, s.h = larg, round(H * s.E); a = le(arte); s.k = a.shape[1] / {"salao": 1344, "jardim": 1344}.get(nome, 2576); s.arte = a
        u, v = np.meshgrid(np.arange(s.w, dtype=np.float32) / s.E + s.x0, np.arange(s.h, dtype=np.float32) / s.E + s.y0); s.X, s.Y = u, v; s.ax, s.ay = u, v / s.ky + s.cy; s.piso = s.deita(a[..., :3])
    def deita(s, a, esp=None): x = s.ax if esp is None else np.where(s.ax > esp, 2 * esp - s.ax, s.ax); q = cv2.remap(a, (x * s.k).astype(np.float32), (s.ay * s.k).astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE); b = cv2.GaussianBlur(q, (0, 0), 1.6); return cv2.addWeighted(q, 1.7, b, -.7, 0)
    def p(s, x, y): return ((x - s.x0) * s.E, ((y - s.cy) * s.ky - s.y0) * s.E)          # ponto da arte
    def m(s, x, y): return ((x - s.x0) * s.E, (y - s.y0) * s.E)                          # ponto do mapa
def fundo(h, w):                                              # pergaminho escuro azulado, para o que fica fora das paredes
    k = (.72 + .5 * ruido(h, w, 160) * ruido(h, w, 50) + .10 * ruido(h, w, 3))[..., None]; yy, xx = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]; v = (1.05 - .45 * (xx ** 2 * .6 + yy ** 2 * .4))[..., None]; return np.uint8(np.clip(np.float32([50, 42, 22]) * k * v, 0, 255))
def mist(f, g, k): k = np.asarray(k, np.float32); k = k[..., None] if k.ndim == 2 else k; return np.uint8(np.clip(f * (1 - k) + np.float32(g) * k, 0, 255))
def muro(f, P, esp, passo, cor=(150, 152, 150), fecha=True, sombra_=True):              # muro de blocos visto de cima, acompanhando a linha P
    P = np.float32(P); P = np.vstack([P, P[:1]]) if fecha else P; d = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; at = lambda t: np.array([np.interp(t, d, P[:, 0]), np.interp(t, d, P[:, 1])]); c = np.zeros(f.shape[:2] + (4,), np.uint8); t = 0.
    Q = []
    while t < d[-1] - 1:
        n = min(passo * rg.uniform(.7, 1.35), d[-1] - t); n = d[-1] - t if d[-1] - t - n < passo * .4 else n; Q.append((t, n)); t += n
    lado = 1 if cv2.contourArea(P, True) > 0 else -1
    for t, n in Q:
        a, b = at(t + .5), at(t + n - .5); u = (b - a) / (np.hypot(*(b - a)) + 1e-6); v = np.array([u[1], -u[0]]) * lado; e0, e1 = 0, esp * rg.uniform(.94, 1.08); q = np.array([a + v * e0, b + v * e0, b + v * e1, a + v * e1]); l = rg.uniform(.78, 1.08); co = np.array(cor) * l
        cv2.fillPoly(c, [np.int32(q)], (*(co * .34).tolist(), 255), cv2.LINE_AA); o = q.mean(0); g = o + (q - o) * (1 - 5. / max(esp, 12)); cv2.fillPoly(c, [np.int32(g)], (*np.clip(co, 0, 255).tolist(), 255), cv2.LINE_AA)
        for i in range(4):
            p0, p1 = g[i], g[(i + 1) % 4]; nn = (p0 + p1) / 2 - o; nn /= np.hypot(*nn) + 1e-6; k = -(nn @ (.62, .78)); cv2.line(c, tuple(np.int32(p0)), tuple(np.int32(p1)), (*np.clip(co * (1 + .38 * k), 0, 255).tolist(), 255), 2, cv2.LINE_AA)
    c[..., :3] = np.uint8(np.clip(c[..., :3] * (.80 + .4 * ruido(*f.shape[:2], 4))[..., None], 0, 255))
    if sombra_: escurece(f, cv2.GaussianBlur(c[..., 3], (0, 0), esp * .28).astype(np.float32) / 255, esp * .30, esp * .38, .72)
    cola(f, c, 0, 0); return c
roda = lambda o, r, n=180, a=0, b=6.2832: [(o[0] + np.cos(t) * r, o[1] + np.sin(t) * r) for t in np.linspace(a, b, n, endpoint=abs(b - a) < 6.28)]
def caixa(w, h, ang, pinta):                                  # móvel desenhado reto e girado
    n = int(np.hypot(w, h)) + 8; q = np.zeros((n, n, 4), np.uint8); x, y = int((n - w) / 2), int((n - h) / 2); pinta(q, x, y, int(w), int(h)); return cv2.warpAffine(q, cv2.getRotationMatrix2D((n / 2, n / 2), ang, 1), (n, n), flags=cv2.INTER_LINEAR)
def tampo(q, x, y, w, h, cor=(48, 78, 118)):
    m = np.clip(madeira(w, h, cor), 0, 255); m[:3] *= 1.35; m[-4:] *= .55; m[:, :2] *= 1.2; m[:, -3:] *= .6; q[y:y + h, x:x + w, :3] = np.clip(m, 0, 255); q[y:y + h, x:x + w, 3] = 255
LIVRO = [(52, 60, 150), (60, 96, 60), (130, 76, 44), (50, 110, 170), (110, 50, 100), (70, 70, 80), (64, 130, 180)]
def estante(q, x, y, w, h, cheia=True):
    tampo(q, x, y, w, h, (38, 60, 92)); i = x + 5
    while cheia and i < x + w - 9: l = int(rg.integers(4, 9)); a = int(rg.integers(0, 6)); cv2.rectangle(q, (i, y + h // 3 + a), (i + l - 1, y + h - 4), (*LIVRO[rg.integers(7)], 255), -1); cv2.line(q, (i, y + h // 3 + a), (i, y + h - 4), (20, 20, 24, 255), 1); i += l
    if not cheia: cv2.rectangle(q, (x + 5, y + h // 3), (x + w - 6, y + h - 5), (22, 34, 52, 255), -1)
def folha(q, x, y, w, h, cor=(150, 196, 220)): cv2.rectangle(q, (x, y), (x + w, y + h), (*cor, 255), -1, cv2.LINE_AA); cv2.rectangle(q, (x, y), (x + w, y + h), (70, 104, 130, 255), 1, cv2.LINE_AA); [cv2.line(q, (x + 4, yy), (x + w - 4 - int(rg.integers(0, max(1, w // 3))), yy), (84, 116, 140, 255), 1) for yy in range(y + 5, y + h - 3, 5)]
def frasco(q, x, y, r, cor): cv2.circle(q, (int(x), int(y)), r + 1, (28, 28, 34, 255), -1, cv2.LINE_AA); cv2.circle(q, (int(x), int(y)), r, (*cor, 255), -1, cv2.LINE_AA); cv2.circle(q, (int(x - r * .3), int(y - r * .35)), max(1, r // 3), (250, 250, 245, 255), -1, cv2.LINE_AA)
def bola(D, cor):                                             # esfera ou cúpula vista do alto
    n = int(D) + 6; yy, xx = (np.mgrid[0:n, 0:n] - n / 2) / (D / 2); d = np.hypot(xx, yy); l = np.clip(1.15 - .55 * (xx * .62 + yy * .78) - .35 * d ** 4, .2, 1.6) + .9 * np.exp(-((xx + .35) ** 2 + (yy + .4) ** 2) / .03); q = np.zeros((n, n, 4), np.uint8); q[..., :3] = np.clip(np.float32(cor) * l[..., None], 0, 255); q[..., 3] = np.uint8(255 * np.clip((1 - d) * D / 2, 0, 1)); return q
def movel(f, q, x, y, a=6): escurece(f, cv2.GaussianBlur(q[..., 3], (0, 0), a * .6).astype(np.float32) / 255, x - q.shape[1] / 2 + a * .7, y - q.shape[0] / 2 + a, .62); cola(f, q, x - q.shape[1] / 2, y - q.shape[0] / 2)
def luzes(f, L_, amb, dentro=None):                           # luz quente das velas e fria da mana sobre a planta escurecida
    h, w = f.shape[:2]; e = 4; yy, xx = np.mgrid[0:h:e, 0:w:e].astype(np.float32); l = np.zeros(yy.shape + (3,), np.float32) + np.float32(amb)
    for x, y, r, cor in L_: l += np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * (r * .55) ** 2))[..., None] * np.float32(cor)
    l = cv2.resize(l, (w, h), interpolation=cv2.INTER_LINEAR); l = l if dentro is None else l * dentro[..., None] + (1 - dentro[..., None]); return np.uint8(np.clip(f * l, 0, 255))
def chama(f, x, y, r=5): brilho(f, x, y, r * 7, (60, 150, 240), .8); cv2.circle(f, (int(x), int(y)), r, (150, 226, 255), -1, cv2.LINE_AA); cv2.circle(f, (int(x), int(y)), max(1, r // 2), (240, 252, 255), -1, cv2.LINE_AA)
def degraus(f, P, n, cor=(140, 142, 142)):                    # P: esquerda e direita no começo, direita e esquerda no fim; mais claro no alto
    P = np.float32(P)
    for i in range(n): a, b = i / n, (i + 1) / n; q = [P[0] + (P[3] - P[0]) * a, P[1] + (P[2] - P[1]) * a, P[1] + (P[2] - P[1]) * b, P[0] + (P[3] - P[0]) * b]; l = .72 + .42 * a; cv2.fillPoly(f, [np.int32(q)], (np.array(cor) * l).tolist(), cv2.LINE_AA); cv2.line(f, tuple(np.int32(q[0])), tuple(np.int32(q[1])), (np.array(cor) * .34).tolist(), 3, cv2.LINE_AA); g0 = q[0] + (q[3] - q[0]) * .22; g1 = q[1] + (q[2] - q[1]) * .22; cv2.line(f, tuple(np.int32(g0)), tuple(np.int32(g1)), np.clip(np.array(cor) * l * 1.22, 0, 255).tolist(), 2, cv2.LINE_AA)
def fim(f, M): f = final(f, M.n, M.w); return f

def salao():
    M = Mapa("salao", "torre/interior/salao.png"); E = M.E; f = fundo(M.h, M.w); r = np.hypot(M.X - 672, M.Y); lado = M.deita(M.arte[..., :3], 672); piso = np.where((r < 192)[..., None], M.piso, lado); o = M.m(672, 0); R_ = 566
    pb = lado[int(o[1] - 60 * E):int(o[1] + 60 * E), int((672 - 470 - M.x0) * E):int((672 - 210 - M.x0) * E)]; k = liso(R_ - 90, R_ - 60, r) * (M.Y < -120); piso = mist(piso, np.tile(pb.mean((0, 1)), (M.h, M.w, 1)) * (.75 + .5 * ruido(M.h, M.w, 26) * facetas(M.h, M.w, 46))[..., None], k)
    f = mist(f, piso, (r < R_ + 4).astype(np.float32)); co = [M.m(672 - 66, 540), M.m(672 + 66, 540), M.m(672 + 66, 720), M.m(672 - 66, 720)]; cv2.fillPoly(f, [np.int32(co)], (112, 122, 128)); muro(f, roda(o, R_ * E, 200, np.pi / 2 + .125, np.pi / 2 + 6.283 - .125), 62 * E, 62 * E, fecha=False)
    degraus(f, [M.m(672 - 64, 540), M.m(672 + 64, 540), M.m(672 + 64, 716), M.m(672 - 64, 716)], 5)
    for s_ in (-1, 1): muro(f, [M.m(672 + s_ * 66, 550), M.m(672 + s_ * 66, 716)][::s_], 40 * E, 46 * E, fecha=False)
    nx = [M.m(672 - 40, -640), M.m(672 + 40, -640), M.m(672 + 40, -555), M.m(672 - 40, -555)]; cv2.fillPoly(f, [np.int32(nx)], (44, 48, 52), cv2.LINE_AA); q = caixa(84 * E, 16 * E, 0, lambda q, x, y, w, h: tampo(q, x, y, w, h, (190, 206, 214))); movel(f, q, *M.m(672, -566), 5)   # nicho e porta branca
    for a, b in ((214, 197), (241, 217), (262, 244), (286, 278)):  # estantes na parede do fundo
        for g in np.arange(b, a, 9.): g = np.radians(g + 4.5); q = caixa(566 * np.radians(9.2) * E, 46 * E, -np.degrees(g) - 90, lambda q, x, y, w, h: estante(q, x, y, w, h)); movel(f, q, *M.m(672 + np.cos(g) * 540, np.sin(g) * 540), 6)
    n = 15                                                    # escada em curva, encostada na parede do leste
    for i in range(n):
        a, b = np.radians(-14 - 56 * i / n), np.radians(-14 - 56 * (i + 1) / n); l = .62 + .5 * i / n; q = np.int32([M.m(672 + np.cos(t) * r_, np.sin(t) * r_) for t, r_ in ((a, 436), (a, 562), (b, 562), (b, 436))])
        if i == 0: e = np.zeros((M.h, M.w), np.uint8); an = np.radians(np.linspace(-14, -70, 30)); cv2.fillPoly(e, [np.int32([M.m(672 + np.cos(t) * 436, np.sin(t) * 436) for t in an] + [M.m(672 + np.cos(t) * 562, np.sin(t) * 562) for t in an[::-1]])], 255); escurece(f, cv2.GaussianBlur(e, (0, 0), 14).astype(np.float32) / 255, -6, 16, .7)
        cv2.fillPoly(f, [q], (np.array([140, 146, 148]) * l).tolist(), cv2.LINE_AA); cv2.line(f, tuple(q[0]), tuple(q[1]), (40, 44, 48), 3, cv2.LINE_AA); cv2.line(f, tuple(q[0]), tuple(q[3]), (60, 64, 68), 3, cv2.LINE_AA)
    T = lambda x, y: M.p(x, y); e = E / 1.15
    def mapa_(q, x, y, w, h): tampo(q, x, y, w, h); folha(q, x + int(w * .12), y + int(h * .16), int(w * .62), int(h * .66)); cv2.circle(q, (x + int(w * .4), y + int(h * .5)), int(h * .18), (120, 150, 110, 255), -1, cv2.LINE_AA); frasco(q, x + w * .88, y + h * .3, 4, (90, 200, 250))
    movel(f, caixa(150 * e, 92 * e, 8, mapa_), *T(292, 545), 8); movel(f, bola(74 * e, (150, 120, 60)), *T(214, 440), 9)
    def rolos(q, x, y, w, h): [cv2.circle(q, (x + int(w * a), y + int(h * b)), int(h * .17), (*c, 255), -1, cv2.LINE_AA) is None or cv2.circle(q, (x + int(w * a), y + int(h * b)), int(h * .17), (60, 90, 120, 255), 1, cv2.LINE_AA) for a, b, c in ((.2, .3, (150, 196, 220)), (.5, .25, (130, 176, 206)), (.8, .35, (160, 204, 226)), (.35, .7, (140, 188, 214)), (.66, .72, (150, 196, 220)))]
    movel(f, caixa(70 * e, 52 * e, 0, rolos), *T(402, 372), 5)
    def pilha(q, x, y, w, h): [cv2.fillPoly(q, [np.int32(cv2.boxPoints(((x + w * a, y + h * b), (w * .36, h * .52), g)))], (*LIVRO[i], 255), cv2.LINE_AA) is None or cv2.polylines(q, [np.int32(cv2.boxPoints(((x + w * a, y + h * b), (w * .36, h * .52), g)))], True, (150, 200, 220, 255), 1, cv2.LINE_AA) for i, (a, b, g) in enumerate(((.25, .5, 8), (.66, .44, -14), (.5, .62, 32)))]
    movel(f, caixa(80 * e, 56 * e, 0, pilha), *T(985, 620), 5); movel(f, caixa(80 * e, 56 * e, 20, pilha), *T(322, 640), 5)
    movel(f, bola(68 * e, (110, 190, 140)), *T(812, 336), 8); movel(f, bola(50 * e, (90, 120, 150)), *T(545, 352), 8)
    movel(f, caixa(120 * e, 26 * e, 48, lambda q, x, y, w, h: tampo(q, x, y, w, h, (60, 150, 196))), *T(1105, 555), 10); movel(f, bola(34 * e, (70, 160, 200)), *T(1105, 555), 4)
    movel(f, caixa(122 * e, 44 * e, -28, lambda q, x, y, w, h: estante(q, x, y, w, h)), *T(916, 416), 7); movel(f, caixa(122 * e, 44 * e, -28, lambda q, x, y, w, h: estante(q, x, y, w, h, False)), *T(1032, 462), 7)
    d = liso(R_ + 90, R_ + 50, r) if False else 1 - liso(R_ + 58, R_ + 110, r); d = np.maximum(d, ((abs(M.X - 672) < 112) & (M.Y > 0) & (M.Y < 720)).astype(np.float32)); V = [(M.m(672 + np.cos(np.radians(g)) * 505, np.sin(np.radians(g)) * 505)) for g in (150, 30, 205, 247, 281)] + [T(452, 420), T(1000, 520)]
    f = luzes(f, [(x, y, 330 * E, (.22, .46, .70)) for x, y in V] + [(*o, 480 * E, (.24, .32, .38))], (.52, .46, .42), cv2.GaussianBlur(np.float32(d), (0, 0), 6)); [chama(f, x, y, 5) for x, y in V]; return fim(f, M)

def lab():
    M = Mapa("lab", "torre/interior/laboratorio.png"); E = M.E; r = np.hypot(M.X - 1288, M.Y); o = M.m(1288, 0); R_ = 1040; f = mist(fundo(M.h, M.w), np.uint8(nuvens(M.h, M.w) * np.float32([.42, .34, .26])), 1 - liso(1500, 2300, r) * .75)
    piso = M.piso.copy(); al = np.zeros((M.h, M.w), np.uint8); A = [(1672, 1082), (1872, 1000), (2095, 1130), (1893, 1215)]; c_ = np.array([np.mean([a[i] for a in A]) for i in (0, 1)])
    cv2.fillPoly(al, [np.int32([M.p(*(c_ + (np.array(a) - c_) * 1.42)) for a in A])], 255); giro = piso[:, ::-1] if False else np.uint8(M.deita(M.arte[..., :3], 1288)); piso = mist(piso, giro, cv2.GaussianBlur(al, (0, 0), 4) / 255.); k = liso(R_ - 130, R_ - 60, r) * (M.Y < 0); tb = np.clip(madeira(M.h, M.w, (70, 116, 168)).transpose(1, 0, 2)[:M.h, :M.w] * .92, 0, 255); piso = mist(piso, tb, k); piso = mist(piso, tb, liso(R_ - 130, R_ - 50, r) * (M.Y >= 0))
    f = mist(f, piso, (r < R_ + 4).astype(np.float32)); muro(f, roda(o, R_ * E), 96 * E, 104 * E)
    c = np.zeros((M.h, M.w, 4), np.uint8)                     # arcos dourados da cúpula de vidro, vistos por cima
    for i in range(10): g = i * .6283 + .31; q = np.array([np.cos(g), np.sin(g)]); a, b = np.array(o) + q * 120 * E, np.array(o) + q * 1090 * E; cv2.line(c, tuple(np.int32(a)), tuple(np.int32(b)), (70, 138, 190, 255), max(3, int(17 * E)), cv2.LINE_AA); cv2.line(c, tuple(np.int32(a - 1)), tuple(np.int32(b - 1)), (130, 200, 236, 255), 1, cv2.LINE_AA)
    e = E / .60; T = lambda x, y: M.p(x, y); P = [np.array(T(*a)) for a in A]; w_ = (np.hypot(*(P[1] - P[0])) + 0) ; cv2.fillPoly(f, [np.int32([p_ + (p_ - np.mean(P, 0)) * .16 for p_ in P])], (118, 124, 128), cv2.LINE_AA); cv2.fillPoly(f, [np.int32(P)], (20, 20, 24), cv2.LINE_AA); degraus(f, [P[1] * .97 + P[0] * .03, P[2], P[3], P[0]], 6, (96, 98, 102))
    def pocoes(q, x, y, w, h): tampo(q, x, y, w, h); [frasco(q, x + w * a, y + h * b, rr, cc) for a, b, rr, cc in ((.10, .35, 6, (220, 130, 60)), (.24, .62, 5, (90, 200, 90)), (.38, .34, 7, (180, 70, 170)), (.55, .58, 6, (60, 90, 220)), (.72, .36, 5, (70, 200, 230)), (.87, .60, 7, (200, 190, 70)))]
    def ervas(q, x, y, w, h): tampo(q, x, y, w, h); folha(q, x + int(w * .42), y + int(h * .22), int(w * .2), int(h * .5)); [frasco(q, x + w * a, y + h * b, rr, cc) for a, b, rr, cc in ((.12, .5, 8, (120, 126, 130)), (.28, .4, 6, (60, 130, 70)), (.78, .4, 7, (70, 150, 90)), (.90, .62, 6, (60, 160, 200)))]
    movel(f, caixa(200 * e, 76 * e, 22, pocoes), *T(660, 690), 9); movel(f, caixa(200 * e, 76 * e, -22, ervas), *T(1905, 660), 9); movel(f, caixa(176 * e, 58 * e, 0, lambda q, x, y, w, h: (estante(q, x, y, w, h), [frasco(q, x + w * a, y + h * .22, 4, cc) for a, cc in ((.2, (90, 200, 90)), (.5, (200, 150, 60)), (.8, (80, 100, 220)))])), *T(1288, 545), 9)
    movel(f, caixa(116 * e, 40 * e, 9, lambda q, x, y, w, h: estante(q, x, y, w, h)), *T(1010, 552), 6); movel(f, caixa(116 * e, 40 * e, -9, lambda q, x, y, w, h: estante(q, x, y, w, h, False)), *T(1566, 552), 6)
    q = bola(92 * e, (46, 46, 52)); n = q.shape[0]; cv2.circle(q, (n // 2, n // 2), int(n * .38), (30, 60, 30, 255), -1, cv2.LINE_AA); cv2.circle(q, (n // 2, n // 2), int(n * .35), (90, 214, 120, 255), -1, cv2.LINE_AA); [cv2.circle(q, (int(n * a), int(n * b)), 3, (190, 250, 200, 255), -1, cv2.LINE_AA) for a, b in ((.42, .4), (.58, .52), (.45, .62))]; movel(f, q, *T(420, 930), 10); brilho(f, *T(420, 930), 190 * E, (60, 150, 70), .7)
    movel(f, cristal(120 * e), *T(2170, 890), 10); brilho(f, *T(2170, 890), 260 * E, (170, 100, 40), .8)
    def mesa(q, x, y, w, h): tampo(q, x, y, w, h, (44, 66, 104)); folha(q, x + int(w * .30), y + int(h * .26), int(w * .19), int(h * .5), (176, 214, 232)); folha(q, x + int(w * .50), y + int(h * .26), int(w * .19), int(h * .5), (176, 214, 232)); frasco(q, x + w * .88, y + h * .3, 4, (90, 200, 250))
    movel(f, caixa(150 * e, 74 * e, 0, mesa), *T(1288.5, 866), 9); V = [T(1370, 850), T(770, 640), T(1800, 625), T(1288, 470)]
    d = cv2.GaussianBlur(np.float32(1 - liso(1130, 1220, r)), (0, 0), 5); f = luzes(f, [(x, y, 560 * E, (.26, .50, .78)) for x, y in V] + [(*o, 1000 * E, (.34, .30, .26)), (*T(2170, 890), 420 * E, (.5, .3, .12)), (*T(420, 930), 360 * E, (.1, .34, .14))], (.52, .46, .42), d)
    s_ = cv2.GaussianBlur(c[..., 3], (0, 0), 4).astype(np.float32) / 255; escurece(f, s_, 7, 10, .40); c[..., 3] = np.uint8(c[..., 3] * .80); cola(f, c, 0, 0); cv2.circle(f, tuple(np.int32(o)), int(118 * E), (56, 110, 156), max(4, int(20 * E)), cv2.LINE_AA); cv2.circle(f, tuple(np.int32(o)), int(118 * E), (120, 196, 236), 2, cv2.LINE_AA); [chama(f, x, y, 4) for x, y in V]; return fim(f, M)

def grama_de(M, x0, x1, y0, y1, c):                           # gramado sem fim tirado da pintura da própria sala
    g = M.piso; a, b = M.p(x0, y0), M.p(x1, y1); return colcha(g[int(a[1]):int(b[1]), int(a[0]):int(b[0])], M.h, M.w, c)
def poli(M, L_): m = np.zeros((M.h, M.w), np.uint8); cv2.fillPoly(m, [np.int32([M.p(*p) for p in L_])], 255); return m
def vetores(arq, nome): s = open(R + "scripts/" + arq).read(); s = s[s.index("const " + nome):]; s = s[:s.index("]\n")]; return [(float(a), float(b)) for a, b in re.findall(r"Vector2\((-?[\d.]+), (-?[\d.]+)\)", s)]

def jardim():
    M = Mapa("jardim", "torre/interior/j_jardim.png"); E = M.E; f = nuvens(M.h, M.w); G = vetores("jardim.gd", "GRAMA"); m = poli(M, G); m = cv2.GaussianBlur(m, (0, 0), 14 * E); m = ((m > 110) * 255).astype(np.uint8); L_ = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0].astype(np.float32); L_ = np.stack([cv2.GaussianBlur(np.tile(L_[:, i:i + 1], (3, 1)), (1, 0), 12, sigmaY=12, ksize=None) if False else np.convolve(np.r_[L_[-20:, i], L_[:, i], L_[:20, i]], np.ones(41) / 41, "valid") for i in (0, 1)], 1)
    ro = cv2.dilate(m, el(int(230 * E))); ro = ((cv2.GaussianBlur(ro, (0, 0), 20) / 255. + (ruido(M.h, M.w, 70) - .5) * .5) > .5).astype(np.uint8); on = (ruido(M.h, M.w, 150) - .5) * 420 + (ruido(M.h, M.w, 46) - .5) * 130; pa = ((M.Y < -190) & (np.abs(M.X - 700) < 720 + on) & (M.Y > -600 + on * .5)).astype(np.uint8); ro |= pa; ro = cv2.morphologyEx(ro, cv2.MORPH_CLOSE, el(41)); escurece(f, cv2.GaussianBlur(ro.astype(np.float32), (0, 0), 24), 26, 34, .38); f = mist(f, rocha(ro, (m > 0).astype(np.uint8), 1.35), cv2.GaussianBlur(ro.astype(np.float32), (0, 0), 1.2))
    pi_ = M.piso; mn = pi_.min(2); br = ((cv2.GaussianBlur(mn, (0, 0), 5) > 128) & (np.abs(M.X - 671) > 330)).astype(np.uint8); br = cv2.dilate(cv2.morphologyEx(br, cv2.MORPH_OPEN, el(15)), el(61)); br &= ((M.ay > 330) & (M.ay < 500)).astype(np.uint8); M.piso = mist(pi_, grama_de(M, 560, 760, 515, 572, 40), cv2.GaussianBlur(br.astype(np.float32), (0, 0), 9)); d = cv2.distanceTransform(ro, cv2.DIST_L2, 5); nv = np.clip(1 - d / (150 * E) - (ruido(M.h, M.w, 60) - .45) * 1.5, 0, 1) * .85; f = mist(f, nuvens(M.h, M.w), cv2.GaussianBlur(np.float32(nv), (0, 0), 5)); f = mist(f, M.piso, m / 255.); cam = np.zeros((M.h, M.w), np.uint8)
    for L in (((328, 258), (292, 300), (290, 335), (345, 372), (430, 405)), ((1092, 292), (1040, 316), (965, 362), (880, 400))): cv2.polylines(cam, [np.int32([M.p(*q) for q in L])], False, 255, int(84 * E), cv2.LINE_AA)
    f = mist(f, np.float32([136, 184, 212]) * (.84 + .3 * ruido(M.h, M.w, 9) * ruido(M.h, M.w, 40) + .12 * ruido(M.h, M.w, 4))[..., None], liso(.3, .7, cv2.GaussianBlur(cam, (0, 0), 9) / 255. + (ruido(M.h, M.w, 14) - .5) * .5) * (m / 255.))
    muro(f, L_[::9], 46 * E, 66 * E, (138, 146, 146)); o = M.p(671, 332); gr = grama_de(M, 560, 760, 440, 480, 40) if False else None; R0 = 150 * E; cv2.circle(f, tuple(np.int32(o)), int(R0), (120, 100, 30), -1); yy, xx = np.mgrid[0:M.h, 0:M.w]; dd = np.hypot(xx - o[0], yy - o[1]); agua(f, np.where(dd < R0, np.clip(1 - dd / R0, 0, 1), -1).astype(np.float32), (186, 180, 96), (150, 128, 50)); muro(f, roda(o, R0, 80), 40 * E, 48 * E, (146, 152, 152))
    for x, y, t_ in ((180, 275, 92), (1010, 500, 108), (367, 538, 50), (1088, 488, 44), (467, 262, 40), (1190, 290, 48), (840, 373, 34)): movel(f, pedra(t_ * E * 1.1), *M.p(x, y), 7)
    fl = [(235, 236, 240), (60, 200, 245), (226, 150, 90), (70, 90, 226), (190, 110, 170)]
    for _ in range(520):
        x, y = rg.uniform(100, 1240), rg.uniform(225, 575); p = M.p(x, y)
        if cv2.pointPolygonTest(np.float32(L_).reshape(-1, 1, 2), (float(p[0]), float(p[1])), True) < 16 or np.hypot(p[0] - o[0], p[1] - o[1]) < R0 * 1.4: continue
        q = f[int(p[1]), int(p[0])].astype(int)
        if q[1] < q[2] + 12: continue
        c_ = fl[rg.integers(5)]; cv2.circle(f, (int(p[0]) + 1, int(p[1]) + 2), 3, (30, 60, 36), -1, cv2.LINE_AA); cv2.circle(f, (int(p[0]), int(p[1])), 3, c_, -1, cv2.LINE_AA); cv2.circle(f, (int(p[0]), int(p[1])), 1, (90, 200, 240), -1, cv2.LINE_AA)
    a, b = M.p(1050, 292), M.p(1126, 292); c, e_ = M.p(1140, 96), M.p(1068, 96); degraus(f, [a, b, c, e_], 16, (150, 156, 156)); muro(f, [a, e_], 30 * E, 50 * E, fecha=False); muro(f, [c, b], 30 * E, 50 * E, fecha=False)
    x, y = M.m(330, -206 - 300); t = torre_de_cima(520 * E); sombra(f, t, x, y, 60); poe_copa(f, t, x, y, 0); q = caixa(64 * E, 20 * E, 0, lambda q, x, y, w, h: tampo(q, x, y, w, h, (196, 210, 216))); movel(f, q, *M.m(330, -206), 5); return fim(f, M)

def colina():
    M = Mapa("colina", "torre/interior/j_colina.png"); E = M.E; f = nuvens(M.h, M.w); g = grama_de(M, 900, 1180, 880, 985, 44); g = np.uint8(np.clip(g * (.82 + .32 * ruido(M.h, M.w, 120))[..., None], 0, 255)); r = np.hypot((M.X - 1268) / 1.12, M.Y - 360); mm = cv2.GaussianBlur(((r + (ruido(M.h, M.w, 90) - .5) * 260) < 1330).astype(np.float32), (0, 0), 7); escurece(f, cv2.GaussianBlur(mm, (0, 0), 30), 24, 34, .4); al = cv2.remap(M.arte[..., 3], (M.ax * M.k).astype(np.float32), (M.ay * M.k).astype(np.float32), cv2.INTER_LINEAR, borderValue=0) / 255.
    so = np.clip(1.05 - .30 * liso(200, 1400, r) * np.clip(((M.X - 1268) * .62 + (M.Y - 360) * .78) / 900 + .3, 0, 1.3), .5, 1.1); el_ = np.hypot((M.X - 1268) / 845, M.Y / 678); usa = np.where(el_ < .93, 1, 0) * (M.ay > 640) * (np.hypot((M.X - 990) / 120, (M.ay - 750) / 95) > 1) + np.where((el_ > 1.38) & (M.ay > 1215) & (np.abs(M.X - 1268) < 1150), 1, 0); usa = cv2.GaussianBlur(np.float32(usa), (0, 0), 9) * al; q = mist(g, M.piso, usa); f = mist(f, np.uint8(q * so[..., None]), mm)
    cam = np.zeros((M.h, M.w), np.uint8); cv2.polylines(cam, [np.int32([M.m(1298, 420), M.m(1298, 700), M.m(1300, 1080), M.m(1270, 1180), M.m(1120, 1230)])], False, 255, int(120 * E), cv2.LINE_AA); tb = np.float32([128, 176, 204]) * (.84 + .3 * ruido(M.h, M.w, 9) * ruido(M.h, M.w, 40) + .12 * ruido(M.h, M.w, 4))[..., None]; k = liso(.3, .7, cv2.GaussianBlur(cam, (0, 0), 6) / 255. + (ruido(M.h, M.w, 14) - .5) * .5); f = mist(f, tb, k)
    a0 = np.pi / 2; pt = lambda t: M.m(1268 + np.cos(t) * 830, np.sin(t) * 664); mu = [pt(t) for t in np.linspace(a0 + .075, a0 + 6.283 - .13, 260)]; muro(f, mu, 74 * E, 84 * E, (140, 148, 148), fecha=False); degraus(f, [M.m(1216, 850), M.m(1380, 850), M.m(1380, 655), M.m(1216, 655)], 5, (146, 152, 154))
    for x, y, t_ in ((986, 787, 150), (600, 1120, 90), (1650, 1100, 80), (2050, 1230, 100), (420, 1290, 80)): movel(f, pedra(t_ * E * 1.1), *M.p(x, y), 9)
    fl = [(240, 240, 244), (60, 200, 245), (226, 150, 90), (70, 90, 226), (190, 110, 170)]
    for _ in range(90):
        t, rr = rg.uniform(0, 6.283), 1290 * np.sqrt(rg.random()); X, Y = 1268 + np.cos(t) * rr * 1.1, 360 + np.sin(t) * rr
        if .9 < np.hypot((X - 1268) / 845, Y / 678) < 1.2 or abs(X - 1290) < 110: continue
        c_ = fl[rg.integers(5)]
        for _ in range(rg.integers(4, 12)): p = M.m(X + rg.normal(0, 34), Y + rg.normal(0, 30)); cv2.circle(f, (int(p[0]) + 1, int(p[1]) + 2), 3, (30, 66, 36), -1, cv2.LINE_AA); cv2.circle(f, (int(p[0]), int(p[1])), 3, c_, -1, cv2.LINE_AA)
    nv = cv2.GaussianBlur(np.float32(np.clip(liso(1130, 1360, r) - (ruido(M.h, M.w, 110) - .4) * 1.2, 0, 1)), (0, 0), 8) * .8 * mm; return fim(mist(f, nuvens(M.h, M.w), nv), M)

def caverna():
    M = Mapa("caverna", "catarata/caverna.png"); E = M.E; C = vetores("catarata.gd", "CHAO"); f = fundo(M.h, M.w); m = poli(M, C); m = ((cv2.GaussianBlur(m, (0, 0), 16 * E) / 255. + (ruido(M.h, M.w, 34) - .5) * .35) > .46).astype(np.uint8); m = cv2.dilate(m, el(int(34 * E)))
    md = ((cv2.GaussianBlur(cv2.dilate(m, el(int(330 * E))).astype(np.float32), (0, 0), 26) + (ruido(M.h, M.w, 90) - .5) * .6) > .5).astype(np.uint8); rr = np.uint8(np.clip(rocha(md, m, 1.6) * np.float32([.92, .80, .70]) * .62, 0, 255)); f = mist(f, rr, cv2.GaussianBlur(md.astype(np.float32), (0, 0), 10)); ps = M.piso.copy(); lj = colcha(ps[int(M.p(0, 1180)[1]):int(M.p(0, 1340)[1]), int(M.p(900, 0)[0]):int(M.p(1700, 0)[0])], M.h, M.w, 46); tp = np.zeros((M.h, M.w), np.uint8)
    for a, b, c, d in ((330, 1010, 560, 1290), (1850, 1090, 2050, 1320), (2110, 900, 2380, 1210)): cv2.ellipse(tp, tuple(np.int32(M.p((a + c) / 2, (b + d) / 2))), (int((c - a) / 2 * E), int((d - b) / 2 * M.ky * E)), 0, 0, 360, 255, -1)
    ps = mist(ps, lj, cv2.GaussianBlur(tp, (0, 0), 9) / 255.); f = mist(f, np.clip(ps * 1.3 + 10, 0, 255), cv2.GaussianBlur(m.astype(np.float32), (0, 0), 1.2))
    so = cv2.GaussianBlur((1 - m).astype(np.float32), (0, 0), 16 * E); so = np.roll(np.roll(so, int(14 * E), 0), int(10 * E), 1) * m; f = mist(f, f * .25, so * .8); co = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]
    B = [(230, 850), (330, 815), (430, 830), (480, 872), (430, 936), (330, 976), (230, 985)]; b_ = cv2.GaussianBlur(poli(M, B), (0, 0), 7) > 127; dt = cv2.distanceTransform(b_.astype(np.uint8), cv2.DIST_L2, 5); agua(f, np.where(b_, np.clip(dt / 60, 0, 1), -1).astype(np.float32), (190, 176, 100), (130, 96, 34)); i = 0
    while i < len(co):                                        # pedras grandes na beira da parede
        x, y = co[i]; D = rg.uniform(46, 104) * E * 1.5; c = pedra(D); c[..., :3] = np.uint8(c[..., :3] * np.float32([.92, .84, .76]) * rg.uniform(.62, .9)); n = np.array([x, y]) - np.array([M.w / 2, M.h / 2]); n = n / np.hypot(*n); movel(f, c, x + n[0] * D * .28, y + n[1] * D * .28, 8); i += int(D * .62)
    x, y = M.p(205, 905)                                      # a queda entra pela esquerda
    k = np.clip(np.exp(-(((np.mgrid[0:M.h, 0:M.w][1] - x) / (74 * E)) ** 2 + ((np.mgrid[0:M.h, 0:M.w][0] - y) / (180 * E)) ** 2)) * 1.6 * (.5 + .9 * ruido(M.h, M.w, 9)), 0, .96); f = mist(f, (252, 248, 234), k); L_ = []
    for X, Y, D in ((444, 575, 150), (632, 500, 110), (833, 470, 175), (1588, 470, 175), (1780, 478, 120), (2038, 590, 165), (2262, 740, 130), (2235, 1130, 120), (1946, 1290, 80), (444, 1262, 105), (1285, 590, 300)):
        p = M.p(X, Y)
        for j in range(8 if D < 250 else 14): g = j * 6.283 / (8 if D < 250 else 14); c = pedra(D * E * rg.uniform(.42, .62)); c[..., :3] = np.uint8(c[..., :3] * np.float32([.95, .84, .74]) * .8); movel(f, c, p[0] + np.cos(g) * D * E * .56, p[1] + np.sin(g) * D * E * .56, 6)
        movel(f, cristal(D * E * 1.45), *p, 9); L_.append((*p, D * E * 3.4, (.62, .40, .16)))
    f = luzes(f, L_ + [(x, y, 420 * E, (.34, .30, .22)), (*M.p(1725, 852), 420 * E, (.24, .24, .10))], (.80, .66, .56), cv2.GaussianBlur(md.astype(np.float32), (0, 0), 30))
    for a, b, c, _ in L_: brilho(f, a, b, c * .55, (110, 62, 14), .6)
    return fim(f, M)
if __name__ == "__main__":
    o = []
    for n in sys.argv[1:] or S: cv2.imwrite(f"/tmp/mapa_{n}.png", globals()[n]())
