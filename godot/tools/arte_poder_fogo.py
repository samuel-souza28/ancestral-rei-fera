#!/usr/bin/env python3
"""Peças dos poderes de Fogo, tiradas dos ícones do Samuel (tools/elemental/fogo.jpg): lança, meteoro, roda, vulcão, erupção e a serpente (cabeça e corpo esticado).
O fogo sai do vidro pela cor quente. Saída assets/elem/fogo_*.png"""
import cv2, numpy as np
A = cv2.imread('tools/elemental/fogo.jpg').astype(np.float32); W = A.shape[1] / 5; H = A.shape[0] / 2
def cel(i): x, y = int(i % 5 * W), int(i // 5 * H); return cv2.resize(A[y:y + int(H), x:x + int(W)], (1000, 1000), interpolation=cv2.INTER_CUBIC).clip(0, 255)          # esfera redonda, 1000 px
def rgba(f, k): return np.dstack([f, np.clip(k, 0, 1) * 255]).astype(np.float32)
def quente(f): return np.clip((f[..., 2] - f[..., 0] - 20) / 46, 0, 1)
def pol(p): m = np.zeros((1000, 1000), np.float32); cv2.fillPoly(m, [np.int32(p)], 1); return m
def pre(a): return np.dstack([a[..., :3] * a[..., 3:] / 255, a[..., 3]])
def des(a): return np.dstack([a[..., :3] * 255 / np.maximum(a[..., 3:], 1), a[..., 3]]).clip(0, 255)
def grava(n, a, e):
    a = pre(a); ys, xs = np.nonzero(a[..., 3] > 6); a = a[max(ys.min() - 3, 0):ys.max() + 4, max(xs.min() - 3, 0):xs.max() + 4]; a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); cv2.imwrite(f'assets/elem/fogo_{n}.png', des(a).round().astype(np.uint8)); print(n, a.shape[1::-1])
def comp(k, x, y): n, lb = cv2.connectedComponents((k > .25).astype(np.uint8)); return k * cv2.GaussianBlur(cv2.dilate((lb == lb[y, x]).astype(np.float32), np.ones((9, 9))), (0, 0), 2)
f = cel(1); k = quente(f); a = cv2.warpAffine(pre(rgba(f, k)), cv2.getRotationMatrix2D((480, 520), -46.5, 1), (1000, 1000), flags=cv2.INTER_CUBIC).clip(0, 255); a[:335] = 0; a[705:] = 0; xs = np.nonzero(a[..., 3].max(0) > 6)[0].min(); a *= np.clip((np.arange(1000) - xs) / 90, 0, 1)[None, :, None]; grava('lanca', des(a), .62)
f = cel(3); k = quente(f); k = np.maximum(k, pol([(235, 580), (300, 520), (400, 545), (420, 640), (380, 760), (260, 760)]) * .999); k *= pol([(150, 560), (330, 330), (640, 170), (830, 120), (790, 330), (600, 640), (420, 860), (180, 830)]); grava('meteoro', rgba(f, comp(cv2.GaussianBlur(k, (0, 0), 1), 330, 650)), .42)
f = cel(8); k = quente(f); grava('roda', rgba(f, k * (np.hypot(*(np.mgrid[:1000, :1000] - np.array([500, 500])[:, None, None])) < 480)), .5)
f = cel(6); m = pol([(446, 474), (380, 535), (300, 612), (215, 690), (165, 745), (180, 785), (260, 800), (330, 830), (330, 870), (355, 905), (420, 932), (500, 938), (565, 920), (600, 885), (600, 850), (690, 838), (760, 800), (790, 745), (752, 665), (672, 575), (606, 495), (566, 472), (505, 492)]); m = cv2.GaussianBlur(cv2.erode(m, np.ones((5, 5))), (0, 0), 3.5); grava('vulcao', rgba(f, m), .52)
k = quente(f) * np.clip((f.max(2) - 105) / 80, 0, 1); yy, xx = np.mgrid[:1000, :1000]; k *= np.clip((495 - yy) / 40, 0, 1) * np.clip(1.25 - np.hypot((xx - 503) / 205, (yy - 400) / 215), 0, .35) / .35; grava('erupcao', rgba(f, k), .5)
# serpente (corpo)
f = cel(4)
B = [(588, 360), (580, 400), (545, 440), (500, 470), (450, 497), (400, 535), (360, 585), (332, 640), (322, 690), (335, 745), (365, 790), (410, 825), (470, 845), (540, 852), (610, 848)]; C = [(705, 370), (700, 420), (670, 475), (620, 515), (565, 550), (510, 585), (475, 625), (462, 670), (470, 715), (500, 742), (545, 752), (590, 748), (630, 740)]
def curva(p, n):
    p = np.float32(p); d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))] ; t = np.linspace(0, d[-1], n); g = np.hanning(61); g /= g.sum(); return [np.convolve(np.pad(np.interp(t, d, p[:, i]), 30, mode='reflect', reflect_type='odd'), g, 'valid') for i in (0, 1)]
L = 720; (bx, by), (kx, ky) = curva(B, L), curva(C, L); v = np.linspace(-.03, 1.03, 128)[:, None]          # do lombo (em cima) para a barriga: o corpo esticado, sempre com a mesma largura
a = cv2.remap(f, (kx + (bx - kx) * v).astype(np.float32), (ky + (by - ky) * v).astype(np.float32), cv2.INTER_CUBIC).clip(0, 255); a = a[:, 40:-40]; q = 90; w = np.linspace(0, 1, q)[None, :, None]; a[:, -q:] = a[:, -q:] * (1 - w) + a[:, :q] * w; a = a[:, q:]
al = np.clip(1 - (np.abs(np.linspace(-1, 1, 128)) - .90) / .08, 0, 1)[:, None] * np.ones((1, a.shape[1])); a = cv2.resize(pre(np.dstack([a, al * 255]).astype(np.float32)), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); cv2.imwrite('assets/elem/fogo_cobra_corpo.png', des(a).round().astype(np.uint8)); print('corpo', a.shape)
# muralha: quatro labaredas recortadas do ícone, com os lados que se desfazem; o jogo põe várias lado a lado e o shader faz ondular
f = cel(2); k = np.clip((f[..., 2] - f[..., 0] - 60) / 90, 0, 1) * np.clip((f.max(2) - 95) / 90, 0, 1) * np.clip((835 - yy) / 60, 0, 1) * np.clip((yy - 130) / 60, 0, 1); O = np.zeros((330, 4 * 150, 4), np.float32)
for i, x in enumerate((215, 385, 505, 690)):
    w = np.clip((150 - np.abs(xx - x)) / 95, 0, 1); a = pre(rgba(f, k * w))[175:835, x - 150:x + 150]; O[:, i * 150:i * 150 + 150] = cv2.resize(a, (150, 330), interpolation=cv2.INTER_AREA)
cv2.imwrite('assets/elem/fogo_muro.png', des(O).round().astype(np.uint8))
# serpente viva: crânio (com as presas), mandíbula e o fundo da boca na mesma tela (origem 280,130; escala .5); a língua o jogo desenha
f = cel(4); k = quente(f); lado = np.clip((590 - xx) / 50, 0, 1)
S = {'cranio': [(280, 270), (330, 225), (375, 180), (420, 150), (480, 135), (600, 130), (600, 300), (560, 285), (522, 270), (482, 291), (450, 304), (420, 311), (382, 319), (361, 325), (374, 368), (366, 364), (352, 345), (342, 328), (320, 327), (331, 366), (324, 363), (308, 345), (300, 323), (286, 312)],
     'queixo': [(482, 289), (518, 268), (526, 300), (516, 322), (502, 339), (478, 354), (464, 368), (451, 398), (440, 422), (421, 434), (397, 435), (375, 421), (362, 396), (371, 395), (388, 404), (392, 388), (404, 380), (430, 372), (444, 352), (456, 333), (466, 316)],
     'goela': [(372, 317), (420, 308), (470, 292), (472, 312), (460, 335), (448, 366), (432, 392), (398, 396), (392, 372), (393, 350), (384, 332)]}
for n, p in S.items():
    a = pre(rgba(f, np.maximum(k, .0 if n != 'cranio' else pol([(330, 260), (400, 215), (560, 200), (560, 262), (480, 286), (380, 312), (310, 310)])) * cv2.GaussianBlur(pol(p), (0, 0), 1.3) * lado))[130:440, 280:600]
    cv2.imwrite(f'assets/elem/fogo_cobra_{n}.png', des(cv2.resize(a, (160, 155), interpolation=cv2.INTER_AREA)).round().astype(np.uint8))
