"""Lobos parados nas diagonais de cima (vistas 1 e 7, pose 4) tinham três patas na frente: apaga a escura do meio. Uma vez só sobre a arte original (python3 tools/arte_lobos_patas.py PASTA_COM_ORIGINAIS)."""
import cv2, json, numpy as np, sys
O = sys.argv[1]; W = json.load(open('data/wolves.json'))['fr']; L = json.load(open('data/lobo_fr.json'))
def tira(im, f, pol, g=2.0, S=4):                     # apaga o que está no contorno e refaz a borda escura (g px) na beira nova
    x, y, w, h = map(int, f[:4]); m = np.zeros((h * S, w * S), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(pol) * S)], 255); r = im[y:y + h, x:x + w]; a0 = cv2.resize(r[..., 3], None, fx=S, fy=S, interpolation=cv2.INTER_LINEAR)
    fica = ((a0 > 128) & (m == 0)).astype(np.uint8); d = cv2.distanceTransform(1 - fica, cv2.DIST_L2, 5) / S; perto = np.clip((g + .5 - d) * 1.0, 0, 1) * (m > 0) * (a0 > 100)
    b = r[..., :3][r[..., 3] > 240].astype(np.float32); esc = np.median(b[np.argsort(b.sum(1))[:len(b) // 25]], 0); k = cv2.resize(perto.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA); mm = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    al = r[..., 3].astype(np.float32); novo = np.maximum(al * (1 - mm), k * 255); t = np.where(mm > 0, np.clip(k * 1.3, 0, 1), 0)[..., None]; r[..., :3] = np.round(r[..., :3] * (1 - t) + esc * t).astype(np.uint8); r[..., 3] = np.round(novo).astype(np.uint8)
w = cv2.imread(O + '/w.webp', -1); tira(w, W[1 * 16 + 4], [(113, 117), (120, 115.5), (129, 114.5), (134.5, 117), (136, 126), (136.5, 140), (136.5, 152), (137.5, 162), (136, 168), (135.5, 184), (110, 184)]); tira(w, W[7 * 16 + 4], [(85, 117), (78, 115.5), (69, 114.5), (63.5, 117), (62.5, 126), (62, 140), (61.5, 152), (61, 162), (62.5, 168), (63, 184), (90, 184)]); cv2.imwrite('assets/wolf/wolves.webp', w, [cv2.IMWRITE_WEBP_QUALITY, 101])
p = [cv2.imread(f'{O}/lobo_{i}.png', -1) for i in (0, 1)]
for d, pol in ((1, [(140, 156), (150, 152), (158, 151), (162, 160), (163, 185), (164, 204), (166, 211), (164, 224), (140, 226)]), (7, [(100, 156), (93, 152), (85, 151), (81, 160), (80, 185), (79, 204), (80, 211), (82, 224), (104, 226)])): f = L[d * 32 + 4]; tira(p[int(f[8])], f, pol)
f = L[7 * 32 + 4]; tira(p[int(f[8])], f, [(104, 154.5), (113, 154), (114, 163), (118.5, 170), (124.5, 176.5), (132.5, 183.5), (139.5, 190), (143.5, 196), (145, 203), (145, 212), (145.5, 218), (144, 220.5), (134, 218), (110, 190), (98, 165)], 1.0)      # lasca de outra perna atrás da coxa
for i in (0, 1): cv2.imwrite(f'assets/lobo/lobo_{i}.png', p[i])
