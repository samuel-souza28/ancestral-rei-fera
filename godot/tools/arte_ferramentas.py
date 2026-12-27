"""Jin com a rede e com a vara, a partir dos vídeos do Gemini (/home/claude/missoes_video/q1..q4/001.png...).
q1 = rede, vistas 4,3,2,1; q3 = rede (até o quadro 72), vistas 0,5,6,7; q5 = vara, vistas 4,3,2,1; q6 = vara, vistas 0,5,6,7 (parada, arremesso e puxada). q2 e q4 não são usados.
Tratado aqui: na vista 1 a rede e a vara saíam da imagem (completa com a da vista 2); o fio pintado sai, porque o jogo desenha a linha.
Saída: assets/jin/rede_V.webp e vara_V.webp (células de 448x336 em 4 colunas, pé em 224,326) e data/ferramentas.json (ponta da vara)."""
import cv2, json, numpy as np
Q = '/home/claude/missoes_video'; CW, CH, AX, AY = 448, 336, 224, 326; K = 236 / 263.
REDE = {1: [20, 28, 31, 34, 40, 44, 45, 46, 47, 49, 50, 51], 3: [20, 28, 32, 36, 50, 56, 58, 59, 60, 62, 64, 68]}
VARA = {5: [4, 64, 15, 20, 24, 30, 36, 56, 12, 104, 108, 132], 6: [4, 64, 12, 16, 24, 32, 37, 48, 104, 108, 112, 130]}
le = lambda q, f: cv2.imread(f'{Q}/q{q}/{f:03d}.png')
def alfa(im):
    f = im.astype(np.float32); F = np.median(f[:60].reshape(-1, 3), 0); s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2])
    al = np.clip(1 - (s - 12) / (S * .86 - 12), 0, 1); al = np.clip((al - .07) / .90, 0, 1); c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .2); c = np.clip(c, 0, 255)
    c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.03); return np.dstack([c, al * 255])
def coluna(q, f, c):
    im = le(q, f); al = alfa(im)
    if c == 3 and (q == 1 and f >= 45 or q == 5 and 29 <= f <= 52):                      # completa a rede cortada com a da vista ao lado
        h, w = im.shape[:2]; mo = im[180:520, w - 70:w - 2]; a2 = al[180:520, w - 70:w - 2, 3]; b = im[150:550, 640:985]; r = cv2.matchTemplate(b, mo, cv2.TM_SQDIFF_NORMED); v, _, p, _ = cv2.minMaxLoc(r)
        dx, dy = 640 + p[0] - (w - 70), 150 + p[1] - 180; print('  emenda', f, 'dx', dx, 'dy', dy, 'erro', round(v, 3))
        g = np.zeros((h, w + 200, 4), np.float32); g[:, :w] = al; xs = np.arange(w - 12, w + 90); ys = np.arange(120, 580)
        nv = al[np.ix_(ys + dy, xs + dx)]; t = np.clip((xs - (w - 12)) / 8., 0, 1)[None, :, None]; g[np.ix_(ys, xs)] = g[np.ix_(ys, xs)] * (1 - t) + nv * t; al = g
    x0 = c * 320 - 90; al = np.pad(al, ((0, 0), (100, 300), (0, 0)))[:, x0 + 100:x0 + 100 + 520]
    n, L, st, ce = cv2.connectedComponentsWithStats((al[..., 3] > 26).astype(np.uint8)); corpo = 1 + np.argmax([st[i, 4] if 90 < ce[i][0] < 410 else 0 for i in range(1, n)])
    fica = np.zeros(L.shape, bool)
    for i in range(1, n):
        if i == corpo or (st[i, 4] > 5 and (110 < ce[i][0] < 410) and st[i, 0] > 70 and st[i, 0] + st[i, 2] < 450): fica |= L == i
    return al * cv2.dilate(fica.astype(np.uint8), np.ones((3, 3), np.uint8))[..., None]
IDLE = cv2.imread('assets/jin/idle_first.webp', -1)
def comp(a, fundo=(90, 90, 90)): t = a[..., 3:].astype(np.float32) / 255; return (a[..., :3] * t + np.float32(fundo) * (1 - t)).astype(np.uint8)
def poe(al, M): b = al.copy(); b[..., :3] *= b[..., 3:] / 255; o = cv2.warpAffine(b, M, (CW, CH), flags=cv2.INTER_AREA if 0 else cv2.INTER_LINEAR); a = np.clip(o[..., 3:], 0, 255); o = np.dstack([np.clip(o[..., :3] * 255 / np.maximum(a, 6), 0, 255), a]); s = cv2.GaussianBlur(o[..., :3], (0, 0), .9); o[..., :3] = np.clip(o[..., :3] * 1.35 - s * .35, 0, 255); return o
def base(al, v):                                         # encaixa as pernas na mesma posição do Jin parado
    ref = np.zeros((CH, CW, 4), np.uint8); ref[AY - 246:AY + 10, AX - 128:AX + 128] = IDLE[:, v * 256:v * 256 + 256]; pe = np.where((al[..., 3] > 128).sum(1) > 6)[0][-1]; xs = np.where(al[pe - 50:pe, :, 3] > 128)[1]; xi = np.where(ref[AY - 60:AY - 6, :, 3] > 128)[1]
    M = np.float32([[K, 0, xi.mean() - xs.mean() * K], [0, K, AY - 4 - pe * K]]); o = comp(poe(al, M)); r = comp(ref); y0, y1 = AY - 74, AY + 4; x0, x1 = xi.min() - 4, xi.max() + 5
    m = cv2.matchTemplate(cv2.copyMakeBorder(o, 8, 8, 8, 8, cv2.BORDER_REPLICATE)[y0 - 6:y1 + 22, x0 - 8:x1 + 24], r[y0:y1, x0:x1], cv2.TM_CCOEFF_NORMED); _, v_, _, p = cv2.minMaxLoc(m)
    if v_ > .6: M[0, 2] -= p[0] - 16; M[1, 2] -= p[1] - 14
    return M, round(v_, 3)
def grava(nome, v, F):
    T = np.zeros((((len(F) + 3) // 4) * CH, 4 * CW, 4), np.float32)
    for i, o in enumerate(F): T[i // 4 * CH:(i // 4 + 1) * CH, i % 4 * CW:(i % 4 + 1) * CW] = o
    T = T.clip(0, 255).round().astype(np.uint8); k = T[..., 3] < 5; T[k] = 0; cz = cv2.blur(T[..., :3], (5, 5)).astype(np.float32); pz = cv2.blur((~k).astype(np.float32), (5, 5))[..., None]; T[..., :3] = np.where(k[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
    cv2.imwrite(f'assets/jin/{nome}_{v}.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100]); b = [(int(np.where(o[..., 3] > 9)[1].min()), int(np.where(o[..., 3] > 9)[1].max()), int(np.where(o[..., 3] > 9)[0].min())) for o in F]; print(nome, v, 'x', min(q[0] for q in b), max(q[1] for q in b), 'y', min(q[2] for q in b), flush=True)
def sem_linha(al):                                       # tira o fio e o anzol pintados no vídeo: a linha é desenhada pelo jogo
    a = (al[..., 3] > 90).astype(np.uint8); g = cv2.dilate(cv2.morphologyEx(a, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), np.ones((5, 5), np.uint8)); n, L, st, _ = cv2.connectedComponentsWithStats(g); m = L == 1 + np.argmax(st[1:, 4]); return al * m[..., None]
def ponta(o):                                            # a vara é a peça fina; a ponta é o lugar dela mais longe do corpo
    a = (o[..., 3] > 110).astype(np.uint8); f = a & (1 - cv2.dilate(cv2.morphologyEx(a, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))), np.ones((3, 3), np.uint8))); n, L, st, _ = cv2.connectedComponentsWithStats(f, connectivity=8); b = None
    for i in range(1, n):
        if st[i, 4] > 24:
            ys, xs = np.where(L == i); d = np.hypot(xs - AX, (ys - (AY - 120))); k = np.argmax(d); c = np.hypot(np.ptp(xs), np.ptp(ys))
            if c > 16 and (b is None or d[k] > b[0]): b = (d[k], float(xs[k]), float(ys[k]))
    return [b[1], b[2]] if b else [AX + 0., AY - 200.]
PONTA = [None] * 8
def main():
    for q, vs in ((1, (4, 3, 2, 1)), (3, (0, 5, 6, 7))):
        for c, v in enumerate(vs): M, s = base(coluna(q, REDE[q][0], c), v); print('rede', v, 'encaixe', s); grava('rede', v, [poe(coluna(q, f, c), M) for f in REDE[q]])
    for q, vs in ((5, (4, 3, 2, 1)), (6, (0, 5, 6, 7))):
        for c, v in enumerate(vs):
            M, s = base(coluna(q, VARA[q][0], c), v); print('vara', v, 'encaixe', s); F = [poe(sem_linha(coluna(q, f, c)), M) for f in VARA[q]]; grava('vara', v, F); PONTA[v] = [ponta(o) for o in F]
    json.dump({'ponta': [[[round((x - AX) * .5, 1), round((y - AY) * .5, 1)] for x, y in p] for p in PONTA]}, open('data/ferramentas.json', 'w'), separators=(',', ':'))
if __name__ == '__main__':
    main()
    for nome, n in (('rede', 12), ('vara', 12)):
        R = []
        for v in range(8):
            t = cv2.imread(f'assets/jin/{nome}_{v}.webp', -1); f = [comp(t[i // 4 * CH:(i // 4 + 1) * CH, i % 4 * CW:(i % 4 + 1) * CW], (70, 105, 60)).copy() for i in range(n)]
            if nome == 'vara':
                for i, im in enumerate(f): cv2.circle(im, tuple(int(round(z)) for z in PONTA[v][i]), 4, (0, 0, 255), 1)
            R.append(np.hstack([x[:, 40:410] for x in f]))
        cv2.imwrite(f'/tmp/mz/{nome}.png', np.vstack(R)); 
