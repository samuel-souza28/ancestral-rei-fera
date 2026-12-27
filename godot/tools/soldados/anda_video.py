"""Caminhada dos soldados a partir dos vídeos do Gemini (envio/soldado-video-1.png e -2.png, fundo verde; quatro vistas lado a lado). Um ciclo de cada direção, NQ quadros, no atlas sold_anda.webp + máscara (túnica e aço).
VID = {0: ('a', 0, 178, 32), 1: ('a', 1, 167, 32), 2: ('a', 2, 176, 32), 3: ('a', 3, 173, 36), 4: ('c', 0, 166, 32), 5: ('c', 1, 145, 35), 6: ('c', 2, 102, 33), 7: ('c', 3, 130, 36)}
VID = {vista: (pasta dos quadros, coluna, primeiro quadro, quadros do ciclo)}. Direção sem vídeo fica com os quadros antigos (cópia do atlas em ANT). Achar o ciclo: menor diferença entre o quadro i e i+P."""
import cv2, json, numpy as np, os
ANT = '/tmp/mz/anda0'; NQ = 12; E = 1.7 / 2.1 / (1.6 * 2 / 3); IDLE = cv2.imread('assets/reino/sold_corpo.webp', -1)
VID = {0: ('a', 0, 178, 32), 1: ('a', 1, 167, 32), 2: ('a', 2, 176, 32), 3: ('a', 3, 173, 36), 4: ('c', 0, 166, 32), 5: ('c', 1, 145, 35), 6: ('c', 2, 102, 33), 7: ('c', 3, 130, 36)}
PE = {0: 10, 1: 2, 2: 10, 3: 2, 4: 11, 5: 1, 6: 3, 7: 5}      # quadro em que o pé direito toca à frente: vira o quadro 0, para a passada continuar quando ele muda de direção
def ancora(d, c): a = IDLE[:, d * 264:(d + 1) * 264, 3]; xs = np.where((a > 40).any(0))[0]; w = round((xs[-1] + 1 - xs[0]) * 1.6); return (240 + 480 * c - w // 2 + (130.2 - xs[0]) * 1.6) * 2 / 3, 860 * 2 / 3
def recorta(im):                                     # tira o verde: alfa pela sobra de verde, cor sem o fundo misturado
    f = im.astype(np.float32); F = np.median(f[:60].reshape(-1, 3), 0); s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2]); al = 1 - np.clip((s - 6) / (S * .80 - 6), 0, 1); al = np.clip((al - .06) / .90, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .15); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.02); n, L, st, _ = cv2.connectedComponentsWithStats((al > .2).astype(np.uint8))
    if n > 1: g = 1 + np.argmax(st[1:, 4]); ok = cv2.dilate((L == g).astype(np.uint8), np.ones((5, 5), np.uint8)); al = al * ok
    return np.dstack([np.clip(c, 0, 255), al * 255])
def mascara(o):
    b = o[..., :3]; mx, mn = b.max(2), b.min(2); az = np.clip((b[..., 0] - b[..., 2] - 26) / 26, 0, 1); az = cv2.GaussianBlur(az, (0, 0), .7); sat = (mx - mn) / np.maximum(mx, 1); aco = np.clip((.26 - sat) / .10, 0, 1) * np.clip((mx - 46) / 30, 0, 1) * (1 - az); m = np.zeros_like(b); m[..., 2] = az * 255; m[..., 1] = cv2.GaussianBlur(aco, (0, 0), .7) * 255; return m
def vista(d):
    p, c, i0, P = VID[d]; ax, ay = ancora(d, c); r = []; ps = []
    for k in range(NQ):
        t = i0 + P * k / NQ; im = cv2.imread(f'/tmp/mz/vid/{p}_{round(t) + 1:03d}.png'); x0 = max(0, c * 320 - 30); a = recorta(im[:, x0:c * 320 + 350]); r.append((a, x0)); ps.append(t)
    # deriva: o corpo volta ao ponto de partida no fim da volta
    def meio(a): y = np.where(a[..., 3].max(1) > 128)[0][0]; w = a[y + 6:y + 60, :, 3].sum(0); return (w * np.arange(len(w))).sum() / w.sum(), y
    q = []; m0 = meio(r[0][0]); fim = meio(recorta(cv2.imread(f'/tmp/mz/vid/{p}_{i0 + P + 1:03d}.png')[:, r[0][1]:c * 320 + 350])); dv = np.array(fim) - m0; xm = np.mean([meio(a)[0] for a, _ in r])
    pes = max(np.where((a[..., 3] > 128).sum(1) > 6)[0][-1] for a, _ in r)
    for k, (a, x0) in enumerate(r):
        dx, dy = -dv * k / NQ; H = 330; W = 330; M = np.float32([[E, 0, 165 + (dx + x0 - ax) * E], [0, E, 312 + (dy - pes - 4) * E + 0]]); pr = a.copy(); pr[..., :3] *= pr[..., 3:] / 255; o = cv2.warpAffine(pr, M, (W, H), flags=cv2.INTER_AREA if E < .5 else cv2.INTER_CUBIC); al = np.clip(o[..., 3:], 0, 255); o = np.dstack([np.clip(o[..., :3] * 255 / np.maximum(al, 8), 0, 255), al]); sh = cv2.GaussianBlur(o[..., :3], (0, 0), 1.); o[..., :3] = np.clip(o[..., :3] * 1.45 - sh * .45, 0, 255)
        y = np.where((al[..., 0] > 128).sum(1) > 2)[0][0]; tx = np.where(al[y + 2, :, 0] > 128)[0].mean(); q.append((o, (tx - 165, y - 312)))
    return q[PE[d]:] + q[:PE[d]], xm + r[0][1] - ax
if __name__ == '__main__':
    J = json.load(open(ANT + '/j.json')); A = cv2.imread(ANT + '/a.webp', -1); G = cv2.resize(cv2.imread(ANT + '/m.png', -1), (A.shape[1], A.shape[0])); L = []; ini = []; nd = []
    for d in range(8):
        ini.append(len(L))
        if d in VID:
            nd.append(NQ); q, dm = vista(d); print(d, 'corpo longe do eixo', round(dm, 1))
            for o, tp in q:
                m = mascara(o); al = o[..., 3]; ys, xs = np.where(al > 6); x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2; L.append((np.round(o[y0:y1, x0:x1]).astype(np.uint8), m[y0:y1, x0:x1].astype(np.uint8), x0 - 165, y0 - 312, tp))
        else:
            nd.append(6)
            for k in range(6): q = J['anda']['q'][d * 6 + k]; x, y, w, h = map(int, q[:4]); L.append((A[y:y + h, x:x + w], G[y:y + h, x:x + w], q[4], q[5], (q[6], q[7])))
    LARG = 2040; x = y = h = 0; qs = []; lug = []
    for a, m, ox, oy, tp in L:
        hh, ww = a.shape[:2]; ww += ww % 2; hh += hh % 2
        if x + ww + 4 > LARG: x = 0; y += h + 4; h = 0
        lug.append((x, y)); h = max(h, hh); qs.append([x, y, a.shape[1], a.shape[0], round(float(ox), 1), round(float(oy), 1)] + [None if v is None else round(float(v), 1) for v in tp]); x += ww + 4
    T = np.zeros((y + h + 4 + (y + h) % 2, LARG, 4), np.uint8); N = np.zeros((*T.shape[:2], 3), np.uint8)
    for (x, y), (a, m, *_) in zip(lug, L): T[y:y + a.shape[0], x:x + a.shape[1]] = a; N[y:y + a.shape[0], x:x + a.shape[1]] = m[..., :3]
    k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]).astype(np.uint8), (5, 5)).astype(np.float32); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]; T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
    cv2.imwrite('assets/reino/sold_anda.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100]); cv2.imwrite('assets/reino/sold_anda_m.png', cv2.resize(N, (LARG // 2, T.shape[0] // 2), interpolation=cv2.INTER_AREA)); print(T.shape)
    J = json.load(open('data/reino_soldados_anim.json')); J['anda'] = dict(n=6, nd=nd, ini=ini, q=qs); json.dump(J, open('data/reino_soldados_anim.json', 'w'), separators=(',', ':'))
