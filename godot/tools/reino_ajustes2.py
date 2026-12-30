"""Correção geral (30/12): peças da cidade que se tapavam. Rodar UMA vez, depois de reino_ajustes.py (e depois reino_tapa.py). O chão sólido acompanha."""
import json, zlib, cv2, numpy as np
D = json.load(open('data/reino_cidade.json')); P = D['pecas']; b = open('data/reino_solido.bin', 'rb').read(); zl = 15 if b[:1] == b'x' else -15; raw = zlib.decompress(b, zl)
S = np.unpackbits(np.frombuffer(raw, np.uint8), bitorder='little').reshape(D['h'] // 4, -1).copy()
R = {'praca_poste': (12, 6), 'praca_carroca': (88, 24), 'rua_lenha': (48, 12), 'rua_vaso': (22, 10), 'praca_barraca_peixe': (92, 26)}
def mancha(x, y, r): n = np.zeros_like(S); cv2.ellipse(n, (round(x / 4), round((y - r[1] * .8) / 4)), (round(r[0] / 4), round(r[1] / 4)), 0, 0, 360, 1, -1); return cv2.dilate(n, np.ones((3, 5), np.uint8))
M = [('rua_vaso', 8895, 9960, None), ('praca_poste', 7616, 6244, None), ('rua_lenha', 6757, 8838, 6722, 8838), ('praca_barraca_peixe', 13480, 6870, 13700, 6850), ('praca_carroca', 2980, 6900, 3180, 6850)]
for x, y, s in ((6439, 2176, -1), (7360, 2176, 1), (8756, 2212, -1), (9643, 2212, 1), (10319, 3317, -1), (3706, 3389, -1)): M.append(('rua_vaso', x, y, x + 52 * s, y + 6))
livre = lambda x, y, r: not S[int(y - r[1] * 1.8) // 4:int(y) // 4 + 2, int(x - r[0]) // 4:int(x + r[0]) // 4].any()
for m in M:
    p = next(p for p in P if p[0] == m[0] and abs(p[1] - m[1]) < 2 and abs(p[2] - m[2]) < 2); r = R[m[0]]
    if m[0] != 'rua_vaso' or m[3] is not None: S[cv2.dilate(mancha(p[1], p[2], r), np.ones((3, 3), np.uint8)) > 0] = 0
    if m[3] is None: P[:] = [q for q in P if q is not p]; print('fora', m); continue
    print(m, 'livre' if livre(m[3], m[4], r) else 'OCUPADO'); p[1], p[2] = m[3], m[4]; S |= mancha(p[1], p[2], r)
# árvores que tapavam a frente de uma casa: vão para o lugar livre mais perto, longe de qualquer fachada
import os
A = json.load(open('data/arvores.json')); F = []
for p in P:
    if p[4] == 'f':
        h, w = cv2.imread(f'assets/reino/{p[0]}.webp', -1).shape[:2]; e = D['esc'].get(p[0], .5); F.append((p[1], p[2], w * e))
ruas = cv2.cvtColor(cv2.imread('assets/reino/ruas.png'), cv2.COLOR_BGR2RGB); kr = D['w'] / ruas.shape[1]; print('ruas', ruas.shape, [int(c.max()) for c in ruas.transpose(2, 0, 1)])
for ax, ay in ((2848, 11517), (5002, 4354)):
    t = next(a for a in D['arvores'] if abs(a[1] - ax) < 2 and abs(a[2] - ay) < 2); j = A[t[0]]; w = j['w'] * t[3] / j['h']; S[cv2.dilate(mancha(ax, ay, (40, 17)), np.ones((3, 3), np.uint8)) > 0] = 0; best = None
    for x in range(ax - 700, ax + 701, 20):
        for y in range(ay - 400, ay + 401, 20):
            if not livre(x, y, (70, 40)) or ruas[int((y - 40) / kr):int((y + 20) / kr) + 1, int((x - 60) / kr):int((x + 60) / kr) + 1, :2].max() > 90: continue
            if any(abs(x - fx) < fw / 2 + w * .42 and -t[3] * .3 < y - fy < t[3] + 20 for fx, fy, fw in F): continue
            if any(o is not t and abs(o[1] - x) < 210 and abs(o[2] - y) < 120 for o in D['arvores']): continue
            d = np.hypot(x - ax, y - ay)
            if best is None or d < best[0]: best = (d, x, y)
    print('árvore', ax, ay, '->', best)
    if ax == 2848: best = (0, 3590, 11480)      # escolhido à mão: no lugar mais perto ela tapava o feno
    if best: t[1], t[2] = best[1], best[2]
    S |= mancha(t[1], t[2], (40, 17))
novo = [p for p in P if p[0] in R and any(m[3] is not None and p[1] == m[3] and p[2] == m[4] for m in M)]; n0 = len(D['plantas'])
D['plantas'] = [q for q in D['plantas'] if all(abs(q[0] - 90112 - p[1]) > R[p[0]][0] + 8 or not p[2] - 34 < q[1] < p[2] + 8 for p in novo)]; print('plantas tiradas', n0 - len(D['plantas']))
if os.environ.get('GRAVA'):
    json.dump(D, open('data/reino_cidade.json', 'w'), separators=(',', ':')); c = zlib.compressobj(9, zlib.DEFLATED, zl); q = np.packbits(S, axis=1, bitorder='little').tobytes(); assert len(q) == len(raw); open('data/reino_solido.bin', 'wb').write(c.compress(q) + c.flush())
