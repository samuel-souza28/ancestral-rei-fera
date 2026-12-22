#!/usr/bin/env python3
"""Monta assets/hud/worldmap.png com as fotos de scripts/mapafoto.gd: o Bosque inteiro, de x 0 a 9300 e de y -960 a 4600
(hud_top.gd: MAPA). Uso: python3 tools/montar_mapa_bosque.py pasta_das_fotos"""
import glob, os, re, sys
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
X0, Y0, X1, Y1 = 0, -960, 9300, 4600
PX, PY, Z = 2400, 1000, .5                       # passo das fotos e pontos por px do mundo
f = np.zeros((int((Y1 - Y0) * Z) + 8, int((X1 - X0) * Z) + 8, 3), np.uint8)
for a in glob.glob(sys.argv[1] + "/f_*_*.png"):
    i, j = map(int, re.findall(r"f_(\d+)_(\d+)", a)[0])
    im = cv2.imread(a)
    k = im.shape[1] / 3148.0
    mx, my = round(374 * k), round(268 * k)
    t = cv2.resize(im[my:my + round(PY * k), mx:mx + round(PX * k)], (int(PX * Z), int(PY * Z)), interpolation=cv2.INTER_AREA)
    x, y = int(i * PX * Z), int(j * PY * Z)
    s = f[y:y + t.shape[0], x:x + t.shape[1]]
    s[:] = t[:s.shape[0], :s.shape[1]]
f = f[:int((Y1 - Y0) * Z), :int((X1 - X0) * Z)]
f = cv2.resize(f, (2600, round(2600 * (Y1 - Y0) / (X1 - X0))), interpolation=cv2.INTER_AREA)
b = cv2.GaussianBlur(f, (0, 0), 1.2)
f = cv2.addWeighted(f, 1.35, b, -.35, 0)           # nitidez leve depois de reduzir
cv2.imwrite(RAIZ + "/assets/hud/worldmap.png", f)
print(f.shape)
