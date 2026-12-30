#!/usr/bin/env python3
"""Slime de Âmbar raivosa (cavernas): a geleia grande da Catarata em âmbar fervente. Saída assets/mon/ambarraiva_r*.png e a folha em data/mon_sheets.json"""
import cv2, json, numpy as np
X = [0, .10, .22, .36, .50, .64, .80, 1]; R = np.float32([[24, 7, 6], [66, 18, 6], [128, 42, 6], [204, 88, 10], [246, 146, 22], [255, 198, 62], [255, 234, 150], [255, 253, 232]])
for r in range(6):
    i = cv2.imread('assets/mon/geleiacristal_r%d.png' % r, -1); c = i[..., :3].astype(np.float32) / 255; l = c[..., 0] * .30 + c[..., 1] * .48 + c[..., 2] * .22; a = i[..., 3] > 200; p = np.percentile(l[a], [2, 98]); l = np.clip((l - p[0]) / (p[1] - p[0]), 0, 1) ** 1.12
    o = np.dstack([np.interp(l, X, R[:, k]) for k in (2, 1, 0)] + [i[..., 3].astype(np.float32)]); cv2.imwrite('assets/mon/ambarraiva_r%d.png' % r, o.clip(0, 255).round().astype(np.uint8))
D = json.load(open('data/mon_sheets.json')); g = json.loads(json.dumps(D['geleiacristal'])); g['anims']['Idle']['fps'] = 8; g['anims']['Run']['fps'] = 12; g['anims']['Attack']['fps'] = 11; D['ambarraiva'] = g; json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':'))
