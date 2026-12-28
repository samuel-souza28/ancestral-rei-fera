# Recorta o gato da Major (5 vistas do Gemini em fundo verde) -> assets/missoes/gato/gato_<vista>.png, 420x320, pé em (210,310).
# Uso: python3 tools/arte_gato.py gato.jpg assets/missoes/gato   (original guardado fora do repo: /home/claude/arte_in/gato/gato.jpg)
import cv2, numpy as np, sys, os
im = cv2.imread(sys.argv[1]).astype(np.float32)/255.0  # BGR
out = sys.argv[2]; os.makedirs(out, exist_ok=True)
H, W = im.shape[:2]
# cor do fundo: mediana das bordas
borda = np.concatenate([im[:40].reshape(-1,3), im[-40:].reshape(-1,3), im[:, :40].reshape(-1,3), im[:, -40:].reshape(-1,3)])
bg = np.median(borda, 0)
b, g, r = im[...,0], im[...,1], im[...,2]
d = g - np.maximum(r, b)
dbg = bg[1] - max(bg[0], bg[2])
a = 1 - np.clip((d - 0.06) / (dbg*0.88 - 0.06), 0, 1)
a = np.where(d < 0.03, 1.0, a)
# tira ruído solto: componentes pequenos
m = (a > 0.5).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
keep = np.zeros(n, bool)
for i in range(1, n):
    if st[i, cv2.CC_STAT_AREA] > 4000: keep[i] = True
core = keep[lab].astype(np.uint8)
perto = cv2.dilate(core, np.ones((61, 61), np.uint8))  # bigodes ficam perto do corpo
a = a * perto
# desmistura o verde
aa = np.maximum(a, 1e-3)[..., None]
f = (im - (1 - aa) * bg) / aa
f = np.clip(f, 0, 1)
# despill: verde não passa da média de R e B (+ folga)
lim = np.maximum(f[...,0], f[...,2]) + 0.04
f[...,1] = np.minimum(f[...,1], np.maximum(lim, f[...,1]*0 + 0))  # só reduz
f[...,1] = np.minimum(f[...,1], lim)
a[a < 0.04] = 0
# cada gato = um componente grande; cada pixel vai para o gato mais perto
n2, lab2, st2, cen = cv2.connectedComponentsWithStats(core, 8)
ids = sorted(range(1, n2), key=lambda i: cen[i][0])
print("gatos:", len(ids), [int(cen[i][0]) for i in ids])
assert len(ids) == 5, len(ids)
dist_lab = None
dists = []
for i in ids:
    msk = (lab2 != i).astype(np.uint8)
    dists.append(cv2.distanceTransform(msk, cv2.DIST_L2, 5))
dono = np.argmin(np.stack(dists), 0)
nomes = ["frente", "frente_direita", "direita", "costas_direita", "costas"]
rgba = np.dstack([f, a])
pecas = []
for k in range(5):
    p = rgba.copy(); p[..., 3] *= (dono == k)
    ys, xs = np.where(p[..., 3] > 0.02)
    p = p[ys.min():ys.max()+1, xs.min():xs.max()+1]
    pecas.append((p, ys.max()))
# todos com a mesma escala; chão em comum: alinhar pela linha dos pés de cada um
alt = max(p.shape[0] for p, _ in pecas)
esc = 300.0 / alt   # gato com até 300 px de altura
for (p, pe), nm in zip(pecas, nomes):
    h, w = p.shape[:2]
    pm = p.copy(); pm[..., :3] *= pm[..., 3:4]
    nh, nw = max(1, round(h*esc)), max(1, round(w*esc))
    s = cv2.resize(pm, (nw, nh), interpolation=cv2.INTER_AREA)
    al = s[..., 3:4]; c = np.where(al > 1e-4, s[..., :3]/np.maximum(al, 1e-4), 0)
    o = np.dstack([c, al[..., 0]])
    # tela fixa 360x320, pé em (180, 310)
    tela = np.zeros((320, 420, 4), np.float32)
    ox = 210 - nw//2; oy = 310 - nh
    tela[oy:oy+nh, ox:ox+nw] = o
    cv2.imwrite(f"{out}/gato_{nm}.png", np.clip(tela*255+0.5, 0, 255).astype(np.uint8)[..., [0,1,2,3]])
    print(nm, nw, nh)
