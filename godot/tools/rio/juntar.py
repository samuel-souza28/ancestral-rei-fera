#!/usr/bin/env python3
"""Junta as quatro janelas pintadas (pintar.py) e grava o que o jogo usa: blocos do chão, água, zonas e máscara dos reflexos."""
import glob, gzip, json, os, sys
import cv2
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from forma import JANELAS, ORIG, RAIZ, Forma, liso
LW, LH = 8192, 3072
img = np.zeros((LH, LW, 4), np.float32); sd = np.full((LH, LW), -60, np.float32); prof = np.full((LH, LW), .03, np.float32)
corre = np.zeros((LH, LW), np.float32)
z = np.frombuffer(gzip.open(f"{ORIG}/river_zones.bin").read(), np.uint8).reshape(4600, 7835).copy()
xs = np.arange(LW, dtype=np.float32)
for j, (x0, y0, w, h, e0, e1) in JANELAS.items():
    d = np.load(f"/tmp/rio_{j}.npz")
    p = np.ones(LW, np.float32)
    if e0: p *= np.clip((xs - e0 + 20) / 40, 0, 1)
    if e1: p *= np.clip((e1 + 20 - xs) / 40, 0, 1)
    p[:x0] = 0; p[x0 + w:] = 0
    s = (slice(y0, y0 + h), slice(x0, x0 + w)); pw = p[x0:x0 + w][None]
    a = d["img"].astype(np.float32); k = a[..., 3:] / 255 * pw[..., None]
    img[s][..., :3] += a[..., :3] * k; img[s][..., 3:] += k
    du = pw[0] >= .5
    for g, n in ((sd, "sd"), (prof, "prof"), (corre, "corre")):
        g[y0:y0 + h, x0:x0 + w][:, du] = d[n].astype(np.float32)[:, du]
    x1 = min(x0 + w, 7835); q = z[y0:y0 + h, x0:x1]; q[:, du[:x1 - x0]] = d["zona"][:, :x1 - x0][:, du[:x1 - x0]]
img[..., :3] /= np.maximum(img[..., 3:], 1e-4); img[..., 3] = np.clip(img[..., 3], 0, 1) * 255
img = np.clip(img, 0, 255).astype(np.uint8)
for f in glob.glob(f"{RAIZ}/assets/rio/chao_*") + glob.glob(f"{RAIZ}/data/rio/agua_*"): os.remove(f)
F = Forma.__new__(Forma); F.zt = np.frombuffer(gzip.open(f"{ORIG}/river_zones.bin").read(), np.uint8).reshape(4600, 7835)
gp = lambda a, X, Y: cv2.remap(a, X.astype(np.float32), Y.astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
sd_, pr_, co_ = sd, prof, corre
chao, agua = [], []
for cy in range(0, LH, 512):
    for cx in range(0, LW, 512):
        b = img[cy:cy + 512, cx:cx + 512]
        if b[..., 3].max() > 6:
            cv2.imwrite(f"{RAIZ}/assets/rio/chao_{cx}_{cy}.png", cv2.cvtColor(b, cv2.COLOR_RGBA2BGRA)); chao.append([cx, cy])
        if sd[cy:cy + 512, cx:cx + 512].max() > 0:
            X, Y = np.meshgrid(cx + np.arange(257) * 2., cy + np.arange(257) * 2.)
            q = np.clip(gp(sd_, X, Y) * 2.6 + 128, 0, 255).round().astype(np.uint8)
            X, Y = np.meshgrid(cx + np.arange(65) * 8., cy + np.arange(65) * 8.)
            s, c = F.coords(X, Y); s0 = np.floor(s[32, 32] / 2048) * 2048
            low = np.dstack([(s - s0) / 512, c / 512, gp(pr_, X, Y), gp(co_, X, Y)]).astype(np.float16)
            open(f"{RAIZ}/data/rio/agua_{cx}_{cy}.bin", "wb").write(q.tobytes() + low.tobytes()); agua.append([cx, cy])
json.dump({"chao": chao, "agua": agua}, open(f"{RAIZ}/data/rio/rio.json", "w"))
open(f"{RAIZ}/data/river_zones.bin", "wb").write(gzip.compress(z.tobytes(), 9, mtime=0))
# reflexos: máscara da água em células de 8 px; brilhos e plantas do fundo que ficaram fora da água saem
m = np.zeros((4600, 7840), np.uint8); m[:LH] = (sd[:, :7840] > 0) * 255
velha = cv2.imread(f"{ORIG}/water_mask.png", -1)
nova = cv2.resize(m, (980, 575), interpolation=cv2.INTER_AREA)
if velha.ndim == 3:
    a = velha.copy(); a[..., :3] = nova[..., None]; nova = a
cv2.imwrite(f"{RAIZ}/assets/refl/water_mask.png", nova)
dentro = lambda x, y, k: 0 <= y < LH and 0 <= x < LW and sd[int(y), int(x)] > k
d = json.load(open(f"{ORIG}/refl.json")); n = len(d["points"]); d["points"] = [q for q in d["points"] if dentro(q[0], q[1], 6)]
json.dump(d, open(f"{RAIZ}/data/refl.json", "w"), separators=(",", ":")); print("brilhos", n, len(d["points"]))
d = json.load(open(f"{ORIG}/bed.json")); n = len(d["items"]); d["items"] = [q for q in d["items"] if dentro(q["x"], q["y"], 8) and corre[int(q["y"]), int(q["x"])] < .5]
json.dump(d, open(f"{RAIZ}/data/bed.json", "w"), separators=(",", ":")); print("fundo", n, len(d["items"]))
v = cv2.resize(img[..., :3], None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
print("blocos", len(chao), "agua", len(agua))
