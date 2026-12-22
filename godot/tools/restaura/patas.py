"""Lobo: preenche as patas brancas que foram comidas com o fundo (uivo e golpes) e tira os farelos em volta. Rodar uma vez, depois de folhas.py."""
import cv2, json, numpy as np
F = json.load(open('data/lobo_fr.json')); P = [cv2.imread('assets/lobo/lobo_%d.png' % i, -1) for i in (0, 1)]; feito = set(); tot = 0
for k, q in enumerate(F):
    p = k % 32; x, y, w, h = [int(v) for v in q[:4]]; c = (int(q[8]), x, y)
    if c in feito or h < 20 or not (16 <= p <= 19 or 24 <= p <= 29): continue
    feito.add(c); t = P[c[0]][y:y + h, x:x + w]; y0 = h - 46; f = t[y0:].copy(); a = f[..., 3]; esc = (cv2.cvtColor(f[..., :3], cv2.COLOR_BGR2HSV)[..., 2] < 235) | (a > 235)
    o = ((a > 90) & esc).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(o); g = np.isin(l, [i for i in range(1, n) if st[i, 4] > 150]).astype(np.uint8)
    b = cv2.copyMakeBorder(g, 9, 9, 9, 9, cv2.BORDER_CONSTANT); z = cv2.morphologyEx(b, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))[9:-9, 9:-9]; buraco = cv2.morphologyEx(((z > 0) & (a < 160)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((2, 2), np.uint8)); perto = cv2.dilate(buraco, np.ones((5, 5), np.uint8)) > 0; za = cv2.GaussianBlur(z.astype(np.float32), (0, 0), .7); novo = perto & (za * 255 > a)
    base = f[..., :3].copy(); falta = ((z > 0) & (a < 200)).astype(np.uint8)
    if falta.any(): base = cv2.inpaint(base, cv2.dilate(falta, np.ones((3, 3), np.uint8)) * 255, 3, cv2.INPAINT_TELEA)
    f[..., :3][novo] = base[novo]; f[..., 3][novo] = (za * 255)[novo]; tot += int(novo.sum())
    for i in range(1, n):
        if st[i, 4] < 26 and 16 <= p <= 19: f[(cv2.dilate((l == i).astype(np.uint8), np.ones((3, 3))) > 0) & (z == 0)] = 0
    P[c[0]][y + y0:y + h, x:x + w] = f
for i in (0, 1): cv2.imwrite('assets/lobo/lobo_%d.png' % i, P[i])
print(len(feito), tot); v = []
for d, p in ((2, 17), (2, 16), (6, 17), (5, 27), (5, 24), (4, 18), (3, 17), (0, 17)):
    x, y, w, h = [int(z) for z in F[d * 32 + p][:4]]; t = P[int(F[d * 32 + p][8])][y + h - 70:y + h, x:x + w]; a = t[..., 3:] / 255.; t = (t[..., :3] * a + np.float32([70, 160, 120]) * (1 - a))[:, :300]; z = np.full((70, 300, 3), 60, np.float32); z[:, :t.shape[1]] = t; v.append(cv2.resize(z, None, fx=3, fy=3, interpolation=cv2.INTER_CUBIC))
cv2.imwrite('/tmp/v.png', np.clip(np.vstack([np.hstack(v[i:i + 2]) for i in (0, 2, 4, 6)]), 0, 255).astype(np.uint8))
