"""Caminhada dos lobos (brancos e de Âmbar) a partir dos vídeos do Gemini (envio/lobo-*-video.png, fundo verde, cinco vistas: frente, frente-direita, direita, costas-direita, costas). As outras três são espelho.
Uso: python3 tools/anda_lobos_video.py PASTA (com a/001.png... = Âmbar e b/001.png... = branco). Saída: assets/lobo/anda.webp, assets/wolf/anda.webp e data/lobos_anda.json.
CIC = (primeiro quadro, quadros do ciclo, momento, em doze avos do ciclo, em que a pata da frente DIREITA pousa à frente): vira o quadro 0 em todas as vistas; no espelho a pata é a outra, então soma meia volta."""
import cv2, json, numpy as np, os, sys
sys.path.insert(0, '/home/claude/sr'); import sr
O = sys.argv[1]; NQ = 16; G4 = '/tmp/mz/x4'; os.makedirs(G4, exist_ok=True); SES = sr.sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth')
CIC = {'a': [(69, 32, 0), (37, 28, 7), (153, 32, 7), (66, 32, 10), (101, 31, 0)], 'b': [(49, 28, 5), (53, 28, 1), (121, 26, 6), (99, 32, 10), (115, 31, 3)]}
def le(v, i, x0, x1): return cv2.imread(f'{O}/{v}/{i + 1:03d}.png')[210:560, x0:x1]
def alfa(im):
    f = im.astype(np.float32); F = np.median(f[:40].reshape(-1, 3), 0); s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2]); al = 1 - np.clip((s - 6) / (S * .80 - 6), 0, 1); al = np.clip((al - .06) / .90, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .15); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.02); n, L, st, _ = cv2.connectedComponentsWithStats((al > .2).astype(np.uint8))
    if n > 1: g = 1 + np.argmax(st[1:, 4]); al = al * cv2.dilate((L == g).astype(np.uint8), np.ones((5, 5), np.uint8))
    return np.dstack([np.clip(c, 0, 255), al * 255])
def grande(v, i, x0, x1):
    p = f'{G4}/{v}_{i}_{x0}.png'
    if not os.path.exists(p):                         # amplia só onde há bicho
        im = le(v, i, x0, x1); ys, xs = np.where(alfa(im)[..., 3] > 20); u, w = max(0, ys.min() - 6), max(0, xs.min() - 6); r = im[u:ys.max() + 7, w:xs.max() + 7]; g = cv2.resize(im, None, fx=4, fy=4, interpolation=cv2.INTER_LINEAR); q = cv2.copyMakeBorder(r, 6, 6, 6, 6, cv2.BORDER_REPLICATE); q = SES.run(None, {'x': np.ascontiguousarray(q[..., ::-1].transpose(2, 0, 1)[None].astype(np.float32) / 255)})[0][0].transpose(1, 2, 0)[24:-24, 24:-24, ::-1]; g[u * 4:(u + r.shape[0]) * 4, w * 4:(w + r.shape[1]) * 4] = (q * 255).clip(0, 255).round(); cv2.imwrite(p, g)
    return cv2.imread(p)
def acha(im, mod): r = cv2.matchTemplate(im, mod, cv2.TM_CCOEFF_NORMED); _, m, _, p = cv2.minMaxLoc(r); return p, m
def lobo(v, fr, folha, k, nome, pontos):
    pecas = []; ini = []
    for c, d in enumerate((4, 3, 2, 1, 0)):
        i0, P, fase = CIC[v][c]; x0 = max(0, c * 256 - 8); x1 = min(1280, c * 256 + 264); f = fr[d][4]; x, y, w, h = map(int, f[:4]); s = folha(f)[y:y + h, x:x + w].astype(np.float32); a = s[..., 3:] / 255; fd = np.float32([64, 177, 0]); s = s[..., :3] * a + fd * (1 - a); s = cv2.resize(s, None, fx=k, fy=k, interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)
        q0 = le(v, 0, x0, x1); (px, py), m = acha(q0, s); ax, ay = px + f[4] * k, py + f[5] * k       # onde a âncora do lobo parado cai no vídeo
        base = alfa(q0); pe0 = np.where((base[..., 3] > 128).sum(1) > 6)[0][-1]
        meio = lambda b: ((b[50:200, :, 3].sum(0) * np.arange(b.shape[1])).sum() / b[50:200, :, 3].sum())
        ts = [i0 + round(P * ((n / NQ + fase / 12) % 1)) for n in range(NQ)]; A = [alfa(le(v, t, x0, x1)) for t in ts]; pe = np.percentile([np.where((b[..., 3] > 128).sum(1) > 6)[0][-1] for b in A], 75); mx = np.mean([meio(b) for b in A]) - meio(base)
        if c in (0, 4): mx = 0. if c == 4 else mx
        dy = pe0 - pe; E = 1 / k; ini.append(round(m, 3))
        for n, t in enumerate(ts):
            b = alfa(grande(v, t, x0, x1)); b[..., :3] *= b[..., 3:] / 255; W, H = 380, 300; X, Y = 190, 262; e = E / 4; M = np.float32([[e, 0, X - (ax + mx) * E], [0, e, Y - (ay - dy) * E]]); 
            if e < .5: b = cv2.GaussianBlur(b, (0, 0), .45 / e * .6)
            o = cv2.warpAffine(b, M, (W, H), flags=cv2.INTER_LINEAR); al = np.clip(o[..., 3:], 0, 255); o = np.dstack([np.clip(o[..., :3] * 255 / np.maximum(al, 8), 0, 255), al]); sh = cv2.GaussianBlur(o[..., :3], (0, 0), 1.); o[..., :3] = np.clip(o[..., :3] * 1.3 - sh * .3, 0, 255)
            ys, xs = np.where(al[..., 0] > 6); r = (xs.min() - 1, ys.min() - 1, xs.max() + 2, ys.max() + 2); pts = []
            for ux, uy in pontos(d, f):                  # olho ou cristal: acha o mesmo pedaço da cabeça neste quadro
                vx, vy = ax + ux * k, ay + uy * k; R = 17; mo = q0[max(0, int(vy) - 12):int(vy) + 14, max(0, int(vx) - R):int(vx) + R]; ja = le(v, t, x0, x1); xa, ya = max(0, int(vx) - R - 26), max(0, int(vy) - 12 - 16); (qx, qy), sc = acha(ja[ya:int(vy) + 14 + 16, xa:int(vx) + R + 26], mo); pts += [round((qx + xa - max(0, int(vx) - R) + vx - ax - mx) * E, 1), round((qy + ya - max(0, int(vy) - 12) + vy - ay + dy) * E, 1)]
                if n % 4 == 0: print(nome, d, n, 'cabeça', round(sc, 2), end=' | ')
            pecas.append((d, n, np.round(o[r[1]:r[3], r[0]:r[2]]).astype(np.uint8), X - r[0], Y - r[1], pts))
        print(nome, 'vista', d, 'encaixe', round(m, 3), 'corpo', round(mx, 1), 'pé', round(float(dy), 1), flush=True)
    LG = 2040; x = y = h = 0; lug = []
    for p in pecas:
        hh, ww = p[2].shape[:2]
        if x + ww + 4 > LG: x = 0; y += h + 4; h = 0
        lug.append((x, y)); x += ww + 4; h = max(h, hh)
    T = np.zeros((y + h + 4 + (y + h) % 2, LG, 4), np.uint8); J = [None] * 5
    for (x, y), (d, n, im, ax, ay, pts) in zip(lug, pecas): T[y:y + im.shape[0], x:x + im.shape[1]] = im; J[d] = (J[d] or []) + [[x, y, im.shape[1], im.shape[0], ax, ay] + pts]
    k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]).astype(np.uint8), (5, 5)).astype(np.float32); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]; T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
    cv2.imwrite(f'assets/{nome}/anda.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100]); print(nome, T.shape); return J
if __name__ == '__main__':
    W = json.load(open('data/wolves.json')); L = json.load(open('data/lobo_fr.json')); tw = cv2.imread('assets/wolf/wolves.webp', -1); tl = [cv2.imread(f'assets/lobo/lobo_{i}.png', -1) for i in (0, 1)]
    fw = [W['fr'][d * 16:d * 16 + 16] for d in range(8)]; fl = [L[d * 32:d * 32 + 32] for d in range(8)]
    b = lobo('b', fw, lambda f: tw, 1.42 * 2 / 3, 'wolf', lambda d, f: W['eyes'][d * 16 + 4]); a = lobo('a', fl, lambda f: tl[int(f[8])], 1.12 * 2 / 3, 'lobo', lambda d, f: [(f[6] - f[4], f[7] - f[5])])
    json.dump(dict(n=NQ, branco=b, ambar=a), open('data/lobos_anda.json', 'w'), separators=(',', ':'), default=float)
