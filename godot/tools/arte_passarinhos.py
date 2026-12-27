"""Passarinhos a partir do vídeo do Gemini (envio/passarinho-video.png, fundo verde, cinco vistas). Só o azul foi filmado: as outras cores saem da correspondência ponto a ponto entre as folhas antigas (tools/passarinhos/*.png, mesmo desenho).
Uso: python3 tools/arte_passarinhos.py PASTA (com c/001.png...). Folha 1920x800: 12 quadros de 160 (0-2 pousado, 3-11 um bater de asas completo, começa com a asa em cima) x 5 vistas (0 costas, 1 costas-direita, 2 direita, 3 frente-direita, 4 frente); as outras três são espelho no jogo."""
import cv2, numpy as np, sys
from scipy.spatial import cKDTree
O = sys.argv[1]; C = 160; NQ = 9; K = 2.6 * 2 / 3
CIC = [(77, 16), (142, 18), (38, 19), (37, 18), (142, 19)]
def le(i, x0, x1): return cv2.imread(f'{O}/c/{i + 1:03d}.png')[210:560, x0:x1]
def alfa(im):
    f = im.astype(np.float32); F = np.median(f[:12].reshape(-1, 3), 0); s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2]); al = 1 - np.clip((s - 14) / (S * .72 - 14), 0, 1); al = np.clip((al - .08) / .86, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .2); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.0); n, L, st, _ = cv2.connectedComponentsWithStats((al > .25).astype(np.uint8))
    if n > 1: g = 1 + np.argmax(st[1:, 4]); al = al * cv2.dilate((L == g).astype(np.uint8), np.ones((3, 3), np.uint8))
    return np.dstack([np.clip(c, 0, 255), al * 255])
FB = cv2.imread('tools/passarinhos/blue.png', -1)
def cores(nome):
    X = []; Y = []; G = cv2.imread(f'tools/passarinhos/{nome}.png', -1)
    for l in range(5):
        a, b = FB[l * 128:l * 128 + 128, :128], G[l * 128:l * 128 + 128, :128]; mb = b[..., 3]; best = None
        for dy in range(-3, 4):
            for dx in range(-3, 4):
                e = np.abs(a[8:-8, 8:-8, 3].astype(int) - np.roll(b[..., 3], (dy, dx), (0, 1))[8:-8, 8:-8]).sum() + np.abs(a[8:-8, 8:-8, :3].astype(int).sum(2) - np.roll(b, (dy, dx), (0, 1))[8:-8, 8:-8, :3].astype(int).sum(2)).sum() / 20
                if best is None or e < best[0]: best = (e, dy, dx)
        b = np.roll(b, best[1:], (0, 1)); m = cv2.erode(((a[..., 3] > 250) & (b[..., 3] > 250)).astype(np.uint8), np.ones((3, 3))) > 0; X.append(a[m][:, :3]); Y.append(b[m][:, :3])
    X = np.concatenate(X).astype(np.float32); Y = np.concatenate(Y).astype(np.float32); t = cKDTree(X); g = np.arange(0, 256, 8, dtype=np.float32); q = np.stack(np.meshgrid(g, g, g, indexing='ij'), -1).reshape(-1, 3); d, i = t.query(q, 60); w = 1 / (d + 6) ** 2
    # guarda a claridade: média das cores vizinhas, corrigida pela diferença de luz até o ponto pedido
    r = (Y[i] * w[..., None]).sum(1) / w.sum(1)[:, None]; x = (X[i] * w[..., None]).sum(1) / w.sum(1)[:, None]; r = r + ((q - x) @ np.float32([.114, .587, .299]))[:, None] * .9; return r.reshape(32, 32, 32, 3).clip(0, 255)
def pinta(im, T):
    p = im[..., :3].clip(0, 247.9) / 8; i = p.astype(int); f = p - i; o = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1): o = o + T[i[..., 0] + a, i[..., 1] + b, i[..., 2] + c] * (np.abs(1 - a - f[..., 0]) * np.abs(1 - b - f[..., 1]) * np.abs(1 - c - f[..., 2]))[..., None]
    return np.dstack([o, im[..., 3]])
def folha():
    S = np.zeros((5 * C, 12 * C, 4), np.float32)
    for c, l in enumerate((4, 3, 2, 1, 0)):
        x0 = max(0, c * 256 - 24); x1 = min(1280, c * 256 + 280); s = FB[l * 128:l * 128 + 128, :128].astype(np.float32); a = s[..., 3:] / 255; s = s[..., :3] * a + np.float32([64, 177, 0]) * (1 - a); ys, xs = np.where(a[..., 0] > .1); oy, ox = max(0, ys.min() - 2), max(0, xs.min() - 2); s = cv2.resize(s[oy:78, ox:xs.max() + 3], None, fx=K, fy=K, interpolation=cv2.INTER_LINEAR).clip(0, 255).astype(np.uint8)
        r = cv2.matchTemplate(le(0, x0, x1), s, cv2.TM_CCOEFF_NORMED); _, m, _, (px, py) = cv2.minMaxLoc(r); X, Y = px - ox * K, py - oy * K - {4: -12, 3: 12, 2: 8, 1: -4, 0: 8}[l] * K; i0, P = CIC[c]; bruto = {}
        def cel(t):
            b = alfa(le(t, x0, x1)); b[..., :3] *= b[..., 3:] / 255; b = cv2.GaussianBlur(b, (0, 0), .5); e = 1 / K; o = cv2.warpAffine(b, np.float32([[e, 0, 16 - X * e], [0, e, 16 - Y * e]]), (C, C), flags=cv2.INTER_LINEAR); al = np.clip(o[..., 3:], 0, 255); return np.dstack([np.clip(o[..., :3] * 255 / np.maximum(al, 8), 0, 255), al])
        cima = i0 + {4: 15, 3: 0, 2: 0, 1: 9, 0: 9}[l]; fecha = {4: i0 + 7, 3: i0 + 9, 2: i0 + 6, 1: i0, 0: i0}[l]
        for k in range(12):
            t = fecha if k < 3 else i0 + (cima - i0 + round(P * (k - 3) / NQ)) % P; o = cel(t); o = np.roll(o, 1, 0) if k == 2 else o; S[l * C:(l + 1) * C, k * C:(k + 1) * C] = o
        print('vista', l, 'encaixe', round(m, 3), 'asa em cima', cima, 'pousado', fecha)
    return S
def sangra(T):
    k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]), (5, 5)); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]; T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]); return T.clip(0, 255).round().astype(np.uint8)
if __name__ == '__main__':
    S = folha(); V = []
    for n in ('blue', 'brown', 'gold', 'green'):
        o = sangra(S.copy() if n == 'blue' else pinta(S, cores(n))); cv2.imwrite(f'assets/fly/{n}SongbirdAtlas.png', o); al = o[..., 3:] / 255.; V.append((o[..., :3] * al + 150 * (1 - al)).astype(np.uint8)); print(n, o.shape)
    cv2.imwrite('/tmp/mz/passaro.png', np.vstack([V[0], V[1][160:480], V[2][160:480], V[3][160:480]]))
