"""Olhos fechados do Jin de frente (para acordar em pé): leva as pálpebras do quadro 43 do parado para os quadros 0 a 41 -> assets/jin/olhos_fechados.webp, data/olhos.json"""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A
f, c, co, _ = A.folhas()["idle_4"]; le = A.le(f, c, co); K = 43
def cz(q): a = q[..., 3:] / 255.; return cv2.cvtColor(np.uint8(q[..., :3] * a + 90 * (1 - a)), cv2.COLOR_RGB2GRAY).astype(np.float32)
def rosto(q):
    r, g, b = [q[..., i].astype(int) for i in range(3)]; p = np.uint8((q[..., 3] > 200) & (r > 205) & (g > 140) & (r - b > 40)); p[:52] = 0; p[100:] = 0; p[:, :104] = 0; p[:, 156:] = 0; n, lb, st, ce = cv2.connectedComponentsWithStats(cv2.morphologyEx(p, cv2.MORPH_CLOSE, A.EL(9))); return 1 + int(np.argmax(st[1:, 4])), lb, st
qk = le(K); i, lb, st = rosto(qk); fk = st[i]; print("rosto 43", fk)
L = []; J = {}
for t in range(42):
    q = le(t); i, l2, s2 = rosto(q); m = np.zeros(q.shape[:2], np.uint8); x, y, w, h, _ = s2[i]; m[y - 14:y + h + 6, x - 14:x + w + 14] = 1; W = np.float32([[1, 0, fk[0] + fk[2] / 2 - x - w / 2], [0, 1, fk[1] + fk[3] - y - h]])
    try: _, W = cv2.findTransformECC(cv2.GaussianBlur(cz(q), (0, 0), 1), cv2.GaussianBlur(cz(qk), (0, 0), 1), W, cv2.MOTION_EUCLIDEAN, (3, 100, 1e-5), m, 1)
    except cv2.error: print("sem", t)
    z = cv2.warpAffine(qk, W, (256, 256), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP); esc = np.uint8((cz(q) < 105) & (m > 0)); alvo = np.zeros((256, 256), np.uint8); y1, y2 = y + int(h * .18), y + int(h * .74); alvo[y1:y2, x + 1:x + w - 1] = 1
    dif = np.uint8((np.abs(q[..., :3].astype(int) - z[..., :3].astype(int)).max(-1) > 26) & (alvo > 0) & (q[..., 3] > 200) & (z[..., 3] > 200)); M = cv2.GaussianBlur(np.float32(cv2.dilate(dif, A.EL(3))), (0, 0), .5)
    ys, xs = np.nonzero(M > .02); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1; L.append(np.dstack([z[y0:y1, x0:x1, :3], np.uint8(M[y0:y1, x0:x1] * 255)])); J[t] = [0, 0, int(x1 - x0), int(y1 - y0), int(x0), int(y0)]
x = 0; H = max(p.shape[0] for p in L); S = np.zeros((H, sum(p.shape[1] + 2 for p in L), 4), np.uint8)
for t, p in enumerate(L): S[:p.shape[0], x:x + p.shape[1]] = p; J[t][0] = x; x += p.shape[1] + 2
Image.fromarray(S).save(A.R + "assets/jin/olhos_fechados.webp", lossless=True); json.dump(J, open(A.R + "data/olhos.json", "w"), separators=(",", ":"))
V = []
for t in (0, 8, 16, 24, 32, 36, 38, 40, 41):
    q = le(t).copy(); a, b, w, h, ox, oy = J[t]; p = S[b:b + h, a:a + w].astype(float); r = q[oy:oy + h, ox:ox + w, :3]; q[oy:oy + h, ox:ox + w, :3] = np.uint8(r * (1 - p[..., 3:] / 255) + p[..., :3] * p[..., 3:] / 255); al = q[..., 3:] / 255.; V.append(cv2.resize(np.uint8(q[..., :3] * al + 90 * (1 - al))[4:116, 66:190], None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC))
Image.fromarray(np.vstack([np.hstack(V[j:j + 5] + [V[0] * 0] * (5 - len(V[j:j + 5]))) for j in (0, 5)])).save("/tmp/z.png")
