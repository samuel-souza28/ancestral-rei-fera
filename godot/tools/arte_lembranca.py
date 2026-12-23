#!/usr/bin/env python3
"""Neve da memória na clareira: assets/catarata/lembranca_neve.png (metade do tamanho do mundo; canto em OX, OY na arte da sala)"""
import os, re, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
OX, OY, W, H, E = 1660, 600, 1040, 960, .88
s = open(R + "scripts/catarata.gd").read(); s = s[s.index("const CLAREIRA"):]; s = s[:s.index("]") + 1]
P = np.float32([(float(a), float(b)) for a, b in re.findall(r"Vector2\(([\d.]+), ([\d.]+)\)", s)])
w, h = int(W * E / 2), int(H * E / 2)
rg = np.random.default_rng(4)
def r(c): a = rg.random((int(h / c) + 3, int(w / c) + 3)).astype(np.float32); return np.clip(cv2.resize(a, (w, h), interpolation=cv2.INTER_CUBIC), 0, 1)
def liso(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.int32((P - [OX, OY]) * E / 2)], 255)
m = np.pad(m, 60, mode="edge"); d = (cv2.distanceTransform(m, cv2.DIST_L2, 5) - cv2.distanceTransform(255 - m, cv2.DIST_L2, 5))[60:-60, 60:-60]
a = liso(5, 14, d + (r(18) - .5) * 22 + (r(6) - .5) * 10 + (r(2) - .5) * 7)
yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); cx, cy = (2230 - OX) * E / 2, (1060 - OY) * E / 2
a *= liso(1.22, 1.02, np.hypot((xx - cx) / 225, (yy - cy) / 185) + (r(26) - .5) * .30 + (r(5) - .5) * .12)
a *= liso(0, 14, np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)))
f = r(46) * .6 + r(20) * .3 + r(7) * .1; gy = cv2.Sobel(cv2.GaussianBlur(f, (0, 0), 3), cv2.CV_32F, 0, 1) * 9 + cv2.Sobel(cv2.GaussianBlur(f, (0, 0), 3), cv2.CV_32F, 1, 0) * 5
c = np.float32([246, 232, 218]) * np.clip(.93 - gy * .20 + (r(1.6) - .5) * .05, .84, 1.03)[..., None]
br = (rg.random((h, w)) > .9985)[..., None]; c = np.where(br, 255, c)
cv2.imwrite(R + "assets/catarata/lembranca_neve.png", np.uint8(np.clip(np.dstack([c, a * 250]), 0, 255))); print(w, h)
