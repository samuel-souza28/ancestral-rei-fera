#!/usr/bin/env python3
"""Recorta a folha de peças de um andar (fundo magenta, 4x3) -> assets/cavernas/pecas_N.webp + data/gruta_pecas_N.json
uso: arte_gruta_pecas.py FOLHA   (1, 1b... a letra é uma folha de modelos novos das mesmas peças: ambarG2, cogu3)"""
import cv2, json, os, sys, numpy as np
sys.path.insert(0, 'tools'); import pintar_paredoes as P
from scipy import ndimage as nd
N = sys.argv[1]; NOMES = {'1': 'ambarG ambarM ambarP carrinho musgo pedra cascalho estal cogu escora tocha barril', '1b': 'ambarG2 ambarM2 ambarP2 ambarP3 musgo2 pedra2 cascalho2 estal2 cogu2 cogu3 carrinho2 barril2',
         '1c': 'tombado semroda quebrado tabuas samambaia samambaia2 folhao flor moita raizes tronco cipo'}[N].split()
im = cv2.imread('tools/grutas/pecas_%s.%s' % (N, 'png' if os.path.exists('tools/grutas/pecas_%s.png' % N) else 'jpg')).astype(np.float32); H, W = im.shape[:2]; b, g, r = im[..., 0], im[..., 1], im[..., 2]
m = np.minimum(r, b) - g; a = 1 - np.clip((m - 34) / 150, 0, 1); a[a < .06] = 0; fora = a < .999
c = (im - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .05); c = np.clip(c, 0, 255)
sp = np.minimum(c[..., 0], c[..., 2]) - c[..., 1]; viz = nd.binary_dilation(a < .5, iterations=4); q = viz & (sp > 14); k = (sp - 14) * q; c[..., 0] -= k; c[..., 2] -= k      # tira o rosa que sobrou na beira
# as pedras na paleta das paredes: guarda o claro e escuro da pintura e troca só a cor (âmbar, musgo, madeira e cogumelo ficam)
B, G_, R_ = c[..., 0], c[..., 1], c[..., 2]; lum = .299 * R_ + .587 * G_ + .114 * B; f = W / 2576; bl = lambda q, s: cv2.GaussianBlur(q, (0, 0), s * f)
B2, G2, R2 = (bl(q * a, 2.2) / np.maximum(bl(a, 2.2), .02) for q in (B, G_, R_)); liso = P.liso
ped = (1 - liso(6, 20, R2 - B2)) * (1 - liso(2, 10, G2 - (R2 + B2) / 2)) * (1 - liso(58, 95, np.maximum(np.maximum(R2, G2), B2) - np.minimum(np.minimum(R2, G2), B2)))
quais = np.zeros((H, W), np.float32)
for i, nome in enumerate(NOMES):
    if nome.rstrip('0123456789') in ('ambarG', 'ambarM', 'ambarP', 'musgo', 'pedra', 'cascalho', 'estal') or nome in ('carrinho2', 'cipo'): quais[int(H * (.03 + .302 * (i // 4))):int(H * (.03 + .302 * (i // 4 + 1))), i % 4 * W // 4:(i % 4 + 1) * W // 4] = 1
ped = (bl(ped.astype(np.float32), 1.2) * quais)[..., None]; s = np.clip(.055 + lum / 255 * 1.12, 0, .98); nova = P.cor(s) * np.array([1.03, .97, .92]); c = c * (1 - ped) + nova[..., ::-1] * ped
if N in ('1b', '1c'):                       # reflexo rosa do fundo na madeira e no ferro
    fora_ = np.ones((H, W, 1), np.float32); 
    for i in ((6, 7) if N == '1c' else (8, 9)): fora_[int(H * (.03 + .302 * (i // 4))):int(H * (.03 + .302 * (i // 4 + 1))), i % 4 * W // 4:(i % 4 + 1) * W // 4] = 0
    b_, g_, r_ = c[..., 0], np.maximum(c[..., 1], 1), c[..., 2]; ver = (b_ > g_ * .84) & (r_ > g_ * 1.22); rox = (b_ > g_ * 1.05) & ~ver; q = c.copy()
    q[..., 1] = np.where(ver, g_ * 1.10, g_); q[..., 0] = np.where(ver, g_ * .80, np.where(rox, g_ * 1.05, b_)); q[..., 2] = np.where(ver, np.minimum(r_, g_ * 1.62), np.where(rox, np.minimum(r_, g_ * 1.05), r_)); c = c * (1 - fora_) + q * fora_
if N == '1c':                               # brilho em volta das plantas sai do recorte (o jogo acende a luz); cipó mais verde
    for i in (6, 7): y0, x0 = int(H * (.03 + .302 * (i // 4))), i % 4 * W // 4; z = (slice(y0, y0 + int(H * .302)), slice(x0, x0 + W // 4)); a[z] = np.clip((a[z] - .62) / .33, 0, 1)
    z = (slice(int(H * .634), int(H * .94)), slice(3 * W // 4, W)); v = (1 - ped[z]) * (np.arange(z[0].start, z[0].stop)[:, None, None] > H * .685); l_ = c[z].mean(2, keepdims=True); c[z] = c[z] * (1 - v) + np.clip(l_ * np.float32([.50, 1.15, .72]) + np.float32([10, 26, 14]), 0, 255) * v
rgba = np.dstack([np.clip(c, 0, 255), a * 255]).astype(np.uint8); lab, n = nd.label(nd.binary_dilation(a > .3, iterations=3)); T = {}; L = []
cel = [[] for _ in NOMES]
for i, s in enumerate(nd.find_objects(lab)):
    cy, cx = (s[0].start + s[0].stop) / 2, (s[1].start + s[1].stop) / 2
    if (lab[s] == i + 1).sum() < 60: continue
    cel[min(2, int((cy - H * .05) / (H * .302))) * 4 + min(3, int(cx / (W / 4)))].append(s)
for nome, ss in zip(NOMES, cel):
    y0, y1 = min(s[0].start for s in ss), max(s[0].stop for s in ss); x0, x1 = min(s[1].start for s in ss), max(s[1].stop for s in ss); L.append((nome, rgba[y0:y1, x0:x1]))
larg = 1400; x = y = al = 0; pos = []
for nome, p in sorted(L, key=lambda q: -q[1].shape[0]):
    h, w = p.shape[:2]
    if x + w + 4 > larg: x, y, al = 0, y + al + 4, 0
    pos.append((nome, x, y, p)); x += w + 4; al = max(al, h)
out = np.zeros((y + al, larg, 4), np.uint8)
for nome, x, y, p in pos: h, w = p.shape[:2]; out[y:y + h, x:x + w] = p; T[nome] = [x, y, w, h]
T['_e'] = 1920 / W          # px do mundo por px da folha
cv2.imwrite('assets/cavernas/pecas_%s.webp' % N, out, [cv2.IMWRITE_WEBP_QUALITY, 101]); json.dump(T, open('data/gruta_pecas_%s.json' % N, 'w')); print(W, H, T)
cv2.imwrite('/tmp/pec.png', np.uint8(out[..., :3] * (out[..., 3:] / 255.) + np.float32([60, 70, 60]) * (1 - out[..., 3:] / 255.)))
