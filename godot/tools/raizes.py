#!/usr/bin/env python3
"""Fatia as raízes por profundidade: cada faixa entra na fila de desenho na altura em que encosta no chão, então o Jin
(e qualquer bicho) passa na frente das de trás e atrás das da frente. O tronco e a copa ficam no pé da árvore.
Também marca onde a raiz é grossa o bastante para barrar o passo.
Lê tools/arvores/{nome}_tronco_inteiro.png; grava assets/arvores/{nome}_{tronco,raizes,gemas,gemas_raizes}.png e data/raizes.json"""
import os, json, base64, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
A = R + "assets/arvores/"; T = R + "tools/arvores/"
info = json.load(open(R + "data/arvores.json"))
el = lambda a: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (a, a))
sai = {}
for n, i in info.items():
    g = n == "angelim"
    ALT, FX, GROSSA, ABRE = (28, 13, 74, 15) if g else (22, 24, 62, 9)             # altura da raiz, faixa, corrida que já é tronco, espessura mínima que barra
    tr = cv2.imread(T + n + "_tronco_inteiro.png", -1)
    cp = cv2.imread(A + n + "_copa.png", -1)[..., 3]
    h, w = tr.shape[:2]
    (px, py), (rx, ry) = i["pe"], i["raio"]
    al = tr[..., 3]
    m = al > 24
    y0 = int(py - ry * 1.15)
    fim = np.zeros((h, w), np.float32); ini = np.zeros((h, w), np.float32)
    for x in range(w):
        ys = np.nonzero(m[y0:, x])[0] + y0
        if not len(ys): continue
        for r in np.split(ys, np.nonzero(np.diff(ys) > 1)[0] + 1):
            a = r[0]
            while a > 0 and m[a - 1, x]: a -= 1
            ini[r, x] = a; fim[r, x] = r[-1] + 1
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.minimum(fim, yy + ALT)
    d = cv2.medianBlur(d, 5)
    grosso = (fim - ini) > GROSSA
    raiz = m & (yy >= y0) & (cp < 90) & ~(grosso & (yy < py - ALT))
    raiz &= ~((np.abs(d - py) < FX / 2) & grosso)                                   # o miolo fica com o tronco
    k = np.where(raiz, np.floor((d - py) / FX), 999).astype(int)
    ks = [q for q in sorted(set(k[raiz].ravel())) if (k == q).sum() > 40]
    sobra = raiz & ~np.isin(k, ks); raiz &= ~sobra
    # emenda sem fresta: cada pedaço entra 2 px por baixo do vizinho que é desenhado depois
    ordem = np.where(raiz, (k + .5) * FX, np.where(m, 0, 1e6))                      # tronco = 0 (o pé)
    def peca(q):
        meu = (raiz & (k == q)) if q is not None else (m & ~raiz)
        v = (q + .5) * FX if q is not None else 0
        e = cv2.dilate(meu.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        s = meu | (e & (ordem > v) & (ordem < 1e6))
        return s if q is not None else (s | (al <= 24) & (e | (yy < y0)))
    ge = cv2.imread(T + n + "_gemas_inteiras.png") if os.path.exists(T + n + "_gemas_inteiras.png") else None
    def so(img, s): o = img.copy(); o[~s, -1 if img.shape[2] == 4 else slice(None)] = 0; return o      # só o alfa: cor preta na beira vira risco
    base = peca(None)
    cv2.imwrite(A + n + "_tronco.png", so(tr, base))
    ped = []
    for q in ks:
        s = peca(q); ys, xs = np.nonzero(s)
        ped.append((q, s, xs.min(), xs.max() + 1, ys.min(), ys.max() + 1))
    # folha única com as faixas empilhadas
    W = max(p[3] - p[2] for p in ped) + 4; H = sum(p[5] - p[4] + 4 for p in ped)
    fo = np.zeros((H, W, 4), np.uint8); fg = np.zeros((H, W, 3), np.uint8); y = 2; fx = []
    dono = np.where(raiz, k, 999)
    for q, s, a, b, c, e in ped:
        fo[y:y + e - c, 2:2 + b - a] = so(tr, s)[c:e, a:b]
        tg = False
        if ge is not None:
            z = so(ge, cv2.dilate((dono == q).astype(np.uint8), np.ones((3, 3))) > 0)[c:e, a:b]
            fg[y:y + e - c, 2:2 + b - a] = z; tg = bool(z.max() > 40)
        fx.append({"r": [2, int(y), int(b - a), int(e - c)], "x": int(a), "y": int(c), "d": round(float((q + .5) * FX), 1), "g": tg})
        y += e - c + 4
    cv2.imwrite(A + n + "_raizes.png", fo)
    if ge is not None:
        cv2.imwrite(A + n + "_gemas.png", so(ge, ~raiz)); cv2.imwrite(A + n + "_gemas_raizes.png", fg)
    # o que barra o passo: a parte da raiz que está no chão (o topo dela fica no ar e só esconde)
    s = cv2.morphologyEx(((al > 150)).astype(np.uint8), cv2.MORPH_OPEN, el(ABRE)) > 0
    esp = fim - ini
    s &= (yy >= ini + np.minimum(esp * .42, ALT * .8)) & (yy >= py - ry) & ~(grosso & (yy < py - ry * .40)) & (yy > 0)
    s |= (((xx - px) / (rx * (.42 if g else .40))) ** 2 + ((yy - py) / (ry * (.52 if g else .42))) ** 2) < 1
    s &= (cv2.dilate((cp > 90).astype(np.uint8), np.ones((13, 13), np.uint8)) == 0) | (yy > py - ry * .4)
    s = cv2.morphologyEx(s.astype(np.uint8), cv2.MORPH_CLOSE, el(27 if g else 13)) > 0      # sem frestas onde o Jin possa entalar
    C = 4
    hh, ww = (h - y0) // C, w // C
    b = s[y0:y0 + hh * C, :ww * C].reshape(hh, C, ww, C).mean((1, 3)) > .5
    # cantinhos onde o pé (7 px do mundo para cada lado) cabe mas de onde não sai: fecha
    pd = int(np.ceil(7 / (1.28 if g else .5 if n in ("macieira", "laranjeira", "pereira") else .66) / C))
    B = cv2.copyMakeBorder(b.astype(np.uint8), 8, 8, 8, 8, cv2.BORDER_CONSTANT)
    liv = (cv2.dilate(B, np.ones((1, 2 * pd + 1), np.uint8)) == 0).astype(np.uint8)
    _, lb = cv2.connectedComponents(liv, connectivity=4)
    b = b | (cv2.dilate(((lb != lb[0, 0]) & (liv > 0)).astype(np.uint8), np.ones((1, 2 * pd + 1), np.uint8)) > 0)[8:-8, 8:-8]
    sai[n] = {"faixas": fx, "col": {"c": C, "y0": y0, "w": ww, "h": hh, "b": base64.b64encode(np.packbits(b.ravel(), bitorder="little").tobytes()).decode()}}
    print(n, len(fx), "faixas", fo.shape)
    if n in ("angelim", "ambar1"):
        v = np.full((h, w, 3), 90, np.uint8); cor = np.random.default_rng(3).integers(60, 255, (80, 3))
        for q in ks: v[k == q] = cor[q + 20]
        v[m & ~raiz] = (60, 60, 60); u = v.copy(); u[s] = (0, 0, 255)
        cv2.imwrite(f"/tmp/rz_{n}.png", np.hstack([v[y0 - 60:], u[y0 - 60:]]))
json.dump(sai, open(R + "data/raizes.json", "w"), separators=(",", ":"))
