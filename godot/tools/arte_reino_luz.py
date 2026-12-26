#!/usr/bin/env python3
"""Janelas e chamas acesas de cada prédio do Reino Nobre: assets/reino/luz/<peça>.webp (1 ponto a cada 2 px de mundo), somadas de noite."""
import cv2, numpy as np, os, glob
os.makedirs('assets/reino/luz', exist_ok=True); n = 0
for f in sorted(glob.glob('assets/reino/*.webp')):
    k = os.path.basename(f)[:-5]
    if k.split('_')[0] not in ('casas', 'ricos', 'mansoes', 'lojas', 'equip', 'oficinas', 'guilda', 'predios', 'castelo'): continue
    q = cv2.imread(f, -1); h, w = q.shape[:2]; F = cv2.resize(q, (w // 2, h // 2), interpolation=cv2.INTER_AREA).astype(np.float32); b, g, r, a = cv2.split(F); v = F[..., :3].max(2)
    vid = ((b > r + 3) & (b >= g - 6) & (v > 26) & (v < 190) & (a > 200) & (b < r + 68))          # vidro azulado
    if k.startswith('casas'): vid = (b >= r - 9) & (np.abs(g - r) < 16) & (v > 34) & (v < 104) & (a > 200)      # vidro escuro
    if k.startswith('castelo'): vid = (np.abs(r - b) < 30) & (v < 104) & (a > 200) & (b > r - 14)      # janelas em arco das torres
    vid = vid.astype(np.uint8)
    vid = cv2.morphologyEx(cv2.morphologyEx(vid, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8)), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); c, lab, st, _ = cv2.connectedComponentsWithStats(vid); m = np.zeros_like(vid)
    ce = st[:, :2] + st[:, 2:4] / 2
    for i in range(1, c):
        x, y, l, t, s = st[i]; viz = [j for j in range(1, c) if j != i and np.abs(ce[j] - ce[i]).max() < 30 and st[j, 4] > 60 and st[j, 4] < 4200]
        if k.startswith('castelo'):
            if 26 < s < 700 and l > 6 and .3 < l / t < 1.1 and s > .5 * l * t and y < h * .88: m[lab == i] = 1
            continue
        if not viz and (s < 420 or y + t > h * .92 or l > 1.15 * t) and not k.startswith('casas'): continue
        if (60 if k.startswith('casas') else 110) < s < 4200 and .22 < l / t < 1.9 and s > .52 * l * t and t < 110 and y > h * .1: m[lab == i] = 1
    quente = cv2.morphologyEx(((r > 222) & (g > 148) & (r > b + 92) & (g > b + 42) & (a > 200)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); c, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate(quente, np.ones((3, 3), np.uint8)))
    telha = k.startswith(('casas_palha', 'ricos_dourada', 'mansoes_dourada', 'predios', 'castelo'))
    for i in range(1, c):
        if st[i, 4] > (60 if not telha else 9e9) and st[i, 1] > h * .16 and st[i, 4] < 2600: m[(lab == i) & (quente > 0)] = 2
    if not m.any(): continue
    lum = np.clip(F[..., :3].mean(2) / 95, .55, 1.25); d = cv2.GaussianBlur((m > 0).astype(np.float32), (0, 0), 1.0); hal = cv2.GaussianBlur((m > 0).astype(np.float32), (0, 0), 11)
    al = np.clip(d * lum * .80 + hal * .5, 0, 1); o = np.dstack([np.full_like(al, 88), np.full_like(al, 176), np.full_like(al, 255), al * 255]); o = cv2.resize(o, (w // 4, h // 4), interpolation=cv2.INTER_AREA)
    cv2.imwrite('assets/reino/luz/%s.webp' % k, np.clip(o, 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 85]); n += 1
print(n, 'peças com luz')
