"""As Botas de Cristal da folha do Samuel (tools/cristal/botas.png), recortadas uma a uma, com os pontos de encaixe."""
import os, cv2, numpy as np
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__)); EL = lambda k: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
# vista: (caixa x0,y0,x1,y1), linha onde a perna entra, direção da ponta do pé
CX = {"frente_e": (38, 72, 209, 448), "frente_d": (209, 72, 385, 448), "lado6": (832, 66, 1078, 440), "lado2": (870, 578, 1132, 928), "tresq5": (1290, 598, 1500, 958), "costas_e": (36, 584, 210, 920), "costas_d": (210, 584, 385, 920), "atras1": (582, 600, 798, 936)}
def corta():
    i = np.array(Image.open(AQUI + "/cristal/botas.png").convert("RGB")).astype(np.float32); o = {}
    k = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; a = 1 - np.clip((k - 60) / 110, 0, 1); c = (i - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .3); c = np.clip(c, 0, 255); c[..., 0] = np.minimum(c[..., 0], np.maximum(c[..., 1] * 1.05 + 14, np.where(a > .98, c[..., 0], 0)))
    for n, (x0, y0, x1, y1) in CX.items():
        q = c[y0:y1, x0:x1].copy(); al = a[y0:y1, x0:x1].copy(); q_, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(al > .5)); g = 1 + int(np.argmax(st[1:, 4])); al *= cv2.dilate(np.uint8(lb == g), np.ones((3, 3), np.uint8))
        if n == "tresq5" or n == "atras1": al *= sozinha(n, x1 - x0, y1 - y0)
        h, s, v = [cv2.cvtColor(np.uint8(q), cv2.COLOR_RGB2HSV)[..., t].astype(int) for t in range(3)]
        o[n] = np.dstack([q, al * 255]), (h, s, v)
    return o
def sozinha(n, w, h):
    """a bota da frente sem o pedaço da de trás"""
    m = np.zeros((h, w), np.uint8); P = {"tresq5": [(44, 58), (62, 40), (72, 4), (160, 4), (190, 20), (209, 120), (209, 359), (0, 359), (0, 280), (18, 262), (60, 238), (80, 214), (72, 150), (52, 132), (44, 90)], "atras1": [(6, 20), (35, 30), (60, 10), (150, 0), (160, 70), (165, 130), (212, 230), (215, 335), (0, 335), (4, 262), (14, 232), (42, 212), (38, 152), (24, 142), (6, 90)]}[n]; cv2.fillPoly(m, [np.int32(P)], 1); return m
# encaixe: meio da boca do cano, calcanhar e ponta do pé na sola (de frente e de costas: os dois cantos da sola)
PT = {"frente_e": ((97, 95), (30, 350), (165, 350)), "frente_d": ((75, 95), (13, 350), (147, 350)), "lado6": ((153, 92), (230, 348), (12, 344)), "lado2": ((89, 92), (15, 324), (255, 334)), "tresq5": ((118, 92), (190, 306), (8, 334)), "costas_e": ((91, 88), (38, 322), (150, 322)), "costas_d": ((87, 88), (30, 322), (148, 322)), "atras1": ((82, 88), (15, 320), (205, 300))}
_A = {}
def arte(n):
    """a bota sem o cano de couro de dentro (ali entra a perna do Jin); espelhada quando o nome termina em *"""
    if n in _A: return _A[n]
    if not _A.get("_"): _A["_"] = corta()
    b = n.rstrip("*"); (i, (h, s, v)), P = _A["_"][b], np.float32(PT[b]); H, W = i.shape[:2]; y = np.mgrid[0:H, 0:W][0]; az = (i[..., 2] > i[..., 0] + 26) & (i[..., 3] > 128) & (v > 90); az = cv2.morphologyEx(np.uint8(az), cv2.MORPH_OPEN, EL(5)); fica = cv2.dilate(az, EL(9)) > 0
    marrom = (i[..., 0] > i[..., 2] + 6) & (v > 34); fica &= ~cv2.dilate(np.uint8(marrom), EL(3)).astype(bool); m = (y > P[0][1] + 6) | fica; al = i[..., 3] * m; o = np.dstack([i[..., :3], al])
    if n != b: o = o[:, ::-1].copy(); P = P * np.float32([-1, 1]) + np.float32([W - 1, 0])
    o[..., :3] *= o[..., 3:] / 255; _A[n] = o, P; return _A[n]
if __name__ == "__main__":
    o = corta(); L = []
    for n in o:
        i = arte(n)[0].copy(); i[..., :3] /= np.maximum(i[..., 3:] / 255, .01)
        a = i[..., 3:] / 255; z = np.uint8(i[..., :3] * a + np.float32([90, 130, 95]) * (1 - a)); z = np.pad(z, ((0, 380 - z.shape[0]), (0, 270 - z.shape[1]), (0, 0)))
        for y in range(0, 380, 50): cv2.putText(z, str(y), (0, y + 8), 0, .3, (255, 255, 0), 1); cv2.line(z, (0, y), (270, y), (255, 255, 0), 1) if y % 100 == 0 else 0
        for x in range(0, 270, 50): cv2.putText(z, str(x), (x, 376), 0, .3, (255, 255, 0), 1)
        cv2.putText(z, n, (60, 366), 0, .5, (255, 255, 255), 1); L.append(z)
    Image.fromarray(np.vstack([np.hstack(L[:4]), np.hstack(L[4:])])).save("/tmp/z.png")
