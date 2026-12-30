#!/usr/bin/env python3
"""Salamandra Cega, chefona do 2o andar (desenho e 5 vídeos do Samuel, 30/12). Vistas: 0 S, 1 SE, 2 L, 3 NE, 4 N; as outras são espelho no jogo.
Vídeos (fora do repositório): /home/claude/chefe_salamandra_0.mp4 (frente e costas: cauda, golpe, bote), _1 (diagonais), _2 (lado: cauda, corrida de quatro, mordidas), _3 (entrada: sobe nadando, salta, ruge), _4 (caminhada nas cinco vistas).
Nas diagonais da caminhada o vídeo quase não mexe os pés: aqui cada perna ganha passo dobrando o desenho inteiro (sem recorte). Ela é cega: os olhos que o vídeo pôs são apagados.
Saída assets/boss/salamandra/folha_K.webp e data/chefe_salamandra.json: f[quadro][vista] = [folha, x, y, w, h, ox, oy]."""
import cv2, json, os, sys, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr'); import sr
CX = '/home/claude/sala_v/cache'
src = open('tools/arte_morcego.py').read(); exec(src[src.index('def chave'):src.index('for n, f in')])
ALT = 340.                                      # altura dela em pé na folha (gueixo à sola); no jogo vira ~215
P0 = {0: (96, 41), 1: (156, 44), 2: (160, 42), 3: (73, 44), 4: (131, 40)}          # volta da caminhada em cada vista: começo e tamanho
NW = 8; _c, _s, _m = {}, None, {}
def bruto(v, k):
    if (v, k) not in _m:
        if v not in _c: _c[v] = cv2.VideoCapture('/home/claude/chefe_salamandra_%d.mp4' % v)
        _c[v].set(cv2.CAP_PROP_POS_FRAMES, k); ok, i = _c[v].read(); assert ok, (v, k); return i

def fundo(i):
    i = i.astype(np.float32); b = np.median(i[-40:].reshape(-1, 3), 0); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; k = np.clip(m / (min(b[0], b[2]) - b[1]), 0, 1); k = np.clip((k - .16) / .84, 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - b), 0, 255)
def quadro(v, k):
    """quadro em 2x (o da caminhada é pequeno: passa pelo restaurador)"""
    global _s
    f = '%s/%d_%03d.png' % (CX, v, k)
    if not os.path.exists(f):
        i = bruto(v, k)
        if v == 4:
            if _s is None: _s = sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
            g = np.zeros((1440, 2560, 3), np.uint8); g[:] = np.median(i[-40:].reshape(-1, 3), 0); g[300:960] = cv2.resize(sr.x4(_s, i[150:480]), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)
        else: g = cv2.resize(i, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)
        cv2.imwrite(f, g); print(f, flush=True)
    return chave(fundo(cv2.imread(f)))
def corpos(o, n):
    """separa os bichos do quadro por inteiro (nunca por uma linha reta: isso é que deixa mordida)"""
    lb, q = nd.label(o[..., 3] > 30); z = nd.sum(o[..., 3] > 30, lb, range(1, q + 1)); g = sorted(np.argsort(-z)[:n] + 1, key=lambda i: nd.center_of_mass(lb == i)[1]); assert min(z[i - 1] for i in g) > 4000, sorted(z)[-6:]
    d = nd.distance_transform_edt(~np.isin(lb, g), return_distances=False, return_indices=True); dono = lb[tuple(d)]; out = []
    for i in g: t = o.copy(); perto = nd.binary_dilation(lb == i, iterations=5); t[~(perto & (dono == i))] = 0; out.append(t)
    return out
VIS = {0: [0, 4], 1: [1, 3], 2: [2], 3: [0], 4: [0, 1, 2, 3, 4]}
def acha(v, k): return dict(zip(VIS[v], corpos(quadro(v, k), len(VIS[v]))))
def masc(o): return (o[..., 3] > 128).astype(np.uint8)
def cx_(m): ys, xs = np.where(m); return xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
# medida de cada vídeo: escala e lugar que melhor cobrem o desenho parado da caminhada
REF = {}; b4 = acha(4, 0); GY4 = {0: 836, 1: 836, 2: 836, 3: 836, 4: 832}
for i in range(5):
    m = masc(b4[i]); x0, x1, y0, y1 = cx_(m); t = m[y0:int(y0 + (y1 - y0) * .62)].sum(0); c = np.cumsum(t) / t.sum(); REF[i] = (m, (np.searchsorted(c, .15) + np.searchsorted(c, .85)) / 2, y0)
def casa(m, r):
    a = cv2.resize(r[max(0, cx_(r)[2] - 10):cx_(r)[3] + 10, max(0, cx_(r)[0] - 10):cx_(r)[1] + 10], None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA).astype(np.float32); ox, oy = max(0, cx_(r)[0] - 10), max(0, cx_(r)[2] - 10); best = (0,)
    x0, x1, y0, y1 = cx_(m); q = m[y0:y1, x0:x1]
    for e in np.arange(.40, 1.05, .01):
        z = cv2.resize(q, None, fx=e / 4, fy=e / 4, interpolation=cv2.INTER_AREA).astype(np.float32); p = np.pad(a, 60); 
        if z.shape[0] > p.shape[0] or z.shape[1] > p.shape[1]: continue
        t = cv2.matchTemplate(p, z, cv2.TM_CCORR); _, mx, _, l = cv2.minMaxLoc(t); iou = mx / (a.sum() + z.sum() - mx)
        if iou > best[0]: best = (iou, e, ox + (l[0] - 60) * 4 - x0 * e, oy + (l[1] - 60) * 4 - y0 * e)
    return best
MED = {(4, i): (1., 0., 0.) for i in range(5)}
for v, k in ((0, 2), (1, 104), (2, 2), (3, 180)):
    for i, o in acha(v, k).items(): b = casa(masc(o), REF[i][0]); MED[v, i] = b[1:]; print('medida', v, i, [round(float(q), 3) for q in b])
R = {}; K = ALT / (836 - np.median([REF[i][2] for i in range(5)]))
S0 = cv2.imread('tools/chefes/salamandra.jpg'); S0 = chave(S0); al = S0[..., 3] > 240
def lab(o): return cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32)
rm, rs = lab(S0)[al].mean(0), lab(S0)[al].std(0); EST = {}
for v, k in ((0, 2), (1, 104), (2, 2), (3, 180), (4, 0)):
    q = [lab(o)[o[..., 3] > 240] for o in acha(v, k).values()]; q = np.concatenate(q); EST[v] = q.mean(0), q.std(0)
rm, rs = EST[4]          # todos na cor do vídeo da caminhada (a mesma do desenho)
def cor(o, v): l = lab(o); l = (l - EST[v][0]) * np.clip(rs / EST[v][1], .92, 1.08) + rm; return np.dstack([cv2.cvtColor(l.clip(0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR).astype(np.float32), o[..., 3]])
def leva(o, v, i):
    """para a folha: tela comum, com o pé dela sempre em (520, 640)"""
    e, x, y = MED[v, i]; M = np.float32([[e * K, 0, (x - REF[i][1]) * K + 520], [0, e * K, (y - GY4[i]) * K + 640]]); p = np.dstack([o[..., :3] * o[..., 3:] / 255, o[..., 3]]).astype(np.float32)
    if e * K < .75: s = .5 / (e * K) * .9; p = cv2.GaussianBlur(p, (0, 0), s)
    return cv2.warpAffine(p, M, (1040, 720), flags=cv2.INTER_AREA if e * K < 1 else cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0))
def solta(p): a = np.clip(p[..., 3:], 0, 255); return np.dstack([(p[..., :3] * 255 / np.maximum(a, 1)).clip(0, 255), a])
# ---------------------------------------------------------------- o passo das diagonais. Medidas no quadro original do vídeo 4
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
PERNA = {1: [dict(x=(329, 377), y=(368, 400), fase=.5, vai=(9, 3)), dict(x=(408, 474), y=(362, 398), fase=0., vai=(10, 3))], 3: [dict(x=(908, 972), y=(364, 402), fase=0., vai=(9, -4)), dict(x=(836, 884), y=(385, 403), fase=.5, vai=(8, -2), alto=.62)]}
SOBE = 19.
def pe(u, vai):
    """onde está o pé (u de 0 a 1): meia volta no chão indo para trás, meia volta no ar indo para a frente"""
    u %= 1.
    if u < .5: s = 1 - 4 * u; z = 0.
    else: q = (u - .5) * 2; s = -np.cos(np.pi * q); z = np.sin(np.pi * q) ** .8
    return vai[0] * s, vai[1] * s - SOBE * z
def passo(o, i, u):
    H, W = o.shape[:2]; Y, X = np.mgrid[0:H, 0:W].astype(np.float32); x_, y_ = X / 2, Y / 2; p = np.dstack([o[..., :3] * o[..., 3:] / 255, o[..., 3]]).astype(np.float32); dx = np.zeros((H, W), np.float32); dy = dx.copy()
    for l in PERNA.get(i, []):
        a, b = pe(u + l['fase'], l['vai'])
        b = b if b > 0 else b * l.get('alto', 1.)
        w = liso(*l['y'], y_) * liso(l['x'][0] - 13, l['x'][0], x_) * (1 - liso(l['x'][1], l['x'][1] + 13, x_)); dx += a * 2 * w; dy += b * 2 * w
    for _ in range(3): mx = cv2.remap(dx, X - dx, Y - dy, cv2.INTER_LINEAR); my = cv2.remap(dy, X - dx, Y - dy, cv2.INTER_LINEAR); ddx, ddy = mx, my
    p = cv2.remap(p, X - ddx, Y - ddy, cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0))
    return solta(np.clip(p, 0, 255))
# ---------------------------------------------------------------- quadros
Q = {}
for n, k in enumerate((0, 6, 12)): Q['p%d' % n] = {i: (4, k) for i in range(5)}
for n in range(NW): Q['w%d' % n] = {i: (4, P0[i][0] + int(round(P0[i][1] * n / NW))) for i in range(5)}
def linha(nome, v0, v1, v2):
    for n in range(len(v0)): Q['%s%d' % (nome, n)] = {0: (0, v0[n]), 4: (0, v0[n]), 1: (1, v1[n]), 3: (1, v1[n]), 2: (2, v2[n])}
linha('c', (36, 43, 49, 53, 57, 61), (167, 173, 179, 183, 188, 195), (36, 45, 57, 66, 78, 84))          # ergue a cauda e bate
linha('r', (88, 92, 96, 100), (62, 68, 72, 86), (132, 138, 144, 150))                                      # corre com o corpo baixo
linha('b', (102, 106, 109, 114), (72, 75, 78, 84), (150, 154, 157, 163))                                   # morde
linha('t', (141, 146, 152), (51, 54, 57), (104, 112, 120))                                                 # cansada
for n, (a, b, c, d) in enumerate(((164, 55, 24, 55), (173, 91, (4, 0), 91), (179, 111, (4, 8), 111), (202, 76, (4, 24), 76))): Q['s%d' % n] = {0: (3, a), 1: (1, b), 2: c if isinstance(c, tuple) else (2, c), 3: (1, d), 4: (0, (4, 8, 12, 110)[n])}          # boca: fecha, abre, abre, escancara
for n, k in enumerate((84, 87, 90, 93, 96, 99, 102, 105)): Q['n%d' % n] = {0: (3, k)}                       # nada
for n, k in enumerate((114, 118, 120, 131, 134, 137, 141, 146, 152)): Q['j%d' % n] = {0: (3, k)}             # salta e cai na margem
if __name__ == '__main__':
    so = sys.argv[1] if len(sys.argv) > 1 else ''
    for n, d in Q.items():
        if so and not n[0] in so: continue
        for i, (v, k) in d.items():
            t = acha(v, k)[i]; y0 = cx_(masc(t))[2]
            if y0 < 3: print('CORTADO em cima', n, i, v, k)
            t = cor(t, v)
            if n[0] == 'w': t = passo(t, i, int(n[1:]) / NW)
            R[n, i] = leva(t, v, i)
    np.savez_compressed('/home/claude/sala_v/R%s.npz' % so, **{'%s_%d' % k: np.clip(q, 0, 255).round().astype(np.uint8) for k, q in R.items()}); print(len(R), 'quadros'); print({v: [q.round(1).tolist() for q in e] for v, e in EST.items()})
