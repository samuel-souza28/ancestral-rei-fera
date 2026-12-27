# Soldados do Reino Nobre (arte: Free Knight, SovDigital; a licença permite usar no jogo, NÃO permite repassar as imagens: sold_* fica fora do git, o repositório é público).
# UM desenho por direção: os 12 quadros do pacote têm brilho e manchas azuis diferentes entre si e, em sequência, a armadura pisca. Respirar e balançar a túnica é do scripts/soldado.gdshader.
# Saída: sold_corpo.webp (8 direções), sold_masc.png (R túnica, G aço), sold_pena.webp (penacho branco) e data/reino_soldados.json.
import sys, json, cv2, numpy as np; sys.path[:0] = ['tools/soldados', '/home/claude/sr']; from sr import *; import previa as V
B = '/home/claude/soldados_zip/ColourVariations/'; s = cv2.imread(B + 'blue/knight/sheets/idle.png', -1); mk = cv2.imread(B + 'recolour_masks/knight/idle.png', -1); W, H = 232, 246
Q = [3, 5, 9, 0, 7, 10, 9, 6]                        # quadro sem mancha, de cada direção
ESC = 2.1; F = [s[d * H:d * H + H, t * W:t * W + W] for d, t in enumerate(Q)]; MM = [mk[d * H:d * H + H, t * W:t * W + W] for d, t in enumerate(Q)]
a = np.max([f[..., 3] for f in F], 0) > 8; y, x = np.where(a); x0, x1, y0, y1 = x.min() - 4, x.max() + 5, y.min() - 4, y.max() + 5; cw, ch = x1 - x0, y1 - y0; w, h = 2 * round(cw * ESC / 2), 2 * round(ch * ESC / 2)
S = sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth'); C = np.zeros((h, w * 8, 4), np.float32); K = np.zeros((h, w * 8, 3), np.float32); ap = []; pe = []
def espalha(c, al, lim=20):
    k = (al < lim).astype(np.uint8); _, l = cv2.distanceTransformWithLabels(k, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros((l.max() + 1, 3), np.float32); mp[l[k == 0]] = c[k == 0]; return mp[l]
for d in range(8):
    f = F[d][y0:y1, x0:x1]; m = MM[d][y0:y1, x0:x1]; up = x4(S, espalha(f[..., :3].astype(np.float32), f[..., 3]).astype(np.uint8)).clip(0, 255); ua = cv2.resize(f[..., 3].astype(np.float32), None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC); ua = np.clip((cv2.GaussianBlur(ua, (0, 0), 1.6) - 88) * 1.9, 0, 255)
    b = cv2.resize(up, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32); A = cv2.resize(ua, (w, h), interpolation=cv2.INTER_AREA); r = np.clip(cv2.resize(m[..., 2].astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC), 0, 255) / 255
    mx, mn = b.max(2), b.min(2); sat = (mx - mn) / np.maximum(mx, 1); aco = np.clip((.34 - sat) / .16, 0, 1) * np.clip((mx - 34) / 40, 0, 1) * (1 - np.clip(r * 1.5, 0, 1)); aco = cv2.GaussianBlur(aco, (0, 0), 1.)
    dt = cv2.distanceTransform((np.pad(A, 1) > 110).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]; b *= 1 - .35 * np.clip((2.9 - dt) / 1.4, 0, 1)[..., None]; g = (slice(None), slice(d * w, d * w + w)); C[g] = np.dstack([b, A]); K[g] = np.dstack([0 * A, aco * 255 * (A > 20), r * 255])
    ys, xs = np.where(A > 150); ap.append([round(float(xs[ys < ys.min() + 6].mean()), 1), int(ys.min())]); print(d, ap[-1], ys.max() - ys.min(), flush=True)
C[..., :3] = espalha(C[..., :3], C[..., 3], 8); cv2.imwrite('assets/reino/sold_corpo.webp', C.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100]); cv2.imwrite('assets/reino/sold_masc.png', cv2.resize(K, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).round().astype(np.uint8))
PW, PH = 232, 168; P = np.zeros((PH, PW * 8, 4), np.float32)
for d in range(8): P[:, d * PW:d * PW + PW] = V.pena(np.zeros((PH, PW, 4)), PW / 2, 124, d, (255, 255, 255), 1.75, 0)
P[..., :3] = espalha(P[..., :3], P[..., 3], 8); cv2.imwrite('assets/reino/sold_pena.webp', P[..., [2, 1, 0, 3]].clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100])
json.dump(dict(w=w, h=h, px=round((116 - x0) * ESC, 1), py=round((206 - y0) * ESC, 1), alto=ap), open('data/reino_soldados.json', 'w'), separators=(',', ':')); print(w, h)
