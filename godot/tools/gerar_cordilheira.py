#!/usr/bin/env python3
"""Cordilheiras do Bosque de Âmbar (norte e leste) montadas com as peças das montanhas do jogo.

As duas montanhas que já existem (cinza e marrom, pack LPC Mountains 2) são feitas de ladrilhos de 32 px
nativos (ampliados x2 no mundo). Este script aprende com elas qual ladrilho vai em cada situação: para cada
ladrilho da amostra guarda o "código" da célula e das 8 vizinhas (0 chão, 1..3 topo, 11..13 parede do
patamar 1..3, escada) e, para um desenho novo de patamares, escolhe o ladrilho cuja vizinhança é igual (ou a
mais parecida). Junto com a arte copia o mapa de níveis por pixel (colisão, escadas) e gera os trechos de
pedra que cobrem o Jin (segs), na mesma regra das montanhas originais.

Regras do desenho (iguais às das amostras): cada patamar tem o topo e, abaixo da borda sul do topo, uma
parede de 2 ladrilhos; as escadas têm 2 x 2 ladrilhos dentro da parede.

Saída: assets/mountains/<nome>.png, data/mtn_<nome>.bin e as entradas em data/mountains.json.
Uso: python3 tools/gerar_cordilheira.py [--previa pasta]
"""
import gzip
import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
T = 32          # ladrilho nativo
S = 2           # escala no mundo
SEMENTE = 71931


# ---------------------------------------------------------------- amostras
def canon(c, stairs):
    """código da célula para comparar vizinhanças: escada vira 100 + patamar de cima"""
    if c >= 20:
        return 100 + int(stairs[c - 20]["b"])
    return int(c)


class Amostra:
    def __init__(self, nome, pasta=None):
        """pasta: lê de tools/<pasta> (png, bin e json da montanha) em vez dos dados do jogo"""
        if pasta:
            meta = json.load(open(f"{RAIZ}/tools/{pasta}/{nome}.json"))
            png, binf = f"{RAIZ}/tools/{pasta}/{nome}.png", f"{RAIZ}/tools/{pasta}/mtn_{nome}.bin"
        else:
            meta = {m["name"]: m for m in json.load(open(f"{RAIZ}/data/mountains.json"))}[nome]
            png, binf = f"{RAIZ}/assets/mountains/{nome}.png", f"{RAIZ}/data/mtn_{nome}.bin"
        self.nome = nome
        self.meta = meta
        self.W, self.H = meta["w"], meta["h"]
        self.stairs = meta["stairs"]
        self.img = np.array(Image.open(png).convert("RGBA"))
        raw = gzip.decompress(open(binf, "rb").read())
        self.lv = np.frombuffer(raw, np.uint8).reshape(self.H, self.W)
        self.cw, self.ch = self.W // T, self.H // T
        g = np.zeros((self.ch, self.cw), np.int32)
        for cy in range(self.ch):
            for cx in range(self.cw):
                b = self.lv[cy * T:(cy + 1) * T, cx * T:(cx + 1) * T]
                v, n = np.unique(b, return_counts=True)
                g[cy, cx] = canon(int(v[np.argmax(n)]), self.stairs)
        self.grid = g

    def viz(self, cx, cy):
        out = []
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                x, y = cx + dx, cy + dy
                out.append(int(self.grid[y, x]) if 0 <= x < self.cw and 0 <= y < self.ch else 0)
        return tuple(out)

    def ladrilho(self, cx, cy):
        return (self.img[cy * T:(cy + 1) * T, cx * T:(cx + 1) * T],
                self.lv[cy * T:(cy + 1) * T, cx * T:(cx + 1) * T])


PESO = (1, 3, 1, 3, 12, 3, 1, 3, 1)


class Biblioteca:
    def __init__(self, amostra, permitidos=None):
        self.a = amostra
        self.exatos = {}
        self.todos = []
        for cy in range(amostra.ch):
            for cx in range(amostra.cw):
                img, _ = amostra.ladrilho(cx, cy)
                k = amostra.viz(cx, cy)
                if img[..., 3].max() == 0 and k == (0,) * 9:
                    continue
                if permitidos is not None and not set(k) <= permitidos:
                    continue
                self.exatos.setdefault(k, []).append((cx, cy))
                self.todos.append((k, cx, cy))
        self.faltas = 0

    def escolhe(self, k, h):
        c = self.exatos.get(k)
        if c:
            return c[h % len(c)], k
        self.faltas += 1
        melhor, mk, md = None, None, 1e9
        for kk, cx, cy in self.todos:
            if kk[4] != k[4] and not (k[4] >= 100 and kk[4] >= 100):
                continue
            d = sum(PESO[i] for i in range(9) if kk[i] != k[i])
            if d < md:
                md, melhor, mk = d, (cx, cy), kk
        if melhor is None:
            for kk, cx, cy in self.todos:
                d = sum(PESO[i] for i in range(9) if kk[i] != k[i])
                if d < md:
                    md, melhor, mk = d, (cx, cy), kk
        return melhor, mk


# ---------------------------------------------------------------- desenho dos patamares
def codigos(foot, fora):
    """foot[k] = máscara booleana do topo do patamar k (1..3, aninhados). Devolve a grade de códigos com
    as paredes de 2 ladrilhos abaixo da borda sul de cada topo. fora: lados que continuam além da borda
    ('cima', 'baixo', 'esq', 'dir')."""
    R, C = foot[1].shape
    g = np.zeros((R, C), np.int32)
    for k in (1, 2, 3):
        g[foot[k]] = k
    for k in (1, 2, 3):
        f = foot[k]
        for x in range(C):
            for y in range(R):
                if not f[y, x]:
                    continue
                if y + 1 < R:
                    fim = not f[y + 1, x]
                else:
                    fim = "baixo" not in fora
                if fim:
                    for d in (1, 2):
                        if y + d < R and g[y + d, x] < k:
                            g[y + d, x] = 10 + k
    return g


def montar(nome, amostra, foot, escadas, fora, origem, previa=None):
    """Cada patamar é desenhado como uma montanha de um nível só (o topo tem a mesma textura em todos os
    níveis) e as camadas são empilhadas: 1, depois 2 por cima, depois 3. A biblioteca usa só os ladrilhos
    do anel de fora das amostras (vizinhança com chão, topo 1, parede 1 e escada 1)."""
    bib = Biblioteca(amostra, {0, 1, 11, 101})
    R, C = foot[1].shape
    img = np.zeros((R * T, C * T, 4), np.uint8)
    lv = np.zeros((R * T, C * T), np.uint8)
    rnd = random.Random(SEMENTE + len(nome))
    meta_esc = []
    for k in (1, 2, 3):
        g = codigos({1: foot[k], 2: np.zeros_like(foot[k]), 3: np.zeros_like(foot[k])}, fora)
        eid = -np.ones((R, C), np.int32)
        for (cx, cy, ke) in escadas:
            if ke != k:
                continue
            j = len(meta_esc)
            for dy in (0, 1):
                for dx in (0, 1):
                    assert g[cy + dy, cx + dx] == 11, (nome, cx, cy, k, g[cy + dy, cx + dx])
                    g[cy + dy, cx + dx] = 101
                    eid[cy + dy, cx + dx] = j
            meta_esc.append({"a": k - 1, "b": k, "ax": 0, "ay": -1})

        def cod(x, y):
            if y < 0 and "cima" in fora:
                y = 0
            if y >= R and "baixo" in fora:
                y = R - 1
            if x < 0 and "esq" in fora:
                x = 0
            if x >= C and "dir" in fora:
                x = C - 1
            if 0 <= x < C and 0 <= y < R:
                return int(g[y, x])
            return 0

        for cy in range(R):
            for cx in range(C):
                key = tuple(cod(cx + dx, cy + dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
                if key == (0,) * 9:
                    continue
                h = (cx * 73856093) ^ (cy * 19349663) ^ rnd.randint(0, 1 << 20)
                (sx, sy), sk = bib.escolhe(key, h)
                ti, tl = amostra.ladrilho(sx, sy)
                blk = np.zeros_like(tl)
                for v in np.unique(tl):
                    c = canon(int(v), amostra.stairs)
                    if c == 1:
                        out = k
                    elif c == 11:
                        out = 10 + k
                    elif c == 101:
                        j = eid[cy, cx]
                        if j < 0:
                            for dy in (-1, 0, 1):
                                for dx in (-1, 0, 1):
                                    y2, x2 = cy + dy, cx + dx
                                    if 0 <= y2 < R and 0 <= x2 < C and eid[y2, x2] >= 0:
                                        j = eid[y2, x2]
                        out = 20 + j if j >= 0 else 10 + k
                    else:
                        out = 0
                    blk[tl == v] = out
                y0, x0 = cy * T, cx * T
                a = ti[..., 3:4].astype(np.float32) / 255.0
                dst = img[y0:y0 + T, x0:x0 + T].astype(np.float32)
                rgb = ti[..., :3] * a + dst[..., :3] * (1 - a)
                al = ti[..., 3:4] + dst[..., 3:4] * (1 - a)
                img[y0:y0 + T, x0:x0 + T] = np.concatenate([rgb, al], -1).clip(0, 255).astype(np.uint8)
                m = blk != 0
                lv[y0:y0 + T, x0:x0 + T][m] = blk[m]
    H, W = lv.shape
    # trechos de pedra acima de cada nível (mtnOverlay): patamar mais alto ou escada que leva acima de L
    nv = np.where((lv >= 1) & (lv <= 3), lv, np.where((lv >= 11) & (lv <= 13), lv - 10, 0))
    segs = []
    for L in range(3):
        m = nv > L
        for i, s in enumerate(meta_esc):
            if s["b"] > L:
                m |= lv == 20 + i
        col = []
        for x in range(W):
            c = m[:, x]
            d = np.diff(np.concatenate([[0], c.astype(np.int8), [0]]))
            ini = np.where(d == 1)[0]
            fim = np.where(d == -1)[0]
            r = []
            for a, b in zip(ini, fim):
                r += [int(a), int(b)]
            col.append(r)
        segs.append(col)
    Image.fromarray(img).save(f"{RAIZ}/assets/mountains/{nome}.png", optimize=False)
    open(f"{RAIZ}/data/mtn_{nome}.bin", "wb").write(gzip.compress(lv.tobytes(), 9))
    print(f"{nome}: {C} x {R} ladrilhos, {len(meta_esc)} escadas, {bib.faltas} ladrilhos sem par exato, biblioteca {len(bib.exatos)} vizinhanças")
    if previa:
        cores = {0: (0, 0, 0, 0), 1: (90, 200, 90, 255), 2: (140, 230, 140, 255), 3: (200, 255, 200, 255),
                 11: (120, 60, 40, 255), 12: (160, 80, 50, 255), 13: (200, 110, 60, 255)}
        p = np.zeros((H, W, 4), np.uint8)
        for v, c in cores.items():
            p[lv == v] = c
        p[lv >= 20] = (255, 230, 0, 255)
        Image.fromarray(p).save(f"{previa}/{nome}_niveis.png")
    return {"name": nome, "x": origem[0], "y": origem[1], "s": S, "w": W, "h": H, "stairs": meta_esc, "segs": segs}


# ---------------------------------------------------------------- formas
def passeio(n, lo, hi, ini, rnd, trecho=(3, 7)):
    """sequência de inteiros entre lo e hi que muda de 1 em 1, em trechos de 3 a 7 colunas"""
    v, out = ini, []
    while len(out) < n:
        out += [v] * rnd.randint(*trecho)
        v = max(lo, min(hi, v + rnd.choice((-1, 1))))
    return out[:n]


def norte(rnd):
    # x 0..5888 (até a colina da saída), y 0..640; o rio chega a y ~700 entre x 1500 e 3500
    C, R = 92, 10
    b1 = passeio(C, 5, 6, 6, rnd)              # última linha do topo do patamar 1
    b2 = passeio(C, 1, 3, 2, rnd)              # do patamar 2 (paredão, sem escada)
    for x in range(C):
        b2[x] = min(b2[x], b1[x] - 3)
    b3 = [-1] * C                              # picos do patamar 3 onde o 2 é mais fundo
    x = 6
    while x < C - 12:
        if b2[x] >= 3 and all(b2[x + i] >= 3 for i in range(4)):
            for i in range(rnd.randint(4, 7)):
                if x + i < C and b2[x + i] >= 3:
                    b3[x + i] = 0
            x += 12
        x += 1
    # ponta leste arredondada, antes da colina
    for i, x in enumerate(range(C - 6, C)):
        b3[x] = -1
        b2[x] = min(b2[x], 1 - i)
        b1[x] = min(b1[x], 5 - i)
    foot = {k: np.zeros((R, C), bool) for k in (1, 2, 3)}
    for x in range(C):
        foot[1][:b1[x] + 1, x] = b1[x] >= 0
        foot[2][:b2[x] + 1, x] = b2[x] >= 0
        foot[3][:b3[x] + 1, x] = b3[x] >= 0
    # escadas para o patamar 1 onde a borda fica reta por 4 colunas
    escadas = []
    for alvo in (14, 40, 66):
        for x in range(alvo, alvo + 12):
            if x + 3 < C and len({b1[x + i] for i in range(-1, 3)}) == 1:
                escadas.append((x, b1[x] + 1, 1))
                break
    return foot, escadas, {"cima", "esq"}


def leste(rnd):
    # x 7840..8992 (as montanhas cinza e marrom foram para o leste para dar lugar), y 0..4600, com a
    # passagem no meio (y ~2624..3072). Núcleo alto no meio, patamares dos lados, bordas onduladas.
    C, R = 18, 72
    P0, P1 = 41, 48
    l1 = passeio(R, 0, 2, 1, rnd)
    r1 = passeio(R, 15, 17, 16, rnd)
    l2 = passeio(R, 4, 6, 5, rnd)
    r2 = passeio(R, 12, 14, 13, rnd)
    l3 = passeio(R, 8, 9, 8, rnd)
    r3 = passeio(R, 10, 11, 10, rnd)
    picos = [(4, 22), (52, 68)]
    foot = {k: np.zeros((R, C), bool) for k in (1, 2, 3)}
    for y in range(R):
        if P0 <= y <= P1:
            continue
        # perto da passagem cada patamar recua, para aparecer acima da parede do de baixo
        d = P0 - 1 - y if y < P0 else y - (P1 + 1)          # distância até a passagem
        enc = max(0, 3 - d)                                 # cantos arredondados na boca da passagem
        foot[1][y, l1[y] + enc:r1[y] + 1 - enc] = True
        lim2 = 6 if y < P0 else 2
        if d >= lim2:
            foot[2][y, l2[y]:r2[y] + 1] = True
        lim3 = 9 if y < P0 else 5
        if d >= lim3 and any(a <= y < b for a, b in picos):
            foot[3][y, l3[y]:r3[y] + 1] = True
    for k in (2, 3):
        foot[k] &= foot[1]
    foot[3] &= foot[2]
    escadas = []
    for x in range(6, 12):                                 # da passagem para o patamar 1 do trecho norte
        if all(foot[1][P0 - 1, x + i] for i in (-1, 0, 1, 2)):
            escadas.append((x, P0, 1))
            break
    return foot, escadas, {"cima", "baixo"}


def forma_de(amostra):
    """patamares e escadas de uma montanha pronta (para redesenhar a mesma forma com outras peças): o topo
    do patamar k cobre o topo dos níveis >= k, as paredes dos níveis > k e as escadas que sobem acima de k"""
    g = amostra.grid
    foot = {}
    for k in (1, 2, 3):
        f = ((g >= k) & (g <= 3)) | ((g >= 10 + k + 1) & (g <= 13)) | (g >= 100 + k + 1)
        foot[k] = f
    escadas = []
    for b in (1, 2, 3):
        ys, xs = np.where(g == 100 + b)
        if len(ys):
            escadas.append((int(xs.min()), int(ys.min()), b))
    return foot, escadas


def main():
    previa = None
    if "--previa" in sys.argv:
        previa = sys.argv[sys.argv.index("--previa") + 1]
        os.makedirs(previa, exist_ok=True)
    dados = json.load(open(f"{RAIZ}/data/mountains.json"))
    # Samuel (21/12): só pedra cinza. A cordilheira leste e a montanha marrom do corredor (x 12300) mantêm a
    # forma e os tamanhos da 0.9.16, desenhadas com as peças da cinza. A marrom original fica em tools/forma_marrom.
    dados = [m for m in dados if m["name"] == "cinza"]
    dados[0]["x"] = 9600
    cinza = Amostra("cinza")
    rnd = random.Random(SEMENTE)
    f, e, fora = norte(rnd)
    dados.append(montar("norte", cinza, f, e, fora, (0, 0), previa))
    f, e, fora = leste(rnd)
    dados.append(montar("leste", cinza, f, e, fora, (7840, 0), previa))
    marrom = Amostra("marrom", "forma_marrom")
    f, e = forma_de(marrom)
    dados.append(montar("corredor", cinza, f, e, set(), (marrom.meta["x"], marrom.meta["y"]), previa))
    json.dump(dados, open(f"{RAIZ}/data/mountains.json", "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
