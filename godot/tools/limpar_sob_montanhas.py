#!/usr/bin/env python3
"""Tira dos dados do Bosque tudo o que ficaria em cima das cordilheiras novas (norte e leste).

As montanhas são desenhadas no chão (por baixo de árvores, plantas e bichos), então qualquer coisa com o
pé dentro delas apareceria flutuando em cima da pedra. Lê o mapa de níveis de cada cordilheira em
data/mountains.json e filtra: árvores, frutíferas, arbustos, plantas, capim alto, ninhos, colmeias,
insetos e pássaros ligados às árvores removidas.

Roda a partir dos originais guardados em --originais (para poder repetir sem perder nada).
Uso: python3 tools/limpar_sob_montanhas.py --originais pasta
"""
import gzip
import json
import os
import sys

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOVAS = ("norte", "nordeste", "leste", "cinza", "corredor")


def carrega_montanhas():
    out = []
    for m in json.load(open(f"{RAIZ}/data/mountains.json")):
        if m["name"] not in NOVAS:
            continue
        lv = np.frombuffer(gzip.decompress(open(f"{RAIZ}/data/mtn_{m['name']}.bin", "rb").read()), np.uint8)
        out.append((m, lv.reshape(m["h"], m["w"])))
    return out


MTN = []


def ocupado(x, y, margem=0.0):
    for dx, dy in ((0, 0), (-margem, 0), (margem, 0), (0, -margem), (0, margem)):
        px, py = x + dx, y + dy
        for m, lv in MTN:
            ix = int((px - m["x"]) // m["s"])
            iy = int((py - m["y"]) // m["s"])
            if 0 <= ix < m["w"] and 0 <= iy < m["h"] and lv[iy, ix] != 0:
                return True
    return False


def arvore_sob(t):
    w = float(t["w"])
    return any(ocupado(float(t["x"]) + f * w, float(t["y"]) - d, 6) for f in (-0.3, 0.0, 0.3) for d in (0, 24))


def main():
    orig = sys.argv[sys.argv.index("--originais") + 1]
    MTN.extend(carrega_montanhas())
    L = lambda n: json.load(open(os.path.join(orig, n)))
    rel = {}

    w = L("world.json")
    fora = [t for t in w["trees"] if arvore_sob(t)]
    tiradas = {(round(float(t["x"])), round(float(t["y"]))) for t in fora}
    w["trees"] = [t for t in w["trees"] if not arvore_sob(t)]
    rel["árvores"] = len(fora)
    n0 = len(w["fruitTrees"])
    w["fruitTrees"] = [f for f in w["fruitTrees"] if not ocupado(float(f["x"]), float(f["y"]), 30)]
    rel["frutíferas"] = n0 - len(w["fruitTrees"])
    n0 = len(w["bushes"])
    w["bushes"] = [b for b in w["bushes"] if not ocupado(float(b["x"]), float(b["y"]), 20)]
    rel["arbustos"] = n0 - len(w["bushes"])
    n0 = len(w["plants"])
    w["plants"] = [p for p in w["plants"] if not ocupado(float(p[0]), float(p[1]), 6)]
    rel["plantas"] = n0 - len(w["plants"])
    json.dump(w, open(f"{RAIZ}/data/world.json", "w"), separators=(",", ":"))

    fr = L("fruit.json")
    fr["trees"] = [f for f in fr["trees"] if not ocupado(float(f["x"]), float(f["y"]), 30)]
    json.dump(fr, open(f"{RAIZ}/data/fruit.json", "w"), separators=(",", ":"))

    def tirou(x, y):
        return (round(float(x)), round(float(y))) in tiradas

    ne = L("nests.json")
    n0 = len(ne["nests"])
    ne["nests"] = [n for n in ne["nests"] if not tirou(n["x"], n["y"])]
    rel["ninhos"] = n0 - len(ne["nests"])
    n0 = len(ne["hives"])
    ne["hives"] = [h for h in ne["hives"] if not ocupado(float(h["x"]), float(h["y"]), 40)]
    rel["colmeias"] = n0 - len(ne["hives"])
    json.dump(ne, open(f"{RAIZ}/data/nests.json", "w"), separators=(",", ":"))
    fa = L("fauna_static.json")
    fa["hives"] = [h for h in fa["hives"] if not ocupado(float(h["x"]), float(h["y"]), 40)]
    json.dump(fa, open(f"{RAIZ}/data/fauna_static.json", "w"), separators=(",", ":"))

    ins = L("insects.json")
    n0 = len(ins["list"])

    def inseto_ok(e):
        if ocupado(float(e.get("homeX", -1e9)), float(e.get("homeY", -1e9)), 10):
            return False
        for k in ("tree", "flower"):
            v = e.get(k)
            if isinstance(v, dict) and "x" in v:
                if (k == "tree" and tirou(v["x"], v["y"])) or ocupado(float(v["x"]), float(v["y"]), 10):
                    return False
        return True
    ins["list"] = [e for e in ins["list"] if inseto_ok(e)]
    ins["amber"] = [a for a in ins["amber"] if not tirou(a["x"], a["y"])]
    rel["insetos"] = n0 - len(ins["list"])
    json.dump(ins, open(f"{RAIZ}/data/insects.json", "w"), separators=(",", ":"))

    fl = L("fly.json")
    n0 = len(fl["list"])
    fl["list"] = [e for e in fl["list"] if not (isinstance(e.get("tree"), dict) and tirou(e["tree"]["x"], e["tree"]["y"]))
                  and not ocupado(float(e.get("homeX", -1e9)), float(e.get("homeY", -1e9)), 10)]
    rel["pássaros"] = n0 - len(fl["list"])
    json.dump(fl, open(f"{RAIZ}/data/fly.json", "w"), separators=(",", ":"))

    tg = L("tallgrass.json")
    n0 = len(tg["tufts"])
    tg["tufts"] = [t for t in tg["tufts"] if not ocupado(float(t[0]), float(t[1]), 6)]
    tg["patches"] = [p for p in tg["patches"] if not ocupado(float(p["x"]), float(p["y"]), 40)]
    rel["tufos de capim"] = n0 - len(tg["tufts"])
    json.dump(tg, open(f"{RAIZ}/data/tallgrass.json", "w"), separators=(",", ":"))
    print("removidos:", rel)


if __name__ == "__main__":
    main()
