"""Ícone da Labareda do Dragão: recorta o medalhão do Samuel (tools/dragao/medalhao.png, fundo verde) -> assets/ui/inv/it_cachecolfogo.png"""
import numpy as np, cv2, os
from PIL import Image
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../"); q = np.float32(Image.open(R + "tools/dragao/medalhao.png").convert("RGB"))
v = q[..., 1] - np.maximum(q[..., 0], q[..., 2]); a = 1 - np.clip((v - 20) / 190, 0, 1); c = q.copy(); c[..., 1] = np.where(v > 0, np.maximum(q[..., 0], q[..., 2]), q[..., 1]); P = np.dstack([c * a[..., None], a * 255])      # tira o verde da borda
ys, xs = np.nonzero(a > .5); y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; P = P[y0:y1, x0:x1]; k = 120 / max(P.shape[:2]); w, h = round(P.shape[1] * k), round(P.shape[0] * k); z = cv2.resize(P, (w, h), interpolation=cv2.INTER_AREA)
o = np.zeros((128, 128, 4), np.float32); o[(128 - h) // 2:(128 - h) // 2 + h, (128 - w) // 2:(128 - w) // 2 + w] = z; o[..., :3] = o[..., :3] * 255 / np.maximum(o[..., 3:], 1); Image.fromarray(np.uint8(np.clip(o, 0, 255))).save(R + "assets/ui/inv/it_cachecolfogo.png")
