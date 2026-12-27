# Folhas de pose do Jin para o Gemini: quatro poses de andar e quatro de correr, cada uma nas cinco direções (S, SE, L, NE, N). A = pé direito na frente, B = perna esquerda passando, C = pé esquerdo na frente, D = perna direita passando.
import sys, cv2, numpy as np; sys.path.insert(0, '/home/claude/sr'); from sr import *
P = {'andar': dict(A=(6, 13, 4, 4, 8), B=(10, 2, 8, 9, 10), C=(14, 5, 12, 13, 0), D=(2, 9, 0, 0, 4)), 'correr': dict(A=(10, 1, 12, 1, 0), B=(14, 6, 18, 6, 6), C=(0, 12, 0, 12, 12), D=(5, 16, 6, 16, 18))}
F = dict(andar='walk', correr='run'); s = sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth'); mg = np.array([255, 0, 255])
for m in P:
    for j, (l, idx) in enumerate(P[m].items(), 1):
        q = []
        for d, k in zip((4, 3, 2, 1, 0), idx):
            t = cv2.imread(f'assets/jin/{F[m]}_{d}.webp', -1); c = t.shape[1] // 256; f = t[k // c * 256:k // c * 256 + 256, k % c * 256 + 30:k % c * 256 + 226]; a = f[..., 3:] / 255.; q.append((f[..., :3] * a + mg * (1 - a)).astype(np.uint8))
        o = x4(s, cv2.GaussianBlur(np.hstack(q), (0, 0), .55)).clip(0, 255).round().astype(np.uint8); k = 1.36 * 1; h = cv2.resize(o, None, fx=2700 / o.shape[1], fy=2700 / o.shape[1], interpolation=cv2.INTER_AREA); r = np.full((1536, 2752, 3), mg, np.uint8); y = (1536 - h.shape[0]) // 2; r[y:y + h.shape[0], 26:26 + h.shape[1]] = h; x = r.astype(int); r[(x[..., 2] > 215) & (x[..., 0] > 215) & (x[..., 1] < 60)] = mg
        cv2.imwrite(f'{sys.argv[1]}/jin-{m}-{j}.png', r); print(m, j, l, flush=True)
