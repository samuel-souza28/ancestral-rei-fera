"""Recorta o rio da paisagem do reino exatamente pela margem (GrabCut guiado pelo meio do rio) e calcula a correnteza.
Usado por arte_reino.py."""
import cv2
import numpy as np
# meio do rio e meia largura, medidos na arte ampliada: (x, y, meia largura) em pontos da arte (y a partir do horizonte)
A1 = [(1425, 150, 5), (1412, 178, 8), (1330, 193, 6), (1200, 205, 5), (1050, 206, 9), (1000, 222, 18), (985, 262, 16), (930, 292, 14), (896, 318, 17), (935, 350, 13), (1050, 375, 11), (1125, 393, 20),
      (1155, 414, 20), (1110, 441, 14), (1000, 472, 9), (880, 490, 7), (750, 502, 6), (600, 514, 7), (440, 530, 12), (380, 548, 28), (410, 575, 20), (500, 600, 13), (640, 625, 14), (730, 650, 26),
      (745, 680, 28), (690, 716, 19), (600, 744, 13), (490, 778, 20), (445, 805, 30), (480, 830, 19), (560, 855, 13), (700, 880, 10), (900, 901, 9), (1100, 911, 11), (1250, 926, 17), (1340, 950, 32),
      (1365, 975, 36), (1290, 1005, 18), (1150, 1035, 10), (1000, 1060, 8), (850, 1086, 11)]
A2 = [(1050, 75, 18), (985, 105, 38), (1040, 140, 28), (1150, 190, 20), (1265, 235, 28), (1330, 290, 42), (1260, 347, 26), (1100, 395, 17), (950, 430, 18), (820, 470, 26), (750, 512, 28),
      (650, 570, 32), (540, 640, 26), (400, 675, 20), (250, 710, 24), (185, 752, 42), (230, 800, 33), (350, 845, 26), (500, 875, 26), (680, 895, 20), (850, 915, 20), (1000, 940, 20), (1130, 985, 28),
      (1220, 1040, 46), (1235, 1080, 46), (1130, 1130, 28), (1040, 1165, 30)]
P = np.array([(600 + x / 6, y / 6, w / 6) for x, y, w in A1] + [(520 + x / 5, 170 + y / 5, w / 5) for x, y, w in A2], np.float32)


def curva(n=14):
    """linha suave (Catmull-Rom) por todos os pontos"""
    q = np.concatenate([P[:1], P, P[-1:]])
    o = []
    for i in range(1, len(q) - 2):
        for t in np.arange(n) / n:
            a, b, c, d = q[i - 1:i + 3]
            o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o, np.float32)


def rio(t, U=3):
    """t: arte a partir do horizonte. Devolve (máscara 0..1, cos, sen da correnteza) no tamanho de t"""
    h, w = t.shape[:2]
    g = cv2.resize(t, None, fx=U, fy=U, interpolation=cv2.INTER_CUBIC)
    c = curva()
    m = np.full(g.shape[:2], cv2.GC_BGD, np.uint8)
    for x, y, l in c:
        cv2.circle(m, (round(x * U), round(y * U)), max(2, round((l * 1.25 + 1.6) * U)), cv2.GC_PR_BGD, -1)
    for x, y, l in c:
        cv2.circle(m, (round(x * U), round(y * U)), max(1, round(l * .95 * U)), cv2.GC_PR_FGD, -1)
    for x, y, l in c:
        cv2.circle(m, (round(x * U), round(y * U)), max(1, round(l * .30 * U)), cv2.GC_FGD, -1)
    out = np.zeros(g.shape[:2], np.float32)
    lab = cv2.cvtColor(g, cv2.COLOR_BGR2LAB)
    # por trechos: a cor da água muda com a distância
    for y0, y1 in ((0, 75), (55, 130), (110, 190), (170, 270), (250, 420)):
        a, b = y0 * U, min(y1 * U, g.shape[0])
        s = m[a:b].copy()
        if (s == cv2.GC_FGD).sum() < 50:
            continue
        cv2.grabCut(lab[a:b], s, None, np.zeros((1, 65)), np.zeros((1, 65)), 4, cv2.GC_INIT_WITH_MASK)
        k = ((s == cv2.GC_FGD) | (s == cv2.GC_PR_FGD)).astype(np.float32)
        out[a:b] = np.maximum(out[a:b], k) if y0 == 0 else np.where(np.arange(a, b)[:, None] < a + 10 * U, np.minimum(out[a:b], k), k)
    # nada de verde: folhas e grama nunca entram, nem a ponte
    f = g.astype(np.float32)
    out *= (f[..., 0] - f[..., 2] > 4) & (f[..., 0] > f[..., 1] - 14)
    out = cv2.morphologyEx(out, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3)))
    out = cv2.morphologyEx(out, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))
    # correnteza: fase que cresce rio abaixo, com ondas mais curtas ao longe
    d = np.hypot(np.diff(c[:, 0]), np.diff(c[:, 1]) / .55)
    lam = 5 + c[:-1, 1] * .065
    fase = np.concatenate([[0], np.cumsum(d / lam)]) * 2 * np.pi
    yy, xx = np.mgrid[0:h, 0:w]
    from scipy.spatial import cKDTree
    _, i = cKDTree(c[:, :2]).query(np.stack([xx.ravel(), yy.ravel()], 1), workers=-1)
    fa = fase[i].reshape(h, w)
    ms = cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA)
    lz = lambda q: cv2.GaussianBlur(q.astype(np.float32), (0, 0), 1.3)            # sem riscos em leque nas curvas
    return ms, lz(np.cos(fa)), lz(np.sin(fa))


if __name__ == "__main__":
    im = cv2.imread(__file__.rsplit("/", 1)[0] + "/torre/reino.jpg")[217:]
    m, co, se = rio(im)
    v = im.astype(np.float32)
    v = v * (1 - .75 * m[..., None]) + np.array([40, 40, 255]) * .75 * m[..., None]
    z = lambda x0, y0, x1, y1, k: cv2.resize(v[y0:y1, x0:x1].astype(np.uint8), None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
    cv2.imwrite("/home/claude/torre/w1.png", z(600, 0, 860, 190, 5))
    cv2.imwrite("/home/claude/torre/w2.png", z(520, 170, 820, 400, 4.33))
