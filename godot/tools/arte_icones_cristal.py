"""Ícones do Cristalizador de Gel (tools/cristal/icones.jpg): tira o magenta guardando o brilho e salva 128 px em assets/ui/inv"""
import os, numpy as np, cv2
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
A = np.array(Image.open(R + "tools/cristal/icones.jpg").convert("RGB")).astype(np.float32); H, W = A.shape[:2]
r, g, b = A[..., 0], A[..., 1], A[..., 2]; m = np.minimum(r, b) - g; al = 1 - np.clip((m - 48) / 165, 0, 1)
al = np.where(al < .06, 0, al); C = (A - (1 - al[..., None]) * np.float32([255, 0, 255])) / np.maximum(al[..., None], .15); C = np.clip(C, 0, 255)
# sobra rosada na borda e no brilho: vira a cor do brilho (azul) ou some no cinza
sp = np.clip(np.minimum(C[..., 0], C[..., 2]) - C[..., 1], 0, 255); borda = np.clip((1 - al) * 3, 0, 1); C[..., 0] -= sp * borda; C[..., 2] -= sp * borda * .35
F = [("anelforca", 60, 400), ("anelcristal", 500, 850), ("botacristal", 920, 1330), ("colarnoite", 1390, 1750), ("nucleocristal", 1815, 2215)]; P = Image.new("RGBA", (5 * 260, 260), (18, 31, 24, 255))
for i, (n, x0, x1) in enumerate(F):
    q = np.dstack([C[:, x0:x1], al[:, x0:x1] * 255]); q[..., :3] *= q[..., 3:] / 255; ys, xs = np.nonzero(al[:, x0:x1] > .35); a, b_, c, d = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1; L = int(max(c - a, d - b_) * 1.03); z = np.zeros((L, L, 4), np.float32)
    ox, oy = (L - (c - a)) // 2, (L - (d - b_)) // 2; z[oy:oy + d - b_, ox:ox + c - a] = q[b_:d, a:c]; z = cv2.resize(z, (128, 128), interpolation=cv2.INTER_AREA); z[..., :3] /= np.maximum(z[..., 3:] / 255, .02)
    I = Image.fromarray(np.uint8(np.clip(z, 0, 255))); I.save(R + f"assets/ui/inv/it_{n}.png"); P.alpha_composite(I.resize((250, 250), 3), (i * 260 + 5, 5))
P.save("/tmp/o.png")
