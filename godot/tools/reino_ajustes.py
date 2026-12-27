"""Ajustes à mão na planta do reino, pedidos pelo Samuel (27/12): poste de luz e de bandeira nunca no meio da rua, só na beirada e com espaço entre eles; o quadro de missões ao lado da guilda.
Rodar UMA vez depois de reino_mapa.py (e antes de reino_tapa.py). Cada linha: peça, de (x, y), para (x, y) ou None para tirar. O chão sólido acompanha."""
import json, zlib, cv2, numpy as np
D = json.load(open('data/reino_cidade.json')); P = D['pecas']; b = open('data/reino_solido.bin', 'rb').read(); zl = 15 if b[:1] == b'x' else -15; raw = zlib.decompress(b, zl)
S = np.unpackbits(np.frombuffer(raw, np.uint8), bitorder='little').reshape(D['h'] // 4, -1).copy()
R = {'praca_poste': (12, 6), 'bandeira_rua': (26, 10), 'praca_quadro': (120, 14), 'praca_carroca': (88, 24), 'rua_lenha': (48, 12), 'bandeira_varal': (0, 0)}
M = []
for s in (-1, 1):                                    # avenida: luz e bandeira alternadas, sem uma tapar a outra; nada nos cruzamentos
    X, F = 8000 + s * 196, 8000 + s * 204
    M += [('praca_poste', X, 8560, X, 8850), ('bandeira_rua', F, 8780, F, 8560), ('praca_poste', X, 9000, None), ('bandeira_rua', F, 9220, None), ('praca_poste', X, 9440, X, 9365), ('bandeira_rua', F, 9660, F, 9670), ('praca_poste', X, 9880, X, 9955),
          ('bandeira_rua', F, 10100, None), ('praca_poste', X, 10320, X, 10445), ('bandeira_rua', F, 10540, 8000 + s * 290, 10435)]
M += [('praca_poste', 7570, 6480, 'beira'), ('praca_poste', 7610, 6330, 'beira'), ('praca_poste', 8390, 6330, 'beira'), ('praca_poste', 7300, 7560, 7545, 7450), ('bandeira_varal', 7560, 8130, 7660, 7425), ('bandeira_varal', 8420, 8110, 8345, 8835),
      ('praca_carroca', 7160, 7800, 6880, 8850), ('rua_lenha', 7069.83, 7719, 6757, 8838), ('praca_quadro', 7290, 8200, 7190, 7745)]
def mancha(x, y, r): n = np.zeros_like(S); cv2.ellipse(n, (round(x / 4), round((y - r[1] * .8) / 4)), (round(r[0] / 4), round(r[1] / 4)), 0, 0, 360, 1, -1); return cv2.dilate(n, np.ones((3, 5), np.uint8))
def acha(n, x, y): return next(p for p in P if p[0] == n and abs(p[1] - x) < 2 and abs(p[2] - y) < 2)
A = [(acha(*m[:3]), m) for m in M]; dr = None
for p, m in A:
    r = R[p[0]]
    if r[0]: S[cv2.dilate(mancha(p[1], p[2], r), np.ones((3, 3), np.uint8)) > 0] = 0
for p, m in A:
    if m[3] is None: P[:] = [q for q in P if q is not p]; continue
    if m[3] == 'beira':
        if dr is None: dr = np.load('/tmp/mz/dist.npz')['drua']       # distância à rua (drua de reino_mapa.py)
        x, y = p[1], p[2]; g = np.argwhere((dr[int(y - 260) // 4:int(y + 260) // 4, int(x - 260) // 4:int(x + 260) // 4] < -14) & (dr[int(y - 260) // 4:int(y + 260) // 4, int(x - 260) // 4:int(x + 260) // 4] > -20)) * 4 + [int(y - 260) // 4 * 4, int(x - 260) // 4 * 4]
        g = [q for q in g if not S[q[0] // 4 - 3:q[0] // 4 + 3, q[1] // 4 - 5:q[1] // 4 + 5].any()]; q = min(g, key=lambda q: np.hypot(q[0] - y, q[1] - x)); p[1], p[2] = int(q[1]), int(q[0]) + 4; print('beira', x, y, '->', p[1], p[2])
    else: p[1], p[2] = m[3], m[4]
    if R[p[0]][0]: S |= mancha(p[1], p[2], R[p[0]])
for t in D['toca']:
    if 'quadro de missões' in t[4]: t[0], t[1] = 7190, 7745 - 14 * .8
novo = [p for p, m in A if m[3] is not None and p[0] in ('praca_carroca', 'rua_lenha', 'praca_quadro')]; n0 = len(D['plantas'])
def longe(q):
    x, y = q[0] - 90112, q[1]; return all(abs(x - p[1]) > R[p[0]][0] + 8 or not p[2] - 34 < y < p[2] + 8 for p in novo)
D['plantas'] = [q for q in D['plantas'] if longe(q)]; print('plantas tiradas', n0 - len(D['plantas']))
json.dump(D, open('data/reino_cidade.json', 'w'), separators=(',', ':')); c = zlib.compressobj(9, zlib.DEFLATED, zl); q = np.packbits(S, axis=1, bitorder='little').tobytes(); assert len(q) == len(raw); open('data/reino_solido.bin', 'wb').write(c.compress(q) + c.flush())
