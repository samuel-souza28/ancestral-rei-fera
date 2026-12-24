"""Ícones da loja da coruja: poções e a moeda do leão (tools/loja/*.jpg) -> assets/ui/inv e assets/ui/loja"""
import os, cv2, numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
def limpa(p):
    i = cv2.imread(R + "tools/loja/" + p)[..., ::-1].astype(np.float32); r, g, b = [i[..., k] for k in range(3)]; k = np.minimum(r, b) - g; a = 1 - np.clip((k - 60) / 120, 0, 1); fundo = np.uint8(k > 150); a = np.where(cv2.dilate(fundo, np.ones((9, 9))) > 0, a, 1.)      # só mexe perto do fundo
    c = np.clip((i - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .3), 0, 255); borda = cv2.dilate(fundo, np.ones((9, 9))) > 0; lim = np.maximum(c[..., 1] * 1.12 + 14, 0); rosa = borda & (np.minimum(c[..., 0], c[..., 2]) > c[..., 1] + 14)
    c[..., 0] = np.where(rosa, np.minimum(c[..., 0], lim), c[..., 0]); c[..., 2] = np.where(rosa, np.minimum(c[..., 2], lim), c[..., 2]); return np.dstack([c, a * 255])
def pecas(i, n):
    q, lb, st, ce = cv2.connectedComponentsWithStats(np.uint8(i[..., 3] > 120)); o = sorted(sorted(range(1, q), key=lambda k: -st[k, 4])[:n], key=lambda k: st[k, 0]); r = []
    for k in o: x, y, w, h = st[k, :4]; m = cv2.dilate(np.uint8(lb == k), np.ones((3, 3)))[y - 2:y + h + 2, x - 2:x + w + 2]; p = i[y - 2:y + h + 2, x - 2:x + w + 2].copy(); p[..., 3] *= m; r.append(p)
    return r
def salva(p, destino, lado, folga=.04, quadrado=True):
    h, w = p.shape[:2]; pre = p.copy(); pre[..., :3] *= pre[..., 3:] / 255
    if quadrado: m = int(max(h, w) * (1 + 2 * folga)); z = np.zeros((m, m, 4), np.float32); y, x = (m - h) // 2, (m - w) // 2; z[y:y + h, x:x + w] = pre; z = cv2.resize(z, (lado, lado), interpolation=cv2.INTER_AREA)
    else: z = cv2.resize(pre, (max(1, round(w * lado / h)), lado), interpolation=cv2.INTER_AREA)
    z[..., :3] /= np.maximum(z[..., 3:] / 255, .01); os.makedirs(os.path.dirname(R + destino), exist_ok=True); Image.fromarray(np.uint8(np.clip(z, 0, 255))).save(R + destino); return z
if __name__ == "__main__":
    a = [salva(p, f"assets/ui/inv/it_{n}.png", 128) for p, n in zip(pecas(limpa("pocoes.jpg"), 3), ("pvida", "pmana", "pvigor"))]; f, v, l, m = pecas(limpa("moeda.jpg"), 4)
    a += [salva(f, "assets/ui/loja/moeda_leao.png", 128, 0.), salva(m, "assets/ui/loja/moedas.png", 128)]
    o = np.hstack([z[..., :3] * z[..., 3:] / 255 + np.float32([40, 60, 48]) * (1 - z[..., 3:] / 255) for z in a]); Image.fromarray(np.uint8(np.clip(o, 0, 255))).resize((1536, 256)).save("/tmp/z.png")
