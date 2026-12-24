#!/usr/bin/env python3
"""Besouro de Âmbar: refaz o caminhar (8 quadros), a respiração e a queda nas 8 direções a partir do quadro parado,
como os caranguejos do jogo: pernas em dois trios que se alternam, o corpo sobe, desce e balança.
Também refaz a luz dos veios (metade do tamanho) para todas as folhas: assets/boss/emit_r0/r8/r16.png."""
import os, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; C = 192
S = cv2.imread(R + "assets/mon/besouro_r0.png", -1)
# pernas por direção: (contorno, quadril, pé, grupo). As da esquerda (SW, W, NW) são as da direita espelhadas.
P = {
0: [([(18,154),(18,138),(28,120),(36,104),(50,104),(51,120),(53,138),(46,140),(44,154)], (52,122), (32,147), 0),
    ([(36,180),(38,150),(46,138),(60,138),(73,146),(73,155),(61,156),(61,180)], (68,148), (48,170), 1)],
1: [([(16,148),(16,134),(30,116),(38,117),(42,124),(47,132),(44,148)], (44,124), (28,142), 1),
    ([(128,122),(131,112),(140,105),(154,105),(164,120),(174,134),(150,135),(146,122)], (134,116), (163,130), 1),
    ([(94,180),(96,148),(100,140),(116,138),(118,150),(116,166),(110,180)], (108,140), (106,174), 0),
    ([(116,142),(119,132),(128,124),(142,124),(152,148),(154,162),(140,160),(130,152),(130,142)], (122,134), (148,155), 1)],
2: [([(30,172),(32,158),(42,144),(48,139),(62,138),(71,141),(71,152),(58,152),(56,167),(36,172)], (67,143), (38,164), 0),
    ([(74,180),(74,148),(82,139),(84,137),(96,138),(97,152),(90,168),(80,180)], (89,140), (80,173), 1),
    ([(104,148),(106,138),(112,134),(126,135),(134,146),(146,160),(146,173),(128,173),(116,162),(116,152)], (111,142), (138,167), 0)],
3: [([(18,142),(18,130),(30,114),(42,112),(56,120),(58,128),(46,130),(44,142)], (54,122), (28,136), 1),
    ([(149,125),(151,118),(160,121),(166,136),(174,148),(173,155),(156,153),(150,144),(147,134)], (151,122), (168,148), 1),
    ([(36,166),(38,152),(48,134),(56,127),(72,130),(74,142),(64,144),(62,162)], (70,134), (45,158), 0),
    ([(74,168),(76,140),(82,133),(96,132),(98,146),(96,160),(104,170),(104,180),(80,180)], (89,134), (88,173), 1)],
4: [([(16,154),(16,146),(28,132),(26,122),(34,107),(47,106),(50,118),(56,122),(60,135),(50,137),(46,136),(44,154)], (57,127), (24,147), 1),
    ([(30,176),(36,158),(44,142),(50,134),(66,132),(72,140),(70,151),(62,152),(61,166),(50,180),(34,178)], (68,142), (45,172), 0)],
}
esp = lambda L, m, tr=None: [([(m - x, y) for x, y in p], (m - h[0], h[1]), (m - f[0], f[1]), g if tr is None else tr(g)) for p, h, f, g in L]
P[0] += esp(P[0], 191, lambda g: 1 - g); P[4] += esp(P[4], 191, lambda g: 1 - g)
P[5] = esp(P[3], 191.5); P[6] = esp(P[2], 194); P[7] = esp(P[1], 191.5)
yy, xx = np.mgrid[0:C, 0:C].astype(np.float32); suave = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
def recorta(r):
    base = S[r * C:r * C + C, 4 * C:5 * C].copy(); resto = base.copy(); L = []
    for p, h, f, g in P[r]:
        m = np.zeros((C, C), np.uint8); cv2.fillPoly(m, [np.int32(np.round(p))], 255)
        q = base.copy(); q[m == 0] = 0; resto[m > 0] = 0
        L.append((q, np.float32(h), np.float32(f), g))
    return resto, L
def passa(img, mx, my): return cv2.remap(img, np.round(mx).astype(np.float32), np.round(my).astype(np.float32), cv2.INTER_NEAREST, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
def perna(q, h, f, corpo, pe, joelho=0.):
    """o quadril acompanha o corpo, o pé vai para 'pe', o meio da perna sobe um pouco"""
    v = f - h; n = float(v @ v); dx = np.zeros((C, C), np.float32); dy = dx.copy()
    for _ in range(4):
        w = ((xx - dx - h[0]) * v[0] + (yy - dy - h[1]) * v[1]) / n; s = suave(w * 1.05)
        dx = corpo[0] * (1 - s) + pe[0] * s; dy = corpo[1] * (1 - s) + pe[1] * s - joelho * np.sin(np.pi * np.clip(w, 0, 1))
    return passa(q, xx - dx, yy - dy)
def corpo_(q, dx, dy, rola): return passa(q, xx - dx, yy - dy - np.round(rola * (xx - 96) / 45))
def junta(*c):
    o = np.zeros((C, C, 4), np.uint8)
    for i in c: o[i[..., 3] > 100] = i[i[..., 3] > 100]
    n, l, st, _ = cv2.connectedComponentsWithStats(np.uint8(o[..., 3] > 0), connectivity=8)      # tira pontinhos soltos
    for k in range(1, n):
        if st[k, 4] < 40: o[l == k] = 0
    return o
def escura(q):
    q = q.copy(); q[..., :3] = q[..., :3] * .55; return q
def ciclo(t, larg, alt):
    """pé: 58% do tempo no chão indo para trás, o resto no ar voltando"""
    t %= 1.
    if t < .58: return larg * (1 - 2 * t / .58), 0.
    u = (t - .58) / .42; return larg * (-1 + 2 * suave(np.float32(u))), alt * np.sin(np.pi * u)
def quadro(r, corpo, rola, pes, joelho=0.):
    resto, L = recorta(r); c = []; D = np.float32(corpo)
    lado = lambda x: np.float32([0, np.round(rola * (x - 96) / 45)])
    if r in (2, 6):                                            # de lado aparecem as pernas de trás, mais escuras
        for k, (q, h, f, g) in enumerate(L):
            o = np.float32([9 if r == 2 else -9, -9]); m = np.float32([[1, 0, o[0]], [0, 1, o[1]]])
            c.append(escura(perna(cv2.warpAffine(q, m, (C, C), flags=cv2.INTER_NEAREST), h + o, f + o, D, pes(k, 1 - g, f), joelho)))
    for k, (q, h, f, g) in enumerate(L): c.append(perna(q, h, f, D + lado(h[0]), pes(k, g, f), joelho))
    return junta(*c, corpo_(resto, corpo[0], corpo[1], rola))
def rumo(r): a = (r - 2) * np.pi / 4; return np.float32([np.cos(a), np.sin(a) * .66])
def anda(r, i, N=8):
    t = i / N; d = rumo(r)
    def pes(k, g, f):
        v, z = ciclo(t + .5 * g, 8.5, 9.); return d * v + np.float32([0, -z])
    s = np.sin(4 * np.pi * t); rola = 2.0 * np.sin(2 * np.pi * t) * (1 if r in (0, 1, 7, 3, 4, 5) else .6)
    return quadro(r, (np.round(d[0] * 1.2 * s), np.round(-1.6 + 1.6 * s)), rola, pes, 2.)
def respira(r, i): return quadro(r, (0, [0, -1, -2, -2][i]), 0, lambda k, g, f: np.float32([0, 0]))
def cai(r, i):
    """como os caranguejos: dá um tranco para cima, o corpo desaba e as pernas se abrem e se encolhem"""
    dy = [-6, 2, 9, 13, 14, 15][i]; ab = [2, 5, 11, 13, 10, 8][i]; ro = [2, -3, 2, -1, 0, 0][i]
    def pes(k, g, f):
        l = 1 if f[0] > 96 else -1; return np.float32([l * ab, -[1, 6 + 5 * g, 4 + 6 * (1 - g), 2 + 4 * g, 2, 1][i]])
    return quadro(r, (0, dy), ro, pes, [2, 5, 8, 9, 8, 7][i])
def folha(f, n):
    o = np.zeros((8 * C, n * C, 4), np.uint8)
    for r in range(8):
        for i in range(n): o[r * C:r * C + C, i * C:i * C + C] = f(r, i)
    return o
F8 = folha(anda, 8); F16 = folha(lambda r, i: respira(r, i) if i < 4 else cai(r, i - 4), 10)
def luz(f):
    """os veios e os olhos: núcleo claro e um halo macio, limitado à célula"""
    b, g, r, a = [f[..., k].astype(np.float32) for k in range(4)]
    m = np.clip((r - b - 62) / 60, 0, 1) * np.clip((r - 125) / 60, 0, 1) * (a > 100)
    h, w = m.shape; o = np.zeros((h // 2, w // 2, 4), np.uint8); c = C // 2
    for y in range(0, h, C):
        for x in range(0, w, C):
            k = cv2.resize(m[y:y + C, x:x + C], (c, c), interpolation=cv2.INTER_AREA)
            g1 = cv2.GaussianBlur(k, (0, 0), 1.3); g2 = cv2.GaussianBlur(k, (0, 0), 5.0)
            al = np.clip(k * .75 + g1 * .75 + g2 * 1.1, 0, 1); q = np.clip(k * 1.1 + g1 * .5, 0, 1)[..., None]
            cor = np.float32([34, 128, 255]) * (1 - q) + np.float32([150, 222, 255]) * q
            al *= np.clip(np.minimum.reduce([xx[:c, :c], yy[:c, :c], c - 1 - xx[:c, :c], c - 1 - yy[:c, :c]]) / 4, 0, 1)
            o[y // 2:y // 2 + c, x // 2:x // 2 + c] = np.dstack([cor, al * 255])
    return o
if __name__ == "__main__":
    for n, f in (("8", F8), ("16", F16)): cv2.imwrite(R + f"assets/mon/besouro_r{n}.png", f)
    for n, f in (("0", S), ("8", F8), ("16", F16)): cv2.imwrite(R + f"assets/boss/emit_r{n}.png", luz(f))
    p = R + "data/mon_sheets.json"; j = json.load(open(p)); a = j["besouro"]["anims"]
    a["Walk"] = {"row": 8, "n": 8, "fps": 9}; a["Idle"] = {"row": 16, "n": 8, "seq": [0, 0, 1, 2, 3, 3, 2, 1], "fps": 6}
    a["Stun"] = {"row": 16, "n": 6, "seq": [6, 7, 8, 9, 8, 7], "fps": 5}; a["Death"] = {"row": 16, "n": 6, "seq": [4, 5, 6, 7, 8, 9], "fps": 7}
    json.dump(j, open(p, "w"), separators=(",", ":"))
