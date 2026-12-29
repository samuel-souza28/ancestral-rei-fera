"""Caminhada de um NPC do Reino a partir do vídeo do Gemini (1280x720, 5 vistas em colunas de 256: frente, frente-direita,
direita, costas-direita, costas; fundo verde ou magenta liso). As vistas 5, 6 e 7 são espelho de 3, 2 e 1.
Uso: python3 tools/npc_video.py NOME PASTA_QUADROS (001.png...). Saída: assets/reino/anda_NOME.webp e data/anda_NOME.json
{anda: {n, nd, ini, q}, parado: {n, q}, alt}: q = [x, y, w, h, canto em relação ao pé, -, -, espelho]; alt = altura parada em px da folha."""
import cv2, json, numpy as np, sys
NOME, A = sys.argv[1], sys.argv[2]
NQ = 12
K = 0.5                                         # a folha sai com metade do vídeo: ~300 px de altura, o dobro do que aparece no jogo
F0 = np.median(cv2.imread(f'{A}/001.png').astype(np.float32)[:12].reshape(-1, 3), 0)
# o Gemini não põe as 5 vistas em colunas exatas de 256 e um braço ou uma cauda passa da divisa (1.3.1: braço do Seu Bento cortado).
# Cada vista vem de uma janela larga em volta do centro dela no quadro parado; o que for do vizinho cai fora com o maior pedaço (alfa).
_c0 = (np.abs(cv2.imread(f'{A}/001.png').astype(np.float32) - F0).max(2) > 40).sum(0) > 3
_runs = []; _x = 0
while _x < 1280:
    if _c0[_x]:
        a = _x
        while _x < 1280 and _c0[_x]: _x += 1
        if _runs and a - _runs[-1][1] < 14: _runs[-1][1] = _x
        else: _runs.append([a, _x])
    _x += 1
_runs = sorted(sorted(_runs, key=lambda r: r[0] - r[1])[:5])
CENTRO = [(a + b) // 2 for a, b in _runs] if len(_runs) == 5 else [148, 408, 642, 872, 1132]      # caudas encostadas: o lugar de sempre do Gemini
print(NOME, "centros", CENTRO, flush=True)
def le(i, c):                                  # em cada quadro, a divisa com o vizinho fica na coluna mais vazia entre os dois
    f = cv2.imread(f'{A}/{i + 1:03d}.png'); col = (np.abs(f.astype(np.float32) - F0).max(2) > 40).sum(0)
    a = 0 if c == 0 else CENTRO[c - 1] + 40 + int(np.argmin(col[CENTRO[c - 1] + 40:CENTRO[c] - 40]))
    b = 1280 if c == 4 else CENTRO[c] + 40 + int(np.argmin(col[CENTRO[c] + 40:CENTRO[c + 1] - 40]))
    f[:, :a] = F0; f[:, b:] = F0
    f = cv2.copyMakeBorder(f, 0, 0, 200, 200, cv2.BORDER_CONSTANT, value=[int(v) for v in F0])
    return f[:, CENTRO[c] + 200 - 190:CENTRO[c] + 200 + 190]
VERDE = F0[1] > max(F0[0], F0[2])
def sat(f): return f[..., 1] - np.maximum(f[..., 0], f[..., 2]) if VERDE else np.minimum(f[..., 0], f[..., 2]) - f[..., 1]
def masc(im):                                  # só o maior pedaço: na janela larga entra um pedaço do vizinho
    f = im.astype(np.float32); m = ((np.abs(f - F0).max(2) > 40) if VERDE else (sat(f) < 60)).astype(np.uint8)
    k, L, st, _ = cv2.connectedComponentsWithStats(m)
    if k > 1: m = (L == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
    return m.astype(np.float32)
def alfa(im):
    f = im.astype(np.float32); F = np.median(np.concatenate([f[:20].reshape(-1, 3), f[-20:].reshape(-1, 3)]), 0)
    s = sat(f); S = float(sat(F[None, None])[0, 0])
    if VERDE:                                      # roupa verde (Zaira, Rosa): mede a distância da cor do fundo em cada canal, não só o quanto é verde
        d = np.abs(f - F).max(2); al = np.clip((d - 16) / 30, 0, 1)
    else:
        al = 1 - np.clip((s - 8) / (S * .80 - 8), 0, 1); al = np.clip((al - .06) / .90, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .15)
    b = cv2.erode((al > .97).astype(np.uint8), np.ones((7, 7), np.uint8)) == 0                                 # tira o reflexo do fundo só nas bordas: roupa verde ou rosa continua com a cor dela
    if VERDE: c[..., 1] = np.where(b, np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.03), c[..., 1])
    else:
        lim = c[..., 1] * 1.03 + 6; c[..., 0] = np.where(b, np.minimum(c[..., 0], np.maximum(lim, c[..., 2] * 0 + lim)), c[..., 0]); c[..., 2] = np.where(b, np.minimum(c[..., 2], lim), c[..., 2])
    n, L, st, _ = cv2.connectedComponentsWithStats((al > .2).astype(np.uint8))
    if n > 1:
        g = 1 + np.argmax(st[1:, 4]); al = al * cv2.dilate((L == g).astype(np.uint8), np.ones((15, 15), np.uint8))
    al[al < .05] = 0
    return np.dstack([np.clip(c, 0, 255), al * 255])
def ancora(im):
    m = masc(im); pe = np.where(m.sum(1) > 14)[0].max()
    w = m[m.shape[0] // 2:].sum(0); return (w * np.arange(len(w))).sum() / w.sum(), pe
def ciclo(c):
    M = [cv2.GaussianBlur(masc(le(i, c)), (0, 0), 1.5) for i in range(240)]
    melhor = None
    for P in range(18, 44):
        for i0 in range(24, 150):
            e = np.abs(M[i0] - M[i0 + P]).sum()
            if melhor is None or e < melhor[0]: melhor = (e, P, i0)
    return melhor[1], melhor[2]
pecas = {"anda": [], "parado": []}; alts = []
for c in range(5):
    ax, ay = ancora(le(0, c)); P, i0 = ciclo(c); print(NOME, "vista", c, "ciclo", P, "início", i0, flush=True)
    a0 = alfa(le(0, c)); pecas["parado"].append((c, 0, a0, ax, ay)); ys = np.where(a0[..., 3] > 6)[0]; alts.append(ay - ys.min())
    for n in range(NQ): pecas["anda"].append((c, n, alfa(le(i0 + round(P * n / NQ), c)), ax, ay))
cortes = []
for nome in ("anda", "parado"):
    for (c, n, im, ax, ay) in pecas[nome]:
        ys, xs = np.where(im[..., 3] > 6); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        im = cv2.resize(np.round(im[y0:y1, x0:x1]).astype(np.uint8), None, fx=K, fy=K, interpolation=cv2.INTER_AREA)
        cortes.append((nome, c, n, im, (x0 - ax) * K, (y0 - ay) * K))
LG = 2040; x = y = h = 0; lug = []
for p in cortes:
    hh, ww = p[3].shape[:2]
    if x + ww + 4 > LG: x = 0; y += h + 4; h = 0
    lug.append((x, y)); x += ww + 4; h = max(h, hh)
T = np.zeros((y + h + 4, LG, 4), np.uint8); por = {}
for (x, y), (nome, c, n, im, ox, oy) in zip(lug, cortes):
    T[y:y + im.shape[0], x:x + im.shape[1]] = im; por[(nome, c, n)] = [x, y, im.shape[1], im.shape[0], float(ox), float(oy), None, None, False]
k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]).astype(np.uint8), (5, 5)).astype(np.float32); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]
T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
cv2.imwrite(f'assets/reino/anda_{NOME}.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100])
J = {"alt": float(np.median(alts)) * K}
for nome, nq in (("anda", NQ), ("parado", 1)):
    q = []
    for v in range(8):
        src, esp = (v, False) if v <= 4 else (8 - v, True)
        for n in range(nq): e = list(por[(nome, src, n)]); e[8] = esp; q.append(e)
    J[nome] = {"n": nq, "q": q}
J["anda"]["nd"] = [NQ] * 8; J["anda"]["ini"] = [v * NQ for v in range(8)]
json.dump(J, open(f'data/anda_{NOME}.json', 'w'), separators=(',', ':'))
print("ok", NOME, T.shape, "alt", J["alt"])
