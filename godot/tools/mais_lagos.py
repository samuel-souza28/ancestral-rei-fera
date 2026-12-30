"""Mais lagoas no 1o andar (pedido do Samuel, 30/12): salas sem trilho ganham uma. Rodar UMA vez depois de gerar_gruta.py; depois arte_gruta_lagos.py 1 e mapa_gruta.py.
Tira do chão as peças que ficariam na água e confere que toda sala continua alcançável."""
import json, gzip, os, cv2, numpy as np
from scipy.ndimage import gaussian_filter1d
D = json.load(open('data/gruta_1.json')); W, H = D['w'], D['h']; raw = np.frombuffer(gzip.decompress(open('data/gruta_1.bin', 'rb').read()), np.uint8); fl = (D['sw'] + 7) // 8
S = np.unpackbits(raw[:fl * D['sh']], bitorder='little').reshape(D['sh'], fl * 8)[:, :D['sw']]; F = (S == 0).astype(np.uint8); dM = cv2.distanceTransform(F, cv2.DIST_L2, 5) * 4; S0 = D['salas']
def agua(ls):
    m = np.zeros_like(F); [cv2.fillPoly(m, [np.int32(np.float32(l).reshape(-1, 2) / 4)], 1) for l in ls]; return m
def passa(ls):
    m = F & (cv2.dilate(agua(ls), np.ones((5, 5), np.uint8)) == 0); _, lb = cv2.connectedComponents(cv2.erode(m, np.ones((7, 11), np.uint8))); vs = []
    for _, x, y, *_r in S0: j, i = int(x / 4), int(y / 4); s = lb[max(0, i - 70):i + 70, max(0, j - 90):j + 90]; vs.append(set(np.unique(s[s > 0]).tolist()))
    return bool(set.intersection(*vs))
print('antes', passa(D['lagoas'])); r = np.random.default_rng(3012); L = [np.float32(l).reshape(-1, 2) for l in D['lagoas']]; PC = D['pecas']; n0 = len(PC); GR = ('ambarG', 'ambarM', 'rocha', 'estal', 'escora', 'tocha')
BOLSOS = {'bolso1': (9720, 3230, 300, 210), 'bolso2': (8760, 4600, 300, 200), 'bolso3': (3540, 4560, 300, 210), 'bolso4': (500, 6190, 290, 200)}      # becos sem saída, sem trilho
for i in (0, 7, 14, 3, 28, *BOLSOS):
    x, y, rx, ry = S0[i][1:5] if i in range(len(S0)) else BOLSOS[i]; best = None
    for k_ in range(400):
        e = r.uniform(.8, 1.0) if k_ < 250 else r.uniform(.6, .85); ax, ay = rx * .50 * e, ry * .46 * e; f = r.uniform(0, 6.28, 3); a = np.linspace(0, 2 * np.pi, 72, endpoint=False); k = 1 + .10 * np.sin(2 * a + f[0]) + .07 * np.sin(3 * a + f[1]) + .04 * np.sin(5 * a + f[2])
        c = np.float64([x + r.uniform(-.30, .30) * rx, y + r.uniform(-.25, .25) * ry]); l = np.stack([c[0] + np.cos(a) * ax * k, c[1] + np.sin(a) * ay * k], 1)
        for q in (0, 1): l[:, q] = gaussian_filter1d(l[:, q], 1.6, mode='wrap')
        if min(dM[int(q[1] / 4), int(q[0] / 4)] for q in l) < (84 if i in range(len(S0)) else 66): continue
        g = np.float32((l - c) * [1.16, 1.24] + c); fora = [p for p in PC if cv2.pointPolygonTest(g, (float(p[1]), float(p[2])), False) >= 0]; nota = ax * ay / 1000 - 9 * sum(str(p[0]).startswith(GR) for p in fora) - 1.5 * len(fora)
        if best is None or nota > best[0]: best = (nota, l, fora)
    if best is None: print('sala', i, 'sem lugar'); continue
    if not passa([q.ravel() for q in L] + [best[1].ravel()]): print('sala', i, 'fecharia o caminho'); continue
    L.append(best[1]); PC = [p for p in PC if not any(p is q for q in best[2])]; print('sala', i, 'lagoa', np.ptp(best[1], axis=0).round(), 'tirou', [p[0] for p in best[2]])
D['lagoas'] = [np.round(l, 1).ravel().tolist() for l in L]; D['pecas'] = PC; print('peças', n0, '->', len(PC), 'lagoas', len(L), 'passa', passa(D['lagoas']))
if os.environ.get('GRAVA'):
    json.dump(D, open('data/gruta_1.json', 'w'), separators=(',', ':')); m = np.zeros((H, W), np.uint8); [cv2.fillPoly(m, [np.int32(l)], 255) for l in L[4:]]
    for x, y in D['blocos']:                       # terra, musgo e pedrinhas pintadas no chão não boiam
        q = m[y:y + 512, x:x + 512]
        if q.any(): f = f'assets/cavernas/a1/b_{x}_{y}.webp'; b = cv2.imread(f, -1); b[..., 3] = (b[..., 3] * (1 - cv2.GaussianBlur(q, (0, 0), 1.2) / 255.)).astype(np.uint8); cv2.imwrite(f, b, [cv2.IMWRITE_WEBP_QUALITY, 92])
