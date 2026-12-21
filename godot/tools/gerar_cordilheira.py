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
    def __init__(self, nome):
        meta = {m["name"]: m for m in json.load(open(f"{RAIZ}/data/mountains.json"))}[nome]
        self.nome = nome
        self.W, self.H = meta["w"], meta["h"]
        self.stairs = meta["stairs"]
        self.img = np.array(Image.open(f"{RAIZ}/assets/mountains/{nome}.png").convert("RGBA"))
        raw = gzip.decompress(open(f"{RAIZ}/data/mtn_{nome}.bin", "rb").read())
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
def codigos(foot, fora, alt=2):
    """foot = máscara booleana do topo de um patamar. Devolve a grade de códigos (0 chão, 1 topo, 11 parede)
    com a parede de `alt` ladrilhos abaixo da borda sul do topo, e a profundidade de cada ladrilho de parede
    (d de 1 a alt). fora: lados que continuam além da borda ('cima', 'baixo', 'esq', 'dir')."""
    R, C = foot.shape
    g = np.zeros((R, C), np.int32)
    dep = np.zeros((R, C), np.int32)
    g[foot] = 1
    for x in range(C):
        for y in range(R):
            if not foot[y, x]:
                continue
            fim = (not foot[y + 1, x]) if y + 1 < R else ("baixo" not in fora)
            if fim:
                for d in range(1, alt + 1):
                    if y + d < R and g[y + d, x] < 1:
                        g[y + d, x] = 11
                        dep[y + d, x] = d
    return g, dep


def montar(nome, amostra, foot, escadas, fora, origem, alt, previa=None):
    """Cada patamar é desenhado como uma montanha de um nível só (o topo tem a mesma textura em todos os
    níveis) e as camadas são empilhadas: 1, depois 2 por cima, depois 3. A biblioteca usa só os ladrilhos
    do anel de fora da amostra (vizinhança com chão, topo 1, parede 1 e escada 1).
    alt[k] = altura da parede do patamar k em ladrilhos. A primeira e a última fileira da parede (e da
    escada) vêm da amostra pela vizinhança, como numa parede de 2; as do meio são o miolo (linhas 16 a 48)
    da coluna formada por essas duas, para o paredão crescer sem borda nem pé repetidos."""
    bib = Biblioteca(amostra, {0, 1, 11, 101})
    # pares de parede (fileira de cima e de baixo) da amostra, por vizinhança da de cima
    pares = {}
    for (kk, sx, sy) in bib.todos:
        if kk[4] == 11 and sy + 1 < amostra.ch and amostra.grid[sy + 1, sx] == 11:
            pares.setdefault(kk, []).append((sx, sy))
    R, C = foot[1].shape
    img = np.zeros((R * T, C * T, 4), np.uint8)
    lv = np.zeros((R * T, C * T), np.uint8)
    rnd = random.Random(SEMENTE + len(nome))
    meta_esc = []

    def pinta(cy, cx, ti, tl, k, eid):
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

    for k in (1, 2, 3):
        if not foot[k].any():
            continue
        H = alt[k]
        g, dep = codigos(foot[k], fora, H)
        eid = -np.ones((R, C), np.int32)
        for (cx, cy, ke) in escadas:
            if ke != k:
                continue
            j = len(meta_esc)
            for dy in range(H):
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

        escolha = {}
        meio = []
        for cy in range(R):
            for cx in range(C):
                d = dep[cy, cx]
                if g[cy, cx] in (11, 101) and 1 < d < H:
                    meio.append((cy, cx))
                    continue
                key = tuple(cod(cx + dx, cy + dy) for dy in (-1, 0, 1) for dx in (-1, 0, 1))
                # numa parede alta, a primeira fileira tem parede embaixo e a última parede em cima, como numa de 2
                if key == (0,) * 9:
                    continue
                h = (cx * 73856093) ^ (cy * 19349663) ^ rnd.randint(0, 1 << 20)
                (sx, sy), sk = bib.escolhe(key, h)
                escolha[(cy, cx)] = (sx, sy)
                ti, tl = amostra.ladrilho(sx, sy)
                pinta(cy, cx, ti, tl, k, eid)
        for (cy, cx) in meio:
            d = dep[cy, cx]
            top = escolha.get((cy - d + 1, cx))
            bot = escolha.get((cy + H - d, cx), top)
            if top is None:
                top = bot
            if top is None:
                continue
            # parede reta: outro par da amostra com a mesma vizinhança, para o miolo não repetir
            outros = pares.get(amostra.viz(*top), [])
            h = (cx * 2654435761 + cy * 97 + k) & 0xFFFFFF
            if len(outros) > 1 and amostra.viz(*top)[3] == amostra.viz(*top)[5]:
                top = outros[h % len(outros)]
                bot = (top[0], top[1] + 1)
            ti1, tl1 = amostra.ladrilho(*top)
            ti2, tl2 = amostra.ladrilho(*bot)
            o = (8, 12, 16, 20)[(h >> 8) % 4]
            ti = np.concatenate([ti1, ti2])[o:o + T]
            tl = np.concatenate([tl1, tl2])[o:o + T]
            pinta(cy, cx, ti, tl, k, eid)
    H_, W = lv.shape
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
        p = np.zeros((H_, W, 4), np.uint8)
        for v, c in cores.items():
            p[lv == v] = c
        p[lv >= 20] = (255, 230, 0, 255)
        Image.fromarray(p).save(f"{previa}/{nome}_niveis.png")
        bg = Image.new("RGBA", (W, H_), (60, 110, 55, 255))
        bg.alpha_composite(Image.fromarray(img))
        bg.save(f"{previa}/{nome}.png")
    return {"name": nome, "x": origem[0], "y": origem[1], "s": S, "w": W, "h": H_, "stairs": meta_esc, "segs": segs}


# ---------------------------------------------------------------- formas
def passeio(n, lo, hi, ini, rnd, trecho=(3, 7)):
    """sequência de inteiros entre lo e hi que muda de 1 em 1, em trechos de 3 a 7 colunas"""
    v, out = ini, []
    while len(out) < n:
        out += [v] * rnd.randint(*trecho)
        v = max(lo, min(hi, v + rnd.choice((-1, 1))))
    return out[:n]


LADO = T * S            # 64 px do mundo por ladrilho
ALT = {1: 3, 2: 4, 3: 4}  # altura das paredes (ladrilhos): patamar 1 com escadas, paredões 2 e 3
LESTE_X = 7808          # onde começa a cordilheira leste (a norte vai de 0 até aqui)
NORTE_Y = -4 * LADO     # a norte começa 4 fileiras acima do mundo: o topo do paredão fica fora da tela


def obstaculos():
    """para cada coluna de 64 px até LESTE_X: o y mais alto (mundo) da colina e da margem do rio/lago"""
    h = json.load(open(f"{RAIZ}/data/hill.json"))
    f = np.frombuffer(gzip.decompress(open(f"{RAIZ}/data/hill_flags.bin", "rb").read()), np.uint8)
    f = f.reshape(h["h"], h["w"]) & 1
    rz = np.frombuffer(gzip.decompress(open(f"{RAIZ}/data/river_zones.bin", "rb").read()), np.uint8)
    rz = rz.reshape(4600, 7835)
    C = LESTE_X // LADO
    lim = []
    for c in range(C):
        x0, x1 = c * LADO - 16, (c + 1) * LADO + 16
        y = 4600
        xs0, xs1 = max(0, x0 - h["ox"]), min(h["w"], x1 - h["ox"])
        if xs1 > xs0:
            ys = np.where(f[:, xs0:xs1].any(1))[0]
            if len(ys):
                y = min(y, h["oy"] + int(ys[0]))
        ys = np.where((rz[:1600, max(0, x0):min(7835, x1)] < 7).any(1))[0]
        if len(ys):
            y = min(y, int(ys[0]))
        lim.append(y)
    return lim


def norte(rnd):
    # x 0..LESTE_X, y -256..704 (4 fileiras escondidas acima do mundo). Até a colina (coluna 92): paredão
    # (patamar 2, topo fora da tela) e patamar 1 andável com escadas. Depois, por cima da colina e do lago
    # até a cordilheira leste, só o paredão, com o pé subindo onde a colina chega perto do topo do mundo.
    C = LESTE_X // LADO
    R = 15
    lim = obstaculos()
    fundo = lambda b, alt: (b + alt + 1) * LADO + NORTE_Y    # y do pé da parede do patamar que termina na fileira b
    FIM1 = 92
    b2 = passeio(C, 3, 4, 3, rnd)
    b1 = passeio(C, 10, 11, 10, rnd)
    for x in range(C):
        # patamar 1 fica 32 px longe do rio
        while b1[x] > 10 and fundo(b1[x], ALT[1]) > lim[x] - 32:
            b1[x] -= 1
        b2[x] = min(b2[x], b1[x] - 7)       # pelo menos 3 fileiras (192 px) para andar no patamar 1
        if x >= FIM1 - 4:
            b1[x] = -1 if x >= FIM1 else b1[x] - (x - (FIM1 - 4) + 1)
            if b1[x] < b2[x] + 5:
                b1[x] = -1
        if x >= FIM1:
            b2[x] = 3
            while b2[x] > 0 and fundo(b2[x], ALT[2]) > lim[x] - 24:
                b2[x] -= 1
    foot = {k: np.zeros((R, C), bool) for k in (1, 2, 3)}
    for x in range(C):
        foot[1][:b1[x] + 1, x] = b1[x] >= 0
        foot[2][:b2[x] + 1, x] = True
    # escadas para o patamar 1 onde a borda fica reta por 4 colunas
    escadas = []
    for alvo in (14, 40, 66):
        for x in range(alvo, alvo + 12):
            if x + 3 < C and len({b1[x + i] for i in range(-1, 3)}) == 1 and b1[x] >= 0:
                escadas.append((x, b1[x] + 1, 1))
                break
    return foot, escadas, {"cima", "esq", "dir"}, b2


def leste(rnd):
    # x LESTE_X..+1152, y 0..4600. Faixa toda de pedra cinza: o patamar 1 ocupa a faixa (menos a passagem) e
    # por cima dele vêm cristas do patamar 2 empilhadas (1 fileira de topo + paredão de 4), com o pé ondulado,
    # para a borda leste ser um paredão atrás do outro. Na passagem, a parede do patamar 1 e uma escada até
    # uma beirada do lado norte.
    C, R = 18, 72
    P0, P1 = 41, 49
    l1 = passeio(R, 0, 1, 0, rnd)
    r1 = passeio(R, 16, 17, 17, rnd)
    for y in range(8):                     # encosta na cordilheira norte no canto de cima
        l1[y] = 0
    foot = {k: np.zeros((R, C), bool) for k in (1, 2, 3)}
    for y in range(R):
        if P0 <= y <= P1:
            continue
        d = P0 - 1 - y if y < P0 else y - (P1 + 1)
        enc = max(0, 3 - d)
        foot[1][y, l1[y] + enc:r1[y] + 1 - enc] = True
    # cristas: começam a cada 5 fileiras, com o topo deslocado 0 ou 1 fileira por coluna
    def cristas(y0, y1):
        y = y0
        while y + 5 <= y1:
            o = passeio(C, 0, 1, rnd.randint(0, 1), rnd, (2, 5))
            for x in range(C):
                t = y + o[x]
                if t < min(y1 - 4, R):
                    foot[2][t, x] = True
            y += 5
    cristas(0, P0 - 3)          # até 2 fileiras do patamar 1 antes da parede da passagem
    cristas(P1 + 3, R + 5)      # depois da boca sul da passagem, até o fim (continua além do mundo)
    foot[2] &= foot[1]
    escadas = []
    for x in range(6, 12):                                 # da passagem para a beirada do patamar 1 ao norte
        if all(foot[1][P0 - 1, x + i] for i in (-1, 0, 1, 2)):
            escadas.append((x, P0, 1))
            break
    return foot, escadas, {"cima", "baixo"}


def main():
    previa = None
    if "--previa" in sys.argv:
        previa = sys.argv[sys.argv.index("--previa") + 1]
        os.makedirs(previa, exist_ok=True)
    dados = json.load(open(f"{RAIZ}/data/mountains.json"))
    # Samuel (21/12): só a montanha cinza; a marrom (topo verde liso) sai do jogo
    dados = [m for m in dados if m["name"] == "cinza"]
    dados[0]["x"] = 9600
    cinza = Amostra("cinza")
    rnd = random.Random(SEMENTE)
    f, e, fora, _ = norte(rnd)
    dados.append(montar("norte", cinza, f, e, fora, (0, NORTE_Y), ALT, previa))
    f, e, fora = leste(rnd)
    dados.append(montar("leste", cinza, f, e, fora, (LESTE_X, 0), ALT, previa))
    json.dump(dados, open(f"{RAIZ}/data/mountains.json", "w"), separators=(",", ":"))


if __name__ == "__main__":
    main()
