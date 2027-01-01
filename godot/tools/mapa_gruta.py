"""Planta do 1o andar das cavernas para o mapa do medalhão (item Mapa das Galerias): os blocos de rocha do jogo, reduzidos -> assets/hud/mapas/gruta1.webp e gruta1_p.webp"""
import cv2, json, gzip, os, sys, numpy as np
i = sys.argv[1] if len(sys.argv) > 1 else '1'; d = json.load(open(f'data/gruta_{i}.json')); K = 4; W, H = d['w'] // K, d['h'] // K
raw = np.frombuffer(gzip.decompress(open(f'data/gruta_{i}.bin', 'rb').read()), np.uint8); fila = (d['sw'] + 7) // 8; S = np.unpackbits(raw[:fila * d['sh']], bitorder='little').reshape(d['sh'], fila * 8)[:, :d['sw']]
ch = cv2.imread(f'assets/cavernas/a{i}_chao.webp')[..., :3]; e = max(1, round(ch.shape[0] / K)); ch = cv2.resize(ch, (e * ch.shape[1] // ch.shape[0], e), interpolation=cv2.INTER_AREA); M = np.tile(ch, (H // ch.shape[0] + 1, W // ch.shape[1] + 1, 1))[:H, :W].astype(np.float32)
for x, y in d['blocos']:
    b = cv2.imread(f'assets/cavernas/a{i}/b_{x}_{y}.webp', -1); n = b.shape[0]; b = cv2.resize(b, (512 // K, 512 // K), interpolation=cv2.INTER_AREA).astype(np.float32); X, Y = x // K, y // K; q = M[Y:Y + 512 // K, X:X + 512 // K]; b = b[:q.shape[0], :q.shape[1]]
    a = b[..., 3:] / 255 if b.shape[2] == 4 else 1; q[:] = q * (1 - a) + b[..., :3] * a
s = cv2.resize(S, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32); tem = np.zeros((H, W), np.uint8)
for x, y in d['blocos']: tem[y // K:(y + 512) // K, x // K:(x + 512) // K] = 1
for x, y in d.get('liso', []): tem[y // K:(y + 512) // K, x // K:(x + 512) // K] = 1
M[tem == 0] = (8, 5, 5)
if 'mirante' in d:                                   # o mirante do 4o andar: o Reino ao longe, a rocha da arte e os cantos
    mx, my = d['mirante']; A = json.load(open('data/acampamento.json'))['pecas']; J = json.load(open('data/mirante_cantos.json'))
    def cola(f, x, y, e, cl=1.):
        g = cv2.imread('assets/pequebite/%s.webp' % f, -1); g = g if g.shape[2] == 4 else np.dstack([g, np.full(g.shape[:2], 255, np.uint8)]); g = g.astype(np.float32); pr = g[..., :3].max(2) < 9; g[..., :3] = np.minimum(g[..., :3] * cl, 255); g[pr, :3] = (8, 5, 5); g[..., :3] *= g[..., 3:] / 255; g = cv2.resize(g, None, fx=e / K, fy=e / K, interpolation=cv2.INTER_AREA); X, Y = int(x / K), int(y / K); y0 = max(0, -Y); g = g[y0:]; Y = max(0, Y); q = M[Y:Y + g.shape[0], X:X + g.shape[1]]; g = g[:q.shape[0], :q.shape[1]]; q[:] = (g[..., :3] + q * (1 - g[..., 3:] / 255)).clip(0, 255).astype(M.dtype)
    M[:int(my / K), int((mx - 920) / K):int((mx + 920) / K)] = (8, 5, 5); r = A['reino']; cola('reino', mx - r[3] * r[5] / 2, my + 32 - 58 - r[4] * r[5], r[5]); r = A['fenda']; cola('fenda', mx - r[3] * r[5] / 2, my + 32 - 606, r[5], 1.25); [cola('canto_' + n, J[n][0], J[n][1], 1., 1.7) for n in J]; M[:int(190 / K), int((mx - 1300) / K):int((mx + 1300) / K)] = (8, 5, 5)
for l in d['lagoas']:
    p = (np.float32(l).reshape(-1, 2) / K).astype(np.int32); cv2.fillPoly(M, [p], (150, 120, 52), cv2.LINE_AA); cv2.polylines(M, [p], True, (205, 185, 110), 3, cv2.LINE_AA)
for r in d.get('rios', []):                          # riachos
    q = np.float32(r['p']).reshape(-1, 2) / K; cv2.polylines(M, [np.int32(q)], False, (165, 135, 62), int(2 * np.mean(r['l']) / K), cv2.LINE_AA)
for p in d['pecas']:                                 # cristais de âmbar acendem o caminho
    if str(p[0]).startswith(('ambar', 'veio', 'crist')): cv2.circle(M, (int(p[1] / K), int(p[2] / K) - 6), 9, ((255, 214, 150) if i == '5' else (40, 160, 255)), -1, cv2.LINE_AA)
for p in d['pecas']:                                 # colunas do salão
    if str(p[0]).startswith('coluna'): c = (int(p[1] / K), int(p[2] / K) - 8); cv2.ellipse(M, (c[0] + 3, c[1] + 5), (19, 13), 0, 0, 360, (26, 22, 22), -1, cv2.LINE_AA); cv2.ellipse(M, c, (17, 12), 0, 0, 360, (112, 102, 98), -1, cv2.LINE_AA); cv2.ellipse(M, c, (17, 12), 0, 0, 360, (58, 50, 48), 2, cv2.LINE_AA); cv2.ellipse(M, (c[0] - 2, c[1] - 3), (9, 5), 0, 0, 360, (146, 136, 130), -1, cv2.LINE_AA)
if 'campo' in d:                                     # a fogueira do acampamento
    c = (int(d['campo'][0] / K), int(d['campo'][1] / K) + 16); q = M[c[1] - 150:c[1] + 150, c[0] - 200:c[0] + 200]; yy, xx = np.mgrid[-150:150, -200:200]; w = np.exp(-((xx / 92.) ** 2 + (yy / 66.) ** 2))[..., None] * .62; q[:] = (q * (1 - w) + np.float32([70, 150, 235]) * w).astype(M.dtype)
    for e, cor in ((13, (30, 90, 235)), (8, (60, 175, 255)), (4, (190, 240, 255))): cv2.circle(M, c, e, cor, -1, cv2.LINE_AA)
M = (M * 1.25 + 6).clip(0, 255).astype(np.uint8)
cv2.imwrite(f'assets/hud/mapas/gruta{i}.webp', M, [cv2.IMWRITE_WEBP_QUALITY, 86]); cv2.imwrite(f'assets/hud/mapas/gruta{i}_p.webp', cv2.resize(M, (640, 480), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 82]); cv2.imwrite('/tmp/g1.jpg', cv2.resize(M, (1280, 960), interpolation=cv2.INTER_AREA)); print({str(p[0]).rstrip('0123456789') for p in d['pecas']})
