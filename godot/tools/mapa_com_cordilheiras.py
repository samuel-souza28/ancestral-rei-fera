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
    q = 0
    for bx, by in json.load(open(f"{RAIZ}/data/mtn_blocos.json")):
        if bx >= MAP_W or by >= MAP_H or by + 512 <= 0:
            continue
        x0, y0 = round(bx * k), round(by * k)
        x1, y1 = round((bx + 512) * k), round((by + 512) * k)
        p = np.array(Image.open(f"{RAIZ}/assets/mountains/b_{bx}_{by}.png").convert("RGBA").resize((x1 - x0, y1 - y0), Image.LANCZOS))
        p = p[max(0, -y0):H - y0, max(0, -x0):W - x0]
        x0, y0 = max(0, x0), max(0, y0)
        alvo = base[y0:y0 + p.shape[0], x0:x0 + p.shape[1]]
        a = p[..., 3:].astype(np.float32) / 255
        alvo[..., :3] = (p[..., :3] * a + alvo[..., :3] * (1 - a)).round().astype(np.uint8)
        q += 1
    print(q, "blocos no mapa da área")
    Image.fromarray(base).convert(mapa.mode if mapa.mode != "P" else "RGBA").save(f"{RAIZ}/assets/hud/worldmap.png")


if __name__ == "__main__":
    main()
