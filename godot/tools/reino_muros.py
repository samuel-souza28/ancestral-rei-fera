#!/usr/bin/env python3
"""Muralha em tamanho real (folhas muro_*.jpg, feitas pelo Samuel em cima dos moldes) -> assets/reino/muralha_*.webp e norte_*.webp, 2 px por px de mundo.
O trecho reto vira um pedaço que se repete sem emenda (seis ameias); as diagonais são montadas dele, já "desinclinadas": o jogo inclina (tipo 'a').
uso: reino_muros.py   (depois de arte_reino_pecas.py; antes de reino_mapa.py)"""
import cv2, json, sys, os, numpy as np
sys.path.insert(0, 'tools'); sys.path.insert(0, '/home/claude/sr')
from arte_reino_pecas import recorte
from sr import sessao, x4
D = 'tools/reino_nobre/'; O = 'assets/reino/'; J = 'data/reino_pecas.json'; M = json.load(open(D + 'moldes.json')); T = json.load(open(J)); F = 2688 / 2576; S = None
def abre(n):
    global S
    f = '/tmp/muro_%s.png' % n
    if not os.path.exists(f):
        S = S or sessao('/home/claude/sr/realesr-animevideov3.pth'); r = np.clip(np.rint(x4(S, cv2.imread(D + 'muro_%s.jpg' % n), t=378)), 0, 255).astype(np.uint8); cv2.imwrite(f, cv2.resize(r, (2688, 1512), interpolation=cv2.INTER_AREA))
    C, a = recorte(cv2.imread(f), 'muralha'); return np.dstack([C * a[..., None], a * 255]).astype(np.float32)   # cor já multiplicada
def grava(n, q):
    q = np.clip(q, 0, 255); A = q[..., 3:]; c = np.where(A > 1, q[..., :3] * 255 / np.maximum(A, 1), 0); g = c[..., 1]
    v = (c[..., 2] > c[..., 0]) & (c[..., 0] > g - 5); c[..., 0] = np.where(v, np.clip(g - 5, 0, 255), c[..., 0]); c[..., 2] = np.where(v, np.minimum(c[..., 2], g + 12), c[..., 2])
    cv2.imwrite(O + n + '.webp', np.clip(np.rint(np.dstack([c, A])), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92]); T[n] = [q.shape[1], q.shape[0]]; print(n, T[n])
def janela(q, m, x0, y0, w, h):
    """recorta a janela (mundo) do molde m e entrega em 2 px por px de mundo"""
    k, ox, oy = (v * F for v in M[m]); z = 2 / k; q = cv2.GaussianBlur(q, (0, 0), .35 / z) if z < .8 else q
    return cv2.warpAffine(q, np.float32([[z, 0, -(ox + k * x0) * z], [0, z, -(oy + k * y0) * z]]), (int(w * 2), int(h * 2)), flags=cv2.INTER_AREA if z < 1 else cv2.INTER_CUBIC)
def emenda(q, x0, p, ov):
    """pedaço [x0, x0+p) que se repete: a ponta esquerda recebe a continuação da direita por um corte pelo caminho de menor diferença"""
    x0, p = int(round(x0)), int(round(p)); a = q[:, x0:x0 + p].copy(); b = q[:, x0 + p:x0 + p + ov]; e = np.abs(a[:, :ov] - b).sum(2); e = cv2.blur(e, (3, 3)); c = e.copy(); h = len(c)
    for y in range(1, h): l = c[y - 1]; c[y] += np.minimum(np.minimum(np.r_[1e9, l[:-1]], l), np.r_[l[1:], 1e9])
    i = int(np.argmin(c[-1])); m = np.zeros((h, ov), np.float32)
    for y in range(h - 1, -1, -1):
        m[y, :i] = 1
        if y: j = max(0, i - 1); i = j + int(np.argmin(c[y - 1, j:i + 2]))
    m = cv2.GaussianBlur(m, (0, 0), 1.2)[..., None]; a[:, :ov] = b * m + a[:, :ov] * (1 - m); return a
def nivela(q):
    """tira manchas largas de luz ao longo do muro, que apareceriam repetidas"""
    w = q.shape[1]; t = np.hstack([q[..., :3]] * 3); g = cv2.GaussianBlur(cv2.resize(t, None, fx=.125, fy=.125, interpolation=cv2.INTER_AREA), (0, 0), 14); g = cv2.resize(g, (t.shape[1], t.shape[0]))[:, w:2 * w]
    q = q.copy(); q[..., :3] *= np.clip(g.mean(1, keepdims=True) / np.maximum(g, 1), .8, 1.25); return q
# --------------------------------------------------------------- reto
R = abre('reta'); X, Y = 80, 190; P = 6 * 170.6; pw = int(round(P))          # medidas em 2688 de largura
cima = emenda(R[:Y + 391], X + 129, P, 26); mis = R[Y + 391:Y + 455]; l = 12 * 82.35
mis = cv2.resize(mis[:, int(X + 106):int(round(X + 106 + l))], (pw, 64), interpolation=cv2.INTER_AREA)
corpo = emenda(R[Y + 455:], 318, P, 100); corpo[..., :3] = np.where(corpo[..., 3:] > 250, nivela(corpo)[..., :3], corpo[..., :3]); cel = np.vstack([cima, mis, corpo])
k, ox, oy = (v * F for v in M['3-reta']); topo = Y + 20; pe = int(round(oy)); z = 2 / k; W = int(round(pw * z)); H = int(round((pe - topo) * z)); cel = cel[topo:pe]
def volta(q, w, h): n = q.shape[1]; t = cv2.resize(np.hstack([q] * 3), (3 * w, h), interpolation=cv2.INTER_AREA); return t[:, w:2 * w]
reta = volta(cel, W, H); reta[-3:] = np.where(reta[-3:, :, 3:] > 200, reta[-3:], reta[-4:-3]); borda = np.hstack([reta, reta[:, :2]]); grava('muralha_reta', borda)
# --------------------------------------------------------------- diagonais
N = abre('norte')
piso = np.rot90(N[110:1390, 838:1076], -1)[:, ::-1]                          # passeio visto de cima, deitado: a sombra do parapeito fica em cima
piso = emenda(np.ascontiguousarray(piso), 40, 1023, 120)
PERTO = {}
def diagonal(nome, c, alto, vx, vy, tom):
    """c: quanto o comprimento encolhe; alto: altura do passeio na tela; (vx, vy): espessura das ameias (px de mundo, já desinclinado)"""
    w = int(round(W * c / 6)) * 6; a = volta(cel, w, H); yb = lambda v: int(round(v * z)); per = w / 6.; q0 = Y - topo
    ys = [yb(v + q0) for v in (24, 88, 163, 210, 273, 391)]                  # topo da ameia, fundo do vão, pé do parapeito de trás; o mesmo na frente
    f0, f1 = 28 * c * z, 138 * c * z                                         # ameia dentro do período (medido na folha)
    Vx, Vy = 2 * vx, 2 * vy; ex = int(2 * alto); mg = int(Vy) + 6; hh = mg + H + ex; im = np.zeros((hh, 3 * w, 4), np.float32); A3 = np.hstack([a] * 3)
    luz = np.float32([176, 204, 219]) * tom; sombra = np.float32([88, 108, 120]) * tom; med = np.float32([140, 165, 180]) * tom; tr = np.float32([28, 36, 42])
    def pol(p, cor): 
        p = np.int32(np.round(np.float32(p) * 16)); cv2.fillPoly(im, [p], (*map(float, cor), 255.), cv2.LINE_AA, 4); cv2.polylines(im, [p], True, (*map(float, tr), 255.), 2, cv2.LINE_AA, 4)
    def ameias(yt, yn):
        nonlocal im; fundo = im; im = np.zeros_like(fundo)
        for k in range(-1, 19):
            x0 = k * per + f0; x1 = k * per + f1; x2 = x0 + per
            pol([(x1, yn), (x2, yn), (x2 - Vx, yn - Vy), (x1 - Vx, yn - Vy)], med)
        for k in range(18, -2, -1):
            x0 = k * per + f0; x1 = k * per + f1
            pol([(x0, yt), (x0, yn), (x0 - Vx, yn - Vy), (x0 - Vx, yt - Vy)], sombra); pol([(x0, yt), (x1, yt), (x1 - Vx, yt - Vy), (x0 - Vx, yt - Vy)], luz)
        g = cv2.GaussianBlur(im, (0, 0), .75); im = g + fundo * (1 - g[..., 3:] / 255)
    def poe(q, y, m=None):
        q = q.copy(); q[..., :3] *= tom; q = q if m is None else q * m[..., None]; r = im[y:y + len(q)]; r[:] = q + r * (1 - q[..., 3:] / 255)
    ameias(mg + ys[0], mg + ys[1])
    poe(A3[:ys[2]], mg)                                                      # parapeito de trás
    hp = ys[4] - ys[2] + ex + 4; p = volta(piso, w, hp); 
    # as juntas atravessam o passeio na direção da espessura do muro
    p3 = np.hstack([p] * 5); d = Vx / max(Vy, 1); p3 = cv2.warpAffine(p3, np.float32([[1, d, -d * hp / 2], [0, 1, 0]]), (5 * w, hp), flags=cv2.INTER_LINEAR)[:, w:4 * w]; p3[..., 3] = 255; p3[:5, :, :3] = tr; poe(p3, mg + ys[2])
    todo = im; im = np.zeros_like(todo)                                    # o lado de perto, em camada própria: serve também para o encontro com a torre
    y1 = mg + ex; ameias(y1 + ys[3], y1 + ys[4]); m = np.zeros((H, 3 * w), np.float32); m[ys[4]:] = 1
    for k in range(-1, 19): m[ys[3]:ys[4], max(0, int(k * per + f0)):max(0, int(k * per + f1))] = 1
    poe(A3, y1, m); PERTO[nome[-2:]] = im[:, w:2 * w].copy(); im = im + todo * (1 - im[..., 3:] / 255); q = im[:, w:2 * w + 2]; q[-3:] = np.where(q[-3:, :, 3:] > 200, q[-3:], q[-4:-3]); grava(nome, q); return q
m = np.zeros((H, W), np.float32); b = lambda v: int(round((v + Y - topo) * z)); m[b(273):] = 1
for k in range(-1, 7): m[b(208):b(273), max(0, int(k * W / 6 + 28 * z)):max(0, int(k * W / 6 + 138 * z))] = 1
PERTO['ta'] = reta * m[..., None]
d34 = diagonal('muralha_d34', .66, 24, 11, 15, .95); d59 = diagonal('muralha_d59', .42, 74, 15, 29, .84)
# escadaria: só ela, para encostar no muro novo
q = cv2.imread(O + 'muralha_escada.webp', -1); m = np.zeros(q.shape[:2], np.float32); b = len(q)
cv2.fillPoly(m, [np.int32([(580, b - 774), (830, b - 774), (830, b), (74, b), (74, b - 146), (150, b - 156), (580, b - 560)])], 1); m = cv2.GaussianBlur(m, (0, 0), 1)
q = q.astype(np.float32); q[..., :3] *= q[..., 3:] / 255; grava('muralha_escada', q * m[..., None])
# --------------------------------------------------------------- portão, torre e lado norte: a mesma janela da peça antiga
for n, m, f in (('muralha_portao', '1-portao', 'portao'), ('muralha_torre', '2-torre', 'torre')):
    w, h = (v / 2 for v in T[n]); grava(n, janela(abre(f), m, -w / 2, -h, w, h))
w, h = (v / 2 for v in T['norte_porta']); 
h = 1259 / 2; q = janela(N, '7-norte', 60 - w / 2, -h, w, h); PORTA = q[1030:, 135:305].copy()
# a torre desce até o chão dos dois lados do passeio (pedido do Samuel): fiadas repetidas, o pé vai para baixo
EXT = 575; o = np.zeros((1259 + EXT, q.shape[1], 4), np.float32); o[:1060] = q[:1060]; r = np.arange(1060, 1259 + EXT); o[1060:] = q[905 + (r - 905) % 115]
c = q[1060:, 75:367]; o[1060:1259, 75:367] = c + o[1060:1259, 75:367] * (1 - c[..., 3:] / 255); o[1060 + EXT:] = q[1060:]; grava('norte_porta', o)
# torres com a passagem para o passeio, virada para onde o muro desce: ângulo em volta da torre (0 = de frente)
t = cv2.imread(O + 'muralha_torre.webp', -1).astype(np.float32); t[..., :3] *= t[..., 3:] / 255; yy, xx = np.mgrid[0:t.shape[0], 0:t.shape[1]].astype(np.float32)
m = np.zeros(t.shape[:2], np.float32); m[382:534, 142:256] = 1; m = cv2.GaussianBlur(m, (0, 0), 2)[..., None]; liso = t * (1 - m) + np.roll(t, -436, 0) * m
ms = np.zeros(PORTA.shape[:2], np.float32); cv2.circle(ms, (85, 87), 84, 1, -1); ms[87:, 1:169] = 1; PORTA = PORTA * cv2.GaussianBlur(ms, (0, 0), .8)[..., None]
for g in (0, 17, 38, 60):
    th = np.arcsin(np.clip((xx - 197) / 163, -1, 1)); sx = 85 + 163 * (th - np.radians(g)); sy = yy - (535 + 59 * np.cos(th)) + 229
    d = cv2.remap(PORTA, sx.astype(np.float32), sy.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT); d[np.abs(xx - 197) > 162] = 0; d[..., :3] *= (.62 + .38 * np.cos(th))[..., None]
    z = d + liso * (1 - d[..., 3:] / 255); grava('muralha_torre_p%d' % g, z)
    # fiada de pedra no pé da porta, acompanhando a curva da torre (desenho do Samuel)
    lu = 134 if g else 114; u = 163 * (th - np.radians(g)); v = 535 + 59 * np.cos(th) - yy; m = (np.abs(u) < lu) & (v < 15) & (np.abs(xx - 197) < 162); cor = np.float32([150, 172, 186]) * (.72 + .28 * np.cos(th))[..., None] * np.where(v > 10, 1.14, .92)[..., None]
    ris = (v < 2.2) | (v > 12.8) | (np.abs((u + 19) % 38 - 19) < 1.1) | (np.abs(u) > lu - 2); cor = np.where(ris[..., None], np.float32([28, 36, 42]), cor); m = cv2.GaussianBlur(m.astype(np.float32), (0, 0), .7)[..., None]
    z = np.dstack([cor, np.full(cor.shape[:2], 255, np.float32)]).astype(np.float32) * m + z * (1 - m)
    c = np.clip(535 + 59 * np.cos(th) - yy, 0, 1); grava('muralha_topo_p%d' % g, (z * c[..., None])[:600])   # o que fica acima do passeio passa na frente do muro que chega
NM = janela(N, '7-norte', -330, -640, 146.5, 640)
p = 13 * 81.46; c = emenda(np.ascontiguousarray(NM.transpose(1, 0, 2)), 52, p, 26).transpose(1, 0, 2); c = np.vstack([c[-10:], c, c[:2]]); 
# ameias com volume: topo claro, frente em pé e o vão escuro mais estreito (o Samuel achou o passeio sem profundidade)
def ameia(lado, topo=42, frente=30):
    """uma ameia vista de frente e um pouco de cima; 38 px de largura"""
    a = np.zeros((topo + frente, 42, 4), np.float32); t = cv2.resize(NM[62:108, 3:43] if lado == 0 else NM[62:108, 250:290], (42, topo), interpolation=cv2.INTER_AREA); t[..., 3] = 255
    f = cv2.resize(R[Y + 66:Y + 124, X + 168 + 40 * lado:X + 216 + 40 * lado], (42, frente), interpolation=cv2.INTER_AREA); f[..., :3] *= np.linspace(.86, .62, frente)[:, None, None]; f[..., 3] = 255
    a[:topo] = t; a[topo:] = f; tr = (28., 36., 42., 255.); cv2.rectangle(a, (1, 1), (40, topo + frente - 2), tr, 2, cv2.LINE_AA); cv2.line(a, (1, topo), (40, topo), tr, 2, cv2.LINE_AA)
    a[2:5, 3:39, :3] = np.minimum(a[2:5, 3:39, :3] * 1.12, 255); return a
def cobre(q, a, x, y):
    if y >= len(q) or y <= -len(a): return
    y0 = max(0, -y); b = a[y0:len(q) - y]; r = q[y + y0:y + y0 + len(b), x:x + a.shape[1]]; r[:] = b + r * (1 - b[..., 3:] / 255)
def parapeito(q, y0, n, per):
    for lado, x in ((0, 2), (1, q.shape[1] - 44)):
        for k in range(n):
            y = int(round(y0 + k * per)); v = np.zeros((int(per) + 4, 32, 4), np.float32); v[..., :3] = (66, 82, 92); v[..., 3] = 255; v[:, :2, :3] = v[:, -2:, :3] = 30; cobre(q, v, x + 5, y + 4)
        for k in range(n): cobre(q, ameia(lado), x, int(round(y0 + k * per)))
per = p / 13; c[:, :47] = 0; c[:, -47:] = 0; pis = NM[300:380, 60:250]   # sai o parapeito chato; o piso continua por baixo
c[:, 36:47] = c[:, 60:71] * [.62, .62, .62, 1]; c[:, -47:-36] = c[:, -71:-60]
parapeito(c, 10 - per, 16, per); grava('norte_meio', c)
# ponta: a primeira ameia de cada lado sobe encostada na torre, com a sombra do encontro no piso
h = 150; e = np.zeros((h, c.shape[1], 4), np.float32); g = np.linspace(.5, 0, 46)[:, None]; e[104:150, 40:-40, 3] = 255 * g
for lado, x in ((0, 2), (1, c.shape[1] - 44)):
    a = ameia(lado, 42, 48); e[14:, x:x + 42] = 0; cobre(e, a, x, 14)
def encontro(nome, curva):
    """curva: quanto a linha do encontro sobe em cada coluna; o piso vai até ela e a sombra acompanha"""
    q = np.zeros_like(e); X2 = np.arange(q.shape[1]); Y2 = np.arange(h)[:, None]; d = Y2 - (104 - curva)[None]; dentro = (X2 > 38) & (X2 < q.shape[1] - 39)
    piso2 = np.vstack([c[10 + int(per) * 3 - 104:10 + int(per) * 3], c[10:10 + h - 104]]); so = np.clip(1 - d / 40, 0, 1) * .55
    a = (np.clip(d + 1, 0, 1) * (Y2 < 106) * dentro).astype(np.float32); q = piso2 * a[..., None]; q[..., 3] = 255 * a; z2 = (so * (d >= 0) * dentro * 1.)[..., None]; q[..., :3] *= 1 - z2; q[..., 3:] = np.maximum(q[..., 3:], 255 * z2 * (Y2 >= 106)[..., None])
    if nome.endswith('q'):                                   # torre quadrada: fiada reta
        for x in range(40, q.shape[1] - 40, 31): x1 = min(x + 31, q.shape[1] - 40); cv2.rectangle(q, (x, 89), (x1, 104), (138., 160., 174., 255.), -1); cv2.rectangle(q, (x, 89), (x1, 94), (170., 194., 208., 255.), -1); cv2.rectangle(q, (x, 89), (x1, 104), (28., 36., 42., 255.), 2, cv2.LINE_AA)
    for lado, x in ((0, 2), (1, q.shape[1] - 44)): cobre(q, ameia(lado, 42, 48), x, 14)
    grava(nome, q)
xc = np.clip((np.arange(e.shape[1]) - 146) / 163, -1, 1); encontro('norte_ponta_r', 59 * (1 - np.sqrt(1 - xc ** 2))); encontro('norte_ponta_q', np.zeros(e.shape[1]))
q = cv2.imread(O + 'norte_porta.webp', -1).astype(np.float32); q[..., :3] *= q[..., 3:] / 255; q[:450] = 0; q[:, 69:76][450:470] = 0; q[:, 366:374][450:470] = 0   # sem o passeio velho atrás dela: a cidade põe o novo
for y in (508, 588):
    for lado, x in ((0, 2), (1, q.shape[1] - 44)): cobre(q, ameia(lado), x, y)
grava('norte_porta', q)   # 10 linhas de folga em cima, 2 embaixo
# o parapeito de perto entra na pedra da torre: continua além da quina até tocar o cilindro, com a sombra do contato
def estica(r, n, i, w, e, par):
    """quanto a peça estica neste lado (as contas de anel() em reino_mapa.py): as ameias do encontro caem em cima das do muro"""
    d = abs(r[0] * (np.cos((i + .5) * np.pi / n) - np.cos((i + 1.5) * np.pi / n))); L = (w / 2 - 1) * e; k = 2 * max(1, round(d / L / 2)) if par else max(1, round(d / L)); return d / k / L
def inc(r, n, i): v = [r[0] * np.cos((j + .5) * np.pi / n) for j in (i, i + 1)] + [r[1] * np.sin((j + .5) * np.pi / n) for j in (i, i + 1)]; return abs(v[3] - v[2]) / abs(v[1] - v[0])
CI, CA = (7300, 5000), (1235, 425); wt = {'59': 'muralha_d59', '34': 'muralha_d34', 'ta': 'muralha_reta'}; KX = {'59': (CI, 8, 0, 1, 1), '34': (CI, 8, 1, 1, 1), '16': (CI, 8, 2, 1, 0), '34c': (CA, 6, 0, .8, 0), '16c': (CA, 6, 1, .8, 0)}
for nome, sl, t, d, c in (('59', inc((7300, 5000), 8, 0), '59', 60, 41), ('34', inc((7300, 5000), 8, 1), '34', 22, 13), ('16', inc((7300, 5000), 8, 2), 'ta', 0, 10), ('34c', inc((1235, 425), 6, 0), '34', 22, 13), ('16c', inc((1235, 425), 6, 1), 'ta', 0, 10)):
    q = PERTO[t]; h, w = q.shape[:2]; r_, n_, i_, e_, par = KX[nome]; kx = estica(r_, n_, i_, T[wt[t]][0], e_, par); yy, xx = np.mgrid[0:1232, 0:395].astype(np.float32); dx = (xx - 197) / 2; y = (yy - 1232) / 2 + 46; lin = d + sl * dx
    o = cv2.remap(np.hstack([q, q[:, :2]]), np.mod(-2 * dx / kx, w).astype(np.float32), (h + 2 * (y - lin)).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT)
    c = c + 5 * ((lin - y > 278) & (lin - y < 291.5))                       # a cornija passa um pouco da quina
    o *= np.clip(2 * (dx + c) + 1, 0, 1)[..., None]; som = np.clip(1 - (dx + c) / 13, 0, 1) * .5; som[(dx + c < 1.2)] = .85; o[..., :3] *= 1 - som[..., None]
    a = np.clip(-130 + sl * dx - y, 0, 1)[..., None]; grava('muralha_junta_%s_a' % nome, o * a); grava('muralha_junta_%s_b' % nome, o * (1 - np.clip(-132 + sl * dx - y, 0, 1)[..., None]))
if __name__ == '__main__': json.dump(T, open(J, 'w'), indent=0, sort_keys=True)