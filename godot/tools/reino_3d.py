#!/usr/bin/env python3
"""Modelo 3D da cidade em formas chapadas (câmera F = 0,42: chão achatado, altura inteira). Usado por reino_guias.py (muralha) e reino_predios.py.
Guias da muralha em desenho (formas chapadas e contorno, sem sprite), tirados de um modelo 3D com as medidas do jogo; o Gemini faz a arte.
uso: reino_guias.py <pasta>   encaixe em tools/reino_nobre/guias.json: px por px de mundo e origem (coordenadas da cidade)
mundo: X para a direita, Y no chão para quem olha, Z para cima; na tela y = Y * F - Z"""
import cv2, json, os, sys, numpy as np
D = sys.argv[1] if len(sys.argv) > 1 else '/tmp/guias'; os.makedirs(D, exist_ok=True); F = .42; INFO = {}; SS = 2
COR = dict(topo='#ddd5c0', frente='#b0a68f', lado='#918872', torre='#b8ae97', piso='#cfa869', porta='#7a4a28', arco='#e6dfcd', fresta='#1c1a18', base='#8d8f7f', faixa='#efe8d6', fundo='#ff00ff', ferro='#4a4c52', degrau='#f3ecd8')
RGB = {k: np.float32([int(v[i:i + 2], 16) for i in (5, 3, 1)]) for k, v in COR.items()}
class Cena:
    def __init__(s, k, ox, oy, W, H):
        s.k, s.ox, s.oy = k * SS, ox * SS, oy * SS; s.W, s.H = W * SS, H * SS; s.z = np.full((s.H, s.W), -1e9, np.float32); s.c = np.empty((s.H, s.W, 3), np.uint8); s.c[:] = RGB['fundo']; s.id = np.zeros((s.H, s.W), np.int32); s.t = np.zeros((s.H, s.W), np.uint8); s.n = 0; s.marca = 0; s.nt = 100; s.nm = 200
    def novo(s): s.n += 1; return s.n
    def face(s, P, cor, i, luz=1.):
        """polígono convexo plano no mundo"""
        P = np.float64(P); q = np.c_[P[:, 0] * s.k + s.ox, (P[:, 1] * F - P[:, 2]) * s.k + s.oy]; prof = P[:, 1] + P[:, 2] * .9
        A = np.c_[q, np.ones(len(q))]
        if abs(cv2.contourArea(np.float32(q))) < .5: return
        co = np.linalg.lstsq(A, prof, rcond=None)[0]; x0, y0 = np.maximum(np.floor(q.min(0)).astype(int), 0); x1, y1 = np.minimum(np.ceil(q.max(0)).astype(int) + 1, (s.W, s.H))
        if x1 <= x0 or y1 <= y0: return
        m = np.zeros((y1 - y0, x1 - x0), np.uint8); cv2.fillConvexPoly(m, np.int32(np.round((q - (x0, y0)) * 16)), 1, cv2.LINE_8, 4); yy, xx = np.mgrid[y0:y1, x0:x1]
        z = (co[0] * xx + co[1] * yy + co[2]).astype(np.float32); t = s.z[y0:y1, x0:x1]; v = (m > 0) & (z > t); t[v] = z[v]; s.c[y0:y1, x0:x1][v] = np.clip(RGB[cor] * luz, 0, 255); s.id[y0:y1, x0:x1][v] = i; s.t[y0:y1, x0:x1][v] = s.marca
    def imagem(s, corta=None):
        d = s.id; b = np.zeros(d.shape, np.uint8); b[:, 1:] |= d[:, 1:] != d[:, :-1]; b[1:] |= d[1:] != d[:-1]; e = max(3, int(round(1.5 * s.k))); b = cv2.dilate(b, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (e, e))); im = s.c.copy(); im[b > 0] = (30, 26, 24)
        if corta: corta(im, s)
        return cv2.resize(im, (s.W // SS, s.H // SS), interpolation=cv2.INTER_AREA)
def luz(n): return .80 + .20 * max(0, n[1]) + (.06 if n[0] < 0 else -.06) * abs(n[0])
def caixa(s, c, u, comp, larg, z0, z1, cores=('topo', 'frente', 'lado')):
    """bloco: c centro no chão, u direção do comprimento (unitária)"""
    u = np.float64(u); v = np.float64((-u[1], u[0])); c = np.float64(c); p = lambda a, b, z: (*(c + u * a * comp / 2 + v * b * larg / 2), z)
    s.face([p(-1, -1, z1), p(1, -1, z1), p(1, 1, z1), p(-1, 1, z1)], cores[0], s.novo())
    for n, a, b in ((v, (-1, 1), (1, 1)), (-v, (-1, -1), (1, -1)), (u, (1, -1), (1, 1)), (-u, (-1, -1), (-1, 1))):
        if n[1] > .001: s.face([p(*a, z0), p(*b, z0), p(*b, z1), p(*a, z1)], cores[1] if abs(n @ v) > .5 else cores[2], s.novo(), luz(n))
def cilindro(s, c, r0, r1, z0, z1, cor, tampa=None, a0=0, a1=360, dentro=False, seg=96, i=None):
    i = i or s.novo(); A = np.radians(np.linspace(a0, a1, max(3, int(seg * (a1 - a0) / 360)) + 1)); g = -1 if dentro else 1
    for a, b in zip(A[:-1], A[1:]):
        m = (a + b) / 2; n = (np.sin(m) * g, np.cos(m) * g)
        if n[1] <= 0: continue
        f = lambda t, r, z: (c[0] + np.sin(t) * r, c[1] + np.cos(t) * r, z); s.face([f(a, r0, z0), f(b, r0, z0), f(b, r1, z1), f(a, r1, z1)], cor, i, luz(n))
    if tampa: s.face([(c[0] + np.sin(a) * r1, c[1] + np.cos(a) * r1, z1) for a in A], tampa, s.novo())
def setor(s, c, r0, r1, a0, a1, z0, z1, cores=('topo', 'frente', 'lado')):
    """bloco curvo (ameia ou degrau da torre redonda)"""
    A = np.radians(np.linspace(a0, a1, 7)); f = lambda t, r, z: (c[0] + np.sin(t) * r, c[1] + np.cos(t) * r, z); i = s.novo()
    for a, b in zip(A[:-1], A[1:]): s.face([f(a, r0, z1), f(b, r0, z1), f(b, r1, z1), f(a, r1, z1)], cores[0], i)
    cilindro(s, c, r1, r1, z0, z1, cores[1], None, a0, a1, seg=140); cilindro(s, c, r0, r0, z0, z1, cores[1], None, a0, a1, True, seg=140)
    for t, g in ((A[0], -1), (A[-1], 1)):
        n = (np.cos(t) * g, -np.sin(t) * g)
        if n[1] > 0: s.face([f(t, r0, z0), f(t, r1, z0), f(t, r1, z1), f(t, r0, z1)], cores[2], s.novo(), luz(n))
def abertura(s, pt, larg, alt, cor, moldura=0, z=0):
    """porta ou janela em arco; pt(u, z, fora) dá o ponto na parede"""
    def forma(l, a, cc, fora):
        i = 0 if cc == 'fundo' else s.novo(); U = np.linspace(-l / 2, l / 2, 25); h = lambda u: z + a - l / 2 + np.sqrt(max(0, l * l / 4 - u * u))
        for a_, b_ in zip(U[:-1], U[1:]): s.face([pt(a_, z, fora), pt(b_, z, fora), pt(b_, h(b_), fora), pt(a_, h(a_), fora)], cc, i)
    if moldura: forma(larg + 2 * moldura, alt + moldura, 'arco', 1.5)
    forma(larg, alt, cor, 2.5)
ZW = 285                                                       # altura do passeio
def torre(s, c, e=1., portas=(), frestas=True):
    """torre redonda; portas: ângulos (0 = de frente, positivo = direita) por onde o passeio sai"""
    s.nt += 1; s.marca = s.nt; c = np.float64(c); Z = lambda *v: [k * e for k in v]; R = 82 * e; pt = lambda g, r=R: (lambda u, z, f: (c[0] + np.sin(np.radians(g) + u / r) * (r + f), c[1] + np.cos(np.radians(g) + u / r) * (r + f), z))
    cilindro(s, c, 92 * e, 90 * e, 0, 48 * e, 'base', 'topo'); cilindro(s, c, R, R, 0, 452 * e, 'torre'); cilindro(s, c, 88 * e, 88 * e, *Z(262, 278), 'faixa', 'faixa')
    for g in range(-90, 91, 18): setor(s, c, R, 97 * e, g - 4, g + 4, *Z(424, 452), ('frente', 'frente', 'lado'))
    cilindro(s, c, 98 * e, 98 * e, *Z(452, 503), 'torre'); cilindro(s, c, 98 * e, 98 * e, *Z(452, 462), 'faixa'); s.face([(c[0] + np.sin(a) * 82 * e, c[1] + np.cos(a) * 82 * e, 482 * e) for a in np.linspace(0, 2 * np.pi, 97)[:-1]], 'piso', s.novo())
    cilindro(s, c, 82 * e, 82 * e, *Z(482, 503), 'lado', dentro=True); i = s.novo()
    for a, b in zip(*(lambda A: (A[:-1], A[1:]))(np.linspace(0, 2 * np.pi, 97))): f = lambda t, r: (c[0] + np.sin(t) * r, c[1] + np.cos(t) * r, 503 * e); s.face([f(a, 82 * e), f(b, 82 * e), f(b, 98 * e), f(a, 98 * e)], 'topo', i)
    for g in range(0, 360, 36): setor(s, c, 82 * e, 98 * e, g - 10.5, g + 10.5, *Z(503, 537))
    for g in portas: abertura(s, pt(g), 58 * e, 100 * e, 'porta', 12 * e, (ZW + 8) * e); setor(s, c, R, 92 * e, g - 44, g + 44, *Z(ZW - 4, ZW + 8), ('degrau', 'degrau', 'lado'))
    if frestas:
        for g, z in ((0, 160), (-42, 75), (42, 75)): abertura(s, pt(g), 13 * e, 48 * e, 'fresta', 6 * e, z * e)
        if not portas: abertura(s, pt(0), 34 * e, 62 * e, 'fresta', 8 * e, 335 * e)
T = 112                                                        # espessura do muro no chão
def muro(s, a, b, e=1., per=80):
    s.nm += 1; s.marca = s.nm; a, b = np.float64(a), np.float64(b); L = np.linalg.norm(b - a); u = (b - a) / L; v = np.float64((-u[1], u[0])); c = (a + b) / 2; t = T * e
    if v[1] < 0 or (abs(v[1]) < 1e-6 and v[0] < 0): v = -v
    caixa(s, c, u, L, t, 0, ZW * e, ('piso', 'frente', 'lado')); caixa(s, c, u, L, t + 8 * e, 0, 48 * e, ('topo', 'base', 'base')); caixa(s, c, u, L, t + 12 * e, (ZW - 8) * e, (ZW + 5) * e, ('faixa',) * 3); caixa(s, c, u, L, t - 34 * e, ZW * e, (ZW + 6) * e, ('piso',) * 3)
    f0 = 78 * e; n = max(1, round((L - 2 * f0) / per / e)); p = (L - 2 * f0) / n        # a primeira ameia encosta na torre
    for g in (-1, 1): 
        o = c + v * g * (t / 2 - 8 * e); caixa(s, o, u, L, 17 * e, ZW * e, 325 * e)
        for k in range(n + 1): caixa(s, a + v * g * (t / 2 - 8 * e) + u * (f0 + p * k), u, 44 * e, 23 * e, 325 * e, 353 * e)
    k = round(L / 32 / e)
    for j in range(k if v[1] > .15 else 0): caixa(s, a + u * L * (j + .5) / k + v * (t / 2 + 4 * e), u, 12 * e, 10 * e, 255 * e, 277 * e, ('frente', 'frente', 'lado'))
    m = max(1, round(L / 230 / e))
    if v[1] > .15:
        for j in range(m): q = a + u * L * (j + .5) / m + v * t / 2; w = u if u[0] > 0 else -u; abertura(s, lambda x, z, f: (*(q + w * x + v * f), z), 13 * e, 50 * e, 'fresta', 6 * e, 150 * e)
def guia(n, k, x0, x1, y0, y1, W, H, faz, corta=None):
    k = min(k, W * .95 / (x1 - x0), H * .95 / (y1 - y0)); ox = (W - k * (x1 - x0)) / 2 - k * x0; oy = (H - k * (y1 - y0)) / 2 - k * y0; s = Cena(k, ox, oy, W, H); faz(s); im = s.imagem(corta)
    cv2.imwrite('%s/guia-%s.png' % (D, n), im); cv2.imwrite('/tmp/marca_%s.png' % n[0], s.t[::SS, ::SS]); INFO[n] = [round(float(v), 4) for v in (k, ox, oy)] + [W, H]; mg = np.abs(im.astype(int) - (255, 0, 255)).sum(2) > 60; b = mg[0].any() or mg[-1].any() or mg[:, 0].any() or mg[:, -1].any(); print(n, '%.2f px por px de mundo' % k, W, H, 'ENCOSTA NA BORDA' if b else '')
