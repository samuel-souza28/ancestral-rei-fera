"""Leão ancestral da Ressonância: tira o magenta (guardando o que é translúcido), aumenta com nitidez e monta assets/feral/leao.webp
4 linhas (frente, costas, leste, oeste) x 6 quadros (névoa, erguido, inspira, ruge, rugido pleno, some), com o pé e o meio no mesmo lugar."""
import sys, os, numpy as np, cv2
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
SR = "/home/claude/sr/"
CW, CH, PE = 448, 400, 392
A = np.array(Image.open(R + "tools/leao/leao.jpg").convert("RGB")); H, W = A.shape[:2]
f = A.astype(np.float32); r, g, b = f[..., 0], f[..., 1], f[..., 2]
# o leão é âmbar: o azul dele acompanha metade do verde; o que passa disso é o magenta do fundo
fundo = np.clip((b - .52 * g) / 251., 0, 1) * np.clip((b - g + 6) / 34., 0, 1); al = 1 - fundo
al = np.clip((al - .05) / .92, 0, 1); cor = (f - (1 - al[..., None]) * np.float32([255, 0, 255])) / np.maximum(al[..., None], .12); cor = np.clip(cor, 0, 255)
cor[..., 2] = np.minimum(cor[..., 2], cor[..., 1] * .98); cor[..., 0] = np.maximum(cor[..., 0], cor[..., 1])
fraco = np.clip(1 - al / .25, 0, 1)[..., None]; cor = cor * (1 - fraco) + np.float32([255, 190, 96]) * fraco
if os.path.exists(SR + "sr.py"):
    sys.path.insert(0, SR); import sr
    s = sr.sessao(SR + "RealESRGAN_x4plus_anime_6B.pth"); cheio = np.where(al[..., None] > .02, cor, np.float32([150, 100, 50])); G = sr.x4(s, np.uint8(cheio)[..., ::-1])[..., ::-1] if not os.path.exists('/tmp/leao4.npy') else np.load('/tmp/leao4.npy').astype(np.float32); np.save('/tmp/leao4.npy', np.uint8(G))
    G = cv2.resize(G, (W * 2, H * 2), interpolation=cv2.INTER_AREA)
else: G = cv2.resize(cor, (W * 2, H * 2), interpolation=cv2.INTER_CUBIC)
# o que era translúcido voltou rosado: puxa para o âmbar pela luz (dentes e boca ficam)
gr, gg, gb = G[..., 0], G[..., 1], G[..., 2]; rosa = np.clip((gb / np.maximum(gg, 1) - .56) / .18, 0, 1) * np.clip((gr - gg - 26) / 30, 0, 1) * np.clip((gr - 150) / 50, 0, 1)
l = (G @ np.float32([.3, .59, .11]))[..., None] / 175; G = G * (1 - rosa[..., None]) + np.clip(np.float32([255, 184, 88]) * l, 0, 255) * rosa[..., None]
a2 = np.clip(cv2.resize(al, (W * 2, H * 2), interpolation=cv2.INTER_CUBIC), 0, 1); a2 = np.where(a2 < .03, 0, a2)
O = np.zeros((CH * 4, CW * 6, 4), np.float32); linhas = [(0, 200), (200, 385), (385, 572), (572, 756)]
for li, (y0, y1) in enumerate(linhas):
    pes = []
    for c in (2, 1, 3, 4, 0, 5):
        x0, x1 = c * W // 6, (c + 1) * W // 6; q = np.dstack([G[y0 * 2:y1 * 2, x0 * 2:x1 * 2], a2[y0 * 2:y1 * 2, x0 * 2:x1 * 2] * 255]); m = np.uint8(q[..., 3] > 40)
        n, lb, st, _ = cv2.connectedComponentsWithStats(m); k = 1 + np.argmax(st[1:, 4]); x, y, w, h = st[k][:4]
        solido = q[..., 3] > (200 if c in (1, 2, 3, 4) else 90); ys, xs = np.nonzero(solido & (lb == k)); pe = np.percentile(ys, 99.6); pes.append(pe); pe = pe if c in (1, 2, 3, 4) else np.median(pes[:4])
        # o meio: na frente e nas costas, o das patas; de lado, o do corpo inteiro
        cx = (np.percentile(xs, .5) + np.percentile(xs, 99.5)) / 2; M = np.float32([[1, 0, CW / 2 - cx], [0, 1, PE - pe]]); q[..., :3] *= q[..., 3:] / 255
        z = cv2.warpAffine(q, M, (CW, CH), flags=cv2.INTER_LINEAR); O[li * CH:(li + 1) * CH, c * CW:(c + 1) * CW] = z; print(li, c, round(cx), round(pe), w, h)
O[..., :3] /= np.maximum(O[..., 3:] / 255, .02); I = Image.fromarray(np.uint8(np.clip(O, 0, 255))); I.save(R + "assets/feral/leao.webp", quality=94, method=6, exact=True)
P = Image.new("RGBA", I.size, (52, 84, 58, 255)); P.alpha_composite(I); P.convert("RGB").resize((I.size[0] // 2, I.size[1] // 2), 3).save("/tmp/leao.png")
