#!/usr/bin/env python3
"""Acha, em cada quadro das folhas do Jin, os dois braceletes com a mão e a ombreira prateada.
Usado por tools/arte_ambar.py para vestir as Luvas e a Ombreira de Âmbar."""
import os, cv2, numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
WN = [14, 16, 16, 14, 16, 14, 16, 14]; RN = [24, 20, 24, 20, 20, 20, 24, 20]
def folhas():
    """nome -> (arquivo, célula, colunas, [(sequência, direção, [quadros])])"""
    F = {}
    for d in range(8):
        F[f"walk_{d}"] = (f"jin/walk_{d}.webp", 256, 4, [(d, list(range(WN[d])))]); F[f"run_{d}"] = (f"jin/run_{d}.webp", 256, 4, [(d, list(range(RN[d])))])
        F[f"idle_{d}"] = (f"jin/idle_{d}.webp", 256, 12, [(d, list(range(120)))])
    F["idle_first"] = ("jin/idle_first.webp", 256, 8, [(d, [d]) for d in range(8)])
    for n in ("jump", "cast_idle", "cast_walk"): F[n] = (f"jin/{n}.png", 256, 4, [(d, list(range(d * 4, d * 4 + 4))) for d in range(8)])
    for r, d in enumerate((0, 4, 2, 6)):
        for k in ("garras", "rugido", "olhar", "punhos", "pisadas"): F[f"r{r}_{k}"] = (f"feral/v510/r{r}_{k}.webp", 384, 4, [(d, list(range(16)))])
    F["feral"] = ("feral/feral.png", 384, 8, [(d, list(range(d * 8, d * 8 + 5))) for d in range(8)])
    return F
def le(f, c, cols):
    if "cast_" in f: f = "../tools/ambar/antes/" + os.path.basename(f)             # sem o cajado: a luva é desenhada por cima dele
    i = np.array(Image.open(R + "assets/" + f).convert("RGBA")); return lambda k: i[k // cols * c:k // cols * c + c, k % cols * c:k % cols * c + c]
EL = lambda k: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
def comps(m, amin):
    n, l, st, ce = cv2.connectedComponentsWithStats(np.uint8(m), connectivity=8); return [{"m": l == k, "a": int(st[k, 4]), "b": st[k, :4], "c": ce[k]} for k in range(1, n) if st[k, 4] >= amin]
def fivela(c, q):
    """a fivela e o laço ficam sobre o couro marrom do cinto e da alça; a mão, sobre a luva escura, a pele ou o metal"""
    if c["a"] > 200: return False
    r = (cv2.dilate(np.uint8(c["m"]), EL(9)) > 0) & ~c["m"] & (q[..., 3] > 120); h = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV); s, v = h[..., 1][r], h[..., 2][r]; vivo = v > 60
    return vivo.sum() > 5 and float((s[vivo] > 126).mean()) > .55
def cores(q):
    a = q[..., 3] > 120; h = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV); s, v = h[..., 1].astype(int), h[..., 2].astype(int); r, g, b = [q[..., k].astype(int) for k in range(3)]
    prata = a & (s < 52) & (v > 100); pele = a & (r > 190) & (g > 118) & (b > 84) & (b > r * .525) & (r - b > 42) & (r - b < 128) & (g - b > 12)
    couro = a & (v < 112) & (s < 128) & (s > 28) & (r >= b + 4) & (r > 34)          # luva escura
    cabelo = a & (r > 92) & (s > 105) & (r - b > 45) & ~pele
    return a, prata, pele, couro, cabelo, v
def cabeca(a, cabelo, pele):
    """retângulo da cabeça: a maior mancha de cabelo na metade de cima"""
    ys = np.nonzero(a.any(1))[0]; topo, pe = ys[0], ys[-1]; m = cabelo.copy(); m[topo + int((pe - topo) * .62):] = 0
    c = comps(cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, EL(5)), 60)
    if not c: return None
    k = max(c, key=lambda c: c["a"]); return k, topo, pe
# lugar da ombreira a partir do meio da cabeça (px da folha), por direção
OMB = {0: (-26, 86), 1: (-25, 80), 2: (20, 88), 3: (25, 89), 4: (26, 91), 5: (24, 90), 6: (4, 91), 7: (-12, 88)}
def acha(q, d, tras=False, caido=False):
    a, prata, pele, couro, cabelo, v = cores(q); cb = cabeca(a, cabelo, pele)
    if cb is None: return None
    k, topo, pe = cb; x, y, w, h = [int(t) for t in k["b"]]; cx = x + w / 2; H = pe - topo; ex = 1.12 if q.shape[0] == 384 and h > 95 else 1.
    P = comps(cv2.morphologyEx(np.uint8(prata), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)), 38); cand = []
    if q.shape[0] == 384:                                                                 # bracelete colado no risco de luz do golpe
        for c in [c for c in P if c["a"] > 1100]:
            P += [e for e in comps(cv2.morphologyEx(cv2.morphologyEx(np.uint8(c["m"] & prata & (v < 198)), cv2.MORPH_OPEN, EL(3)), cv2.MORPH_CLOSE, EL(9)) * np.uint8(prata), 130) if e["a"] < 800 and e["c"][1] > y + 70 and d in (2, 6) and (e["c"][0] - cx) * (1 if d == 2 else -1) > 0]
    for c in P:
        bx, by, bw, bh = c["b"]; dx, dy = c["c"][0] - cx, c["c"][1] - y; m = c["m"] & prata; c["cl"] = float((v[m] > 196).mean()) if m.any() else 0; c["d"] = (dx, dy)
        if (v[m] > 238).mean() > .5 or c["a"] > 1100: continue
        if q.shape[0] == 384 and c["a"] < .46 * bw * bh and (q[..., 3] < 90)[(cv2.dilate(np.uint8(c["m"]), EL(5)) > 0) & ~c["m"]].mean() > .5: continue                            # riscos de luz dos golpes
        if dy < 66 and abs(dx) < w / 2 - 6 and c["a"] < 120: continue                     # olhos e brilho do cabelo
        if bw > 2.2 * bh and (c["cl"] < .25 or bw > 3 * bh or abs(dx) < 32) and dy > 100: continue        # barra da túnica
        if c["cl"] < .1 and bw > 1.3 * bh and dy > 112 and abs(dx) < 40: continue
        if c["cl"] < .09 and dy > 143 * H / 232 and H > 190: continue
        if abs(dx) < 12 and c["a"] < 130 and c["cl"] < .26 and dy < 100: continue         # gola
        cand.append(c)
    e_ = 1.15 if q.shape[0] == 384 and w > 92 else 1.; o = (OMB[d][0] * e_, OMB[d][1] * e_); om = None
    if cand:
        f = lambda c: np.hypot(c["d"][0] - o[0], c["d"][1] - o[1]); k2 = min((c for c in cand if (c["a"] > (100 if d != 3 else 45) if d != 2 else 45 < c["a"] < 170)), key=f, default=None)
        if k2 is not None and f(k2) < {2: 12, 3: 13}.get(d, 26): om = k2
    if caido:                                                                             # caindo ou deitado: o rosto é a pele mais perto do cabelo
        ce = np.float32(k["c"] if caido is True else caido); fs = [c for c in comps(pele, 90) if np.hypot(*(np.float32(c["c"]) - ce)) < max(w, h) * .8]
        if fs: f = min(fs, key=lambda c: np.hypot(*(np.float32(c["c"]) - ce)) - .05 * min(c["a"], 500)); pele = pele & ~(cv2.dilate(np.uint8(f["m"]), EL(9)) > 0)
    for c in comps(pele, 45):                                                             # o rosto não é mão: tem cabelo em volta
        r = (cv2.dilate(np.uint8(c["m"]), EL(9)) > 0) & ~c["m"] & a; dx, dy = abs(c["c"][0] - cx), c["c"][1] - y; pelo = float(cabelo[r].mean()) if r.any() else 0
        if dx < w * (.46 if e_ == 1. else .27) and dy < 92 * e_ and c["a"] < 2600 and ((dy < 66 * e_ and dx < w * .40 and c["a"] > 170) or (pelo > .20 and dy > 30)) and not (tras is True and dy < 60 and c["a"] < 170): pele = pele & ~(cv2.dilate(np.uint8(c["m"]), EL(5)) > 0)
    maos = [c for c in comps(cv2.morphologyEx(np.uint8(pele & ~cv2.erode(np.uint8(cabelo), np.ones((3, 3), np.uint8)).astype(bool)), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), 14)
            if not fivela(c, q) and not (abs(c["c"][0] - cx) < w * (.36 if e_ == 1. else .30) and c["c"][1] < y + (74 if e_ == 1. else 100)) and not (c["b"][1] < y + 40 and c["a"] < 30)]
    br = []
    if tras and (d in (2, 6) or tras == "corre" and d in (1, 7)):                                                                # bracelete do braço de trás, escuro
        s = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV)[..., 1]; esc = a & (s < 58) & (v > 56) & (v < 135) & ~cv2.dilate(np.uint8(sum([c["m"] for c in cand], np.zeros(a.shape, bool))), EL(5)).astype(bool)
        for c in comps(cv2.morphologyEx(np.uint8(esc), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)), 110):
            dx, dy = c["c"][0] - cx, c["c"][1] - y
            perto = (cv2.dilate(np.uint8(c["m"]), EL(29)) > 0) & pele & (np.mgrid[0:a.shape[0], 0:a.shape[1]][0] > y + 74 * e_)
            if perto.sum() < 14 and tras != "corre": continue
            if 72 * e_ < dy < 140 * e_ and abs(dx) > 14 and c["b"][3] > c["b"][2] * .75 and c["a"] < 760 and not (c["a"] < 200 and any(np.hypot(*(c["c"] - k_["c"])) < 20 for k_ in cand)): cand.append(c)
    for c in cand:
        if c is om or c["a"] < 38: continue
        dx, dy = c["c"][0] - cx, c["c"][1] - y
        if q.shape[0] == 256 and not caido and d == 2 and dy < 98 and abs(dx) < (34 if tras else 16) and c["a"] < 260: continue                  # gola
        if q.shape[0] == 256 and not caido and dy > (112 if d in (2, 6) else 134) and (q[..., 2].astype(int) - q[..., 0])[c["m"]].mean() > 6.5: continue          # barra azulada da túnica
        ys, xs = np.nonzero(c["m"]); pp = np.float32([xs, ys]).T - np.float32(c["c"]); ev = np.linalg.eigh(pp.T @ pp)[1][:, 1]
        dist = cv2.distanceTransform(np.uint8(~c["m"]), cv2.DIST_L2, 5); best = None
        for t in maos:
            e = dist[t["m"]].min(); r = np.hypot(*(t["c"] - c["c"]))
            vv = (t["c"] - c["c"]) / max(r, 1); nota = r - .08 * min(t["a"], 250) + 26 * abs(vv[0] * ev[1] - vv[1] * ev[0]) * (c["a"] > 170)
            if e < 19 and r < 46 and (best is None or nota < best[0]): best = (nota, t)
        if c["a"] < 75 and not best: continue
        br.append({"c": c["c"], "m": c["m"], "a": c["a"], "mao": best[1] if best else None})
    livres = [t for t in maos if not any(b["mao"] is t for b in br) and t["a"] >= 40]
    br = sorted(br, key=lambda b: -b["a"] - (200 if b["mao"] else 0))[:2]
    return {"cab": (cx, y, w, h), "omb": om, "br": br, "livres": livres, "topo": topo, "alt": H, "pele": pele, "couro": couro, "cabelo": cabelo, "a": a, "prata": prata}
