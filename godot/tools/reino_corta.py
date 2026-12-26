#!/usr/bin/env python3
"""Corta a arte alinhada (/tmp/enc_N.png) em torres, muros e passeio, pela marca que o modelo 3D deixou em cada ponto (/tmp/marca_N.png).
ordem: reino_guias.py <pasta> -> reino_encaixa.py <pasta> -> reino_corta.py -> reino_mapa.py. saída assets/reino/muro_*.webp e data/reino_muro.json (onde cada peça vai)"""
import cv2, json, sys, numpy as np
sys.path.insert(0, 'tools'); from arte_reino_pecas import recorte
F = .42; T = 112; INFO = json.load(open('tools/reino_nobre/guias.json')); K = sorted(INFO); O = 'assets/reino/'; J = 'data/reino_pecas.json'; TP = json.load(open(J)); SAI = {}
V = [np.float64((8000 + 7300 * np.cos((i + .5) * np.pi / 8), 6200 + 5000 * np.sin((i + .5) * np.pi / 8))) for i in range(16)]
VC = [np.float64((8000 + 1235 * np.cos((i + .5) * np.pi / 6), 4190 + 425 * np.sin((i + .5) * np.pi / 6))) for i in range(12)]
class Folha:
    def __init__(s, n):
        s.k, s.ox, s.oy = INFO[K[n - 1]][:3]; I = cv2.imread('/tmp/enc_%d.png' % n); C, a = recorte(I, 'muralha'); s.p = np.dstack([C * a[..., None], a * 255]).astype(np.float32); m = cv2.imread('/tmp/marca_%d.png' % n, 0)
        _, lab = cv2.distanceTransformWithLabels((m == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); vals = np.zeros(lab.max() + 1, np.uint8); vals[lab[m > 0]] = m[m > 0]; s.m = vals[lab]
    def camada(s, *marcas, folga=5):
        q = np.isin(s.m, marcas).astype(np.uint8); return s.p * cv2.dilate(q, np.ones((folga, folga), np.uint8))[..., None]
    def tira(s, q, x0, y0, w, h, e=2., incl=0.):
        """janela em mundo -> e px por px; incl: desfaz a inclinação do muro (y0 vale em x0)"""
        z = e / s.k; q = cv2.GaussianBlur(q, (0, 0), .32 / z) if z < .8 else q; ox, oy = s.ox + s.k * x0, s.oy + s.k * y0
        M = np.float32([[s.k / e, 0, ox], [incl * s.k / e, s.k / e, oy]]); return cv2.warpAffine(q, M, (int(round(w * e)), int(round(h * e))), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP)
def limpa(q): q = np.clip(q, 0, 255); q[..., :3] = np.minimum(q[..., :3], q[..., 3:]); return q
def grava(n, q, **d):
    q = limpa(q); A = q[..., 3:]; c = np.where(A > 1, q[..., :3] * 255 / np.maximum(A, 1), 0); g = c[..., 1]; v = (c[..., 2] > c[..., 0]) & (c[..., 0] > g - 5); c[..., 0] = np.where(v, np.clip(g - 5, 0, 255), c[..., 0]); c[..., 2] = np.where(v, np.minimum(c[..., 2], g + 14), c[..., 2])
    cv2.imwrite(O + n + '.webp', np.clip(np.rint(np.dstack([c, A])), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92]); TP[n] = [q.shape[1], q.shape[0]]; SAI[n] = {k: round(float(v), 4) for k, v in d.items()}; print(n, TP[n], SAI[n])
def base(a, b, e=1.):
    """linha do pé da frente do muro que vai de a até b (tela): (deslocamento em y, inclinação)"""
    u = np.float64((b[0] - a[0], (b[1] - a[1]) / F)); L = np.hypot(*u); u /= L; v = np.float64((-u[1], u[0])); v = v if v[1] > 0 else -v; o = v * (T / 2 + 4) * e; s = (b[1] - a[1]) / (b[0] - a[0]); return o[1] * F - o[0] * s, s
def torre(f, marca, c, n, e=2., k=1., extra=()):
    h, w, b = 628 * k, 206 * k, 41 * k       # do pé até a ponta das ameias de trás (537 de altura + a volta do topo)
    grava(n, f.tira(f.camada(marca, *extra), c[0] - w / 2, c[1] + b - h, w, h, e), pe=b)
def muro(f, marca, a, b, n, e=2., k=1.):
    o, s = base(a, b, k); x0 = min(a[0], b[0]) - 45 * k; x1 = max(a[0], b[0]) + 45 * k; y = lambda x: a[1] + o + s * (x - a[0]); h = (356 + T * F * np.hypot(1, s / F) + 14) * k
    grava(n, f.tira(f.camada(marca), x0, y(x0) + 3 - h, x1 - x0, h, e, s), dx=x0 - a[0], dy=y(x0) + 3 - a[1], incl=s)
mei = lambda a, b: (a + b) / 2
if __name__ == '__main__':
    f = Folha(1); G = (V[7][1] + V[8][1]) / 2 - 60 + 287; x = V[8][0]; torre(f, 101, V[8], 'muro_torre_n')
    y0 = V[8][1] - 390; y1 = G - 700; w = 150; q = f.tira(f.camada(201), x - w / 2, y0 - 5, w, y1 + 200 - y0 + 5); r = np.where(q[..., 3].max(1) > 128)[0]; q = q[r[0] - 10 if r[0] >= 10 else 0:r[-1] + 1]; grava('muro_passeio_a', q, y=y0 - 5 + r[0] / 2 - V[8][1])
    grava('muro_quadrada', f.tira(f.camada(1), x - 125, G - 720, 250, 720))
    q = f.tira(f.camada(202), x - w / 2, G - 420, w, 420); r = np.where(q[..., 3].max(1) > 128)[0]; q = q[max(0, r[0] - 10):r[-1] - 9]; L = 418 / F; n = max(1, round((L - 156) / 80)); p = (L - 156) / n * F * 2; c = q.copy(); passo = int(round(p * 3)); fim = 1300
    while len(c) < fim: c = np.vstack([c[:-4], q[len(q) - passo - 4:]])
    grava('muro_passeio_b', c, y=r[0] / 2 - 420)                              # y a partir de G
    for n, i, nm in ((2, 8, '59'), (3, 9, '34')):
        f = Folha(n); a, b = V[i], mei(V[i], V[i + 1]); muro(f, 201, a, b, 'muro_m' + nm); torre(f, 102, b, 'muro_t' + nm)
    f = Folha(4); a, b = mei(V[10], V[11]), V[11]; muro(f, 201, a, b, 'muro_m16'); torre(f, 101, b, 'muro_t16')
    f = Folha(5); S = 1.3; e = .8
    for i in range(12):
        torre(f, 101 + i, VC[i], 'castelo_t%d' % i, S, e, {6: (207,), 11: (213,)}.get(i, ()))
        if i in (5, 11): continue
        a, b = VC[i], VC[(i + 1) % 12]
        if i == 2: ga, gb = np.float64((8000 + 158.4, a[1])), np.float64((8000 - 158.4, a[1])); muro(f, 203, a, ga, 'castelo_m2', S, e); muro(f, 204, gb, b, 'castelo_m2b', S, e)
        else: muro(f, 201 + i if i < 2 else 202 + i, a, b, 'castelo_m%d' % i, S, e)
    ys = VC[2][1]; g = f.camada(2, 113, 114); pe = 60 * F + 92 * e * F + 2; lg = 2 * (198 + 104) * e; h = 628 * e + 26
    grava('castelo_portao', f.tira(g, 8000 - lg / 2, ys + pe - h, lg, h, S), pe=pe)
    # portão da cidade, torre lisa e muro reto em tamanho real (folha 6)
    f = Folha(6); ys = V[3][1]; pe = 31 + 41 + 2; lg = 604; h = 640; grava('muro_portao', f.tira(f.camada(102, 103), 8000 - lg / 2, ys + pe - h, lg, h), pe=pe); torre(f, 101, V[3], 'muro_torre_lisa')
    from reino_muros_emenda import emenda
    x0 = 8198.; L = V[3][0] - x0; n = round((L - 156) / 80); p = (L - 156) / n; o, _ = base((x0, ys), (V[3][0], ys)); y = ys + o + 3; h = 424; q = f.tira(f.camada(201), x0, y - h, L, h); u = 78 + 1.5 * p; X = lambda v: int(round(v * 2))
    grava('muro_reta_p', q[:, ::-1][:, :X(u) + 2], dy=o + 3); grava('muro_reta', (lambda t: np.hstack([t, t[:, :2]]))(emenda(q, X(u), 6 * p * 2, 90)), dy=o + 3)
    json.dump(TP, open(J, 'w'), indent=0, sort_keys=True); json.dump(SAI, open('data/reino_muro.json', 'w'), indent=0)
