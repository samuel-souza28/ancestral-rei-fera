"""O calçamento do Reino Nobre em perspectiva, a mesma conta de scripts/reino_rua.gdshader: fileiras a 45 graus, chão achatado e pedra com espessura."""
import cv2, numpy as np
ACHATA = .60; ALTO = 3.2                                        # proporção do chão e espessura da pedra, em px de mundo
def calca(rua, xx, yy):
    """rua: folha em planta (720 px de mundo de lado); xx, yy: px de mundo"""
    k = rua.shape[0] / 720.; r = np.float32(np.sqrt(.5)); P = cv2.copyMakeBorder(rua, 2, 2, 2, 2, cv2.BORDER_WRAP)
    def ve(y):
        p, q = xx * r + y / ACHATA * r, y / ACHATA * r - xx * r; return cv2.remap(P, np.float32((p * k) % rua.shape[1]) + 2, np.float32((q * k) % rua.shape[0]) + 2, cv2.INTER_LINEAR).astype(np.float32)
    a, b = ve(yy), ve(yy - ALTO); la, lb = a.mean(2), b.mean(2); f = lambda v: np.clip((v - 88) / 26, 0, 1); lado = (f(lb) * (1 - f(la)))[..., None]
    c = a * (1 - lado) + b * .50 * lado; return c * (1 + .10 * (f(la) - f(lb)))[..., None]
