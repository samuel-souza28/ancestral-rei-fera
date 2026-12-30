"""Folha pronta para o vídeo da caminhada (2560x1440, 5 vistas centradas em colunas iguais, pés na mesma linha), a partir de tools/reino_povo/vistas/NOME.jpg.
Fundo verde #00B140; magenta para quem veste verde parecido (Nico). Uso: python3 tools/ref_video_npc.py saida.png NOME [magenta]"""
import cv2, numpy as np, sys
q = sys.argv[2]; F = np.float32((255, 0, 255) if len(sys.argv) > 3 else (64, 177, 0)); a = cv2.imread(f'tools/reino_povo/vistas/{q}.jpg'); s = 1000 / a.shape[1]
f = a.astype(np.float32); ex = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]; al = np.clip(1 - (ex - 45) / 165, 0, 1); al[al < .06] = 0
M = np.float32((255, 0, 255)); c = (f - M * (1 - al[..., None])) / np.maximum(al[..., None], .25); b = cv2.erode((al > .97).astype(np.uint8), np.ones((3, 3))) == 0; k = np.maximum(np.minimum(c[..., 0], c[..., 2]) - c[..., 1], 0) * b; c[..., 0] -= k; c[..., 2] -= k; c = np.clip(c, 0, 255)
n, L, st, ce = cv2.connectedComponentsWithStats((al > .4).astype(np.uint8)); ob = sorted([i for i in range(1, n) if st[i, 4] > 20000 * (a.shape[1] / 1344) ** 2], key=lambda i: st[i, 0]); assert len(ob) == 5, (q, [int(st[i, 4]) for i in ob])
alt = max(st[i, 3] for i in ob); K = 960 / alt; o = np.empty((1440, 2560, 3), np.float32); o[:] = F
for v, i in enumerate(ob):
    x, y, w, h = map(int, st[i, :4]); m = cv2.dilate((L == i).astype(np.uint8), np.ones((5, 5)))[..., None]; x0, y0, x1, y1 = max(0, x - 4), max(0, y - 4), x + w + 4, y + h + 4
    A = (al[..., None] * m)[y0:y1, x0:x1]; P = cv2.resize(c[y0:y1, x0:x1] * A, None, fx=K, fy=K, interpolation=cv2.INTER_CUBIC); A = np.clip(cv2.resize(A, None, fx=K, fy=K, interpolation=cv2.INTER_CUBIC), 0, 1)[..., None]; H, W = P.shape[:2]
    X = int(v * 512 + 256 - W / 2); Y = 1210 - H + int(4 * K); print(q, v, W, X, X + W); X = min(max(X, 0), 2560 - W); o[Y:Y + H, X:X + W] = P + o[Y:Y + H, X:X + W] * (1 - A)
cv2.imwrite(sys.argv[1], np.clip(o, 0, 255).astype(np.uint8))
