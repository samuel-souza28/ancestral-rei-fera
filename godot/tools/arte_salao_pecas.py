#!/usr/bin/env python3
"""Peças do 5º andar, Salões de Cristal: as mesmas pedras e cristais das cavernas (arte do Samuel), com o âmbar virando gelo e o musgo virando geada; e as teias, desenhadas aqui.
saída: assets/cavernas/pecas_5*.webp e data/gruta_pecas_5*.json (folha h = teias), assets/cavernas/cristal_chao.webp (chão polido; alfa = junta)"""
import cv2, json, shutil, numpy as np
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
RAMPA = np.float32([[52, 22, 8], [112, 58, 18], [176, 104, 36], [220, 158, 74], [240, 200, 132], [252, 232, 196], [255, 252, 246]])      # BGR, do fundo ao brilho
def rampa(v): x = np.clip(v, 0, 1) * (len(RAMPA) - 1); i = np.minimum(x.astype(int), len(RAMPA) - 2); f = (x - i)[..., None]; return RAMPA[i] * (1 - f) + RAMPA[i + 1] * f
def gelo(i, folha):
    b, g, r = (i[..., k].astype(np.float32) for k in range(3)); mx, mn = np.maximum(np.maximum(b, g), r), np.minimum(np.minimum(b, g), r); s = (mx - mn) / np.maximum(mx, 1); H = cv2.cvtColor(i[..., :3], cv2.COLOR_BGR2HSV)[..., 0].astype(np.float32); o = i[..., :3].astype(np.float32); l = (.2 * b + .5 * g + .3 * r) / 255
    amb = liso(.42, .62, s) * liso(1, 5, H) * (1 - liso(25, 31, H)) * liso(60, 120, mx)          # âmbar: amarelo e laranja vivos
    so = np.zeros_like(s)                                                                  # só os cristais: o brilho amarelo-claro também vira gelo; madeira fica madeira
    for n, q in (json.load(open('data/gruta_pecas_1%s.json' % folha)) if folha != 'x' else {}).items():
        if n == '_e' or not n.startswith(('ambar', 'veio', 'carrinho', 'tombado', 'coluna2')): continue
        so[q[1]:q[1] + q[3], q[0]:q[0] + q[2]] = 1 if n.startswith(('ambar', 'veio')) else 2
    vivo = liso(.14, .24, s) * np.where((H < 36) | (H > 168), 1, 0) * np.maximum(liso(128, 150, mx), liso(.62, .74, s) * liso(50, 80, mx)); amb = np.where(so == 1, vivo, np.where(so == 2, np.where((H < 36), liso(.45, .6, s) * liso(150, 170, mx) * (1 if folha == 'g' else 0), 0), 0))
    ve = liso(.22, .40, s) * (liso(19, 23, H) if folha in 'gx' else liso(30, 36, H)) * (1 - liso(72, 80, H)) * (1 - amb); v = np.clip((l - .16) / .66, 0, 1)
    fr = rampa(np.clip(.10 + v ** .92 * .95, 0, 1)); o = o * (1 - amb[..., None]) + fr * amb[..., None]; ge = rampa(.34 + .62 * np.clip(l * 1.5, 0, 1)) * .93; o = o * (1 - ve[..., None]) + ge * ve[..., None]
    pd = (1 - liso(.16, .30, s)) * (1 - amb) * (1 - ve); o = o * (1 - pd[..., None]) + o * np.float32([1.16, 1.03, .88]) * pd[..., None]                  # pedra mais fria
    re = np.where((so == 1) & ((H < 36) | (H > 168)), liso(.20, .40, s), 0) * (1 - amb); o = o * (1 - re[..., None]) + l[..., None] * 255 * np.float32([1.35, 1.0, .74]) * re[..., None]; return np.dstack([o.clip(0, 255), i[..., 3].astype(np.float32)])
def teia(w, h, c, raios, voltas, sem, falha=.0, cai=.16, e=4):
    """teia de verdade: raios até a beirada irregular e voltas que pendem entre eles; fio fino, gotas de gelo nos nós"""
    r = np.random.default_rng(sem); W, H = w * e, h * e; A = np.zeros((H, W), np.float32); G = np.zeros((H, W), np.float32); cx, cy = c[0] * W, c[1] * H; L = []
    for a in raios:
        a = np.deg2rad(a); d = np.float32([np.cos(a), np.sin(a)]); k = min(((W - 6 * e - cx) / d[0]) if d[0] > .01 else ((6 * e - cx) / d[0]) if d[0] < -.01 else 9e9, ((H - 6 * e - cy) / d[1]) if d[1] > .01 else ((6 * e - cy) / d[1]) if d[1] < -.01 else 9e9); L.append((d, k * r.uniform(.84, 1.)))
    def fio(p, f, esp): cv2.polylines(A_, [np.int32(p * 16)], False, f, esp, cv2.LINE_AA, 4)
    for d, k in L:
        A_ = np.zeros_like(A); t = np.linspace(0, 1, 24)[:, None]; n = np.float32([-d[1], d[0]]); p = np.float32([cx, cy]) + d * k * t + n * (np.sin(t * np.pi) * r.uniform(-.02, .02) * k) + np.float32([0, 1]) * np.sin(t * np.pi) * k * .02; fio(p, .88, int(e * .75)); A = np.maximum(A, A_)
    n = len(L); fecha = abs((raios[-1] - raios[0]) - 360) < 60; fim = n if fecha else n - 1
    for v in range(voltas):
        u = (.10 + .84 * (v / max(1, voltas - 1)) ** 1.12)
        for j in range(fim):
            if r.random() < falha * (v / voltas): continue
            (d1, k1), (d2, k2) = L[j], L[(j + 1) % n]; a, b = np.float32([cx, cy]) + d1 * k1 * u * r.uniform(.985, 1.015), np.float32([cx, cy]) + d2 * k2 * u * r.uniform(.985, 1.015); t = np.linspace(0, 1, 16)[:, None]; m = (a + b) / 2; dentro = (np.float32([cx, cy]) - m); puxa = dentro * cai * 1.3 + np.float32([0, 1]) * np.linalg.norm(b - a) * .07
            A_ = np.zeros_like(A); fio(a * (1 - t) + b * t + puxa * 4 * t * (1 - t), .60 + .2 * r.random(), max(1, int(e * .5))); A = np.maximum(A, A_)
            if r.random() < .34: q = a; cv2.circle(G, (int(q[0]), int(q[1])), int(e * r.uniform(.7, 1.5)), 1., -1, cv2.LINE_AA)
    A = cv2.resize(np.clip(A, 0, 1), (w, h), interpolation=cv2.INTER_AREA); G = cv2.resize(G, (w, h), interpolation=cv2.INTER_AREA); br = cv2.GaussianBlur(A, (0, 0), 3.2); a = np.clip(A * 1.15 + br * .20 + G, 0, 1); c = np.float32([250, 236, 214]) * (.86 + .14 * G[..., None]); return np.dstack([np.broadcast_to(c, (h, w, 3)), a * 255 * .92])
def chao(n=1536, sem=5):
    """placas grandes de cristal polido: cor por face, veios claros e junta fina; emenda nas beiradas"""
    from scipy.spatial import cKDTree
    r = np.random.default_rng(sem); g = 13; p = np.stack([((np.arange(g)[None] + np.zeros((g, 1))) + r.uniform(-.44, .44, (g, g))).ravel(), ((np.arange(g)[:, None] + np.zeros((1, g))) + r.uniform(-.44, .44, (g, g))).ravel()], 1) / g * n; Q = np.concatenate([p + [a * n, b * n] for a in (-1, 0, 1) for b in (-1, 0, 1)]); ID = np.tile(np.arange(len(p)), 9); yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); K = np.array([1, 1.45])
    d, i = cKDTree(Q * K).query(np.stack([xx.ravel(), yy.ravel()], 1) * K, k=3, workers=-1); f = (d[:, 1] - d[:, 0]).reshape(n, n); f2 = (d[:, 2] - d[:, 1]).reshape(n, n); k = ID[i[:, 0]].reshape(n, n); an = r.uniform(0, 6.28, len(p)); to = r.normal(0, .07, len(p)); dx = (xx.ravel() - Q[i[:, 0], 0]).reshape(n, n); dy = (yy.ravel() - Q[i[:, 0], 1]).reshape(n, n)
    cv2.imwrite('assets/cavernas/cristal_fase.png', cv2.resize((r.permutation(len(p))[k] * 254. / len(p)).astype(np.uint8), (n // 2, n // 2), interpolation=cv2.INTER_NEAREST))          # cada placa tem o seu brilho
    v = .40 + to[k] + .0011 * (np.cos(an[k]) * dx + np.sin(an[k]) * dy); q = np.cos(an[k] * 3) * dx + np.sin(an[k] * 3) * dy; v += .045 * liso(.15, .55, np.sin(q * .055 + an[k] * 9)); v += .05 * np.exp(-((dx * np.sin(an[k] * 2) - dy * np.cos(an[k] * 2) - 14) / 1.5) ** 2)
    v += .17 * liso(1.5, 3.2, f) * (1 - liso(3.2, 7, f)) * (dx + dy < 0) - .20 * (1 - liso(.6, 2.6, f)); return np.dstack([rampa(np.clip(v, 0, .9)) * .62, 90 + 165 * (1 - liso(.6, 3.5, f))])
if __name__ == '__main__':
    for l in ('', 'b', 'c', 'd', 'e', 'f', 'g'):
        i = cv2.imread('assets/cavernas/pecas_1%s.webp' % l, -1); cv2.imwrite('assets/cavernas/pecas_5%s.webp' % l, gelo(i, l).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 94]); shutil.copy('data/gruta_pecas_1%s.json' % l, 'data/gruta_pecas_5%s.json' % l)
    R = lambda a, b, n, s: list(np.linspace(a, b, n) + np.random.default_rng(s).uniform(-4, 4, n)); S = [('teia1', teia(460, 360, (.5, .44), R(0, 332, 13, 1), 9, 1, .25)), ('teia2', teia(420, 330, (.04, .05), R(3, 88, 7, 2), 10, 2, .2)), ('teia3', teia(520, 250, (.5, .03), R(6, 174, 10, 3), 7, 3, .3)), ('teia4', teia(380, 380, (.55, .5), R(10, 340, 11, 4), 8, 4, .5)), ('teiachao1', teia(900, 560, (.5, .5), R(0, 340, 18, 5), 13, 5, .22))]
    W = 920; x = y = lin = 0; J = {}; P = []
    for n, t in sorted(S, key=lambda q: -q[1].shape[0]):
        h, w = t.shape[:2]
        if x + w > W: x = 0; y += lin + 4; lin = 0
        J[n] = [x, y, w, h]; P.append((x, y, t)); x += w + 4; lin = max(lin, h)
    F = np.zeros((y + lin, W, 4), np.float32); F[..., :3] = (250, 236, 214)
    for x, y, t in P: F[y:y + t.shape[0], x:x + t.shape[1]] = t
    J['_e'] = .5; cv2.imwrite('assets/cavernas/pecas_5h.webp', F.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92]); json.dump(J, open('data/gruta_pecas_5h.json', 'w')); cv2.imwrite('assets/cavernas/cristal_chao.webp', chao().clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 101])
    # o arco da escada e a beira dos lagos: o musgo também vira geada
    import glob, os
    for q in ('fachada', 'musgo', 'pilha', 'borda', 'feixe'): i = cv2.imread('assets/cavernas/a1_%s.webp' % q, -1); i = i if i.shape[2] == 4 else np.dstack([i, np.full(i.shape[:2], 255, np.uint8)]); cv2.imwrite('assets/cavernas/a5_%s.webp' % q, (gelo(i, 'x') if q in ('fachada', 'musgo', 'pilha') else i).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
    for f in glob.glob('assets/cavernas/a5_lago_?.webp'):
        b = '/home/claude/gruta_base/' + os.path.basename(f)
        if not os.path.exists(b): shutil.copy(f, b)
        cv2.imwrite(f, gelo(cv2.imread(b, -1), 'x').round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
