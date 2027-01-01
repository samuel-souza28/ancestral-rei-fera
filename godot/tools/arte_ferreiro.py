"""O ferreiro fantasma dos três vídeos (1/1): cada quadro é encaixado na arte da obra (assets/pequebite/obras.webp) e sai em camadas.
fornalha: o homem, o fole e o fogo da boca; altar e bigorna: só o homem com o martelo. Saída: assets/pequebite/ferreiro_*.webp e data/ferreiro.json"""
import cv2, json, sys, numpy as np
from scipy import ndimage as nd
D = '/home/claude/pequebites/'; O = 'assets/pequebite/'; J = json.load(open('data/acampamento.json'))['pecas']; A = cv2.imread(O + 'obras.webp', -1)
VID = {'fornalha': (156, 207, 2), 'altar': (117, 141, 1), 'bigorna': (147, 183, 1)}
def arte(n):
    _, x, y, w, h, _e = J[n]; return A[y:y + h, x:x + w].astype(np.float32)
def quadros(n):
    c = cv2.VideoCapture(D + 'vid_%s.mp4' % n); F = []
    while 1:
        o, f = c.read()
        if not o: return F
        F.append(f)
def encaixe(f, a):
    """semelhança que leva o quadro do vídeo para a arte"""
    al = a[..., 3:] / 255; t = (a[..., :3] * al + np.float32([255, 0, 255]) * (1 - al)).astype(np.uint8); s = cv2.SIFT_create(6000); k1, d1 = s.detectAndCompute(cv2.cvtColor(f, 6), None); k2, d2 = s.detectAndCompute(cv2.cvtColor(t, 6), None)
    m = [p for p, q in cv2.BFMatcher().knnMatch(d1, d2, k=2) if p.distance < .72 * q.distance]; P = np.float32([k1[x.queryIdx].pt for x in m]); Q = np.float32([k2[x.trainIdx].pt for x in m])
    M, i = cv2.estimateAffine2D(P, Q, ransacReprojThreshold=2., maxIters=8000); e = np.linalg.norm(P[i[:, 0] > 0] @ M[:, :2].T + M[:, 2] - Q[i[:, 0] > 0], axis=1); print('encaixe', len(m), int(i.sum()), 'erro', e.mean().round(2), M.round(3).tolist()); return M
def azul(f):
    """máscara do ferreiro: é a única coisa azul; a camisa quase branca entra por estar cercada por ele"""
    b, g, r = [f[..., i].astype(np.float32) for i in range(3)]; m = (g > r + 22) & (b > r + 34) & (b > g - 6); m = nd.binary_opening(m, iterations=1); claro = (np.minimum(np.minimum(b, g), r) > 150) & (g > r - 2) & (b > r + 9)
    m = m | (claro & nd.binary_dilation(m, iterations=7) & nd.binary_fill_holes(m)); l, q = nd.label(nd.binary_dilation(m, iterations=2)); z = nd.sum(m, l, range(1, q + 1)); m &= np.isin(l, [i + 1 for i in range(q) if z[i] > 260])
    esc = (np.maximum(np.maximum(b, g), r) < 150) & (b > r + 6) & (g > r - 12) & (np.minimum(b, r) - g < 26); return m | (esc & nd.binary_dilation(m, iterations=2))          # o contorno escuro
def camada(f, m, M, W, H, off, raio=.8):
    """recorta (cor sangrada para fora, sem franja) e leva para a arte, com folga off"""
    i = nd.distance_transform_edt(~m, return_distances=False, return_indices=True); c = f[i[0], i[1]].astype(np.float32); a = cv2.GaussianBlur(m.astype(np.float32), (0, 0), raio); T = M.copy(); T[:, 2] += off
    c = cv2.warpAffine(c, T, (W, H), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE).clip(0, 255); a = cv2.warpAffine(a, T, (W, H), flags=cv2.INTER_LINEAR); return np.dstack([c, a * 255])
def folha(nome, L, W=2040):
    """L: [(chave, rgba, ox, oy)]; empacota em prateleiras"""
    R = {}; P = []; x = y = alt = 0
    for k, p, ox, oy in L:
        ys, xs = np.where(p[..., 3] > 6)
        if len(ys) == 0: continue
        y0, x0 = ys.min(), xs.min(); q = p[y0:ys.max() + 1, x0:xs.max() + 1]; h, w = q.shape[:2]
        if x + w > W: x, y, alt = 0, y + alt + 4, 0
        R.setdefault(k, []).append([x, y, w, h, int(x0 + ox), int(y0 + oy)]); P.append((x, y, q)); x += w + 4; alt = max(alt, h)
    T = np.zeros((y + alt, W, 4), np.float32)
    for x, y, q in P: T[y:y + q.shape[0], x:x + q.shape[1]] = q
    T = T.clip(0, 255).astype(np.uint8); cv2.imwrite(O + 'ferreiro_%s.webp' % nome, T, [cv2.IMWRITE_WEBP_QUALITY, 92]); print(nome, T.shape, {k: len(v) for k, v in R.items()}); return R
if __name__ == '__main__':
    S = {}; FO = 90          # folga em volta da arte: o martelo e o homem passam dela
    for n, (i0, i1, ps) in VID.items():
        F = quadros(n); a = arte(n + '2'); M = encaixe(F[0], a); H, W = a.shape[0] + 2 * FO, a.shape[1] + 2 * FO + (160 if n == 'fornalha' else 0); off = np.float32([FO, FO]); L = []
        for i in range(i0, i1, ps):
            f = F[i]; m = azul(f); L.append(('homem', camada(f, m, M, W, H, off), -FO, -FO))
            if n == 'fornalha':
                g = f.astype(np.float32); mg = np.minimum(g[..., 0], g[..., 2]) - g[..., 1]; op = nd.binary_opening((mg < 42) & ~m, iterations=1); g[..., [0, 2]] -= np.maximum(mg - 8, 0)[..., None] * (mg < 42)[..., None]; c = camada(g.clip(0, 255), op, M, W, H, off); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); xx -= FO; yy -= FO
                fo = c.copy(); fo[..., 3] *= np.clip((xx - 281) / 5, 0, 1) * np.clip((yy - 225) / 5, 0, 1); l, q = nd.label(fo[..., 3] > 60); z = nd.sum(fo[..., 3] > 60, l, range(1, q + 1)); fo[..., 3] *= nd.binary_dilation(np.isin(l, [k + 1 for k in range(q) if z[k] > 45]), iterations=2); L.append(('fole', fo, -FO, -FO))
                k = np.zeros((H, W), np.float32); cv2.fillPoly(k, [np.int32([(64 + FO, 358 + FO), (63 + FO, 290 + FO), (74 + FO, 258 + FO), (98 + FO, 240 + FO), (122 + FO, 238 + FO), (150 + FO, 254 + FO), (166 + FO, 282 + FO), (171 + FO, 364 + FO), (140 + FO, 366 + FO), (100 + FO, 364 + FO)])], 1.); bo = camada(f, np.ones(f.shape[:2], bool), M, W, H, off); bo[..., 3] *= cv2.GaussianBlur(k, (0, 0), 2.5); L.append(('fogo', bo, -FO, -FO))
        if n == 'fornalha':          # a fornalha acesa sem o fole parado: o animado entra no lugar
            b = a.copy(); yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32); b[..., 3] *= 1 - np.clip((xx - 286) / 4, 0, 1) * np.clip((yy - 231) / 4, 0, 1); L.append(('base', b, 0, 0))
        S[n] = folha(n, L); S[n]['fps'] = 24 // ps
    json.dump(S, open('data/ferreiro.json', 'w'), separators=(',', ':'))
