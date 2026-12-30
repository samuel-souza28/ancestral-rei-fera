#!/usr/bin/env python3
"""Tatu de Pedra, chefe do 1o andar (desenhos e 2 vídeos do Samuel, 30/12). Vistas: 0 S, 1 SE, 2 L, 3 NE, 4 N; as outras são espelho no jogo.
Vídeos (fora do repositório): /home/claude/chefe_tatu_a.mp4 (parado, corrida), _b.mp4 (ergue os braços e esmaga), _i.mp4 (caminhada) e _n.mp4 (nasce da terra; só a vista de frente). Quadros ampliados 4x em /home/claude/chefe_tatu_x (cache).
Saída assets/boss/tatu/folha_K.webp e data/chefe_tatu.json: f[quadro][vista] = [folha, x, y, w, h, ox, oy] (ox, oy: do canto ao pé do bicho)."""
import cv2, json, os, sys, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr'); import sr
CX = '/home/claude/chefe_tatu_x'; os.makedirs(CX, exist_ok=True); os.makedirs('assets/boss/tatu', exist_ok=True)
src = open('tools/arte_morcego.py').read(); exec(src[src.index('def chave'):src.index('for n, f in')])
QA = dict(p=[180, 186, 192, 198, 204, 210], w=[82, 84, 87, 89, 92, 94, 97, 99]); QB = dict(g=[36, 42, 46, 50, 54, 60, 72, 86, 90, 106, 120, 128, 134, 140]); QI = dict(i=list(range(44, 80, 4))); QN = dict(n=[24, 30, 36, 42, 46] + list(range(49, 81, 2)) + list(range(84, 168, 4)))
ALT = 270.; Y0, Y1 = 120, 540; E = ALT / 230.; DIV = [261, 512, 768, 1026]; _s = None          # ALT: altura do corpo em pé na folha
def fundo(i):
    """leva o rosa do vídeo para o magenta puro que a chave espera"""
    i = i.astype(np.float32); b = np.median(i[:30].reshape(-1, 3), 0); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; k = np.clip(m / (min(b[0], b[2]) - b[1]), 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - b), 0, 255)
def quadro(v, k):
    global _s
    f = '%s/%s_%03d.png' % (CX, v, k)
    if not os.path.exists(f):
        c = cv2.VideoCapture('/home/claude/chefe_tatu_%s.mp4' % v); c.set(cv2.CAP_PROP_POS_FRAMES, k); ok, i = c.read(); assert ok
        if _s is None: _s = sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
        g = sr.x4(_s, i[Y0:Y1]); cv2.imwrite(f, cv2.resize(g, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA)); print(f, flush=True)
    return fundo(cv2.imread(f))
def corta(a, x):
    """costura de cima a baixo que passa por onde há menos bicho entre duas vistas"""
    r = 64; j = a[:, x - r:x + r] / 255. + .0006 * np.abs(np.arange(-r, r))[None]; c = j.copy()
    for y in range(1, len(c)): p = np.pad(c[y - 1], 2, constant_values=9e9); c[y] += np.min([p[q:q + 2 * r] + .002 * abs(q - 2) for q in range(5)], 0)
    s = np.zeros(len(c), int); s[-1] = c[-1].argmin()
    for y in range(len(c) - 2, -1, -1): l = max(0, s[y + 1] - 2); s[y] = l + c[y, l:s[y + 1] + 3].argmin()
    return s + x - r
def limpa(o, mn=4000):
    lb, n = nd.label(o[..., 3] > 40); z = nd.sum(o[..., 3] > 40, lb, range(1, n + 1)); fora = np.isin(lb, [i + 1 for i in range(n) if z[i] < mn]); o[nd.binary_dilation(fora, iterations=2) & ~np.isin(lb, [i + 1 for i in range(n) if z[i] >= mn])] = 0; o[o[..., 3] < 14] = 0; return o
R = {}
def poe(nome, v, o, cx, gy, e, ex_=None):
    o = o.copy(); ex = np.maximum(0, o[..., 0] - o[..., 1] - 4); o[..., 0] -= ex; o[..., 2] -= ex * .8          # nada nele é rosa: sobra do fundo vira dourado
    o = cv2.resize(np.dstack([o[..., :3] * o[..., 3:] / 255, o[..., 3]]).astype(np.float32), None, fx=ex_ or e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC); a = o[..., 3:]; o = np.dstack([o[..., :3] * 255 / np.maximum(a, 1), a]); ys, xs = np.where(o[..., 3] > 8); x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2; x0 = max(0, x0); y0 = max(0, y0)
    R[nome, v] = (o[y0:y1, x0:x1], cx * (ex_ or e) - x0, gy * e - y0)
# cor de referência: o desenho parado
P = chave(cv2.imread('tools/chefes/tatu_parado.jpg')); ref = cv2.cvtColor(P[..., :3].astype(np.uint8), cv2.COLOR_BGR2LAB)[P[..., 3] > 240].astype(np.float32); rm, rs = ref.mean(0), ref.std(0)
def cor(o, est): l = cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32); l = (l - est[0]) * np.clip(rs / est[1], .8, 1.25) + rm; return np.dstack([cv2.cvtColor(l.clip(0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR).astype(np.float32), o[..., 3]])
def est(o): l = cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB)[o[..., 3] > 240].astype(np.float32); return l.mean(0), l.std(0)
CXS = {}
for v, Q in (('a', QA), ('b', QB), ('i', QI), ('n', QN)):
    fv = dict(a=1., b=1., i=1.218, n=1.069)[v]; b = chave(quadro(v, dict(a=180, b=12, i=0, n=230)[v])); st = est(b); L = [0] + DIV + [1280]; Ln = [q * 2 for q in L]; ch = dict(a=442, b=462, i=503, n=499)[v]
    for i in range(5):          # o meio do corpo (couraça) em pé
        t = b[int((ch - 215 * fv - Y0) * 2):int((ch - 70 * fv - Y0) * 2), Ln[i]:Ln[i + 1], 3]; w = t.sum(0); c = np.cumsum(w) / w.sum(); CXS[v, i] = Ln[i] + (np.searchsorted(c, .12) + np.searchsorted(c, .88)) / 2
    for n, F in Q.items():
        for k in F:
            mn = 60 if v == 'n' else 4000; o = limpa(chave(quadro(v, k)), mn); o = cor(o, st); s = [np.zeros(len(o), int)] + [corta(o[..., 3], x * 2) for x in DIV] + [np.full(len(o), 2560)]; X = np.arange(2560)[None]; gy = ch + (12 if v == 'b' and k >= 88 else 0)
            for i in range(1 if v == 'n' else 5): m = (X >= s[i][:, None]) & (X < s[i + 1][:, None]); poe('%s%d' % (n, k), i, limpa(o * m[..., None], mn), CXS[v, i], (gy - Y0) * 2, E / 2 / fv, E / 2 / (1.02 if v in 'in' else 1.))          # os vídeos novos vieram esticados na altura
g = chave(cv2.imread('tools/chefes/tatu_fecha.jpg')); st = est(g); g = cor(g, st); H, W = g.shape[:2]; e = ALT / 345.
yc = [340, 760, 1172, 1585, 1995]; yc = [y * H / 2304. for y in yc]          # meio da bola de cada linha
xc = [242, 660, 1070, 1485]
for i in range(5):
    for q in range(4):
        x0, x1 = [0, 446, 880, 1290, W][q:q + 2]; y0, y1 = int(max(0, yc[i] - 215)), int(min(H, yc[i] + 205)); t = limpa(g[y0:y1, x0:x1].copy()); a = t[..., 3] > 128; ys, xs = np.where(a)
        poe('c%d' % q, i, t, (xs.min() + xs.max()) / 2 if q else xc[0] - x0, ys.max() - (6 if q else 2), e)
Fo = []; pos = {}; ordem = sorted(R, key=lambda k: (k[0][0] != 'n', -R[k][0].shape[0])); T = 2048; x = y = h = 0; cur = np.zeros((T, T, 4), np.uint8)
NN = 0; ult = 'n'          # as do nascimento juntas nas primeiras folhas: saem da memória depois
for k in ordem:
    o = R[k][0]; hh, ww = o.shape[:2]
    if k[0][0] != ult[0] and ult[0] == 'n': Fo.append(cur[:y + h + 2]); cur = np.zeros((T, T, 4), np.uint8); x = y = h = 0; NN = len(Fo)
    ult = k[0]
    if x + ww + 2 > T: x = 0; y += h + 2; h = 0
    if y + hh + 2 > T: Fo.append(cur); cur = np.zeros((T, T, 4), np.uint8); x = y = h = 0
    cur[y + 1:y + 1 + hh, x + 1:x + 1 + ww] = o.clip(0, 255).round().astype(np.uint8); pos.setdefault(k[0], [None] * 5)[k[1]] = [len(Fo), x + 1, y + 1, ww, hh, round(float(R[k][1]), 1), round(float(R[k][2]), 1)]; x += ww + 2; h = max(h, hh)
Fo.append(cur[:y + h + 2])
for f in os.listdir('assets/boss/tatu'):
    if f.startswith('folha_') and f.endswith('.webp'): os.remove('assets/boss/tatu/' + f)
for i, f in enumerate(Fo): j = nd.distance_transform_edt(f[..., 3] <= 8, return_distances=False, return_indices=True); f[..., :3] = f[..., :3][tuple(j)]; cv2.imwrite('assets/boss/tatu/folha_%d.webp' % i, f, [cv2.IMWRITE_WEBP_QUALITY, 93])
json.dump(dict(alt=ALT, nasce=NN, f=pos), open('data/chefe_tatu.json', 'w'), separators=(',', ':')); print(len(R), 'quadros,', len(Fo), 'folhas', [f.shape[0] for f in Fo])
