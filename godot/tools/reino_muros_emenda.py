"""emenda sem costura: pedaço que se repete ao longo do muro"""
import cv2, numpy as np
def emenda(q, x0, p, ov):
    """pedaço [x0, x0+p) que se repete: a ponta esquerda recebe a continuação da direita por um corte pelo caminho de menor diferença"""
    x0, p = int(round(x0)), int(round(p)); a = q[:, x0:x0 + p].copy(); b = q[:, x0 + p:x0 + p + ov]; e = np.abs(a[:, :ov] - b).sum(2); e = cv2.blur(e, (3, 3)); c = e.copy(); h = len(c)
    for y in range(1, h): l = c[y - 1]; c[y] += np.minimum(np.minimum(np.r_[1e9, l[:-1]], l), np.r_[l[1:], 1e9])
    i = int(np.argmin(c[-1])); m = np.zeros((h, ov), np.float32)
    for y in range(h - 1, -1, -1):
        m[y, :i] = 1
        if y: j = max(0, i - 1); i = j + int(np.argmin(c[y - 1, j:i + 2]))
    m = cv2.GaussianBlur(m, (0, 0), 1.2)[..., None]; a[:, :ov] = b * m + a[:, :ov] * (1 - m); return a
