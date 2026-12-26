#!/usr/bin/env python3
"""Guias da muralha para o Gemini pintar.  uso: reino_guias.py <pasta>   (modelo em reino_3d.py)"""
from reino_3d import *
V = [(8000 + 7300 * np.cos((i + .5) * np.pi / 8), (6200 + 5000 * np.sin((i + .5) * np.pi / 8)) / F) for i in range(16)]; mei = lambda a, b, t=.5: tuple(np.float64(a) + (np.float64(b) - np.float64(a)) * t)
def rumo(de, para): d = np.float64(para) - np.float64(de); return float(np.degrees(np.arctan2(d[0], d[1])))
RET, DEI, QUA = (2160, 3840), (3840, 2160), (3072, 3072)
def norte(s):
    a, b = V[8], V[7]; m = meio_n; torre(s, a, portas=(0,)); X = a[0]; h = 105; Yf = m; muro(s, a, (X, Yf - 200)); muro(s, (X, Yf + 2), (X, Yf + 420 / F))
    s.marca = 1; caixa(s, (X, Yf - h), (1, 0), 2 * h - 8, 2 * h, 0, 520, ('topo', 'torre', 'lado')); caixa(s, (X, Yf - h), (1, 0), 2 * h + 2, 2 * h + 10, 0, 48, ('topo', 'base', 'lado')); caixa(s, (X, Yf - h + 3), (1, 0), 2 * h + 14, 2 * h + 14, 520, 562, ('piso', 'torre', 'lado')); caixa(s, (X, Yf - h + 3), (1, 0), 2 * h + 18, 2 * h + 18, 520, 531, ('faixa',) * 3)
    for j in range(8): caixa(s, (X - h + 13 + j * 27, Yf + 6), (1, 0), 12, 10, 496, 520, ('frente', 'frente', 'lado'))
    H2 = h + 7; cy = Yf - h + 3
    for g in (-1, 1): caixa(s, (X, cy + g * (H2 - 9)), (1, 0), 2 * H2, 18, 562, 580); caixa(s, (X + g * (H2 - 9), cy), (0, 1), 2 * H2, 18, 562, 580)
    for g in (-1, 1):
        for x in (-2, -1, 0, 1, 2): caixa(s, (X + x * (H2 - 21) / 2, cy + g * (H2 - 9)), (1, 0), 34 if abs(x) < 2 else 42, 18, 580, 604)
        for y in (-.5, .5): caixa(s, (X + g * (H2 - 9), cy + y * (H2 - 21)), (0, 1), 44, 18, 580, 604)
    pt = lambda x0: (lambda u, z, f: (X + x0 + u, Yf + f, z)); abertura(s, pt(0), 60, 100, 'porta', 12, ZW + 8); caixa(s, (X, Yf + 5), (1, 0), 80, 10, ZW - 4, ZW + 8, ('degrau',) * 3)
    for x in (-60, 60): abertura(s, pt(x), 13, 48, 'fresta', 6, 430)
meio_n = ((V[7][1] + V[8][1]) / 2 * F - 60 + 287) / F
def fim_norte(im, s): im[int((meio_n * F) * s.k + s.oy):] = RGB['fundo']
x = V[8][0]; guia('1-norte', 2.05, x - 130, x + 130, V[8][1] * F - 590, meio_n * F + 8, *RET, norte, fim_norte)
def diag(i):
    a, b = V[i], mei(V[i], V[i + 1])
    def f(s): muro(s, a, b); torre(s, a, portas=(rumo(a, V[i - 1]),) if i != 8 else (0,)); torre(s, b, portas=(rumo(b, a),))
    return f, a, b
for i, n, t in ((8, '2-diagonal-59', RET), (9, '3-diagonal-34', QUA)):
    f, a, b = diag(i); guia(n, 2.05, a[0] - 110, b[0] + 110, b[1] * F - 590, a[1] * F + 45, *t, f)
a, b = V[10], V[11]; c = mei(a, b, .5); xc = c[0] + 40
def corte4(im, s): im[:, :int(xc * s.k + s.ox)] = RGB['fundo']
guia('4-inclinada-16', 2.05, xc, b[0] + 110, b[1] * F - 590, mei(a, b, .53)[1] * F + 40, *DEI, lambda s: (muro(s, a, b), torre(s, b, portas=(rumo(b, a),))), corte4)
VC = [(8000 + 1235 * np.cos((i + .5) * np.pi / 6), (4190 + 425 * np.sin((i + .5) * np.pi / 6)) / F) for i in range(12)]
def castelo(s):
    e = .8; ys = VC[2][1]
    for i in range(12):
        a, b = VC[i], VC[(i + 1) % 12]
        if i == 2: muro(s, a, (8000 + 198 * e, ys), e); muro(s, (8000 - 198 * e, ys), b, e)
        else: muro(s, a, b, e)
        v = [w for w in (VC[i - 1], b) if w[1] > a[1] + 60]; torre(s, a, e, tuple(rumo(a, w) for w in v[:1]))
    for g in (-1, 1): torre(s, (8000 + g * 198 * e, ys + 60), e)
    s.marca = 2; q = (8000, ys + 20); caixa(s, q, (1, 0), 396 * e, 130 * e, 0, 320 * e, ('piso', 'frente', 'lado')); caixa(s, q, (1, 0), 396 * e, 140 * e, 312 * e, 325 * e, ('piso', 'faixa', 'faixa')); Yf = q[1] + 65 * e
    for g in (-1, 1):
        caixa(s, (q[0], q[1] + g * 57 * e), (1, 0), 396 * e, 18 * e, 325 * e, 362 * e)
        for j in (-1, 0, 1): caixa(s, (q[0] + j * 78 * e, q[1] + g * 57 * e), (1, 0), 44 * e, 18 * e, 362 * e, 388 * e)
    pt = lambda x0: (lambda u, z, f: (q[0] + x0 + u, Yf + f, z)); abertura(s, pt(0), 150 * e, 238 * e, 'fundo', 22 * e, 0)
    for g in (-1, 1): s.face([(8000 + g * 75 * e, Yf + 3, 0), (8000 + g * 36 * e, Yf + 30, 0), (8000 + g * 36 * e, Yf + 30, 168 * e), (8000 + g * 75 * e, Yf + 3, 168 * e)], 'porta', s.novo())
    abertura(s, lambda u, z, f: (8000 + u, Yf + 3.5, z), 146 * e, 73 * e, 'ferro', 0, 160 * e)
    for g in (-1, 1): abertura(s, pt(g * 95 * e), 13 * e, 46 * e, 'fresta', 6 * e, 245 * e)
def portao(s):
    ys = V[3][1]; muro(s, (8000 + 198, ys), V[3]); muro(s, (8000 - 330, ys), (8000 - 198, ys)); torre(s, V[3])
    for g in (-1, 1): torre(s, (8000 + g * 198, ys + 31 / F))
    q = (8000, ys + 20); caixa(s, q, (1, 0), 396, 130, 0, 320, ('piso', 'frente', 'lado')); caixa(s, q, (1, 0), 396, 140, 312, 325, ('piso', 'faixa', 'faixa')); Yf = q[1] + 65
    for g in (-1, 1):
        caixa(s, (q[0], q[1] + g * 57), (1, 0), 396, 18, 325, 362)
        for j in (-1, 0, 1): caixa(s, (q[0] + j * 78, q[1] + g * 57), (1, 0), 44, 18, 362, 388)
    pt = lambda x0: (lambda u, z, f: (q[0] + x0 + u, Yf + f, z)); abertura(s, pt(0), 150, 238, 'fundo', 22, 0)
    for g in (-1, 1): s.face([(8000 + g * 75, Yf + 3, 0), (8000 + g * 36, Yf + 30, 0), (8000 + g * 36, Yf + 30, 168), (8000 + g * 75, Yf + 3, 168)], 'porta', s.novo())
    abertura(s, lambda u, z, f: (8000 + u, Yf + 3.5, z), 146, 73, 'ferro', 0, 160)
    for g in (-1, 1): abertura(s, pt(g * 95), 13, 46, 'fresta', 6, 245)
guia('6-portao', 2.05, 8000 - 335, V[3][0] + 110, V[3][1] * F - 590, V[3][1] * F + 85, *DEI, portao)
guia('5-castelo', 2.05, 8000 - 1300, 8000 + 1300, 4190 - 425 - 470, 4190 + 425 + 70, *DEI, castelo)
json.dump(INFO, open('tools/reino_nobre/guias.json', 'w'), indent=0)
