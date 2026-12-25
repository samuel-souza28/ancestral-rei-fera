"""Sopro do Dragão Vermelho em vídeo (tools/dragao/v3.mp4 na colina, v4.mp4 voando; Gemini, fundo azul) -> tira o azul e o fogo de desenho e guia o fogo novo; quem monta e grava é tools/arte_dragao_filmes.py. `ver` = prévia em /tmp/o.png.
Cada quadro é uma folha com o dragão em cima e o fogo embaixo (o fogo é desenhado por cima de tudo, com luz própria). O fogo é o do vídeo:
serve de guia (boca, alvo, mancha) para um fogo de partículas realista (tools/fogo_real.py): o do vídeo tinha cara de desenho animado. "jato" = boca e centro/largura do fogo em cada altura, para o dano e a luz."""
import os, sys, json, io, cv2, numpy as np
from PIL import Image
import itertools
from concurrent.futures import ProcessPoolExecutor
import fogo_real as FR
cv2.setNumThreads(1)
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"
CENAS = {"fogo_c": ("v3", 26, 206, .88), "fogo_v": ("v4", 5, 207, 1.)}      # vídeo, primeiro, último, escala do dragão na folha
EF, LIN = FR.EF, list(range(300, 721, 30)); s_ = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1)); G = lambda z, s: cv2.GaussianBlur(np.float32(z), (0, 0), s)

def chave(p):
    i = p[..., ::-1].astype(np.float32); r, g, b = i[..., 0], i[..., 1], i[..., 2]; a = 1 - np.clip((b - np.maximum(r, g) - 6) / 222, 0, 1); d = np.maximum(a, .08); u = np.stack([r / d, g / d, (b - (1 - a) * 250) / d], -1).clip(0, 255); u[..., 2] = np.minimum(u[..., 2], np.maximum(u[..., 0], u[..., 1]) * .72 + 2); return u, a
def separa(u, a, bruto):
    """onde é fogo: manchas laranja com miolo amarelo-claro, mais os pedacinhos soltos no azul"""
    r, g, b = [u[..., k] for k in range(3)]; B = bruto[..., 0]; cl = (r > 244) & (g > 226) & (B > 96) & (a > .8); m = np.uint8((r > 218) & (g > 58) & (r - np.minimum(b, B) > 60 - 60 * (cl)) & (r + g > 292) & (a > .35) | cl); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((3, 3)))
    n, lb, st, _ = cv2.connectedComponentsWithStats(m, connectivity=8); L = lb.ravel(); ar = np.maximum(st[:, 4], 1); q = np.bincount(L, weights=cv2.morphologyEx(np.uint8(cl), cv2.MORPH_OPEN, np.ones((3, 3))).ravel(), minlength=n)
    mr, mg, mB = [np.bincount(L, weights=z.ravel().astype(np.float32), minlength=n) / ar for z in (r, g, B)]
    toca = np.bincount(L, weights=cv2.dilate(np.uint8(a < .4), np.ones((17, 17))).ravel(), minlength=n) > 0
    ok = ((q / ar > .34) & (mr > 243) & (ar > 200) & (toca | (mr > 248))) | ((ar > 9000) & (mr > 238)) | ((mr > 232) & (mg < 152) & (mB < 76) & (ar > 6)); ok[0] = False; m = ok[lb]      # a barriga dourada fica cercada de dragão: não é fogo
    n, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8((a > .45) & ~m), connectivity=4); L = lb.ravel(); ar = np.maximum(st[:, 4], 1); mr, mg = [np.bincount(L, weights=z.ravel(), minlength=n) / ar for z in (r, g)]
    ok = (ar < 5000) & (mr > 196) & (mg > 46) | (ar < 24); ok[0] = False; return m | ok[lb]                                   # línguas soltas
def quadro(x):
    v, f, esc = x; p = cv2.imread(f"/tmp/q{v[1]}/{f:03d}.png"); H, W = p.shape[:2]; u, a = chave(p); m = separa(u, a, p); ys, xs = np.nonzero(m); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # o dragão: sai o fogo que está fora dele e o halo roxo do azul
    dr = a * (1 - m); perto = G(cv2.dilate(np.uint8(m), np.ones((3, 3))), 16) > .012; roxo = np.clip((u[..., 2] - u[..., 1] - 12) / 22, 0, 1) * perto; dr = dr * (1 - roxo); corpo = cv2.morphologyEx(np.uint8((dr > .7)), cv2.MORPH_OPEN, np.ones((7, 7))); n, lb, st, _ = cv2.connectedComponentsWithStats(corpo); gr = st[:, 4] > 420; gr[0] = False; corpo = np.uint8(gr[lb])
    junto = cv2.morphologyEx(cv2.copyMakeBorder(corpo, 40, 40, 40, 40, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, cv2.getStructuringElement(2, (61, 61)))[40:-40, 40:-40] | cv2.dilate(corpo, np.ones((9, 9))); D = np.where(m, a * junto, dr * cv2.dilate(corpo, np.ones((13, 13))))
    bra = G(u * m[..., None], 9) / np.maximum(G(m, 9), .05)[..., None] * np.float32([.86, .46, .26]); w = G(m, 1.2)[..., None]; dragao = np.dstack([(u * (1 - w) + bra * w) * D[..., None], D * 255])      # por baixo do fogo o corpo fica em brasa, sem o traço do desenho
    info = None; mp = None
    if m.sum() > 300:
        n, lb, st, ct = cv2.connectedComponentsWithStats(np.uint8(m)); k = 1 + np.argmax(st[1:, 4]); M = lb == k; Y, X = np.nonzero(M); topo = Y.min(); lin = []
        for y in LIN: z = np.nonzero(M[min(y, H - 1)])[0]; lin.append([round(float(z.mean())), round(float(z.max() - z.min()) / 2)] if len(z) > 3 else None)
        bx = float(X[Y < topo + 10].mean()); alt = Y.max() - topo; pts = []                              # mira: a linha do jato perto da boca, sem o fogo espalhado no chão
        for z in np.linspace(.22, .52, 7): q = np.nonzero(M[int(topo + z * alt)])[0]; q = q if len(q) else np.array([bx]); c = np.split(q, np.nonzero(np.diff(q) > 6)[0] + 1); c = min(c, key=lambda v: abs(v.mean() - (pts[-1][0] if pts else bx))); pts.append((c.mean(), topo + z * alt))
        p_ = np.float32(pts); d = (p_ - (bx, topo)).mean(0); d /= max(np.hypot(*d), 1); L = max((Y.max() - topo) / max(d[1], .35), 60); alvo = [float(bx + d[0] * L), float(topo + d[1] * L)]
        info = [round(float(X[Y < topo + 10].mean())), int(topo), lin, alvo]; me = lambda z: np.uint8(cv2.copyMakeBorder(cv2.resize(np.uint8(z) * 255, (round(1280 * EF), round(720 * EF)), interpolation=cv2.INTER_AREA), 0, FR.H - round(720 * EF), round(FR.OX * EF), FR.W - round(1280 * EF) - round(FR.OX * EF), cv2.BORDER_REPLICATE) > 60); mp = me(m) + me(m & (cv2.dilate(junto, np.ones((15, 15))) > 0))
    return dragao, mp, info
def guias(Q):
    """boca, alvo e mancha de cada quadro; a boca fecha quando o fogo se solta dela"""
    g = []; ult = None; saiu = False
    for m, i in Q:
        if i is None: g.append((None, None, m)); continue
        b = np.float32(i[:2]) + (FR.OX, 0); a = np.float32(i[3]) + (FR.OX, 0)
        if ult is not None and (b[1] - ult[1] > 34 or np.hypot(*(b - ult)) > 95): saiu = True
        if saiu: g.append((None, None, m)); continue
        ult = b; d = a - b; L = max(np.hypot(*d), 1); g.append((b + d / L * 5, b + d / L * max(L, 480), m))
    P = [k for k, z in enumerate(g) if z[0] is not None]      # tira o tremor
    for c in (0, 1):
        v = np.float32([[g[k][c][0], g[k][c][1]] for k in P]); kk = np.float32([.2, .6, .2]) if c == 0 else np.hanning(9)[1:-1] / np.hanning(9).sum(); w = np.stack([np.convolve(np.pad(v[:, z], len(kk) // 2, mode="edge"), kk, "valid") for z in (0, 1)], -1)
        for k, z in zip(P, w): t = list(g[k]); t[c] = z; g[k] = tuple(t)
    return g
def quadro8(x): d, m, i = quadro((x[0], x[1], 1)); return np.uint8(np.clip(d, 0, 255)), m, i
def limpo(x):
    """quadro sem fogo (chegada): só tira o azul e o reflexo no chão"""
    v, f = x; u, a = chave(cv2.imread(f"/tmp/q{v[1]}/{f:03d}.png")); a = np.where(a < .30, 0, a) if v == "v6" and f > 150 or v == "v5" else a; m = cv2.morphologyEx(np.uint8(a > .7), cv2.MORPH_OPEN, np.ones((3, 3))); n, lb, st, _ = cv2.connectedComponentsWithStats(m); g = st[:, 4] > 60; g[0] = False; D = a * cv2.dilate(np.uint8(g[lb]), np.ones((7, 7))); return np.uint8(np.clip(np.dstack([u * D[..., None], D * 255]), 0, 255))
def chegada_emenda(v5, v6):
    """em que quadro o v5 (surge pequeno) vira o v6 (cresce e agarra): (quadro, deslocamento, escala, tronco do v6)"""
    def med(z): m = z[..., 3] > 128; d = cv2.distanceTransform(np.uint8(m), cv2.DIST_L2, 5); y, x = np.unravel_index(np.argmax(G(d, 2)), d.shape); return float(d.max()), float(x), float(y)      # espessura e lugar do tronco
    b = med(v6[1]); al = lambda z: cv2.resize(np.float32(z[..., 3]), None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
    def custo(k): p = med(v5[k]); return np.abs(cv2.warpAffine(al(v5[k]), np.float32([[1, 0, (b[1] - p[1]) / 4], [0, 1, (b[2] - p[2]) / 4]]), (320, 180)) - al(v6[1])).mean() + 25 * abs(p[0] / b[0] - 1)
    ka = min(range(21, 62), key=custo); p = med(v5[ka]); print("emenda", ka, round(custo(ka), 1), p, b); return ka, (p[1] - b[1], p[2] - b[2]), p[0] / b[0], b
def reduz(z, e): return cv2.resize(z, None, fx=e, fy=e, interpolation=cv2.INTER_AREA)
def cru(z): z = z.copy(); z[..., :3] = z[..., :3] * 255 / np.maximum(z[..., 3:], 1); return np.uint8(np.clip(z, 0, 255))
def arquivo(x):
    d, g, e, rd, rf = x; d = np.float32(d); g = np.float32(g); d = reduz(d[rd[1]:rd[1] + rd[3], rd[0]:rd[0] + rd[2]], e); W = max(d.shape[1], g.shape[1]); o = np.zeros((d.shape[0] + g.shape[0] + 4, W, 4), np.float32); o[:d.shape[0], :d.shape[1]] = d; o[d.shape[0] + 4:, :g.shape[1]] = g
    s = io.BytesIO(); Image.fromarray(cru(o)).save(s, "WEBP", quality=72, alpha_quality=75, method=5); return s.getvalue(), d.shape[:2], g.shape[:2]
if __name__ == "__main__":
    [os.makedirs("/tmp/q" + k, exist_ok=True) for k in "3456"]
    for k in "3456": os.path.exists(f"/tmp/q{k}/240.png") or os.system(f"ffmpeg -y -v error -i {R}tools/dragao/v{k}.mp4 /tmp/q{k}/%03d.png")
    ex = ProcessPoolExecutor(2)
    def aos_poucos(f, L, n=6):                                                                                # poucos quadros por vez na memória
        L = iter(L)
        while True:
            g = list(itertools.islice(L, n))
            if not g: return
            yield from ex.map(f, g)
    def cena(v, a, b):
        Q = list(ex.map(quadro8, [(v, f) for f in range(a, b)], chunksize=4)); return Q, FR.simula(guias([q[1:] for q in Q]), chao=782. if v == "v3" else 728.)
    if "ver" in sys.argv:
        L = []
        for v, a, b, W_ in (("v3", 40, 126, (48, 58, 80, 100, 122)), ("v4", 48, 140, (60, 80, 100, 122, 138))):
            Q, F = cena(v, a, b)
            for k, f in enumerate(W_):
                d = np.float32(Q[f - a][0]); d = cv2.copyMakeBorder(d, 0, FR.OY, FR.OX, FR.OX, cv2.BORDER_CONSTANT); g = cv2.resize(F[f - a], (d.shape[1], d.shape[0])); o = np.zeros((*d.shape[:2], 3), np.float32); o[:] = (70, 110, 80) if k % 2 == 0 else (30, 38, 62); o = o * (1 - d[..., 3:] / 255) + d[..., :3]; o = o * (1 - g[..., 3:] / 255) + g[..., :3]; L.append(reduz(np.clip(o, 0, 255), .62))
        L += [L[0] * 0] * 2; cv2.imwrite("/tmp/o.png", np.uint8(np.vstack([np.hstack(L[i:i + 3]) for i in range(0, 12, 3)]))[..., ::-1]); sys.exit()
