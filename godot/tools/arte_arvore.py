#!/usr/bin/env python3
"""Ícones das 50 passivas (Gemini, tools/arvore): acha cada esfera, recorta o círculo e grava assets/hud/passivas.png
(10 x 5 de 192 px, linhas: magia, força, agilidade, artes marciais, pontes e Sangue Feral) e o rosto do Jin do centro."""
import os, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); K = 192
O = np.zeros((K * 5, K * 10, 4), np.uint8)
for l, n in enumerate(("magia", "forca", "agilidade", "marciais", "pontes")):
    im = cv2.imread(R + "/tools/arvore/%s.jpg" % n).astype(np.float32); m = np.minimum(im[..., 0], im[..., 2]) - im[..., 1]
    nn, _, st, _ = cv2.connectedComponentsWithStats(cv2.morphologyEx((m < 110).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))); q = sorted([st[i] for i in range(1, nn) if st[i, 4] > 20000], key=lambda s: (s[1] > 300, s[0])); assert len(q) == 10, (n, len(q))
    for c, (x, y, w, h, _) in enumerate(q):
        r = min(w, h) / 2 - 3.2; cx, cy = x + w / 2 - .5, y + h / 2 - .5; e = (K / 2 - 2) / r
        g = cv2.warpAffine(im, np.float32([[e, 0, K / 2 - cx * e], [0, e, K / 2 - cy * e]]), (K, K), flags=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC)
        yy, xx = np.mgrid[0:K, 0:K]; a = np.clip(K / 2 - 1.5 - np.hypot(xx - K / 2, yy - K / 2), 0, 1); O[l * K:l * K + K, c * K:c * K + K] = np.dstack([np.clip(g, 0, 255), a * 255])
cv2.imwrite(R + "/assets/hud/passivas.png", O)
from PIL import Image
j = Image.open(R + "/assets/jin/idle_4.webp").convert("RGBA").crop((64, 2, 194, 132)).resize((260, 260), Image.LANCZOS); j.save(R + "/assets/hud/jin_rosto.png")
