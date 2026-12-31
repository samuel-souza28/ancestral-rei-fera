#!/usr/bin/env python3
"""As cinco feras Ancestrais (vídeos do Samuel no Gemini, 30/12, fundo preto). O preto vira transparência no jogo (ancestral.gdshader): aqui ficam só a cor e o brilho.
Saída: data/anc_<fera>.bin/json (filmes de Filme: 30 quadros por segundo), assets/sfx/anc_<fera>.ogg (o som do próprio vídeo, no mesmo corte), assets/hud/anc_asa.png (a asa da fênix para o Jin).
uso: python3 tools/arte_ancestrais.py PASTA_DOS_VIDEOS  (v1 fênix, v2 leviatã, v3 tigre de costas, v4 tartaruga, v5 águia, t1 e t2 tigres de dois em dois)"""
import sys, io, json, subprocess, cv2, numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
V = sys.argv[1]; s_ = lambda a, b, x: (lambda u: u * u * (3 - 2 * u))(np.clip((x - a) / (b - a), 0, 1))
#        vídeo, escala, trechos de quadros do vídeo
F = {"fenix": (1, .92, [(24, 48), (62, 130), (184, 236)]), "leviata": (2, .80, [(6, 46), (92, 150), (176, 228)]), "tartaruga": (4, .80, [(10, 50), (90, 150), (186, 236)]), "aguia": (5, .80, [(16, 62), (62, 108), (170, 234)])}
def le(n, pre="v"):
    b = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{V}/{pre}{n}.mp4", "-f", "rawvideo", "-pix_fmt", "bgr24", "-"], capture_output=True).stdout; return np.frombuffer(b, np.uint8).reshape(-1, 720, 1280, 3)
def limpa(a):          # o preto do vídeo não é bem preto: tira o véu, sem comer a fumaça
    a = a.astype(np.float32); m = a.max(2, keepdims=True); return a * s_(7, 30, m)
def moldura(nome, i):          # onde a tela do vídeo corta a névoa e as ondas, a beirada se desfaz em curva
    Y, X = np.mgrid[0:720, 0:1280].astype(np.float32); x, y = X / 1280, Y / 720; f = s_(0, .08, x) * s_(0, .08, 1 - x) * s_(0, .05, y)
    if nome == "fenix": return (f * s_(0, .07, 1 - y))[..., None]
    n = np.sin(x * 23 + i * .05) * .5 + np.sin(x * 51 - i * .08) * .3 + np.sin(x * 9 + 1) * .4; e = np.hypot((x - .5) / .5, (y - .5) / .505) + n * .035; return (f * np.where(y > .5, 1 - s_(.66, .97, e), 1))[..., None]
def cod(a, e):
    if e != 1: a = cv2.resize(a, None, fx=e, fy=e, interpolation=cv2.INTER_AREA)
    s = io.BytesIO(); Image.fromarray(a.clip(0, 255).astype(np.uint8)[..., ::-1]).save(s, "WEBP", quality=74, method=5); return s.getvalue()
def caixa(L, g=8):
    m = np.max([z.max(2) for z in L], 0) > 14; ys, xs = np.nonzero(m); return max(xs.min() - g, 0), max(ys.min() - g, 0), min(xs.max() + g, 1280), min(ys.max() + g, 720)
def grava(nome, filmes, imgs):
    b = b"".join(imgs); o = 0; idx = []
    for i in imgs: idx.append([o, len(i)]); o += len(i)
    open(f"data/anc_{nome}.bin", "wb").write(b); json.dump({"img": idx, "filmes": filmes}, open(f"data/anc_{nome}.json", "w"), separators=(",", ":")); print(nome, len(imgs), "quadros", round(len(b) / 1e6, 1), "MB", flush=True)
def som(nome, n, trechos, vol=1., pre="v"):
    f = ";".join(f"[0:a]atrim={a / 24}:{b / 24},asetpts=PTS-STARTPTS,atempo=1.25,afade=t=in:d=0.03,afade=t=out:st={(b - a) / 30 - .06}:d=0.06[a{i}]" for i, (a, b) in enumerate(trechos)); k = "".join(f"[a{i}]" for i in range(len(trechos)))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f"{V}/{pre}{n}.mp4", "-filter_complex", f"{f};{k}concat=n={len(trechos)}:v=0:a=1,volume={vol}[o]", "-map", "[o]", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", f"assets/sfx/anc_{nome}.ogg"], check=True)
def costura(m, x0, L=70):          # caminho mais escuro de cima a baixo entre dois tigres
    a = max(x0 - L, 0); c = cv2.GaussianBlur(m, (0, 0), 1.2)[:, a:x0 + L] + np.abs(np.arange(-L, L)[:m.shape[1] - a]) * .02; d = c.copy()
    for y in range(1, len(d)): p = d[y - 1]; d[y] += np.minimum(p, np.minimum(np.r_[1e9, p[:-1]], np.r_[p[1:], 1e9]))
    s = np.zeros(len(d), int); s[-1] = d[-1].argmin()
    for y in range(len(d) - 2, -1, -1): j = s[y + 1]; u = max(j - 1, 0); s[y] = u + d[y, u:j + 2].argmin()
    return s + a
with ThreadPoolExecutor(3) as ex:
    for nome, (n, e, tr) in ({} if "tigre" in sys.argv else F).items():
        v = le(n); L = [limpa(v[f]) * moldura(nome, f) for a, b in tr for f in range(a, b)]; x0, y0, x1, y1 = caixa(L); q = [[i, int(x0), int(y0), int(x1 - x0), int(y1 - y0)] for i in range(len(L))]
        grava(nome, {"a": {"q": q}}, list(ex.map(lambda z: cod(z[y0:y1, x0:x1], e), L))); som(nome, n, tr)
    # --- tigre: t1 (frente e diagonal) e t2 (lado e diagonal de costas) são os vídeos de dois em dois; as costas vêm do v3. Todos no mesmo ritmo:
    # quadro 0 abaixa, 6 sai do chão, 24 toca o chão, 34 pronto para o próximo bote
    v = L = None; T = {}
    def fita(n):          # um vídeo por vez na memória
        if n not in T: T.clear(); T[n] = le(n, "" if isinstance(n, str) else "v")
        return T[n]
    R = {0: (60, 70, 102, 120), 1: (60, 70, 102, 120), 2: (68, 76, 117, 138), 3: (68, 76, 117, 138), 4: (66, 76, 105, 122)}
    def maior(a, t=60): n, lb, st, _ = cv2.connectedComponentsWithStats((a.max(2) > t).astype(np.uint8)); g = 1 + st[1:, 4].argmax(); return lb == g, st[g]
    def lado(k, f):
        X = np.arange(1280)[None]
        if k < 4: a = limpa(fita("t1" if k < 2 else "t2")[f]); S = costura(a.max(2), 620 if k < 2 else 668, 80 if k < 2 else 34)[:, None]; return a * np.clip((S - X if k % 2 == 0 else X - S) / 7, 0, 1)[..., None]
        a = limpa(fita(3)[f]); return a * np.clip((X - costura(a.max(2), 1094)[:, None]) / 7, 0, 1)[..., None] * np.clip((1279 - X) / 45, 0, 1)[..., None]
    alt = lambda k, f: maior(lado(k, f))[1][3]; ec = alt(0, 6) * 542 / 505 / alt(4, 40); print("costas x", round(ec, 2)); fil = {}; imgs = []; pe = []
    for k in range(5):
        c = R[k]; fs = [round(float(np.interp(q, (0, 6, 24, 34), c))) for q in range(35)]; P = [lado(k, f).clip(0, 255).astype(np.uint8) for f in fs]; p = []
        if k == 4: M = np.float32([[ec, 0, 640 - 1166 * ec], [0, ec, 520 - 500 * ec]]); P = [cv2.warpAffine(z, M, (1280, 720), flags=cv2.INTER_CUBIC) for z in P]
        for q in (5, 25 if k != 4 else 24, 33):
            z, b = maior(P[q], 90); ys, xs = np.nonzero(z); p.append([float(b[0] + b[2] / 2), float(np.percentile(ys, 99.3))])
        pe.append(p); x0, y0, x1, y1 = caixa(P); fil[f"t{k}"] = {"q": [[len(imgs) + i, int(x0), int(y0), int(x1 - x0), int(y1 - y0)] for i in range(len(P))]}; imgs += list(ex.map(lambda z: cod(z[y0:y1, x0:x1], 1), P))
    X, Y = np.meshgrid(np.arange(1280.), np.arange(720.)); w = (s_(0, 90, X) * (1 - s_(600, 705, X)) * s_(0, 60, Y) * (1 - s_(610, 720, Y)))[..., None]; L = [limpa(fita("t2")[round(156 + q * 1.5)]) * w for q in range(33)]; L = [z.astype(np.uint8) for z in L]      # o rugido de lado, com os raios
    b = maior(L[0], 90)[1]; pr = [float(b[0] + b[2] / 2), float(b[1] + b[3] - 6)]; x0, y0, x1, y1 = caixa(L); fil["ruge"] = {"q": [[len(imgs) + i, int(x0), int(y0), int(x1 - x0), int(y1 - y0)] for i in range(len(L))]}; imgs += list(ex.map(lambda z: cod(z[y0:y1, x0:x1], 1), L))
    fil["pe"] = {"q": [], "salto": pe, "ruge": pr}; print(pe, pr); grava("tigre", fil, imgs); som("tigre", 3, [(98, 122)]); som("tigre_ruge", "2", [(158, 206)], pre="t")
a = cv2.imread("tools/ancestrais/fenix.jpg"); k = a.shape[1] / 2576; w = limpa(a[int(215 * k):int(735 * k), int(1672 * k):int(2062 * k)]); h, l = w.shape[:2]; X, Y = np.meshgrid(np.arange(l) / l, np.arange(h) / h); w *= (1 - s_(.90, 1., X))[..., None]          # a asa esquerda das costas; a direita é o espelho
cv2.imwrite("assets/hud/anc_asa.png", cv2.resize(w, (300, 400), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8))
