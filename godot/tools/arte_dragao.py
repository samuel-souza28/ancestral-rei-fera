"""Dragão Vermelho: vídeos do Gemini (tools/dragao/v1.mp4, v2.mp4) -> data/dragao.bin (quadros webp, lidos aos poucos em segundo plano)
e data/dragao.json; folhas de voo -> assets/dragao/voo_lado.png e voo_frente.png; chama e escama."""
import os, sys, json, io, cv2, numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; L, A = 1024, 576
# ação: vídeo, primeiro, último, passo
CENAS = {"idle": ("v2", 0, 60, 2), "rugido": ("v1", 0, 77, 1), "sopro": ("v1", 78, 151, 1), "garra": ("v1", 152, 238, 1), "vento": ("v2", 64, 134, 1), "ferido": ("v2", 142, 168, 1), "respeito": ("v2", 169, 239, 1)}
def limpa(f, folha=False):
    i = f[..., ::-1].astype(np.float32); r, g, b = i[..., 0], i[..., 1], i[..., 2]; k = np.maximum(g, b) - r; a = 1 - np.clip((k - 16) / 110, 0, 1)
    c = np.stack([r, np.minimum(g, r + 5), np.minimum(b, r + 5)], -1); bg = np.where((b > g)[..., None], np.float32([20, 109, 202]), np.float32([20, 245, 18])); u = np.clip((i - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .3), 0, 255)
    borda = (a < 1)[..., None]; u = np.dstack([u[..., 0], np.minimum(u[..., 1], u[..., 0] + 5), np.minimum(u[..., 2], u[..., 0] + 5)]); c = np.where(borda, u, c)
    if not folha:
        x = np.arange(i.shape[1]); pata = ((x > 300) & (x < 500)) | ((x > 670) & (x < 850)); a[664:][:, ~pata] = 0; a[662:][:, (x > 500) & (x < 670)] = 0                      # abaixo da mureta só as patas
        n, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(a > .35)); m = np.uint8(lb == (1 + st[1:, 4].argmax())); a *= cv2.GaussianBlur(cv2.dilate(m, np.ones((5, 5))).astype(np.float32), (3, 3), 0)
    else:
        w = cv2.dilate(np.uint8(a < .5), np.ones((13, 13)))[..., None] > 0; c = np.where(w, np.dstack([c[..., 0], np.minimum(c[..., 1], c[..., 0] * .84), np.minimum(c[..., 2], c[..., 0] * .95 + 4)]), c)
        a *= cv2.dilate(np.uint8(a > .5), np.ones((5, 5)))
    return np.dstack([c, a * 255])
def junto(p, t):
    q = p.copy(); q[..., :3] *= q[..., 3:] / 255; q = cv2.resize(q, t, interpolation=cv2.INTER_AREA); q[..., :3] /= np.maximum(q[..., 3:] / 255, .01); return np.uint8(np.clip(q, 0, 255))
MX, MY = 260, 170                                  # folga em volta do vídeo, para as pontas das asas que saíram dele
SIFT = None
def cortado(c, lado): h = c[:640, :, 3] > 90; return int(h[:, 2 if lado == "e" else -3].sum()) + int(h[2, :420].sum() if lado == "e" else h[2, 860:].sum())
def feicoes(c, lado):
    global SIFT
    SIFT = SIFT or cv2.SIFT_create(6000, contrastThreshold=.02); m = np.uint8(cv2.erode(np.uint8(c[..., 3] > 200), np.ones((5, 5)))) * 255; m[640:] = 0
    if lado == "e": m[:, 400:] = 0
    else: m[:, :860] = 0
    return SIFT.detectAndCompute(cv2.cvtColor(np.uint8(c[..., :3]), cv2.COLOR_RGB2GRAY), m)
def ajuste(fa, fb):                                 # leva a asa inteira (a) para o lugar dela no quadro cortado (b)
    q = [x for x, y in cv2.BFMatcher().knnMatch(fa[1], fb[1], k=2) if x.distance < .8 * y.distance]
    if len(q) < 10: return None
    pa, pb = np.float32([fa[0][x.queryIdx].pt for x in q]), np.float32([fb[0][x.trainIdx].pt for x in q]); M, i = cv2.estimateAffine2D(pa, pb, ransacReprojThreshold=6, maxIters=6000)
    if M is None or i.sum() < 9: return None
    # afina com os pontos perto da borda do vídeo, que é onde as duas metades se encontram
    e = np.hypot(*(pa @ M[:, :2].T + M[:, 2] - pb).T); perto = np.minimum(np.minimum(pb[:, 0], 1280 - pb[:, 0]), pb[:, 1] + 60); g = e < 26
    if g.sum() > 14:
        w = np.exp(-(perto / 130.) ** 2) + .03
        for _ in range(6):
            r = np.hypot(*(pa @ M[:, :2].T + M[:, 2] - pb).T); v = w * g / (1 + (r / 5) ** 2); B = np.column_stack([pa, np.ones(len(pa))]); S_ = B.T @ (B * v[:, None]) + np.diag([1e-3, 1e-3, 1e-5]); M = (np.linalg.solve(S_, B.T @ (pb * v[:, None]) + np.diag([1e-3, 1e-3, 1e-5]) @ M.T)).T
    return M, int(i.sum())
def completa(C):                                    # C: quadros limpos em sequência -> telas maiores, com as asas completas
    O = []; n = len(C)
    for c in C: z = np.zeros((720 + MY, 1280 + 2 * MX, 4), np.float32); z[MY:, MX:MX + 1280] = c; z[..., :3] *= z[..., 3:] / 255; O.append(z)
    for lado in "ed":
        k = [cortado(c, lado) for c in C]; bons = [i for i in range(n) if k[i] <= 3]; F = {}; Ms = {}
        if not bons: continue
        fe = lambda i: F.setdefault(i, feicoes(C[i], lado))
        i = 0
        while i < n:
            if k[i] <= 3: i += 1; continue
            j = i
            while j < n and k[j] > 3: j += 1
            antes = [b for b in bons if b < i][-1:]; dep = [b for b in bons if b >= j][:1]; cand = antes + dep; tot = {b: 0 for b in cand}; aj = {}
            for b in cand:
                for q in range(i, j):
                    v = ajuste(fe(b), fe(q)); aj[b, q] = v; tot[b] += v[1] if v else -40
            b = max(cand, key=lambda w: tot[w]); P = [(q, aj[b, q][0].ravel()) for q in range(i, j) if aj[b, q]]
            if P:                                   # os parâmetros mudam macio de um quadro para o outro
                xs = np.array([p[0] for p in P]); ys = np.array([p[1] for p in P]); T = np.stack([np.interp(np.arange(i, j), xs, ys[:, w]) for w in range(6)], 1)
                T = np.stack([np.convolve(np.pad(T[:, w], 2, "edge"), [.1, .2, .4, .2, .1], "valid") for w in range(6)], 1); fonte = C[b].copy(); fonte[..., :3] *= fonte[..., 3:] / 255
                for q in range(i, j):
                    M = T[q - i].reshape(2, 3).copy(); M[:, 2] += (MX, MY); w = cv2.warpAffine(fonte, M, (1280 + 2 * MX, 720 + MY), flags=cv2.INTER_CUBIC)
                    yy, xx = np.mgrid[0:720 + MY, 0:1280 + 2 * MX].astype(np.float32); d = np.minimum(xx - MX, MX + 1279 - xx); d = np.minimum(d, yy - MY); g = np.clip((d - 3) / 14., 0, 1)[..., None]                 # 1 dentro do vídeo, 0 fora
                    meio = (xx < MX + 440) if lado == "e" else (xx > MX + 830); m = meio[..., None]; O[q] = np.where(m, O[q] * g + np.clip(w, 0, 255) * (1 - g), O[q])
                print("  asa", lado, i, j - 1, "<-", b, "pontos", tot[b] // (j - i), flush=True)
            else: print("  asa", lado, i, j - 1, "SEM AJUSTE")
            i = j
    for z in O: z[..., :3] /= np.maximum(z[..., 3:] / 255, .01)
    return O
def um(z):
    s = io.BytesIO(); Image.fromarray(z).save(s, "WEBP", quality=82, alpha_quality=90, method=4); return s.getvalue()
def le(n):
    v = cv2.VideoCapture(R + f"tools/dragao/{n}.mp4"); o = []
    while True:
        ok, f = v.read()
        if not ok: return o
        o.append(f)
def folhas():
    for n, h2 in (("voo_lado", 716 / 1449),):
        i = limpa(cv2.imread(R + f"tools/dragao/{n}.jpg"), True); H, W = i.shape[:2]; cw = W / 4; ch = H / 2; o = np.zeros((2 * 380, 4 * 340, 4), np.uint8)
        for k in range(8):
            y = (k // 4) * h2 * H; x = (k % 4) * cw; p = i[int(y):int(y + ch), int(x):int(x + cw)]
            if p.shape[0] < int(ch): p = np.vstack([p, np.zeros((int(ch) - p.shape[0], p.shape[1], 4), np.float32)])
            q = junto(p, (336, 378)); o[k // 4 * 380:k // 4 * 380 + 378, k % 4 * 340 + 2:k % 4 * 340 + 338] = q
        Image.fromarray(o).save(R + f"assets/dragao/{n}.png")
    # chama: 4 borrões de fogo feitos com ruído, brancos (a cor vem do jogo)
    g = np.random.default_rng(7); o = np.zeros((128, 512, 4), np.uint8); yy, xx = np.mgrid[0:128, 0:128] / 63.5 - 1
    for k in range(4):
        z = sum(cv2.resize(g.random((s, s)).astype(np.float32), (128, 128), interpolation=cv2.INTER_CUBIC) / 1.7 ** j for j, s in enumerate((5, 9, 17, 33))); z = (z - z.min()) / np.ptp(z); d = np.hypot(xx, yy)
        a = np.clip((1.02 - d) * 1.9, 0, 1) ** 1.2 * np.clip((z - .06 - .20 * d) * 2.6, 0, 1); o[:, k * 128:k * 128 + 128] = np.dstack([np.full((128, 128, 3), 255), a * 255])
    Image.fromarray(o).save(R + "assets/dragao/chama.png")
    i = cv2.imread(R + "tools/dragao/beirada.jpg")[..., ::-1]; p = cv2.resize(i[420:500, 700:780], (96, 96), interpolation=cv2.INTER_CUBIC); m = np.zeros((384, 384), np.uint8)           # escama em gota, com a textura do ombro
    t = np.linspace(0, 2 * np.pi, 200); m = cv2.fillPoly(m, [np.int32(np.stack([192 + 118 * np.sin(t) * np.sqrt(np.clip((1 - np.cos(t)) / 2, 0, 1)) ** .7, 186 - 168 * np.cos(t)], 1))], 255); m = cv2.resize(m, (96, 96), interpolation=cv2.INTER_AREA) / 255.
    ds = cv2.distanceTransform(np.uint8(m > .5), cv2.DIST_L2, 5); luz = .55 + .75 * np.clip(ds / 26, 0, 1) - .25 * (np.mgrid[0:96, 0:96][0] / 96.); c = p * luz[..., None]; f = (np.clip(1 - np.abs(ds - 3.4) / 2.2, 0, 1))[..., None]; c = c * (1 - f) + np.float32([255, 158, 60]) * f
    Image.fromarray(np.uint8(np.dstack([np.clip(c, 0, 255), m * 255]))).save(R + "assets/dragao/escama.png")
if __name__ == "__main__":
    folhas(); V = {n: le(n) for n in ("v1", "v2")}; d = {}; pos = 0
    with open(R + "data/dragao.bin", "wb") as s, ProcessPoolExecutor(2) as ex:
        for k, (v, a, z, p) in CENAS.items():
            O = completa(list(ex.map(limpa, V[v][a:z + 1:p], chunksize=4))); W, H = round((1280 + 2 * MX) * .8), round((720 + MY) * .8); O = [junto(o, (W, H)) for o in O]
            t = np.max([o[..., 3] for o in O], 0) > 20; xs = np.where(t.any(0))[0]; ys = np.where(t.any(1))[0]; x0, x1, y0, y1 = xs[0] // 4 * 4, min(W, (xs[-1] // 4 + 1) * 4), ys[0] // 4 * 4, min(H, (ys[-1] // 4 + 1) * 4); q = []        # cada cena só do tamanho que usa
            if len(sys.argv) > 1: np.save(f"/tmp/cena_{k}.npy", np.stack([o[y0:y1, x0:x1] for o in O[::6]]))
            for w in ex.map(um, [o[y0:y1, x0:x1] for o in O], chunksize=4): s.write(w); q.append([pos, len(w)]); pos += len(w)
            d[k] = {"fps": 24 / p, "q": q, "r": [int(x0 - MX * .8), int(y0 - MY * .8), int(x1 - x0), int(y1 - y0)]}; print(k, len(q), pos // 1024, "KB", d[k]["r"], flush=True)
    json.dump({"l": L, "a": A, "cenas": d}, open(R + "data/dragao.json", "w"))
