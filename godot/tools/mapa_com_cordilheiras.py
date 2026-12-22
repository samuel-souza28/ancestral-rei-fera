#!/usr/bin/env python3
"""Desenha as cordilheiras (data/mountains.json) no mapa da área (assets/hud/worldmap.png, 3000 x 1761 para o
mapa de 7835 x 4600 da v508), como a colina já aparece nele. Só entram os pixels de pedra opacos (alfa >= 128),
copiados por cima: rodar de novo dá o mesmo resultado (para tirar uma cordilheira, volte antes o worldmap.png
original, do commit 037a578). Da cordilheira leste (x 7808) só a beirada cabe no mapa.
Uso: python3 tools/mapa_com_cordilheiras.py
"""
import gzip
import json
import os

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAP_W, MAP_H = 7835, 4600
NOMES = ("norte", "nordeste", "leste")


def main():
    mapa = Image.open(f"{RAIZ}/assets/hud/worldmap.png").convert("RGBA")
    W, H = mapa.size
    k = W / MAP_W
    base = np.array(mapa)
    for m in json.load(open(f"{RAIZ}/data/mountains.json")):
        if m["name"] not in NOMES or m["x"] >= MAP_W:
            continue
        pedra = Image.open(f"{RAIZ}/assets/mountains/{m['name']}.png").convert("RGBA")
        lw, lh = round(m["w"] * m["s"] * k), round(m["h"] * m["s"] * k)
        p = np.array(pedra.resize((lw, lh), Image.LANCZOS))
        x0, y0 = round(m["x"] * k), round(m["y"] * k)
        if x0 < 0 or y0 < 0:                      # parte acima ou à esquerda do mundo fica de fora
            p = p[max(0, -y0):, max(0, -x0):]
            x0, y0 = max(0, x0), max(0, y0)
        x1, y1 = min(W, x0 + p.shape[1]), min(H, y0 + p.shape[0])
        p = p[:y1 - y0, :x1 - x0]
        sel = p[..., 3] >= 128
        alvo = base[y0:y1, x0:x1]
        alvo[sel] = np.concatenate([p[..., :3], np.full(p.shape[:2] + (1,), 255, np.uint8)], -1)[sel]
        print(f"{m['name']}: {lw} x {lh} px em ({x0}, {y0}), {int(sel.sum())} pixels de pedra")
    Image.fromarray(base).convert(mapa.mode if mapa.mode != "P" else "RGBA").save(f"{RAIZ}/assets/hud/worldmap.png")


if __name__ == "__main__":
    main()
