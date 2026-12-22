#!/usr/bin/env python3
"""Fundo do pico da Torre: bancos de nuvens (mar de nuvens), serras ao longe, planície de Gaia vista do mirante e fiapos
de névoa. Tudo emenda na horizontal. A planície (terra.png) é provisória: vai dar lugar às folhas do reino nobre.
Uso: python3 tools/fundo_torre.py"""
import os
import cv2
import numpy as np
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = RAIZ + "/assets/torre/"
L = 2048
PAL = np.array([[118, 134, 184], [146, 164, 208], [182, 198, 228], [214, 225, 242], [240, 243, 247], [255, 250, 238]], np.float32)   # RGB


def liso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def tom(s, pal=PAL):
    p = np.clip(s, 0, .9999) * (len(pal) - 1)
    i = np.floor(p).astype(int)
    f = liso(.22, .78, p - i)[..., None]
    return pal[i] + (pal[np.minimum(i + 1, len(pal) - 1)] - pal[i]) * f


def onda(x, r, n, forca=1.):
    """relevo que emenda em L"""
    o = np.zeros_like(x, np.float32)
    for k in n:
        o += r.uniform(.5, 1) / k ** forca * np.sin(2 * np.pi * k * x / L + r.uniform(0, 6.28))
    return o


def tufo(cor, a, cx, cy, R, base, r):
    """um gomo de nuvem: bola com contorno ondulado, luz de cima e da esquerda"""
    m = int(R * 1.25) + 2
    y0, y1 = max(0, int(cy - m)), min(cor.shape[0], int(cy + m))
    if y1 <= y0:
        return
    xs = np.arange(int(cx - m), int(cx + m))
    X, Y = np.meshgrid((xs - cx) / R, (np.arange(y0, y1) - cy) / R)
    an, d = np.arctan2(Y, X), np.hypot(X, Y)
    f1, f2 = r.uniform(0, 6.28, 2)
    b = 1 + .030 * np.sin(an * 5 + f1) + .018 * np.sin(an * 9 + f2)
    q = d / b
    luz = (-X * .50 - Y * .86) / np.maximum(1, d)
    s = base + .24 * luz * np.minimum(1, q * 1.15)
    s += .05 * liso(.70, .95, q) * liso(.2, .5, luz)
    w = (1 - liso(1 - 2.2 / R, 1 + .4 / R, q)) * (1 - .92 * liso(.15, 1.05, Y))
    ii = xs % L
    w = w[..., None]
    cor[y0:y1][:, ii] = cor[y0:y1][:, ii] * (1 - w) + tom(s) * w
    a[y0:y1][:, ii] = np.maximum(a[y0:y1][:, ii], w[..., 0])


def banco(nome, h, crista, var, raio, sem, claro=0., rampa=None):
    r = np.random.default_rng(sem)
    x = np.arange(L, dtype=np.float32)
    o = onda(x, r, (1, 2, 3, 5, 7), .55)
    o = (o - o.min()) / np.ptp(o)
    topo = crista + var * (1 - o ** 1.3)
    if rampa:                                                    # só do lado leste: a crista desce até sumir a oeste
        topo = topo + rampa * (1 - liso(60, 900, x)) + rampa * liso(L - 50, L, x)
    cor, a = np.tile(PAL[2], (h, L, 1)).astype(np.float32), np.zeros((h, L), np.float32)
    montes = []
    for prof in np.arange(0, h - crista, raio * 1.15):           # montes inteiros, do fundo para a frente
        n = max(3, round(L / (raio * 4.6)))
        for i in range(n):
            cx = (i + .5 * (int(prof / raio) % 2) + r.uniform(-.28, .28)) * L / n
            montes.append((topo[int(cx) % L] + prof + r.uniform(-.35, .35) * raio, cx, raio * r.uniform(2.1, 3.4), raio * r.uniform(1.5, 2.4), prof / (h - crista)))
    for ty, cx, lx, ly, pf in sorted(montes):
        if rampa and ty > h - 20:
            continue
        g = []
        for _ in range(int(34 + 10 * lx / raio)):                # gomos em volta de uma cúpula
            u = r.uniform(-1, 1)
            alto = np.sqrt(max(0, 1 - u * u)) * r.uniform(.05, 1)
            R = raio * r.uniform(.34, .78) * (1.12 - .45 * abs(u))
            g.append((ty + ly * (1 - alto) + R * .8, cx + u * lx, R, .50 + claro - .20 * pf + .30 * (alto - .55) - .13 * u + r.normal(0, .02)))
        for cy, x0, R, b in sorted(g):
            tufo(cor, a, x0, cy, R, b, r)
    yy = np.arange(h)[:, None]
    a = np.maximum(a, liso(topo[None] + raio * 1.0, topo[None] + raio * 1.6, yy.astype(np.float32)))
    fu = liso(h * .84, h * .99, yy.astype(np.float32))[..., None]           # embaixo fica liso, para o banco da frente cobrir
    cor = cor * (1 - fu) + PAL[1] * .55 * fu + PAL[2] * .45 * fu
    if rampa:
        a = a * liso(0, 260, x) * liso(L, L - 60, x)
    grava(nome, cor, a)


def grava(nome, cor, a):
    im = np.dstack([cor[..., ::-1], a * 255]).clip(0, 255).round().astype(np.uint8)
    cv2.imwrite(SAI + nome + ".png", im)


def serras():
    r = np.random.default_rng(31)
    h = 300
    x = np.arange(L, dtype=np.float32)
    yy = np.arange(h, dtype=np.float32)[:, None]
    cor, a = np.zeros((h, L, 3), np.float32), np.zeros((h, L), np.float32)
    for cam, (base, amp, c) in enumerate(((120, 92, (150, 172, 214)), (175, 82, (126, 148, 196)))):
        p = np.zeros(L, np.float32)
        for i in range(11):                                       # picos: triângulos com quebra
            cx, l, f = r.uniform(0, L), r.uniform(90, 260), r.uniform(.45, 1)
            d = np.abs((x - cx + L / 2) % L - L / 2)
            p = np.maximum(p, f * np.clip(1 - d / l, 0, 1))
        p = p * amp + 5 * onda(x, r, (17, 29, 41, 63), .3)
        topo = base - p
        m = liso(-.8, .8, yy - topo[None])
        inc = np.gradient(cv2.GaussianBlur(p[None], (0, 0), 3)[0])
        v = (yy - topo[None])
        entorta = (v * .22 + 7 * np.sin(v * .16 + x[None] * .012)).astype(np.float32)
        lado = liso(-.16, .16, cv2.remap(np.tile(inc[None], (h, 1)).astype(np.float32), ((x[None] - entorta) % L).astype(np.float32), np.tile(yy, (1, L)), cv2.INTER_LINEAR))
        c0 = np.array(c, np.float32)
        q = c0 * .86 + (c0 * 1.10 - c0 * .86) * lado[..., None]
        neve = liso(.42, .52, p[None] / amp - v / amp * .9 + .07 * np.sin(x[None] * .13 + v * .2))
        q = q + (np.array([222, 232, 248]) * (.86 + .14 * lado[..., None]) - q) * neve[..., None] * .9
        hz = liso(0, 130, v)[..., None]
        q = q + (np.array([188, 206, 236]) - q) * hz * .85
        cor = cor * (1 - m[..., None]) + q * m[..., None]
        a = np.maximum(a, m)
    grava("serras", cor, a)


def terra():
    """planície de Gaia ao longe: faixas de campo, mata e um rio, tudo azulado pela distância"""
    r = np.random.default_rng(77)
    h = 420
    x = np.arange(L, dtype=np.float32)[None]
    yy = np.arange(h, dtype=np.float32)[:, None]
    t = yy / h
    cor = np.zeros((h, L, 3), np.float32) + np.array([168, 196, 214])
    n = 16
    for i in range(n):
        f = (i / n) ** 1.7
        y0 = 6 + f * h * .96
        o = onda(x[0], r, (1, 2, 3, 5, 8, 13), .6)[None] * (2 + 13 * f)
        m = liso(-1, 1, yy - y0 - o)[..., None]
        campo = np.array([[150, 186, 150], [138, 176, 132], [172, 190, 138], [122, 164, 130]][i % 4], np.float32)
        ar = np.array([176, 202, 226], np.float32)
        c = campo * (.35 + .55 * f) + ar * (.65 - .55 * f)
        d = yy - y0 - o
        c = c[None, None] * (1 + .05 * np.exp(-np.maximum(d, 0) / (2 + 6 * f)))[..., None]
        cor = cor * (1 - m) + c * m
        # bosques na linha do campo
        for _ in range(int(60 - 20 * f)):
            cx, R = r.uniform(0, L), r.uniform(1.6, 3.2) * (1 + 3.4 * f)
            g = int(r.integers(3, 9))
            for _ in range(g):
                ax = (cx + r.normal(0, R * 2.2)) % L
                ay = y0 + o[0, int(ax) % L] + r.uniform(0, 3 + 9 * f)
                mk = np.clip(1.2 - np.hypot(((np.arange(int(ax - 2 * R) - 1, int(ax + 2 * R) + 2) - ax) / R)[None], (np.arange(int(ay - 2 * R) - 1, int(ay + 2 * R) + 2)[:, None] - ay) / (R * .8)), 0, 1) > .2
                ys, xs = np.where(mk)
                ys, xs = ys + int(ay - 2 * R) - 1, (xs + int(ax - 2 * R) - 1) % L
                k = (ys >= 0) & (ys < h)
                ys, xs = ys[k], xs[k]
                cl = np.where((ys < ay - R * .15)[:, None], np.array([104, 150, 118]), np.array([78, 122, 108]))
                cor[ys, xs] = cl * (.40 + .5 * f) + ar * (.60 - .5 * f)
    # rio que serpenteia até o horizonte
    for y in range(8, h):
        f = y / h
        cx = 820 + 210 * np.sin(f * 5.2 + .6) * (.25 + f) + 60 * np.sin(f * 13)
        l = .8 + 15 * f ** 1.6
        xs = np.arange(int(cx - l) - 1, int(cx + l) + 2)
        w = np.clip(l - np.abs(xs - cx), 0, 1)[:, None]
        cor[y, xs % L] = cor[y, xs % L] * (1 - w) + (np.array([206, 226, 242]) - 26 * f) * w
    cor = cv2.GaussianBlur(cor, (0, 0), .6)
    grava("terra", cor, np.broadcast_to(liso(0, 10, yy), (h, L)))


def fiapos():
    for i in range(3):
        r = np.random.default_rng(200 + i)
        h, w = 200, 640
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        a = np.zeros((h, w), np.float32)
        for _ in range(26):
            cx, cy = r.normal(w / 2, w * .17), r.normal(h / 2, h * .09)
            rx, ry = r.uniform(50, 130), r.uniform(12, 34)
            a += r.uniform(.10, .26) * np.exp(-(((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2) * 1.6)
        a = np.clip(a, 0, 1) * liso(0, 70, np.minimum(xx, w - xx)) * liso(0, 30, np.minimum(yy, h - yy))
        s = np.clip(.95 - (yy - h * .4) / h * .7, 0, 1)
        grava(f"fiapo_{i}", tom(s), a)


if __name__ == "__main__":
    banco("nuvens_0", 600, 26, 60, 30, 11, .10)
    banco("nuvens_1", 660, 34, 100, 58, 12, .06)
    banco("nuvens_2", 860, 40, 130, 96, 13)
    banco("nuvens_leste", 420, 24, 50, 30, 21, .10, 380.)
    serras()
    terra()
    fiapos()
