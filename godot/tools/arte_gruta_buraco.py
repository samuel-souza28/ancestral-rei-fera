#!/usr/bin/env python3
"""Túnel na parede de onde sai a cachoeira (traços do Samuel, 30/12): borda de pedra em anel e, por dentro, três degraus de rocha, cada um mais fundo, menor e mais escuro.
Saída assets/cavernas/buraco.webp (2 px por unidade), meio do buraco no centro da imagem; meia largura 47, meia altura 30. Os anéis são os mesmos de gruta_queda.gdshader."""
import cv2, sys, numpy as np
sys.path.insert(0, 'tools'); import gruta_agua as GA
L, A_ = 47., 30.; t = np.linspace(0, 2 * np.pi, 120, endpoint=False); C = 200; h = w = 800
ANEL = [(1., 1., 0., 10., 1., 5), (.80, .76, -.10, 13., .56, 12), (.60, .54, -.20, 12., .34, 23), (.40, .32, -.28, 11., .18, 31)]          # largura, altura, quanto sobe, laje, claridade, semente
Y, X = np.mgrid[0:h, 0:w].astype(np.float32); o = np.zeros((h, w, 4), np.float32)
def mascara(P): m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.int32(P * 2 * 16)], 255, cv2.LINE_AA, 4); return m.astype(np.float32) / 255
for i, (a, b, s, laje, luz, sem) in enumerate(ANEL):
    k = 1 + (.03 * np.sin(3 * t + 1 + i) + .02 * np.sin(5 * t + 2 * i)) * (1 if i == 0 else .7); P = np.stack([np.cos(t) * L * a * k, np.sin(t) * A_ * b * k + s * A_], 1) + C
    x0, y0, p = GA.beirada(P, sem, DESCE=3., LAJE=laje, S=2); q = np.zeros((h, w, 4), np.float32); q[int(y0) * 2:int(y0) * 2 + p.shape[0], int(x0) * 2:int(x0) * 2 + p.shape[1]] = p
    m = mascara(P); d = cv2.distanceTransform((m < .5).astype(np.uint8), cv2.DIST_L2, 5) / 2
    baixo = np.clip((Y / 2 - C - s * A_) / (A_ * b) * .5 + .55, .25, 1.05)          # o piso do túnel pega mais luz que o teto
    if i: q[..., :3] *= (luz * baixo * (1 + .45 * np.exp(-((d - 1.8) / 1.1) ** 2)))[..., None] * np.float32([.92, 1., 1.10]); q *= dentro[..., None]; o = q + o * (1 - q[..., 3:])
    else: o = q
    v = np.zeros((h, w, 4), np.float32); v[..., :3] = np.float32([5, 6, 11]) * m[..., None]; v[..., 3] = m; o = v + o * (1 - v[..., 3:]); dentro = m          # escuro por dentro, até o próximo anel
im = np.dstack([(o[..., :3] / np.maximum(o[..., 3:], 1e-3))[..., ::-1], o[..., 3] * 255]).clip(0, 255).astype(np.uint8); im = im[400 - 130:400 + 130, 400 - 170:400 + 170]; cv2.imwrite('assets/cavernas/buraco.webp', im, [cv2.IMWRITE_WEBP_QUALITY, 95])
al = im[..., 3:] / 255.; cv2.imwrite('/tmp/bur.png', cv2.resize((im[..., :3] * al + np.float32([98, 88, 92]) * (1 - al)).astype(np.uint8), None, fx=3, fy=3, interpolation=cv2.INTER_CUBIC))
