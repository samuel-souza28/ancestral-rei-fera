# Rondas da guarda: caminho livre pelas ruas entre pontos marcados (A*), longe de poste, muro, porta e dos lugares dos cidadãos. Também acha o lugar do treino e põe os suportes de armas do quartel.
# -> data/reino_rondas.json {ronda: {nome: [[x, y], ...]}, treino: [[x, y], [x, y]]}; suportes em data/reino_cidade.json e no chão sólido (data/reino_solido.bin). Rodar depois de reino_povo_lugares.py.
import sys, json, zlib, heapq, cv2, numpy as np; sys.argv = ['x']; sys.path.insert(0, 'tools'); import reino_povo_lugares as L
D = L.D; W, H = L.W, L.H; ARMAS = [('sold_lancas', 8905, 9975), ('sold_machados', 9040, 9990)]
D['pecas'] = [p for p in D['pecas'] if not p[0].startswith('sold_')]
S = L.S.copy()
for n, x, y in ARMAS: cv2.ellipse(S, (x // 4, (y - 8) // 4), (17, 5), 0, 0, 360, 1, -1); D['pecas'].append([n, x, y, 0, 'o', 0])
json.dump(D, open('data/reino_cidade.json', 'w'), separators=(',', ':')); c = zlib.compressobj(9, zlib.DEFLATED, 15 if open('data/reino_solido.bin', 'rb').read(1) == b'x' else -15); q = np.packbits(S.astype(np.uint8), axis=1, bitorder='little').tobytes(); open('data/reino_solido.bin', 'wb').write(c.compress(q) + c.flush())
dist = cv2.distanceTransform((S == 0).astype(np.uint8), cv2.DIST_L2, 5) * 4; K = 5; g = dist[::K, ::K]; rua = L.RUA[::K, ::K].astype(float); C = 1 + np.clip((95 - g) / 24, 0, 6) + np.where(rua < 110, 6., 0.)
yy, xx = np.mgrid[:g.shape[0], :g.shape[1]]
for n, v in L.J.items():
    if n in L.TROPA and n in ('bras', 'tadeu', 'ivana', 'vito'): continue
    for x, y in v['pontos']: C += 5 * np.exp(-(((xx * 20 - x) / 48.) ** 2 + ((yy * 20 - y) / 34.) ** 2))
def anda(a, b, folga):
    a = (a[1] // 20, a[0] // 20); b = (b[1] // 20, b[0] // 20); f = [(0, a)]; de = {a: None}; c = {a: 0.}
    while f:
        _, p = heapq.heappop(f)
        if p == b: break
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            q = (p[0] + dy, p[1] + dx)
            if not (0 <= q[0] < g.shape[0] and 0 <= q[1] < g.shape[1]) or g[q] < folga: continue
            z = c[p] + C[q] * (1.414 if dx and dy else 1)
            if z < c.get(q, 1e18): c[q] = z; de[q] = p; heapq.heappush(f, (z + np.hypot(q[0] - b[0], q[1] - b[1]), q))
    r = []; p = b
    while p is not None: r.append((p[1] * 20, p[0] * 20)); p = de[p]
    return r[::-1]
def ronda(P, folga=30):
    P = [min(((int(x + i * 20), int(y + j * 20)) for i in range(-9, 10) for j in range(-9, 10) if g[(y + j * 20) // 20, (x + i * 20) // 20] > folga + 14), key=lambda q: np.hypot(q[0] - x, q[1] - y)) for x, y in P]; r = []
    for a, b in zip(P, P[1:]): r += anda(a, b, folga)[:-1]
    r.append(P[-1]); q = np.float64(r)
    for _ in range(3): m = q.copy(); m[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4; ok = np.array([dist[int(y) // 4, int(x) // 4] > folga * .8 for x, y in m]); q[ok] = m[ok]
    keep = [0]                                      # só os pontos em que o rumo muda
    for i in range(1, len(q) - 1):
        a, b, c_ = q[keep[-1]], q[i], q[i + 1]
        if abs((b - a)[0] * (c_ - a)[1] - (b - a)[1] * (c_ - a)[0]) / max(1, np.hypot(*(c_ - a))) > 5 or np.hypot(*(b - a)) > 400: keep.append(i)
    return [[round(float(x)), round(float(y))] for x, y in q[keep + [len(q) - 1]]]
R = dict(ivana=ronda([(6300, 2450), (9700, 2450), (9600, 3700)]), tadeu=ronda([(6900, 7880), (5200, 7900), (3300, 7200)]), bras=ronda([(8000, 8560), (9900, 7950), (12200, 7500)]), vito=ronda([(7930, 8760), (7930, 10480)]), cavalo=ronda([(8090, 10700), (8090, 8700), (8600, 7900), (8120, 7150), (8120, 6700)], 44))
G = [(x, y) for y in range(10080, 10320, 20) for x in range(8620, 9200, 20) if dist[y // 4, x // 4] > 60 and dist[y // 4, (x + 104) // 4] > 60]; G.sort(key=lambda p: np.hypot(p[0] - 8860, p[1] - 10110)); T = [list(G[0]), [G[0][0] + 104, G[0][1]]]
print({k: (len(v), round(sum(np.hypot(a[0] - b[0], a[1] - b[1]) for a, b in zip(v, v[1:])))) for k, v in R.items()}, T); json.dump(dict(ronda=R, treino=T), open('data/reino_rondas.json', 'w'), separators=(',', ':'))
m = cv2.merge([L.RU[..., 1], L.RU[..., 2], (S * 160).astype(np.uint8)])[::2, ::2].copy()
for k, v in R.items(): cv2.polylines(m, [np.int32(np.float32(v) / 8)], False, dict(ivana=(255, 255, 0), tadeu=(0, 255, 255), bras=(255, 0, 255), vito=(255, 255, 255), cavalo=(0, 140, 255))[k], 6)
for x, y in T: cv2.circle(m, (x // 8, y // 8), 9, (0, 255, 0), -1)
cv2.imwrite('/tmp/mz/rondas.png', m)
