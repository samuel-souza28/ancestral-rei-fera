"""Cachecol de aura (fogo e luz transparentes, tudo no shader). Aqui sai só o caminho dele: assets/jin/cachecol_fogo_volta.png,
8 direções, 5 px por ponto do Jin. R = u (ao longo do pescoço), G = altura no laço (0,2 embaixo, 0,7 em cima, o resto é língua de fogo), B = halo em volta, A = força."""
import cv2, numpy as np, os
from PIL import Image
import cachecol_pescoco as VP
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../")
PP, X0, Y0, LW, LH = 5, -42, -44, 84, 60              # célula em pontos do Jin, a partir do cordão da gola
def volta(d):
    a, b = [VP.curva(p)[::2] for p in VP.VOLTA[d]]; me = (a + b) / 2; c = me.mean(0); cx = lambda p, e: np.float32([c[0], 0]) + (p - np.float32([c[0], 0])) * np.float32([e, 1]); al = (b - a)[:, 1].mean()
    a, b = cx(a, 1.13), cx(b, 1.17) + np.float32([0, .42 * al]); a = a + np.float32([0, .06 * al])                            # Samuel: um pouco maior que os riscos (para os lados e para baixo)
    us = np.linspace(0, 1, len(a), dtype=np.float32)[:, None]; hs = np.linspace(-.4, 1.6, 700, dtype=np.float32)[None]; h = hs[..., None]; P = b[:, None] + (a - b)[:, None] * h; P = np.where(h > 1, a[:, None] + np.float32([0, -al * 1.3]) * (h - 1), P); P = np.where(h < 0, b[:, None] + np.float32([0, -al * 1.3]) * h, P)
    H, W = LH * PP, LW * PP; X = np.round((P[..., 0] - X0) * PP).astype(int); Y = np.round((P[..., 1] - Y0) * PP).astype(int); ok = (X >= 0) & (Y >= 0) & (X < W) & (Y < H); m = np.zeros((H, W), np.uint8); u = np.zeros((H, W), np.float32); hh = u.copy()
    UU, HH = np.broadcast_to(us, ok.shape), np.broadcast_to(hs, ok.shape); u[Y[ok], X[ok]] = UU[ok]; hh[Y[ok], X[ok]] = HH[ok]; m[Y[ok], X[ok]] = 1
    A = m.astype(np.float32) * VP._suave(0, .07, u) * VP._suave(1, .93, u) * VP._suave(-.38, -.05, hh) * VP._suave(1.58, 1.15, hh); A = cv2.GaussianBlur(A, (0, 0), 2.2)
    fal = np.uint8(m == 0); g = lambda z: cv2.inpaint(np.uint8(np.clip(z, 0, 1) * 255), fal, 3, cv2.INPAINT_TELEA) if fal.any() else z
    return np.dstack([g(cv2.blur(u, (3, 3)) if 0 else u), g((hh + .4) / 2), np.uint8(np.clip(cv2.GaussianBlur(A, (0, 0), 13) * 1.25, 0, 1) * 255), np.uint8(np.clip(A, 0, 1) * 255)])
def monta():
    c = [volta(d) for d in range(8)]; T = np.vstack([np.hstack(c[:4]), np.hstack(c[4:])]); Image.fromarray(np.uint8(T)).save(R + "assets/jin/cachecol_fogo_volta.png"); return T
if __name__ == "__main__": T = monta(); Image.fromarray(np.uint8(T[..., :3] * (T[..., 3:] / 255.))).save("/tmp/o.png")
