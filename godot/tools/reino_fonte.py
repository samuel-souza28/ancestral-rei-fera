#!/usr/bin/env python3
"""Espelhos d'água da fonte: assets/reino/fonte_agua.png. R = onde tem água (beirada macia), G = perto da pedra (espuma), B = qual bacia (0 grande, 128 taça do meio, 255 taça de cima). Medidas na arte (727 x 636)."""
import cv2, numpy as np
H, W = 636, 727; S = 4
def el(cx, cy, rx, ry): m = np.zeros((H, W), np.uint8); cv2.ellipse(m, (int(cx * 16), int(cy * 16)), (int(rx * 16), int(ry * 16)), 0, 0, 360, 1, -1, cv2.LINE_8, 4); return m
def pol(*p): m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.int32(p)], 1); return m
pe = pol((238, 160), (250, 212), (282, 244), (312, 266), (318, 288), (302, 325), (297, 345), (304, 360), (328, 373), (365, 379), (402, 373), (426, 360), (433, 345), (427, 325), (412, 288), (415, 266), (446, 244), (480, 212), (492, 160), (430, 0), (300, 0))
g = el(364, 355, 285, 130) & el(364, 370, 288, 132) & (1 - pe)
m = el(362, 184, 100, 38) & (1 - (el(364, 184, 37, 18) | pol((326, 60), (402, 60), (401, 184), (327, 184))))
t = el(363, 76, 51, 17) & (1 - (el(364, 72, 21, 10) | pol((343, 0), (385, 0), (385, 72), (343, 72))))
a = ((g | m | t) > 0).astype(np.float32); d = cv2.distanceTransform((a > 0).astype(np.uint8), cv2.DIST_L2, 5); esc = np.where(g > 0, 13., np.where(m > 0, 8., 5.)); esp = np.clip(1 - d / esc, 0, 1)
B = np.where(m > 0, 128, np.where(t > 0, 255, 0)); B = np.where(a > 0, B, cv2.dilate(B.astype(np.uint8), np.ones((5, 5))))
cv2.imwrite('assets/reino/fonte_agua.png', np.dstack([B, esp * 255, cv2.GaussianBlur(a, (0, 0), .9) * 255]).astype(np.uint8))
