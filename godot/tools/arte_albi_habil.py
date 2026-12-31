#!/usr/bin/env python3
"""Os 16 ícones das habilidades da Albi (folha do Samuel, tools/albi/habilidades.jpg, fundo magenta). Brilhos translúcidos viram transparência de verdade.
Saída assets/albi/hab/NOME.png (160 px, desenho centralizado e do mesmo tamanho)."""
import cv2, os, numpy as np
N = ['gota2', 'explode', 'tent', 'chuva', 'escudo', 'cura', 'gosma', 'casulo', 'ima', 'faro', 'moedas', 'mais3', 'controle', 'ataque', 'protecao', 'companheira']
a = cv2.imread('tools/albi/habilidades.jpg').astype(np.float32)[..., ::-1]; H, W = a.shape[:2]; os.makedirs('assets/albi/hab', exist_ok=True)
r, g, b = a[..., 0], a[..., 1], a[..., 2]; bg = np.float32([253, 1, 253])
# quanto há de magenta: o que sobra de vermelho e azul acima do verde, junto
m = np.clip((np.minimum(r, b) - g) / 252., 0, 1)
dura = m > .86; n, lb = cv2.connectedComponents(dura.astype(np.uint8)); T = np.bincount(lb.ravel()); fora = (lb > 0) & (T[lb] > 260)          # o fundo e os buracos grandes
d = cv2.distanceTransform((~fora).astype(np.uint8), cv2.DIST_L2, 5)
al = 1 - m; halo = cv2.dilate((m > .30).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
# dentro do desenho (longe do fundo e pouco magenta) fica opaco; rosa e lilás da gelatina não são fundo
opaco = (m < .22); al = np.where(opaco, 1, np.clip(al * 1.12, 0, 1)); al[fora] = 0; al = np.where(d <= 1.5, al * .55, al)
C = np.where((al > .02)[..., None], (a - bg * (1 - al[..., None])) / np.maximum(al, .05)[..., None], 0); C = np.clip(C, 0, 255)
s = np.clip(np.minimum(C[..., 0], C[..., 2]) - C[..., 1] - 26, 0, None) * (d < 14); C[..., 0] -= s * .35; C[..., 2] -= s; vis = []
R, G, B = C[..., 0], C[..., 1], C[..., 2]; ro = np.clip((R - G - 45) / 50, 0, 1) * np.clip((B - G * .62) / 40, 0, 1) * (G < 215); C[..., 1] += ro * np.clip(R * .74 - G, 0, None); C[..., 2] = B * (1 - ro) + ro * np.minimum(B, R * .36)          # o brilho rosado (resto do fundo) vira dourado
q = cv2.connectedComponentsWithStats((al > .25).astype(np.uint8)); dono = np.zeros((H, W), np.int32) - 1
for i in range(1, q[0]): cx, cy = q[3][i]; dono[q[1] == i] = int(cy // (H / 4)) * 4 + int(cx // (W / 4))
pr = cv2.distanceTransformWithLabels((dono < 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)[1]; yy, xx = np.where(dono >= 0); lut = np.zeros(pr.max() + 1, np.int32); lut[pr[yy, xx]] = dono[yy, xx]; dono = lut[pr]
for k, nome in enumerate(N):
    A = al * (dono == k); y, x = np.where(A > .12); y0, y1, x0, x1 = y.min(), y.max() + 1, x.min(), x.max() + 1; L = max(y1 - y0, x1 - x0); o = np.zeros((L, L, 4), np.float32); j, i = (L - y1 + y0) // 2, (L - x1 + x0) // 2
    p = A[y0:y1, x0:x1, None]; o[j:j + y1 - y0, i:i + x1 - x0] = np.dstack([C[y0:y1, x0:x1] * p, p]); o = cv2.resize(o, (156, 156), interpolation=cv2.INTER_AREA if L > 156 else cv2.INTER_CUBIC); o = cv2.copyMakeBorder(o, 2, 2, 2, 2, cv2.BORDER_CONSTANT).clip(0, 255); o[..., 3] = o[..., 3].clip(0, 1)
    im = np.dstack([(o[..., :3] / np.maximum(o[..., 3:], 1e-3))[..., ::-1], o[..., 3] * 255]).clip(0, 255).round().astype(np.uint8); cv2.imwrite('assets/albi/hab/%s.png' % nome, im); vis.append(im)
f = np.zeros((4 * 170, 4 * 170, 3), np.float32) + np.float32([28, 36, 20])
for k, im in enumerate(vis): u = im[..., 3:] / 255.; s_ = (slice(k // 4 * 170 + 5, k // 4 * 170 + 165), slice(k % 4 * 170 + 5, k % 4 * 170 + 165)); f[s_] = f[s_] * (1 - u) + im[..., :3] * u
cv2.imwrite('/tmp/hab.png', cv2.resize(f, None, fx=1.6, fy=1.6).clip(0, 255).astype(np.uint8))
