#!/usr/bin/env python3
"""Selos dos elementos (ao lado da vida dos monstros): cinco ícones da Árvore Elemental, reduzidos com cuidado. Saída assets/hud/elem_mini.png (5 x 64 px)."""
import cv2, numpy as np
F = cv2.imread('assets/hud/elemental.png', -1).astype(np.float32); O = np.zeros((64, 320, 4), np.float32)
for i, c in enumerate([2, 0, 0, 9, 3]):
    p = F[i * 192:i * 192 + 192, c * 192:c * 192 + 192].copy(); z = cv2.getRotationMatrix2D((95.5, 95.5), 0, 1.28); al = p[..., 3].copy(); p = cv2.warpAffine(p, z, (192, 192), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).clip(0, 255); g = np.hypot(*np.mgrid[-95.5:96, -95.5:96]); p[..., 3] = al; p[g > 82] = (62, 120, 178, 255) if False else p[g > 82] * 0 + np.array([60, 130, 190, 255], np.float32); p[..., 3] = np.minimum(al, 255); a = p[..., 3:] / 255; q = cv2.resize(np.dstack([p[..., :3] * a, a]), (64, 64), interpolation=cv2.INTER_AREA)
    O[:, i * 64:i * 64 + 64] = np.dstack([np.clip(q[..., :3] / np.maximum(q[..., 3:], 1e-3) * 1.25 + 6, 0, 255), q[..., 3] * 255])
cv2.imwrite('assets/hud/elem_mini.png', O.round().astype(np.uint8))
