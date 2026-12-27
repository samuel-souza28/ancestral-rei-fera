"""Imagens de partida dos vídeos do Jin com a rede e com a vara: quatro vistas por imagem, com folga para o golpe. Entrada: /home/claude/missoes_arte/{rede,vara}{5,3}.jpg."""
import cv2, numpy as np
A = '/home/claude/missoes_arte/'; V = np.float32([64, 177, 0]); H = 400
def recorta(f):
    im = cv2.imread(A + f); s = im[..., 1].astype(int) - np.maximum(im[..., 0], im[..., 2]); m = ((s < 60) | (np.abs(im.astype(int) - [59, 177, 0]).sum(2) > 130)).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); g = cv2.dilate(m, np.ones((9, 9), np.uint8)); n, L, st, _ = cv2.connectedComponentsWithStats(g); o = [i for i in range(1, n) if st[i, 4] > 4000]; o.sort(key=lambda i: st[i, 0]); return [(im, L == i, st[i]) for i in o]
def junta(q, a, d=(8, -8)):                          # a carretilha veio solta: encosta na vara
    n, L, st, _ = cv2.connectedComponentsWithStats((a > .4).astype(np.uint8)); g = 1 + np.argmax(st[1:, 4]); q2, a2 = q.copy(), a.copy()
    for i in range(1, n):
        if i == g or st[i, 4] < 60: continue
        m = cv2.dilate((L == i).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; M = np.float32([[1, 0, d[0]], [0, 1, d[1]]]); a2[m] = 0; ma = cv2.warpAffine((a * m).astype(np.float32), M, a.shape[::-1]); mq = cv2.warpAffine(q * m[..., None], M, a.shape[::-1]); k = ma[..., None]; q2 = mq * (k > .4) + q2 * (k <= .4); a2 = np.maximum(a2, ma)
    return q2.astype(np.float32), a2
for t in ('rede', 'vara'):
    P = recorta(t + '5.jpg') + recorta(t + '3.jpg'); print(t, len(P)); d8 = dict(zip((4, 3, 2, 1, 0, 5, 6, 7), P))
    for k, vs in ((1, (4, 3, 2, 1)), (2, (0, 5, 6, 7))):
        c = np.zeros((1080, 1920, 3), np.float32); c[:] = V
        for n, v in enumerate(vs):
            im, m, (x, y, w, h, _) = d8[v]; q = im[y:y + h, x:x + w].astype(np.float32); mm = m[y:y + h, x:x + w]; s = q[..., 1] - np.maximum(q[..., 0], q[..., 2]); a = np.clip(1 - (s - 40) / 80, 0, 1) * mm
            if t == 'vara' and v in (5, 6, 7): q, a = junta(q, a)
            corpo = (a[int(h * .75):] > .5).any(0); xs = np.where(corpo)[0]; cx = (xs[0] + xs[-1]) / 2; e = H / 350.0; q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC); a = cv2.resize(a.astype(np.float32), None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC).clip(0, 1)[..., None]; hh, ww = q.shape[:2]; X, Y = int(240 + 480 * n - cx * e), 800 - hh; q[..., 1] = np.where(a[..., 0] < .98, np.minimum(q[..., 1], np.maximum(q[..., 0], q[..., 2]) + 6), q[..., 1]); c[Y:Y + hh, X:X + ww] = q.clip(0, 255) * a + c[Y:Y + hh, X:X + ww] * (1 - a)
        cv2.imwrite(f'/home/claude/envio/jin-{t}-video-{k}.png', c.clip(0, 255).astype(np.uint8))
