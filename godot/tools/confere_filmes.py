"""mede o salto entre quadros vizinhos de cada filme do dragão (só o corpo): mostra onde há tranco"""
import json, io, cv2, numpy as np, os
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; J = json.load(open(R + "data/dragao.json")); B = open(R + "data/dragao.bin", "rb").read(); C = {}
def tela(q):
    i, x, y, w, h = q
    if i not in C: a, n, dw, dh = J["img"][i][:4]; z = np.array(Image.open(io.BytesIO(B[a:a + n])).convert("RGBA"))[:dh, :dw].astype(np.float32); z[..., :3] *= z[..., 3:] / 255; C[i] = cv2.resize(z, (max(dw // 4, 1), max(dh // 4, 1)), interpolation=cv2.INTER_AREA)
    z = C[i]; e = w / z.shape[1] / 4; return cv2.warpAffine(z, np.float32([[e, 0, (x + 300) / 4], [0, e, (y + 90) / 4]]), (390, 225))
A = tela(J["filmes"]["idle"]["q"][0]); pior = {}
for k, f in J["filmes"].items():
    T = [tela(q) for q in f["q"]]; d = np.array([np.abs(a - b).mean() for a, b in zip(T, T[1:])]); m = np.array([np.median(d[max(0, i - 4):i + 5]) for i in range(len(d))]); r = d / np.maximum(m, .5); bad = [(int(i), round(float(d[i]), 1), round(float(r[i]), 1)) for i in np.nonzero((r > 2.1) & (d > 1.6))[0]]
    print(f"{k:9s} {len(T):4d} quadros  salto médio {d.mean():.2f}  maior {d.max():.2f}  início/fim na pose A {np.abs(T[0]-A).mean():.1f}/{np.abs(T[-1]-A).mean():.1f}  trancos {bad}"); C.clear()
