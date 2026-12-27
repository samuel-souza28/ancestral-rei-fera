#!/usr/bin/env python3
"""Recorta os rostos dos NPCs das folhas do Gemini (fundo magenta #FF00FF).

Uso: python3 tools/retratos.py PASTA_DAS_FOLHAS [folha ...]
Cada folha-N.(jpg|png) tem uma linha por personagem e cinco colunas:
indiferente, pensativo, alegre, satisfeito, insatisfeito.
Sai em assets/retratos/<nome>_<expressao>.png, 256 px de altura, base do busto no pé
e o rosto na mesma posição nas cinco expressões (mesma janela relativa à célula).
Nada é redesenhado: só o magenta sai, com a cor da borda desfeita da mistura.
"""
import os
import sys

import numpy as np
from PIL import Image
import cv2

FOLHAS = {
    1: ["iris", "brena", "rosa", "bento"],
    2: ["dalia", "otto", "zaira", "aurelio"],
    3: ["magno", "serena", "fausto", "gilma"],
    4: ["umber", "lana", "marta", "damiao"],
    5: ["celeste", "tomas", "kael", "nina"],
    6: ["valdemar", "otaviano", "helena", "aurora"],
    7: ["cassio", "silvano", "nico", "teo"],
    8: ["bia", "caio", "livia", "mila"],
    9: ["jupiter"],
}
EXPR = ["indiferente", "pensativo", "alegre", "satisfeito", "insatisfeito"]
ALT = 256
AQUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = os.path.join(AQUI, "assets", "retratos")


def _dilata(m, it):
    return cv2.dilate(m.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=it) > 0


def tira_magenta(rgb):
    c = rgb.astype(np.float32)
    m = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]          # quanto do magenta está misturado
    a = 1.0 - np.clip((m - 24.0) / (228.0 - 24.0), 0.0, 1.0)
    a[a < 0.05] = 0.0
    fundo = np.array([255.0, 0.0, 255.0], np.float32)
    k = np.maximum(a, 1e-3)[..., None]
    f = (c - (1.0 - a[..., None]) * fundo) / k               # desfaz a mistura na borda
    f = np.clip(f, 0, 255)
    # o que sobrou de rosa na borda (só onde encosta no fundo)
    borda = (_dilata(a < 0.98, 2)) & (a > 0)
    sobra = np.clip(np.minimum(f[..., 0], f[..., 2]) - f[..., 1], 0, None)
    tira = np.where(borda, sobra * 0.9, 0)
    f[..., 0] -= tira
    f[..., 2] -= tira
    # ilhas pequenas (ruído do JPG) saem
    n, lab, st, _ = cv2.connectedComponentsWithStats((a > 0.3).astype(np.uint8), 8)
    for i in range(1, n):
        if st[i, cv2.CC_STAT_AREA] < 400:
            a[lab == i] = 0
    a = np.where(_dilata(a > 0.3, 2), a, 0)
    return np.dstack([np.clip(f, 0, 255), a * 255]).astype(np.uint8)


def recorta(caminho, nomes):
    im = np.asarray(Image.open(caminho).convert("RGB"))
    H, W = im.shape[:2]
    rgba = tira_magenta(im)
    a = rgba[..., 3] > 40
    lin = len(nomes)
    ch, cw = H / lin, W / 5.0
    n, lab, st, _ = cv2.connectedComponentsWithStats(a.astype(np.uint8), 8)
    celulas = {}
    for i in range(1, n):
        x, y, w, h = st[i, 0], st[i, 1], st[i, 2], st[i, 3]
        s = (slice(y, y + h), slice(x, x + w))
        cy = (s[0].start + s[0].stop) / 2.0
        cx = (s[1].start + s[1].stop) / 2.0
        r, c = min(lin - 1, int(cy / ch)), min(4, int(cx / cw))
        celulas.setdefault((r, c), []).append((i, s))
    feitos = []
    for r, nome in enumerate(nomes):
        partes = []
        for c in range(5):
            l = celulas.get((r, c), [])
            if not l:
                partes.append(None)
                continue
            mask = np.isin(lab, [i for i, _ in l])
            ys, xs = np.nonzero(mask)
            y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
            topo = ys < y0 + 0.35 * (y1 - y0)                 # a cabeça manda no alinhamento (a mão do pensativo não)
            hc = xs[topo].mean()
            partes.append((mask, y0, y1, x0, x1, hc))
        ok = [p for p in partes if p]
        if not ok:
            continue
        alt = max(p[2] - p[1] for p in ok) + 2
        meia = max(max(p[5] - p[3], p[4] - p[5]) for p in ok) + 4
        s = ALT / float(alt)
        for c, p in enumerate(partes):
            if p is None:
                continue
            mask, y0, y1, x0, x1, hc = p
            px = rgba.copy()
            px[..., 3] = np.where(_dilata(mask, 3), px[..., 3], 0)
            Y1 = int(y1) + 1
            Y0 = Y1 - int(alt)
            X0 = int(round(hc - meia))
            X1 = int(round(hc + meia))
            tela = np.zeros((Y1 - Y0, X1 - X0, 4), np.uint8)   # fora da folha fica transparente
            sy0, sy1, sx0, sx1 = max(0, Y0), min(H, Y1), max(0, X0), min(W, X1)
            tela[sy0 - Y0:sy1 - Y0, sx0 - X0:sx1 - X0] = px[sy0:sy1, sx0:sx1]
            corte = Image.fromarray(tela, "RGBA")
            w = max(1, int(round(corte.width * s)))
            # escala com alfa pré-multiplicado: nada de franja escura na borda
            pre = np.asarray(corte).astype(np.float32)
            pre[..., :3] *= pre[..., 3:4] / 255.0
            g = Image.fromarray(pre.astype(np.uint8), "RGBA").resize((w, ALT), Image.LANCZOS)
            q = np.asarray(g).astype(np.float32)
            al = q[..., 3:4] / 255.0
            q[..., :3] = np.where(al > 0, q[..., :3] / np.maximum(al, 1e-3), 0)
            out = Image.fromarray(np.clip(q, 0, 255).astype(np.uint8), "RGBA")
            dest = os.path.join(SAI, "%s_%s.png" % (nome, EXPR[c]))
            out.save(dest, optimize=True)
            feitos.append(dest)
    return feitos


def _cinza(rgba):
    a = rgba[..., 3:4].astype(np.float32) / 255.0
    c = rgba[..., :3].astype(np.float32) * a + 128.0 * (1 - a)
    return cv2.cvtColor(c.astype(np.uint8), cv2.COLOR_RGB2GRAY)


def troca(caminho, alvos):
    """Folha de correções: uma linha só, cada rosto substitui alvos[i] e é encaixado (escala e posição)
    sobre o indiferente do mesmo personagem, para não pular quando a expressão troca."""
    im = np.asarray(Image.open(caminho).convert("RGB"))
    H, W = im.shape[:2]
    rgba = tira_magenta(im)
    n, lab, st, _ = cv2.connectedComponentsWithStats((rgba[..., 3] > 40).astype(np.uint8), 8)
    cw = W / float(len(alvos))
    grupos = {}
    for i in range(1, n):
        cx = st[i, 0] + st[i, 2] / 2.0
        grupos.setdefault(min(len(alvos) - 1, int(cx / cw)), []).append(i)
    orb = cv2.ORB_create(4000)
    for c, alvo in enumerate(alvos):
        mask = np.isin(lab, grupos.get(c, []))
        ys, xs = np.nonzero(mask)
        src = rgba.copy()
        src[..., 3] = np.where(_dilata(mask, 3), src[..., 3], 0)
        src = src[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        nome = alvo.split("_")[0]
        ref = np.asarray(Image.open(os.path.join(SAI, nome + "_indiferente.png")).convert("RGBA"))
        rh, rw = ref.shape[:2]
        # primeiro chute: mesma altura de busto; depois o ORB acerta escala e posição pelo rosto
        k0 = rh / float(src.shape[0])
        src0 = cv2.resize(src, (max(1, int(src.shape[1] * k0)), rh), interpolation=cv2.INTER_AREA)
        k1, k2 = orb.detectAndCompute(_cinza(src0), None)
        r1, r2 = orb.detectAndCompute(_cinza(ref), None)
        M = None
        if k2 is not None and r2 is not None:
            bf = cv2.BFMatcher(cv2.NORM_HAMMING, crossCheck=True)
            ms = sorted(bf.match(k2, r2), key=lambda m: m.distance)[:400]
            if len(ms) >= 8:
                a = np.float32([k1[m.queryIdx].pt for m in ms])
                b = np.float32([r1[m.trainIdx].pt for m in ms])
                M, inl = cv2.estimateAffinePartial2D(a, b, method=cv2.RANSAC, ransacReprojThreshold=4.0)
                print("%s: %d pares, %d bons, escala %.3f" % (alvo, len(ms), int(inl.sum()) if inl is not None else 0, np.hypot(M[0, 0], M[1, 0]) if M is not None else 0))
        if M is None:
            M = np.float32([[1, 0, (rw - src0.shape[1]) / 2.0], [0, 1, 0]])
            print("%s: sem encaixe pelo rosto, centralizado" % alvo)
        # alfa pré-multiplicado para não escurecer a borda
        pre = src0.astype(np.float32)
        pre[..., :3] *= pre[..., 3:4] / 255.0
        out = cv2.warpAffine(pre, M, (rw, rh), flags=cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_CONSTANT, borderValue=0)
        al = np.clip(out[..., 3:4], 0, 255) / 255.0
        out[..., :3] = np.where(al > 0, out[..., :3] / np.maximum(al, 1e-3), 0)
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(SAI, alvo + ".png"), optimize=True)


def main():
    if sys.argv[1] == "--troca":                    # --troca folha-10.jpg marta_insatisfeito,silvano_satisfeito,...
        troca(sys.argv[2], sys.argv[3].split(","))
        return
    pasta = sys.argv[1]
    quais = [int(x) for x in sys.argv[2:]] or list(FOLHAS)
    os.makedirs(SAI, exist_ok=True)
    for n in quais:
        for ext in ("jpg", "jpeg", "png", "webp"):
            p = os.path.join(pasta, "folha-%d.%s" % (n, ext))
            if os.path.exists(p):
                f = recorta(p, FOLHAS[n])
                print("folha %d: %d rostos" % (n, len(f)))
                break
        else:
            print("folha %d: não encontrada" % n)


if __name__ == "__main__":
    main()
