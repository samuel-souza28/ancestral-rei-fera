#!/usr/bin/env python3
"""Monta assets/hud/worldmap.png com as fotos de scripts/mapafoto.gd: o Bosque inteiro, de x 0 a 9300 e de y -960 a 4600
(hud_top.gd: MAPA). Uso: python3 tools/montar_mapa_bosque.py pasta (com a saída do teste em pasta.log)"""
import glob, os, re, sys
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
X0, Y0, X1, Y1 = 0, -960, 9300, 4600
PX, PY, Z = 2400, 1000, .5                       # passo das fotos e pontos por px do mundo
f = np.zeros((int((Y1 - Y0) * Z) + 8, int((X1 - X0) * Z) + 8, 3), np.uint8)
pos = {}                                         # canto e tamanho reais da vista de cada foto (saída do --mapafoto em pasta.log)
for l in open(sys.argv[1].rstrip("/") + ".log"):
    q = l.split()
    if q and q[0] == "foto":
        pos[int(q[1]), int(q[2])] = tuple(map(float, q[3:7]))
for a in sorted(glob.glob(sys.argv[1] + "/f_*_*.png")):
    i, j = map(int, re.findall(r"f_(\d+)_(\d+)", a)[0])
    vx, vy, vw, vh = pos[i, j]
    im = cv2.imread(a); k = im.shape[1] / vw
    cx, cy = X0 + i * PX, Y0 + j * PY            # pedaço do mundo que esta foto cobre
    x0, y0 = round((cx - vx) * k), round((cy - vy) * k)
    t = cv2.resize(im[max(y0, 0):y0 + round(PY * k), max(x0, 0):x0 + round(PX * k)], None, fx=Z / k, fy=Z / k, interpolation=cv2.INTER_AREA)
    x, y = int(i * PX * Z) + round(max(-x0, 0) * Z / k), int(j * PY * Z) + round(max(-y0, 0) * Z / k)
    s = f[y:y + t.shape[0], x:x + t.shape[1]]
    s[:] = t[:s.shape[0], :s.shape[1]]
f = f[:int((Y1 - Y0) * Z), :int((X1 - X0) * Z)]
f = cv2.resize(f, (2600, round(2600 * (Y1 - Y0) / (X1 - X0))), interpolation=cv2.INTER_AREA)
b = cv2.GaussianBlur(f, (0, 0), 1.2)
f = cv2.addWeighted(f, 1.35, b, -.35, 0)           # nitidez leve depois de reduzir
cv2.imwrite(RAIZ + "/assets/hud/worldmap.png", f)
print(f.shape)
