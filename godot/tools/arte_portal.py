#!/usr/bin/env python3
"""Portal do teleporte a partir da arte do Gemini (tools/torre/portal.jpg, só o apagado). A luz é toda criada aqui:
portal.png  = pedras sem o magenta (2 pontos por px do mundo)
portal_luz.png = mapa para scripts/portal.gdshader: R sulcos do piso, G clarão nas lajes e nas pedras, B distância do meio.
Uso: python3 tools/arte_portal.py"""
import os
import cv2
import numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAI = R + "/assets/torre/"
K = .42
CX, CY, RX, KY = 672., 922., 428., .60              # piso: meio, raio e achatamento (na arte)
A = cv2.imread(R + "/tools/torre/portal.jpg").astype(np.float32)
h, w = A.shape[:2]
b, g, r = A[..., 0], A[..., 1], A[..., 2]
e = np.minimum(r, b) - g
fu = (e > 150).astype(np.uint8)
pe = cv2.dilate(fu, np.ones((13, 13), np.uint8)) > 0
a = np.where(pe, 1 - np.clip((e - 26) / 150, 0, 1), 1.)
a[fu > 0] = 0
o = A.copy()
x = np.maximum(e, 0) * pe
o[..., 0] -= x
o[..., 2] -= x
su = (cv2.dilate(fu, np.ones((41, 41), np.uint8)) > 0) & (e > 14) & (a > 0)
lum = .35 * r + .55 * g + .1 * b
for c, k in ((2, .80), (1, 1.08), (0, .42)):
    o[..., c] = np.where(su, lum * k, o[..., c])
o = np.clip(o, 0, 255)


def liso(p, q, v):
    t = np.clip((v - p) / (q - p), 0, 1)
    return t * t * (3 - 2 * t)


yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
q = np.hypot(xx - CX, (yy - CY) / KY) / RX
v = cv2.GaussianBlur(A, (0, 0), 1).max(2)
escuro = (v < 78).astype(np.uint8)                   # juntas largas entre as lajes; as rachaduras finas ficam de fora
junta = cv2.morphologyEx(escuro, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
lab_n, lab = cv2.connectedComponents((junta * (q > .22)).astype(np.uint8))
toca = np.unique(lab[((q > .68) & (q < .76)) | ((q > .30) & (q < .36)) | ((q > .55) & (q < .62))])
junta = (np.isin(lab, toca[toca > 0]) & (q > .22)).astype(np.uint8)      # só as juntas que nascem nos canais, sem manchas do musgo
canal = ((q > .235) & (q < .32) | (q > .600) & (q < .705)) & (v < 128)
canal = cv2.morphologyEx(canal.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
piso = 1 - liso(.93, 1.0, q)
su1 = np.maximum(junta * (q > .22), canal).astype(np.float32)
su1 = cv2.GaussianBlur(su1, (0, 0), 1.6) * piso
halo = cv2.GaussianBlur(su1, (0, 0), 20) * 1.5 + cv2.GaussianBlur(su1, (0, 0), 7) * .5
# clarão que sobe nas pedras em volta: forte junto do piso, some para cima
fora = liso(.86, 1.0, q)
base = CY - RX * KY * np.sqrt(np.clip(1 - ((xx - CX) / (RX * 1.12)) ** 2, 0, 1))      # linha de trás do piso em cada coluna
sobe = np.exp(-np.clip(base - yy, 0, None) / 95.) * (yy < CY + 60) * np.exp(-np.clip(np.abs(xx - CX) - RX * .9, 0, None) / 60.)
G_ = np.clip(halo * (1 - fora) + .62 * sobe * fora * (.35 + .65 * np.clip(v / 150, 0, 1)), 0, 1)
al = cv2.erode((a * 255).astype(np.uint8), np.ones((5, 5))) / 255.
D = np.dstack([np.clip(q / 1.6, 0, 1), G_ * al, np.clip(su1, 0, 1) * al]) * 255       # B, G, R no arquivo do cv2
y, x = np.where(a > .1)
x0, y0, x1, y1 = x.min() - 10, y.min() - 10, x.max() + 11, y.max() + 11
n = (round((x1 - x0) * K / 2) * 2, round((y1 - y0) * K / 2) * 2)
q1, a1 = o[y0:y1, x0:x1], a[y0:y1, x0:x1, None]
s = cv2.resize(a1.astype(np.float32), n, interpolation=cv2.INTER_AREA)[..., None]
c = cv2.resize((q1 * a1).astype(np.float32), n, interpolation=cv2.INTER_AREA) / np.maximum(s, 1e-4)
vz = (s[..., 0] < .03).astype(np.float32)             # cor da beira espalhada para fora
bl = cv2.GaussianBlur(c * (1 - vz[..., None]), (0, 0), 3) / np.maximum(cv2.GaussianBlur(1 - vz, (0, 0), 3), 1e-3)[..., None]
c = np.where(vz[..., None] > 0, bl, c)
cv2.imwrite(SAI + "portal.png", np.dstack([np.clip(c, 0, 255), s * 255]).round().astype(np.uint8))
qn = cv2.resize(q[y0:y1, x0:x1], n, interpolation=cv2.INTER_AREA)
vn = (np.arange(n[1]) / n[1])[:, None]
ma = liso(.97, 1.03, qn) * (1 - liso(.42, .50, vn))                    # pedras altas do fundo, pelo contorno do piso
at = np.dstack([np.clip(c, 0, 255), s * 255 * ma[..., None]]).round().astype(np.uint8)
cv2.imwrite(SAI + "portal_atras.png", at[:n[1] // 2 + 8])
d = cv2.resize(D[y0:y1, x0:x1].astype(np.float32), n, interpolation=cv2.INTER_AREA)
cv2.imwrite(SAI + "portal_luz.png", d.round().clip(0, 255).astype(np.uint8))
print("imagem", n, "meio no mundo", (CX - x0) * K / 2, (CY - y0) * K / 2, "raio", RX * K / 2, "linha de trás", (CY - RX * KY - y0) * K / 2)
f = np.full(c.shape, (38, 82, 34), np.float32)
p = f * (1 - s) + c * s
L = d[..., 2:] / 255 * np.array([255, 225, 150]) * 1.0 + d[..., 1:2] / 255 * np.array([230, 150, 60]) * .8
cv2.imwrite("/home/claude/torre/portal_v.png", np.hstack([np.clip(p, 0, 255), np.clip(p + L, 0, 255)]).astype(np.uint8))
