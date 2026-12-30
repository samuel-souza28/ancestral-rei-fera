# Passeios dos NPCs que andam (1.3.1): caminho livre pelas ruas (A*), como as rondas da guarda (tools/reino_rondas.py), mas sem regravar o mapa.
# A Rosa, o Seu Bento, a Bia e o Caio andam entre os lugares deles de dia; a Íris, a Brena e a Zaira saem da porta da loja depois de fechar.
# -> data/reino_passeios.json {nome: [[x, y], ...]}
import sys, json, heapq, cv2, numpy as np; sys.argv = ['x']; sys.path.insert(0, 'tools'); import reino_povo_lugares as L
S = L.S; dist = cv2.distanceTransform((S == 0).astype(np.uint8), cv2.DIST_L2, 5) * 4; K = 5; g = dist[::K, ::K]; rua = L.RUA[::K, ::K].astype(float)
C = 1 + np.clip((95 - g) / 24, 0, 6) + np.where(rua < 110, 6., 0.)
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
    assert b in de, (a, b)
    r = []; p = b
    while p is not None: r.append((p[1] * 20, p[0] * 20)); p = de[p]
    return r[::-1]
def passeio(P, folga=30):
    P = [min(((int(x + i * 20), int(y + j * 20)) for i in range(-9, 10) for j in range(-9, 10) if g[(y + j * 20) // 20, (x + i * 20) // 20] > folga + 14), key=lambda q: np.hypot(q[0] - x, q[1] - y)) for x, y in P]; r = []
    for a, b in zip(P, P[1:]): r += anda(a, b, folga)[:-1]
    r.append(P[-1]); q = np.float64(r)
    for _ in range(3): m = q.copy(); m[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4; ok = np.array([dist[int(y) // 4, int(x) // 4] > folga * .8 for x, y in m]); q[ok] = m[ok]
    keep = [0]
    for i in range(1, len(q) - 1):
        a, b, c_ = q[keep[-1]], q[i], q[i + 1]
        if abs((b - a)[0] * (c_ - a)[1] - (b - a)[1] * (c_ - a)[0]) / max(1, np.hypot(*(c_ - a))) > 5 or np.hypot(*(b - a)) > 400: keep.append(i)
    return [[round(float(x)), round(float(y))] for x, y in q[keep + [len(q) - 1]]]
J = L.J
R = dict(rosa=passeio([tuple(p) for p in J['rosa']['pontos'][:4]]), bento=passeio([tuple(p) for p in J['bento']['pontos'][:4]]),
         iris=passeio([(6640, 7760), (7200, 7880), (7700, 8000), (8000, 8300)]), zaira=passeio([(5160, 7700), (5700, 7860), (6300, 7880)]),
         brena=passeio([(10180, 7740), (9500, 7900), (8900, 8000)]),
         bia=passeio([tuple(p) for p in J['bia']['pontos'][:3]]), caio=passeio([tuple(p) for p in J['caio']['pontos'][:4]]))
# 1.3.3: as outras quatro crianças. A Lívia desce do bairro nobre até perto da praça e a Mila vem do leste
R.update(nico=passeio([(8540, 8120), (8260, 8200), (8100, 8040), (8480, 7960), (8720, 7820)]), teo=passeio([(7800, 8110), (7960, 8050), (8120, 8370), (7720, 8270), (7600, 7770)]),
         mila=passeio([(12460, 6860), (11400, 7700), (10400, 7860), (9320, 7980)]), livia=passeio([(8330, 6660), (7950, 7020), (8060, 7360), (8040, 7630)]))
velho = json.load(open('data/reino_passeios.json')); R = {k: velho.get(k, v) for k, v in R.items()}      # quem já passeava continua no mesmo caminho
print({k: (len(v), round(sum(np.hypot(a[0] - b[0], a[1] - b[1]) for a, b in zip(v, v[1:])))) for k, v in R.items()})
json.dump(R, open('data/reino_passeios.json', 'w'), separators=(',', ':'))
if len(sys.argv) > 1 or True:
    m = (cv2.merge([L.RU[..., 1], L.RU[..., 2], (S * 160).astype(np.uint8)]))[1700:2300, 1150:2700].copy()
    cores = dict(rosa=(60, 60, 255), bento=(255, 200, 0), iris=(255, 60, 60), zaira=(0, 160, 255), brena=(60, 255, 60), bia=(0, 255, 255), caio=(255, 0, 255), nico=(0, 0, 0), teo=(255, 255, 255), mila=(90, 90, 200), livia=(200, 90, 90))
    for k, v in R.items():
        p = np.int32([[x // 4 - 1150, y // 4 - 1700] for x, y in v]); cv2.polylines(m, [p], False, cores[k], 3)
    cv2.imwrite('/tmp/passeios.png', m)
