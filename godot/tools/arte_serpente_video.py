#!/usr/bin/env python3
"""Cabeça da Serpente de Fogo (vídeo do Samuel no Gemini, 31/12, cinco direções, fundo azul): respira, põe a língua, abre a boca e morde. O corpo é do jogo.
Saída: assets/elem/serpente.webp e data/serpente.json (por direção: retângulo e lugar em relação ao corte do pescoço). 0 frente, 1 diagonal de frente, 2 lado, 3 diagonal de costas, 4 costas; olham para a direita.
uso: python3 tools/arte_serpente_video.py serpente.mp4"""
import sys, json, cv2, numpy as np
cap = cv2.VideoCapture(sys.argv[1]); F = []
while True:
    ok, f = cap.read()
    if not ok: break
    F.append(f)
E = .60; MEIO = [(133, 350), (370, 380), (620, 390), (910, 380), (1150, 390)]; PESC = [(np.float64(131.5), np.float64(246.0)), (np.float64(276.2), np.float64(307.0)), (np.float64(515.7), np.float64(373.8)), (np.float64(837.9), np.float64(446.8)), (np.float64(1148.0), np.float64(474.0))]; NAT = [90, 35, 8, -45, -90]; CORTE = [90, 24, -12, -58, -90]; MEIA = [40, 46, 45, 50, 48]          # corte do pescoço, para onde a cabeça olha, para onde o pescoço sai
POSE = {"calma": list(range(0, 24, 3)), "lingua": list(range(28, 67, 3)), "abre": [82, 85, 88, 91, 94, 97], "aberta": list(range(100, 124, 3)), "morde": [128, 130, 133]}
def chave(I):
    f = I.astype(np.float32); bg = np.float32([233, 6, 2]); m = f[..., 0] - np.maximum(f[..., 1], f[..., 2]); a = 1 - np.clip((m - 26) / 170, 0, 1)
    c = (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .12); c[..., 0] = np.minimum(c[..., 0], c[..., 1] + 3); return c.clip(0, 255), a
def separa(a):          # cada cabeça cresce do meio; uma língua que encosta na vizinha é cortada no ponto fino
    k = (a > .35).astype(np.uint8); mk = np.zeros(a.shape, np.int32); mk[a < .05] = 6; e2 = cv2.erode(k, np.ones((5, 5), np.uint8))
    for t in range(20):
        n, le, st, ce = cv2.connectedComponentsWithStats(e2); junto = np.zeros(a.shape, bool)
        for q in range(1, n):
            den = [d for d, (x, y) in enumerate(MEIO) if (le[y - 40:y + 41, x - 25:x + 26] == q).mean() > .3]
            if len(den) == 1: mk[(le == q) & (mk == 0)] = den[0] + 1
            elif len(den) > 1: junto |= le == q
        if not junto.any(): break
        e2 = cv2.erode(junto.astype(np.uint8), np.ones((3, 3), np.uint8))
    return cv2.watershed(cv2.cvtColor(((1 - a) * 255).astype(np.uint8), cv2.COLOR_GRAY2BGR), mk)
def cab(i, d):
    c, a = chave(F[i]); w = separa(a); k = cv2.dilate((w == d + 1).astype(np.uint8), np.ones((3, 3), np.uint8)) * ((w == d + 1) | (w <= 0) | (w == 6)); al = a * k
    n, lb, st, _ = cv2.connectedComponentsWithStats((al > .3).astype(np.uint8)); al = al * cv2.dilate((lb == 1 + np.argmax(st[1:, 4])).astype(np.uint8), np.ones((5, 5), np.uint8))
    px, py = PESC[d]; yy, xx = np.mgrid[:720, :1280]; t = np.radians(CORTE[d]); s = (xx - px) * np.cos(t) + (yy - py) * np.sin(t); al = al * np.clip((s - 4) / 26, 0, 1)          # o corte do pescoço se desfaz por cima do corpo
    p = np.dstack([c * al[..., None] / 255, al]).astype(np.float32); return p
def corpo():          # a pele aberta (u = da cabeça para o rabo, v = a volta toda; o lombo fica no meio): as escamas são as do pescoço de costas, tiradas do próprio vídeo; a barriga, em placas claras
    P = 24.5; S = 4; I = np.mean([F[i] for i in range(0, 24)], 0).astype(np.float32); G = 192 * S; LIM = 46 * S          # P: comprimento de uma escama no vídeo; G: a volta toda
    pas = 360 / G; fi = np.radians(np.arange(-LIM, LIM) * pas); n = int(2 * P * S); so = 7 * S; ys = 413.0 + np.arange(n + so) / S; cx, h = 1148.0, 48.0
    q = cv2.remap(I, np.repeat((cx + h * np.sin(fi))[None], len(ys), 0).astype(np.float32), np.repeat(ys[:, None], len(fi), 1).astype(np.float32), cv2.INTER_CUBIC)
    m = q.mean(0); m = cv2.GaussianBlur(m[None], (0, 0), 26)[0]; meio = m[LIM - 40:LIM + 40].mean(0); q = q * (meio / np.maximum(m, 8))[None]          # tira a sombra do desenho: quem faz a luz é o jogo
    vai = int(round(32.6 / pas)); bom = int(58 / pas)          # perto da beirada a escama está espremida: repete a de dentro
    for x in range(LIM + bom, 2 * LIM): q[:, x] = q[:, x - 2 * vai]
    for x in range(LIM - bom, -1, -1): q[:, x] = q[:, x + 2 * vai]
    w = np.linspace(0, 1, so)[:, None, None]; q[:so] = q[:so] * w + q[n:n + so] * (1 - w); q = q[:n]; q = np.tile(q, (4, 1, 1)).transpose(1, 0, 2); L = q.shape[1]
    rng = np.random.default_rng(5); r = cv2.GaussianBlur(np.tile(rng.normal(0, 1, (12, 16)).astype(np.float32), (1, 3)), (0, 0), .8); r = cv2.resize(r, (L * 3, 2 * LIM), interpolation=cv2.INTER_CUBIC)[:, L:2 * L]; q = q * (1 + .05 * r[..., None] / r.std())
    g = cv2.GaussianBlur(q.mean(2), (0, 0), 1.5); esc = np.clip((cv2.GaussianBlur(g, (0, 0), 14) - g) / 34, 0, 1)[..., None]; q = q * (1.06 - .06 * esc) * (1 - .62 * esc)          # as linhas entre as escamas têm de aparecer no tamanho do jogo
    yy, xx = np.mgrid[:G, :L].astype(np.float32); v = np.abs(yy - G / 2) / S; pl = L / 8; f_ = lambda *z: np.float32(z); b = np.clip((v - 46) / 50, 0, 1); onda = (xx + 9 * S * b ** 1.5) % pl; o = onda[..., None] / pl
    im = f_(104, 152, 208) * (1 - .10 * o) + f_(30, 32, 22) * np.clip(1 - o * 2.4, 0, 1) - f_(20, 28, 32) * np.clip(1 - (v[..., None] - 46) / 9, 0, 1); ln = np.clip(2.0 - np.minimum(onda, pl - onda) / S, 0, 1)[..., None]; im = im * (1 - ln) + f_(34, 52, 104) * ln
    im[G // 2 - LIM:G // 2 + LIM] = q; ln = np.clip(2.0 - np.abs(v - 46), 0, 1)[..., None]; im = im * (1 - ln) + f_(26, 34, 96) * ln
    cv2.imwrite('assets/elem/serpente_pele.png', cv2.resize(im.clip(0, 255), (150, 100), interpolation=cv2.INTER_AREA).round().astype(np.uint8)); cv2.imwrite('/tmp/pele.png', cv2.resize(im.clip(0, 255), None, fx=.8, fy=.8, interpolation=cv2.INTER_AREA))
if __name__ == '__main__':
    corpo()
    seq = sum(POSE.values(), []); info = {"e": E, "nat": NAT, "corte": CORTE, "meia": MEIA, "pose": {}, "q": []}; n = 0
    for k, v in POSE.items(): info["pose"][k] = [n, len(v)]; n += len(v)
    W = 2040; x = y = h = 0; col = []; T = []
    for d in range(5):
        L = []; ja = {}
        for i in seq:
            j = i if d < 4 or i < 76 else 3 * (i % 8)          # de costas a boca não aparece: a crista continua ondulando
            if j not in ja:
                p = cv2.resize(cab(j, d), None, fx=E, fy=E, interpolation=cv2.INTER_AREA); p[p[..., 3] < .02] = 0; ys, xs = np.nonzero(p[..., 3] > .03); r = (xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2); r = tuple(int(max(v, 0)) for v in r); q = p[r[1]:r[3], r[0]:r[2]]
                if x + q.shape[1] > W: x = 0; y += h + 2; h = 0
                col.append((x, y, q)); ja[j] = [x, y, q.shape[1], q.shape[0], round(r[0] - PESC[d][0] * E, 1), round(r[1] - PESC[d][1] * E, 1)]; x += q.shape[1] + 2; h = max(h, q.shape[0])
            L.append(ja[j])
        info["q"].append(L)
    A = np.zeros((y + h, W, 4), np.float32)
    for x, y, q in col: A[y:y + q.shape[0], x:x + q.shape[1]] = q
    A[..., :3] /= np.maximum(A[..., 3:], 1 / 255); cv2.imwrite('assets/elem/serpente.webp', (A * 255).clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 93]); json.dump(info, open('data/serpente.json', 'w'), separators=(',', ':')); print(A.shape, info["pose"])
