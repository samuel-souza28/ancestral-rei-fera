"""Botas de Cristal desenhadas pelo Gemini sobre as folhas do Jin: alinha cada quadro com o Jin do jogo e fica só com as botas."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A
P = os.path.dirname(os.path.abspath(__file__)) + "/cristal/gem/"; REG = json.load(open(P + "folhas.json"))
def quadros(nome):
    r = REG[nome]; g = np.array(Image.open(P + nome + ".jpg").convert("RGB")).astype(np.float32); it = r["itens"]; co = r["cols"]; li = -(-len(it) // co); F = A.folhas(); out = []
    k = np.minimum(g[..., 0], g[..., 2]) - g[..., 1]; al = 1 - np.clip((k - 70) / 110, 0, 1); cor = np.clip((g - (1 - al[..., None]) * np.float32([255, 0, 255])) / np.maximum(al[..., None], .35), 0, 255); G = np.dstack([cor * al[..., None], al * 255]); cw, ch = g.shape[1] / co, g.shape[0] / li
    for i, (n, t) in enumerate(it):
        f, c, col, S = F[n]; q = A.le(f, c, col)(t); H, W = q.shape[:2]; cx_ = r.get('corte'); x0_, y0_, lado = cx_[i] if cx_ else (0, 0, W); e = lado / cw; M = np.float32([[1 / e, 0, (i % co) * cw - x0_ / e], [0, 1 / e, (i // co) * ch - y0_ / e]]); z = cv2.warpAffine(G, M, (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP)
        # acerto fino: a parte de cima do corpo tem de cair em cima da original
        a = q[..., 3:] / 255.; o = q[..., :3] * a; ys = np.nonzero(a[..., 0] > .5)[0]; lim = int(ys.min() + (ys.max() - ys.min()) * .66) if n != "feral" else H; m = np.zeros((H, W), np.float32); m[:lim] = 1
        A0 = cv2.cvtColor(np.uint8(np.clip(o + 90 * (1 - a), 0, 255)), cv2.COLOR_RGB2GRAY).astype(np.float32); B0 = lambda x: cv2.cvtColor(np.uint8(np.clip(x[..., :3] + 90 * (1 - x[..., 3:] / 255), 0, 255)), cv2.COLOR_RGB2GRAY).astype(np.float32); w = np.float32([[1, 0, 0], [0, 1, 0]])
        try: _, w = cv2.findTransformECC(cv2.GaussianBlur(A0, (0, 0), 1), cv2.GaussianBlur(B0(z), (0, 0), 1), w, cv2.MOTION_AFFINE, (3, 80, 1e-5), np.uint8(m), 1)
        except cv2.error: print("sem encaixe", n, t)
        z2 = cv2.warpAffine(G, np.float32(M @ np.vstack([w, [0, 0, 1]])), (W, H), flags=cv2.INTER_CUBIC | cv2.WARP_INVERSE_MAP); er = np.abs(B0(z2) - A0)[(m > 0) & (a[..., 0] > .5)].mean(); out.append((n, t, q, np.clip(z2, 0, 255), w, er))
    return out
if __name__ == "__main__":
    for n in REG:
        if not os.path.exists(P + n + '.jpg'): continue
        Q = quadros(n); d = np.array([[x[4][0, 2] + (x[4][0, 0] - 1) * 128, x[4][1, 2] + (x[4][1, 1] - 1) * 128, (x[4][0, 0] - 1) * 100, (x[4][1, 1] - 1) * 100, x[5]] for x in Q]); print(n, "desvio px max", np.abs(d[:, :2]).max(0).round(1), "escala %", np.abs(d[:, 2:4]).max(0).round(1), "erro de cor medio", d[:, 4].mean().round(1), "max", d[:, 4].max().round(1))
