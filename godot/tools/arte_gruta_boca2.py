#!/usr/bin/env python3
"""O vão do arco nos andares de baixo: a escada que sobe para o andar de cima, no escuro, com um restinho de luz. Rodar depois de gerar_gruta.py N. uso: arte_gruta_boca2.py N"""
import cv2, sys, numpy as np
N = int(sys.argv[1]); A = cv2.imread('assets/cavernas/a1_boca.webp', -1); h, w = A.shape[:2]; F = cv2.imread('assets/cavernas/a1_fachada.webp', -1).astype(np.float32)
d = np.float32([[322, 752], [784, 752], [884, 1228], [240, 1228]]); q = np.float32([[w * .30, h * .20], [w * .70, h * .20], [w * 1.02, h * 1.0], [w * -.02, h * 1.0]]); D = cv2.warpPerspective(F[..., :3], cv2.getPerspectiveTransform(d, q), (w, h), flags=cv2.INTER_AREA)
Y, X = np.mgrid[0:h, 0:w].astype(np.float32); m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.int32(q)], 255); m = cv2.GaussianBlur(m, (0, 0), 5).astype(np.float32) / 255; k = np.clip((Y / h - .22) / .78, 0, 1) ** 1.3 * .62; c = np.float32([14, 9, 8]) + (D * k[..., None] - np.float32([14, 9, 8])) * (m * np.clip(k * 4, 0, 1))[..., None]
g = np.exp(-(((X - w / 2) / (w * .20)) ** 2 + ((Y - h * .20) / (h * .16)) ** 2)); c = c + g[..., None] * np.float32([26, 62, 104]) * .62; cv2.imwrite('assets/cavernas/a%d_boca.webp' % N, np.dstack([np.clip(c, 0, 255), A[..., 3]]).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
