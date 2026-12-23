#!/usr/bin/env python3
"""Encaixa as árvores novas (arte_arvores.py) em tudo que depende da forma delas: tamanho e colisão (world.json), furo da copa
(data/sil), sombra do sol (assets/shadow, data/shadow_masks, data/shadow_trees.json), luz do âmbar à noite (assets/night, night.json),
raízes (fauna_static.json), ninhos, colmeias, pássaros, besouros, frutíferas e o angelim.
Parte sempre do retrato de antes da troca (tools/arvores/antes.json.gz); pode rodar quantas vezes quiser."""
import os, json, gzip, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
A = R + "assets/arvores/"
G = lambda a, s: cv2.GaussianBlur(np.float32(a), (0, 0), s)
ANT = R + "tools/arvores/antes.json.gz"
FS = ["world", "nests", "fly", "insects", "fruit", "shadow_trees", "night", "fauna_static", "giant", "giant_gsh"]
le = lambda n: json.load(open(R + f"data/{n}.json"))
if not os.path.exists(ANT):
    gzip.open(ANT, "wt").write(json.dumps({n: le(n) for n in FS}))
D = json.load(gzip.open(ANT, "rt"))
def grava(n): json.dump(D[n], open(R + f"data/{n}.json", "w"), separators=(",", ":"), ensure_ascii=False)
info = json.load(open(R + "data/arvores.json"))
# variante antiga -> variante que fica; as que sobraram usam as artes novas
TROCA = {1: 6, 3: 8, 7: 5}
ARTE = {0: "pinheiro", 2: "pinheiro_fino", 4: "salgueiro", 5: "carvalho", 6: "torta", 8: "ambar1", 9: "ambar2", 10: "ambar3"}
png = lambda n, k: cv2.imread(A + f"{n}_{k}.png", -1)
def alfas(n): return png(n, "copa")[..., 3], png(n, "tronco")[..., 3]
AL = {n: alfas(n) for n in info}
# ---------- mundo ----------
velho = {(t["x"], t["y"]): dict(t) for t in D["world"]["trees"]}
novo = {}
for t in D["world"]["trees"]:
    t["v"] = v = TROCA.get(t["v"], t["v"])
    i = info[ARTE[v]]
    e = t["h"] / i["h"]
    t["w"] = round(i["w"] * e, 2)
    t["cut"] = None
    t["pey"] = round(t["y"] - (i["h"] - i["pe"][1]) * e, 1)                    # pé do tronco: é ele que toca o chão
    rx, ry = i["raio"][0] * e * .50, i["raio"][1] * e * .46
    t["poly"] = [[round(t["x"] + rx * np.cos(a), 1), round(t["pey"] - 2 + ry * np.sin(a), 1)] for a in np.linspace(0, 2 * np.pi, 20, endpoint=False)]
    novo[(t["x"], t["y"])] = t
grava("world")
# ---------- silhueta, sombra, raízes ----------
st = {x["v"]: x for x in D["shadow_trees"]["trees"]}
cor = (40, 38, 24)
for v, n in {**ARTE, 20: "macieira", 21: "laranjeira", 22: "pereira"}.items():
    c, tr = AL[n]
    al = np.maximum(c, tr)
    h, w = al.shape
    b = np.packbits(al.ravel() > 40, bitorder="little").tobytes()
    gzip.open(R + f"data/sil/sil_{v}.bin", "wb").write(w.to_bytes(2, "little") + h.to_bytes(2, "little") + b)
    P, W0, H0 = 14, round(w / 4), round(h / 4)
    m = cv2.copyMakeBorder(cv2.resize(al, (W0, H0), interpolation=cv2.INTER_AREA), P, P, P, P, cv2.BORDER_CONSTANT)
    m = np.uint8(np.clip((G(m, 1.6) - 60) * 2.0, 0, 255))
    cv2.imwrite(R + f"assets/shadow/tree_{v}.png", np.dstack([np.full_like(m, k) for k in cor] + [m]))
    H, W = m.shape
    gzip.open(R + f"data/shadow_masks/mask_{v}.bin", "wb").write(W.to_bytes(2, "little") + H.to_bytes(2, "little") + m.tobytes())
    st[v] = {"v": v, "W": W, "H": H, "P": P, "W0": W0, "H0": H0, "artW": w, "artH": h, "fy0": 0, "fy1": h - 1, "cut": None, "src": "novas"}
    if v >= 20: continue
    y0 = int(info[n]["pe"][1] - info[n]["raio"][1])
    ro = []
    for y in range(y0, h):
        xs = np.nonzero(tr[y] > 110)[0]
        ro.append([int(xs[0]), int(xs[-1])] if len(xs) else None)
    D["fauna_static"]["roots"][v] = {"W": w, "H": h, "y0": y0, "rows": ro}
D["shadow_trees"]["trees"] = [st[v] for v in sorted(st) if v not in TROCA]
grava("shadow_trees"); grava("fauna_static")
# ---------- âmbar à noite ----------
PAD = 28
for v in (8, 9, 10):
    n = ARTE[v]
    borda = lambda m: cv2.copyMakeBorder(np.float32(m), PAD, PAD, PAD, PAD, cv2.BORDER_CONSTANT)
    m = borda(cv2.imread(R + f"tools/arvores/{n}_gemas_mascara.png", 0)) / 255
    t = png(n, "tronco"); art = borda(t[..., :3]); tr = borda(t[..., 3]) / 255; cp = borda(png(n, "copa")[..., 3]) / 255
    H, W = m.shape
    lu = np.clip(art.max(2) / 190, .15, 1.2)
    q, lb, s, ce = cv2.connectedComponentsWithStats((m > .4).astype(np.uint8))
    luz = []
    mx = max(s[1:, 4].max(), 1)
    for k in range(1, q):
        if s[k, 4] >= 14: luz.append([round((ce[k][0] - PAD) / (W - 2 * PAD), 4), round((ce[k][1] - PAD) / (H - 2 * PAD), 4), round(float(np.clip(.25 + .5 * np.sqrt(s[k, 4] / mx), .25, .75)), 3)])
    hal = np.clip(G(m, 9) * 3.2, 0, 1)
    img = {"g0": (np.float32([40, 128, 232]) * np.ones((H, W, 3)) * np.clip(lu, .5, 1)[..., None], np.clip(m + G(m, 3) * .35, 0, 1) * .85),
           "g1": (np.float32([96, 196, 255]) * np.ones((H, W, 3)) * np.clip(lu, .6, 1)[..., None], np.clip(m + G(m, 4) * .7, 0, 1)),
           "rim": (np.float32([52, 142, 240]) * lu[..., None], hal * tr * (1 - cp) * (1 - m) * .75),
           "spill": (np.float32([44, 132, 245]) * np.ones((H, W, 3)), np.clip(G(m, 24) * 3.6, 0, 1) * .34)}
    am = {"FW": W, "FH": H, "lights": luz, "leaf": {"x": 0, "y": 0, "w": 0, "h": 0, "W": W, "H": H}, "spillWH": [W, H]}
    for k, (c, a) in img.items():
        ys, xs = np.nonzero(a > .008)
        x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        cv2.imwrite(R + f"assets/night/amber_{k}_{v}.png", np.uint8(np.clip(np.dstack([c, a * 255]), 0, 255))[y0:y1, x0:x1])
        am[k] = {"x": int(x0), "y": int(y0), "w": int(x1 - x0), "h": int(y1 - y0), "W": W, "H": H}
        if k == "spill": am["nb"] = [int(x0), int(y0), int(x1), int(y1)]
    D["night"]["amber"][str(v)] = am
grava("night")
# ---------- bichos: cada ponto vai para a folha ou o galho mais perto ----------
def na_copa(t, x, y, fundo=7.0, so_copa=True):
    """ponto do mundo mais perto de (x, y) bem dentro da folhagem"""
    n = ARTE[t["v"]]; i = info[n]; e = t["h"] / i["h"]
    c, tr = AL[n]
    m = (c > 128) if so_copa else (np.maximum(c, tr) > 128)
    d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5) * e
    ys, xs = np.nonzero(d >= min(fundo, d.max() * .8))
    px, py = t["x"] - t["w"] / 2 + (xs + .5) * e, t["y"] - t["h"] + (ys + .5) * e
    k = np.argmin((px - x) ** 2 + (py - y) ** 2)
    return float(px[k]), float(py[k])
for g in D["nests"]["nests"]:
    t = novo[(g["x"], g["y"])]
    for q in g["n"]: q["x"], q["y"] = na_copa(t, q["x"], q["y"], 16)
for h in D["nests"]["hives"]:
    if h["kind"] != "hang": continue
    t = min(novo.values(), key=lambda t: abs(t["x"] - h["x"]) + (abs(t["y"] - t["h"] * .5 - h["y"])))
    n = ARTE[t["v"]]; e = t["h"] / info[n]["h"]; c = AL[n][0] > 128                 # pende da beira de baixo da copa, longe do tronco
    lado = 1 if h["x"] > t["x"] else -1
    best = None
    for f in np.linspace(.22, .40, 30):
        cx = int((.5 + lado * f) * c.shape[1]); ys = np.nonzero(c[:, cx])[0]
        if len(ys) and (best is None or ys[-1] > best[1]): best = (cx, ys[-1])
    h["x"] = t["x"] - t["w"] / 2 + best[0] * e
    folha = t["y"] - t["h"] + best[1] * e
    h["y"] = folha - 6
    h["len"] = 12.0
    h["sy"] = t["pey"] + 1
grava("nests")
for a in D["fly"]["list"]:
    if not a.get("tree"): continue
    t = novo.get((a["tree"]["x"], a["tree"]["y"]))
    if t is None: continue
    x, y = na_copa(t, a["homeX"], a["homeY"], 9)
    a["launchX"] += x - a["homeX"]; a["launchY"] += y - a["homeY"]; a["homeX"], a["homeY"] = x, y
    a["tree"]["sy"] = t["pey"]
grava("fly")
for t in D["insects"]["amber"]: t["w"] = novo[(t["x"], t["y"])]["w"]
D["insects"]["amber"] = [{k: t[k] for k in ("x", "y", "w", "h")} for t in D["world"]["trees"] if t["v"] >= 8]
for a in D["insects"]["list"]:
    if "tree" not in a or "paths" not in a: continue
    t = novo[(a["tree"]["x"], a["tree"]["y"])]; e = t["h"] / info[ARTE[t["v"]]]["h"]; rx, ry = [k * e for k in info[ARTE[t["v"]]]["raio"]]
    a["tree"]["sy"] = t["pey"]
    P = []
    for an in (170, 150, 130, 112, 68, 50, 30, 10):                                    # do tronco para a ponta de cada raiz da frente
        c, s = np.cos(np.radians(an)), np.sin(np.radians(an))
        p0 = [t["x"] + c * rx * .10, t["pey"] - 58 * e]; p2 = [t["x"] + c * rx * .70, t["pey"] + s * ry * .70]
        P.append({"a": p0, "c": [t["x"] + c * rx * .28, t["pey"] - 12 * e + s * ry * .2], "b": p2})
    a["paths"] = P
grava("insects")
# ---------- frutíferas ----------
F = D["fruit"]
ESC = .5
F["novas"] = []
rg = np.random.default_rng(5)
for n in ("macieira", "laranjeira", "pereira"):
    i = info[n]
    F["novas"].append({"nome": n, "esc": ESC, "w": i["w"] * ESC, "h": i["h"] * ESC, "pe": i["pe"], "base": i["base"], "rx": i["raio"][0] * ESC * .42, "ry": i["raio"][1] * ESC * .42})
def espalha(n, q, dist, fundo, y0, y1):
    c = (AL[n][0] > 128).astype(np.uint8); d = cv2.distanceTransform(c, cv2.DIST_L2, 5); i = info[n]
    ys, xs = np.nonzero(d > fundo); k = (ys > i["h"] * y0) & (ys < i["h"] * y1); ys, xs = ys[k], xs[k]
    r = []
    for _ in range(4000):
        if len(r) >= q: break
        j = rg.integers(len(ys)); p = (xs[j], ys[j])
        if all(np.hypot(p[0] - a, (p[1] - b) * 1.2) > dist for a, b in r): r.append(p)
    return [((x - i["pe"][0]) * ESC, (y - i["pe"][1]) * ESC) for x, y in r]
for t in F["trees"]:
    n = F["novas"][int(t["kind"])]["nome"]
    ids, fl = [f[4] for f in t["fruits"]], [f[2] for f in t["flowers"]]
    ps = espalha(n, len(ids) + 3, 62, 16, .16, .66)
    t["fruits"] = [[round(x, 2), round(y - 9, 2), round(x, 2), round(y, 2), ids[k % len(ids)]] for k, (x, y) in enumerate(ps)] if ids else []
    ps = espalha(n, len(fl), 50, 12, .05, .7)
    t["flowers"] = [[round(x, 2), round(y, 2), fl[k]] for k, (x, y) in enumerate(ps)]
grava("fruit")
# ---------- angelim ----------
L = 1300
i = info["angelim"]; e = L / i["w"]; Hh = int(round(i["h"] * e))
big = lambda k: cv2.resize(png("angelim", k), (L, Hh), interpolation=cv2.INTER_CUBIC)
cp, tr = big("copa"), big("tronco")
def sobre(b, f):
    a, c = f[..., 3:].astype(np.float32) / 255, b[..., 3:].astype(np.float32) / 255
    o = a + c * (1 - a)
    return np.uint8(np.clip(np.dstack([(f[..., :3] * a + b[..., :3] * c * (1 - a)) / np.maximum(o, 1e-3), o * 255]), 0, 255))
cv2.imwrite(R + "assets/giant/base.png", sobre(tr, cp)); cv2.imwrite(R + "assets/giant/leaf.png", cp)
b = png("angelim", "base"); b = cv2.resize(b, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC); cv2.imwrite(R + "assets/giant/soil.png", b)
g = D["giant"]["G"]
pex, pey = i["pe"][0] * e, i["pe"][1] * e; rx, ry = [k * e for k in i["raio"]]
fim = int(np.nonzero(cp[..., 3].max(1) > 20)[0].max()) + 2
D["giant"]["G"] = {"x": g["x"], "y": g["y"], "w": L, "h": Hh, "cx": round(pex), "swayY": fim, "cvw": L, "cvh": Hh, "pey": round(pey, 1),
    "solo": [round(i["base"][0] * e, 1), round(i["base"][1] * e, 1)]}
c = 8; cols = L // c + 1; y0 = int((pey - ry * 1.1) // c * c); rows = (Hh - y0) // c + 1
bits = np.zeros((rows, cols), np.uint8); front = [-1] * cols
for q in range(cols):
    X = q * c + 4
    for r_ in range(rows):
        Y = y0 + r_ * c + 4
        if ((X - pex) / (rx * .50)) ** 2 + ((Y - pey) / (ry * .56)) ** 2 < 1: bits[r_, q] = 1
    if abs(X - pex) < rx * 1.05:
        k = np.nonzero(bits[:, q])[0]
        front[q] = int(k.max()) if len(k) else int((pey - y0) // c)
D["giant"]["COL"] = {"y0": y0, "c": c, "rows": rows, "cols": cols, "bits": np.packbits(bits.ravel()).tolist(), "front": front}
grava("giant")
al = np.maximum(cp[..., 3], tr[..., 3]); W0, H0, P = L // 4, Hh // 4, 46
m = cv2.copyMakeBorder(cv2.resize(al, (W0, H0), interpolation=cv2.INTER_AREA), P, P, P, P, cv2.BORDER_CONSTANT); m = np.uint8(np.clip((G(m, 1.8) - 50) * 1.8, 0, 255))
cv2.imwrite(R + "assets/giant/shadow_round.png", np.dstack([np.full_like(m, k) for k in cor] + [m]))
D["giant_gsh"].update({"W": W0 + 2 * P, "H": H0 + 2 * P, "P": P, "W0": W0, "H0": H0}); grava("giant_gsh")
print("ok", {v: len([t for t in D["world"]["trees"] if t["v"] == v]) for v in ARTE}, "angelim", D["giant"]["G"])
