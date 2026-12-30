#!/usr/bin/env python3
"""Ícone da Albi (arte do Samuel, tools/albi/icone.jpg, fundo magenta) para o alto da tela e as telas dela. Saída assets/albi/icone.png (192 px, sem folga)."""
import cv2, numpy as np
a = cv2.imread('tools/albi/icone.jpg').astype(np.float32); b, g, r = a[..., 0], a[..., 1], a[..., 2]; mag = np.minimum(r, b) - g
f = (mag > 60).astype(np.uint8); n, lb = cv2.connectedComponents(f); borda = np.unique(np.r_[lb[0], lb[-1], lb[:, 0], lb[:, -1]]); fora = np.isin(lb, borda[borda > 0]).astype(np.uint8)          # só o magenta ligado à beira: o rosa da gelatina fica
m = 1 - cv2.dilate(fora, np.ones((5, 5), np.uint8)).astype(np.float32); s = np.clip(mag - 8, 0, None) * (cv2.dilate(fora, np.ones((13, 13), np.uint8)) > 0); a[..., 0] -= s; a[..., 2] -= s
y, x = np.where(m > 0); a, m = a[y.min():y.max() + 1, x.min():x.max() + 1], m[y.min():y.max() + 1, x.min():x.max() + 1]; h, w = m.shape; L = max(h, w); o = np.zeros((L, L, 4), np.float32); j, i = (L - h) // 2, (L - w) // 2; o[j:j + h, i:i + w, :3] = a * m[..., None]; o[j:j + h, i:i + w, 3] = m
o = cv2.resize(o, (192, 192), interpolation=cv2.INTER_AREA); cv2.imwrite('assets/albi/icone.png', np.dstack([o[..., :3] / np.maximum(o[..., 3:], 1e-3), o[..., 3] * 255]).clip(0, 255).round().astype(np.uint8))
