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
M[tem == 0] = (8, 5, 5)
for l in d['lagoas']:
    p = (np.float32(l).reshape(-1, 2) / K).astype(np.int32); cv2.fillPoly(M, [p], (150, 120, 52), cv2.LINE_AA); cv2.polylines(M, [p], True, (205, 185, 110), 3, cv2.LINE_AA)
for r in d.get('rios', []):                          # riachos
    q = np.float32(r['p']).reshape(-1, 2) / K; cv2.polylines(M, [np.int32(q)], False, (165, 135, 62), int(2 * np.mean(r['l']) / K), cv2.LINE_AA)
for p in d['pecas']:                                 # cristais de âmbar acendem o caminho
    if str(p[0]).startswith(('ambar', 'veio', 'crist')): cv2.circle(M, (int(p[1] / K), int(p[2] / K) - 6), 9, (40, 160, 255), -1, cv2.LINE_AA)
M = (M * 1.25 + 6).clip(0, 255).astype(np.uint8)
cv2.imwrite(f'assets/hud/mapas/gruta{i}.webp', M, [cv2.IMWRITE_WEBP_QUALITY, 86]); cv2.imwrite(f'assets/hud/mapas/gruta{i}_p.webp', cv2.resize(M, (640, 480), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 82]); cv2.imwrite('/tmp/g1.jpg', cv2.resize(M, (1280, 960), interpolation=cv2.INTER_AREA)); print({str(p[0]).rstrip('0123456789') for p in d['pecas']})
