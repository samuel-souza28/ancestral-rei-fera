"""Major Ivana (a guarda com armadura de mulher) a partir dos vídeos do Gemini: andar (v1) e ataque (v2), 1280x720,
5 vistas em colunas de 256 (frente, frente-direita, direita, costas-direita, costas). As vistas 5, 6 e 7 são espelho de 3, 2 e 1.
Uso: python3 tools/ivana_video.py PASTA_ANDAR PASTA_ATAQUE (quadros 001.png...).
Saída: assets/reino/ivana_anda.webp, ivana_golpe.webp, ivana_m.png e data/ivana_anim.json, no formato de data/reino_soldados_anim.json
(q = x, y, w, h, canto em relação ao pé, sem penacho, espelho). "esc" de cada folha deixa a Ivana do tamanho dos soldados."""
import cv2, json, numpy as np, sys
A, B = sys.argv[1], sys.argv[2]
NQ = 12
GOLPE = [0, 16, 26, 34, 40, 47, 58, 68]          # erguida, desce, impacto (5), volta
ESC = {"anda": 2.05, "golpe": 1.142}            # px da folha por px do soldado (folha dos soldados: 1.7)
import os
ESC["anda"] = float(os.environ.get("ESC_ANDA", ESC["anda"]))      # andar no estilo dos NPCs (28/12): 2.88
ESC["golpe"] = float(os.environ.get("ESC_GOLPE", ESC["golpe"]))
def le(p, i, c): return cv2.imread(f'{p}/{i + 1:03d}.png')[:, c * 256:(c + 1) * 256]
def masc(im):
    f = im.astype(np.float32); return ((f[..., 1] - np.maximum(f[..., 0], f[..., 2])) < 60).astype(np.float32)
def alfa(im):
    f = im.astype(np.float32); F = np.median(np.concatenate([f[:20].reshape(-1, 3), f[-20:].reshape(-1, 3)]), 0)
    s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2])
    al = 1 - np.clip((s - 8) / (S * .80 - 8), 0, 1); al = np.clip((al - .06) / .90, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .15); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.03)
    n, L, st, _ = cv2.connectedComponentsWithStats((al > .2).astype(np.uint8))
    if n > 1:
        g = 1 + np.argmax(st[1:, 4]); perto = cv2.dilate((L == g).astype(np.uint8), np.ones((15, 15), np.uint8))
        al = al * perto
    al[al < .05] = 0
    return np.dstack([np.clip(c, 0, 255), al * 255])
def ancora(im):
    m = masc(im); pe = np.where(m.sum(1) > 14)[0].max()
    baixo = m[m.shape[0] // 2:]; xs = np.where(baixo.sum(0) > 0)[0]
    w = baixo.sum(0); cx = (w * np.arange(len(w))).sum() / w.sum()
    return cx, pe
def ciclo(p, c):
    M = [cv2.GaussianBlur(masc(le(p, i, c)), (0, 0), 1.5) for i in range(240)]
    melhor = None
    for P in range(18, 44):
        for i0 in range(24, 150):
            e = np.abs(M[i0] - M[i0 + P]).sum()
            if melhor is None or e < melhor[0]: melhor = (e, P, i0)
    return melhor[1], melhor[2]
pecas = {"anda": [], "golpe": [], "parado": []}
info = []
for c in range(5):
    ax, ay = ancora(le(A, 0, c))
    P, i0 = ciclo(A, c); info.append((c, P, i0)); print("vista", c, "ciclo", P, "início", i0, flush=True)
    pecas["parado"].append((c, 0, alfa(le(A, 0, c)), ax, ay))
    for n in range(NQ):
        pecas["anda"].append((c, n, alfa(le(A, i0 + round(P * n / NQ), c)), ax, ay))
    bx, by = ancora(le(B, 0, c))
    for n, t in enumerate(GOLPE):
        pecas["golpe"].append((c, n, alfa(le(B, t, c)), bx, by))
J = {}
for nome, l in pecas.items():
    cortes = []
    for (c, n, im, ax, ay) in l:
        ys, xs = np.where(im[..., 3] > 6); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        cortes.append((c, n, np.round(im[y0:y1, x0:x1]).astype(np.uint8), x0 - ax, y0 - ay))
    LG = 2040; x = y = h = 0; lug = []
    for p in cortes:
        hh, ww = p[2].shape[:2]
        if x + ww + 4 > LG: x = 0; y += h + 4; h = 0
        lug.append((x, y)); x += ww + 4; h = max(h, hh)
    T = np.zeros((y + h + 4, LG, 4), np.uint8)
    por = {}
    for (x, y), (c, n, im, ox, oy) in zip(lug, cortes):
        T[y:y + im.shape[0], x:x + im.shape[1]] = im
        por[(c, n)] = [x, y, im.shape[1], im.shape[0], float(ox), float(oy), None, None, False]
    k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]).astype(np.uint8), (5, 5)).astype(np.float32); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]
    T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
    nq = {"anda": NQ, "golpe": len(GOLPE), "parado": 1}[nome]
    q = []
    for v in range(8):
        src, esp = (v, False) if v <= 4 else (8 - v, True)
        for n in range(nq):
            e = list(por[(src, n)]); e[8] = esp; q.append(e)
    if nome != "parado":
        cv2.imwrite(f'assets/reino/ivana_{nome}.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100])
    J[nome] = {"n": nq, "q": q, "esc": ESC["golpe" if nome == "golpe" else "anda"]}
    if nome == "anda":
        J[nome]["nd"] = [NQ] * 8; J[nome]["ini"] = [v * NQ for v in range(8)]
# o parado mora na folha do andar: acrescenta os quadros parados ao fim dela
T = cv2.imread('assets/reino/ivana_anda.webp', -1); extra = []
y = T.shape[0] + 4; x = 0; h = 0; add = []
for (c, n, im, ax, ay) in pecas["parado"]:
    ys, xs = np.where(im[..., 3] > 6); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    cut = np.round(im[y0:y1, x0:x1]).astype(np.uint8)
    if x + cut.shape[1] + 4 > T.shape[1]: x = 0; y += h + 4; h = 0
    add.append((x, y, cut, x0 - ax, y0 - ay)); x += cut.shape[1] + 4; h = max(h, cut.shape[0])
N = np.zeros((y + h + 4, T.shape[1], 4), np.uint8); N[:T.shape[0]] = T
pq = []
for (x, y, cut, ox, oy) in add:
    N[y:y + cut.shape[0], x:x + cut.shape[1]] = cut; pq.append([x, y, cut.shape[1], cut.shape[0], float(ox), float(oy), None, None, False])
cv2.imwrite('assets/reino/ivana_anda.webp', N, [cv2.IMWRITE_WEBP_QUALITY, 100])
J["parado"]["q"] = [dict(zip(range(9), pq[v if v <= 4 else 8 - v])) for v in range(8)]
J["parado"]["q"] = [list(pq[v if v <= 4 else 8 - v][:8]) + [v > 4] for v in range(8)]
cv2.imwrite('assets/reino/ivana_m.png', np.zeros((4, 4, 3), np.uint8))
json.dump(J, open('data/ivana_anim.json', 'w'), separators=(',', ':'))
print("ok", {k: len(v["q"]) for k, v in J.items()})
