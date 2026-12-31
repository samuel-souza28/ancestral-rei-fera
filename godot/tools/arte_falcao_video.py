#!/usr/bin/env python3
"""Falcão do Mergulho (vídeo do Samuel no Gemini, 31/12, cinco direções, fundo magenta): bate as asas, fecha para mergulhar e abre as garras.
Saída: assets/elem/falcao_<0..4>.webp (0 frente, 1 diagonal de frente, 2 lado, 3 diagonal de costas, 4 costas; todos olham para a direita) e data/falcao.json (retângulos e âncoras).
uso: python3 tools/arte_falcao_video.py falcao.mp4"""
import sys, json, cv2, numpy as np
cap = cv2.VideoCapture(sys.argv[1]); F = []
while True:
    ok, f = cap.read()
    if not ok: break
    F.append(f)
EIXO = [143.5, None, None, None, 1135.5]; MEIO = [(143, 370), (410, 372), (640, 375), (880, 370), (1136, 350)]; E = 1.25
def chave(I):
    f = I.astype(np.float32); bg = np.float32([224, 26, 241]); m = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]
    a = 1 - np.clip((m - 14) / 146, 0, 1); c = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .12)
    ex = np.clip(np.minimum(c[..., 0], c[..., 2]) - c[..., 1], 0, None); c[..., 0] -= ex; c[..., 2] -= ex; return c.clip(0, 255), a
perto = lambda x: 1 + int(np.argmin([abs(x - s[0]) for s in MEIO]))
def separa(a):          # cada ave cresce a partir do corpo; onde duas asas se tocam, o corte fica no ponto mais fino
    k = (a > .35).astype(np.uint8); mk = np.zeros(a.shape, np.int32); mk[a < .06] = 6; er = cv2.erode(k, np.ones((5, 5), np.uint8)); n, le, st, ce = cv2.connectedComponentsWithStats(er)
    for q in range(1, n):
        if st[q, 4] < 30: continue
        if st[q, 2] <= 330: mk[le == q] = perto(ce[q][0]); continue
        e2 = er
        for t in range(1, 8):
            e2 = cv2.erode(e2, np.ones((3, 3), np.uint8)); n2, l2, s2, c2 = cv2.connectedComponentsWithStats(((le == q) & (e2 > 0)).astype(np.uint8)); g = [u for u in range(1, n2) if s2[u, 4] > 400]
            if len(g) >= 2 and max(s2[u, 2] for u in g) < 330: break
        for u in range(1, n2):
            if s2[u, 4] > 20: mk[l2 == u] = perto(c2[u][0])
    return cv2.watershed(cv2.cvtColor(((1 - a) * 255).astype(np.uint8), cv2.COLOR_GRAY2BGR), mk)
def ponta(q, e):        # de frente, com as garras, a asa passa da borda do vídeo: a ponta volta a ser de penas
    h, w = q.shape[:2]; s = 4; cor = q[..., :3] / np.maximum(q[..., 3:], .02); a = q[..., 3]; meio = int(round(e)); d = a[:, meio:] > .5
    alt = d.sum(0); X = np.nonzero(alt > 5)[0].max(); col = np.nonzero(d[:, X - 5])[0]; y0, y1 = col.min(), col.max(); Y, Xx = np.mgrid[:h * s, :w * s].astype(np.float32) / s; dx = np.abs(Xx - e)
    D = 44; yb = np.nonzero(d[:, X - D])[0].max() + 1; v = np.clip((Y - y0) / (yb - y0), 0, 1); N = 6; fr = (v * N) % 1          # da ponta de cima até a beirada de baixo, em penas
    lim = X - 1 - D * v ** 1.15 - 8 * (1 - v) * np.where(fr < .3, 1 - fr / .3, (fr - .3) / .7) ** 1.3; lim = np.where(Y > yb, 999, lim)
    m = np.clip((lim - dx) * 1.0 + .5, 0, 1); borda = np.clip(1 - (lim - dx) / 2.2, 0, 1); m, borda = (cv2.resize(z.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA) for z in (m, borda))
    longe = np.abs(np.arange(w) - e)[None] < X - D - 12; m = np.where(longe, 1, m); borda = np.where(longe, 0, borda); a = a * m; cor = cor * (1 - .62 * borda[..., None]); return np.dstack([cor * a[..., None], a]).astype(np.float32)
def ave(i, d):
    c, a = chave(F[i]); w = separa(a); k = cv2.dilate((w == d + 1).astype(np.uint8), np.ones((3, 3), np.uint8)) * ((w == d + 1) | (w <= 0) | (w == 6))
    if EIXO[d] is None:          # fiapos da asa do vizinho e pontinhos soltos saem
        ab = cv2.morphologyEx(((a * k) > .4).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); n, lb, st, _ = cv2.connectedComponentsWithStats(ab); k = k * cv2.dilate((lb == 1 + np.argmax(st[1:, 4])).astype(np.uint8), np.ones((7, 7), np.uint8))
        if d == 1 and 162 <= i <= 184:
            for y in range(720):          # a beirada de baixo da asa: tira o pedacinho que ficou pendurado
                r = np.nonzero(k[y, :300] * a[y, :300] > .4)[0]
                if len(r) and len(r) < 7: k[y, max(r.min() - 2, 0):r.max() + 3] = 0
    al = a * k; p = np.dstack([c * al[..., None] / 255, al]).astype(np.float32); x0 = MEIO[d][0] - 190; q = np.zeros((400, 380, 4), np.float32); L = max(0, -x0); R = max(0, x0 + 380 - 1280); q[:, L:380 - R] = p[170:570, x0 + L:x0 + 380 - R]
    if EIXO[d] is not None:          # espelha pela metade inteira
        e = EIXO[d] - x0; z = cv2.warpAffine(q, np.float32([[-1, 0, 2 * e], [0, 1, 0]]), (380, 400), flags=cv2.INTER_LINEAR); t = np.clip((np.arange(380, dtype=np.float32)[None, :, None] - e) / 3 + .5, 0, 1); q = q * t + z * (1 - t) if d == 0 else q * (1 - t) + z * t
        if d == 0 and 162 <= i <= 180: q = ponta(q, e)
    return q
BATE = list(range(42, 66, 2)); LADO = [84, 86, 88, 89, 90, 91, 92, 91, 90, 89, 88, 86]; FECHA = [88, 90, 92, 94]; CAI = [98, 106]; GARRA = [154, 156, 158, 160, 172, 176, 178, 180, 182, 186, 188, 190]
if __name__ == '__main__':
    info = {"e": E, "bate": [0, 12], "fecha": [12, 4], "cai": [16, 2], "garra": [18, 12], "q": []}; todos = []
    for d in range(5):
        fs = []; seq = (LADO if d == 2 else BATE) + FECHA + CAI + GARRA
        for i in seq:
            q = cv2.resize(ave(i, d), None, fx=E, fy=E, interpolation=cv2.INTER_CUBIC); q = q + .35 * (q - cv2.GaussianBlur(q, (0, 0), 1.2)); q[..., 3] = q[..., 3].clip(0, 1); q[q[..., 3] < .02] = 0; q[..., :3] = np.clip(q[..., :3], 0, q[..., 3:]); fs.append(q)
        todos.append(fs); cx = {}; x = y = h = 0; pos = []; W = 1500
        for n, q in enumerate(fs):
            if seq[n] in cx: pos.append(cx[seq[n]]); continue
            ys, xs = np.nonzero(q[..., 3] > .03); r = (xs.min() - 1, ys.min() - 1, xs.max() - xs.min() + 3, ys.max() - ys.min() + 3)
            if x + r[2] > W: x = 0; y += h + 2; h = 0
            pos.append((x, y, *r)); cx[seq[n]] = pos[-1]; x += r[2] + 2; h = max(h, r[3])
        A = np.zeros((y + h, W, 4), np.float32)
        for n, (x, y, a, b, w, hh) in enumerate(pos): A[y:y + hh, x:x + w] = fs[n][b:b + hh, a:a + w]
        A[..., :3] /= np.maximum(A[..., 3:], 1 / 255); cv2.imwrite(f'assets/elem/falcao_{d}.webp', (A * 255).clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
        # âncora: o meio do corpo (375 no vídeo -> 205 na tela de 400; 190 na largura)
        info["q"].append([[int(v) for v in (x, y, w, hh)] + [round(a - 190 * E, 1), round(b - 205 * E, 1)] for x, y, a, b, w, hh in pos]); print(d, A.shape)
    json.dump(info, open('data/falcao.json', 'w'), separators=(',', ':'))
    np.save('/tmp/fv/T.npy', np.array(todos, np.float32))
