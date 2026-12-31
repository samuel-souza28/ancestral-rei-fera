#!/usr/bin/env python3
"""Texturas dos golpes da Albi, tiradas da própria folha de ícones do Samuel (tools/albi/habilidades.jpg): o tentáculo do meio endireitado numa tira
(base à esquerda, ponta de âmbar à direita; o jogo dobra), gota com rastro apontando para a direita, respingo, terra aberta, pedrinhas e baú.
Saída assets/albi/ef/*.png e data/albi_tentaculo.json (meia largura ao longo da tira, 1 = a maior)."""
import cv2, json, os, sys, numpy as np
from scipy.interpolate import splprep, splev
from scipy.ndimage import gaussian_filter1d
src = open('tools/arte_albi_habil.py').read().split('q = cv2.connectedComponentsWithStats')[0]; exec(src)          # C (cor sem magenta) e al (transparência)
os.makedirs('assets/albi/ef', exist_ok=True); P = np.dstack([C * al[..., None], al]).astype(np.float32)
def grava(nome, p, esc=1., borda=3):
    p = cv2.copyMakeBorder(p, borda, borda, borda, borda, cv2.BORDER_CONSTANT); p = cv2.resize(p, None, fx=esc, fy=esc, interpolation=cv2.INTER_CUBIC if esc > 1 else cv2.INTER_AREA) if esc != 1 else p
    A = p[..., 3:].clip(0, 1); im = np.dstack([(p[..., :3] / np.maximum(p[..., 3:], 1e-3))[..., ::-1], A * 255]).clip(0, 255).round().astype(np.uint8); cv2.imwrite('assets/albi/ef/%s.png' % nome, im); return im
def aperta(p, l=.1): y, x = np.where(p[..., 3] > l); return p[y.min():y.max() + 1, x.min():x.max() + 1]
def ilha(x0, y0, x1, y1, ponto, l=.45):          # o pedaço ligado ao ponto, com o brilho em volta
    p = P[y0:y1, x0:x1].copy(); lb = cv2.connectedComponents((p[..., 3] > l).astype(np.uint8))[1]; k = lb[ponto[1] - y0, ponto[0] - x0]; m = cv2.GaussianBlur(cv2.dilate((lb == k).astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 1.); m *= 1 - cv2.dilate(((lb > 0) & (lb != k)).astype(np.uint8), np.ones((3, 3), np.uint8)); return p * m[..., None]
# ---- tentáculo do meio
pt = np.float32([[635, 186], [634, 176], [634, 165], [637, 146], [647, 125], [659, 106], [666, 88], [666, 72], [659, 57], [643, 49], [627, 53], [617, 67], [622, 82], [624, 91]])
tck, _ = splprep(pt.T, s=6); N = 320; u = np.linspace(0, 1, 2000); q = np.stack(splev(u, tck), 1); s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; u = np.interp(np.linspace(0, s[-1], N), s, u); q = np.stack(splev(u, tck), 1); d = np.stack(splev(u, tck, der=1), 1); d /= np.hypot(*d.T)[:, None]; n = np.stack([d[:, 1], -d[:, 0]], 1)
A = al.astype(np.float32); marrom = ((C[..., 0] - C[..., 2] > 38) & (C[..., 0] < 178) & (np.mgrid[0:H, 0:W][0] > 176)) | ((C.max(-1) < 78) & (np.mgrid[0:H, 0:W][0] > 190))
for _ in range(3):          # acha as duas beiradas e recentra
    R = np.arange(0, 34, .25); lado = []
    for sg in (1, -1):
        xy = q[:, None] + sg * n[:, None] * R[None, :, None]; v = cv2.remap(A, xy[..., 0].astype(np.float32), xy[..., 1].astype(np.float32), cv2.INTER_LINEAR); lado.append(np.where((v < .5).any(1), R[np.argmax(v < .5, 1)], 27.))
    lado = [np.where(np.arange(N) < 34, np.minimum(v_, 24.), v_) for v_ in lado]; hw = gaussian_filter1d((lado[0] + lado[1]) / 2, 11); q = q + n * gaussian_filter1d((lado[0] - lado[1]) / 2, 11)[:, None]
hw = gaussian_filter1d(np.minimum.accumulate(np.clip(hw, 3.5, 26)), 9); T = np.linspace(-1.16, 1.16, 112); xy = q[None] + n[None] * T[:, None, None] * hw[None, :, None]; m = [cv2.remap(P[..., i], xy[..., 0].astype(np.float32), xy[..., 1].astype(np.float32), cv2.INTER_CUBIC) for i in range(4)]; tira = np.dstack(m)
xi = q[None] + n[None] * (np.clip(T, -.84, .84) * np.where(np.abs(T) < .84, 1, 1))[:, None, None] * hw[None, :, None]; cor = np.dstack([cv2.remap(C[..., i].astype(np.float32), xi[..., 0].astype(np.float32), xi[..., 1].astype(np.float32), cv2.INTER_CUBIC) for i in range(3)]); cor = cv2.GaussianBlur(cor, (0, 0), .7); li_ = cv2.GaussianBlur(cor, (0, 0), sigmaX=16, sigmaY=1.5); kb = np.clip((np.abs(T) - .62) / .16, 0, 1)[:, None, None]; cor = cor * (1 - kb) + li_ * kb
U = np.linspace(0, 1, N)[None]; esp = np.clip(hw / hw.max(), .3, 1)[None]; B = np.abs(T)[:, None]; dist = (1.10 - B) * hw[None]          # px da arte até a beirada
cor += (np.clip(1 - np.abs(dist - 3.4) / 1.7, 0, 1) * 60)[..., None] * np.float32([1, 1, 1]); lin = np.float32([92, 78, 96]) * (1 - U[..., None]) ** .7 + np.float32([176, 74, 26]) * (1 - (1 - U[..., None]) ** .7); w_ = np.clip((2.2 - dist) / .8, 0, 1)[..., None]; cor = cor * (1 - w_) + lin * w_          # fio de luz e contorno da arte, refeitos lisos
bra = np.clip((U - .42) / .4, 0, 1)[..., None]; gr = cor.mean(-1, keepdims=True); cor = cor * (1 - bra) + bra * (np.float32([255, 168, 52]) * np.clip(gr / 185., .45, 1.25) * .72 + cor * .28 + np.clip(gr - 212, 0, 50) * np.float32([.6, 1.4, 2.6]))          # a ponta de âmbar, viva como no ícone
ar_ = np.clip(np.arange(N)[::-1] / 13., 0, 1); pon = np.sqrt(np.clip(1 - (1 - ar_) ** 2, 0, 1))[None]; a_ = np.clip((1.10 * pon - B) * hw[None] / .9, 0, 1); dp = (1.10 * pon - B) * hw[None]; w_ = (np.clip((2.2 - dp) / .8, 0, 1) * (np.arange(N) > N - 16))[..., None]; cor = cor * (1 - w_) + lin * w_; tira = np.dstack([cor.clip(0, 255) * a_[..., None], a_])
im = np.dstack([(tira[..., :3] / np.maximum(tira[..., 3:], 1e-3))[..., ::-1], tira[..., 3] * 255]).clip(0, 255).round().astype(np.uint8); cv2.imwrite('assets/albi/ef/tentaculo.png', im); json.dump(dict(l=np.round(hw[np.linspace(0, N - 1, 33).astype(int)] / hw.max(), 3).tolist(), beira=1.16), open('data/albi_tentaculo.json', 'w'))
# ---- o resto
g = ilha(20, 80, 240, 240, (178, 130), .93); M = cv2.getRotationMatrix2D((110, 80), -35.2, 1.); M[:, 2] += (60, 60); g = cv2.warpAffine(g, M, (340, 280), flags=cv2.INTER_CUBIC); ims = [im, grava('gota', aperta(g))]
r = P[188:236, 796:964].copy(); yy, xx = np.mgrid[188:236, 796:964]; r *= np.clip((np.hypot(xx - 876, (yy - 181)) - 31) / 2, 0, 1)[..., None]; ims.append(grava('respingo', aperta(r)))
Y = np.mgrid[0:H, 0:W][0]; mr = ((C[..., 0] - C[..., 2] > 30) & (C[..., 0] < 186) & (C[..., 0] - C[..., 1] > 14) & (C[..., 2] < C[..., 0] * .66) & (al > .3)) | ((C.max(-1) < 90) & (al > .6)); mr = cv2.morphologyEx(mr.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); c = np.zeros((H, W), np.uint8); c[172:238, 524:752] = mr[172:238, 524:752]; k = cv2.connectedComponentsWithStats(c); mm = np.isin(k[1], [i for i in range(1, k[0]) if k[2][i, 4] > 260]).astype(np.float32); mm[172:238, 612:668][:22] = 0
tr = P * cv2.GaussianBlur(mm, (0, 0), .8)[..., None]; ims.append(grava('terra', aperta(tr[172:238, 524:752])))
ims.append(grava('pedra1', aperta(ilha(536, 154, 562, 180, (549, 168))))); ims.append(grava('pedra2', aperta(ilha(716, 152, 742, 180, (729, 167)))))
b = P[652:744, 390:490].copy(); yy, xx = np.mgrid[652:744, 390:490]; cz = C[652:744, 390:490]; b *= (~((cz.min(-1) > 118) & ((yy < 672) | (xx < 398))))[..., None]; b *= (~((yy < 660) & (xx < 440)))[..., None]; ims.append(grava('bau', aperta(b)))
bo = P[800:990, 545:735].copy(); bo = aperta(bo); h_, w_ = bo.shape[:2]; yy, xx = np.mgrid[0:h_, 0:w_].astype(np.float32); rr = np.hypot((xx - w_ / 2) / (w_ / 2), (yy - h_ / 2) / (h_ / 2)); bo *= np.clip(.16 + 1.1 * np.clip((rr - .62) / .33, 0, 1) ** 1.4, 0, 1)[..., None]; k_ = np.clip((rr - .70) / .1, 0, 1)[..., None]; ab = bo[..., 3:] * k_ + .10 * (1 - k_); cb = (bo[..., :3] / np.maximum(bo[..., 3:], 1e-3)) * k_ + np.float32([226, 238, 255]) * (1 - k_); bo = np.dstack([cb * ab, ab]); ims.append(grava('bolha', bo, 1.4))
f = np.zeros((760, 1100, 3), np.float32) + np.float32([60, 62, 50]); x = y = 10; mx = 0
for i_ in ims:
    if x + i_.shape[1] > 1090: x, y, mx = 10, y + mx + 12, 0
    a_ = i_[..., 3:] / 255.; f[y:y + i_.shape[0], x:x + i_.shape[1]] = f[y:y + i_.shape[0], x:x + i_.shape[1]] * (1 - a_) + i_[..., :3] * a_; x += i_.shape[1] + 12; mx = max(mx, i_.shape[0])
cv2.imwrite('/tmp/ef.png', f.clip(0, 255).astype(np.uint8))
