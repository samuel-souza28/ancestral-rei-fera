#!/usr/bin/env python3
"""Golpes do Rei Cogumelo (folhas do Samuel, 31/12): 20 mini cogumelos e esporos (5x4) -> assets/boss/rei/flutua.webp; raízes em 8 momentos (4x2) -> raizes.webp; data/chefe_rei_golpes.json"""
import json, sys
s = open('tools/arte_cogumelos.py').read(); exec(s[:s.index("if __name__ ==")]); A = '/home/claude/cogu_artes/'
def folha(arq, nc, nl, larg, junta):
    I = fundo(cv2.imread(A + arq))
    if I.shape[1] < 1500: sys.path.insert(0, '/home/claude/sr'); import sr; I = cv2.resize(sr.x4(sr.sessao('/home/claude/sr/realesr-animevideov3.pth'), I.clip(0, 255).astype(np.uint8)), (2688, 1512), interpolation=cv2.INTER_AREA)
    H, W = I.shape[:2]; o = limpa(chave(I)); a = o[..., 3] > 60; lb, n = nd.label(nd.binary_dilation(a, iterations=junta)); cm = nd.center_of_mass(a, lb, range(1, n + 1)); z = nd.sum(a, lb, range(1, n + 1)); r = []
    for l in range(nl):
        for c in range(nc):
            m = np.isin(lb, [i + 1 for i in range(n) if int(cm[i][1] // (W / nc)) == c and int(cm[i][0] // (H / nl)) == l and z[i] > 6]); p = o.copy(); p[~m] = 0
            M = np.float32([[1, 0, W / nc * .6 - (c + .5) * W / nc], [0, 1, H / nl * .6 - (l + .5) * H / nl]]); p[..., :3] *= p[..., 3:] / 255; t = cv2.warpAffine(p, M, (int(W / nc * 1.2), int(H / nl * 1.2))); e = larg / t.shape[1]
            t = cv2.resize(t, None, fx=e, fy=e, interpolation=cv2.INTER_AREA); al = t[..., 3:].clip(0, 255); r.append(np.dstack([(t[..., :3] / np.maximum(al / 255, .03)).clip(0, 255), al]))
    return r
def salva(q, nc, arq):
    s = np.vstack([np.hstack(q[k:k + nc]) for k in range(0, len(q), nc)]).round().astype(np.uint8); s[s[..., 3] < 5] = 0; v = s[..., 3] > 5; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite(arq, s, [cv2.IMWRITE_WEBP_QUALITY, 101]); return s
F = folha('esporos.jpg', 5, 4, 200, 10); f = salva(F, 5, 'assets/boss/rei/flutua.webp'); D = dict(flutua=[F[0].shape[1], F[0].shape[0]])
A1 = folha('raizes1.jpg', 4, 2, 400, 6); A2 = folha('raizes2.jpg', 4, 2, 400, 6)          # a 1a tem o golpe; a 2a, os 8 momentos de nascer
def chao(q): m = q[..., 3] > 90; ys = np.nonzero(m.any(1))[0]; y = ys.max(); xs = np.nonzero(m[y - 110:].any(0))[0]; return (xs.min() + xs.max()) / 2, y, np.ptp(xs)
alvo = chao(A2[0]); R = []
for q in A2 + [A1[4], A1[5]]:                  # a terra rachada fica no mesmo lugar e do mesmo tamanho em todos
    x, y, l = chao(q); e = alvo[2] / l; print(round(x), y, l, '%.3f' % e); p = q.copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.warpAffine(p, np.float32([[e, 0, alvo[0] - x * e], [0, e, alvo[1] - y * e]]), (p.shape[1], p.shape[0]), flags=cv2.INTER_CUBIC); al = p[..., 3:].clip(0, 255); R.append(np.dstack([(p[..., :3] / np.maximum(al / 255, .03)).clip(0, 255), al]))
R += [R[7] * 0, R[7] * 0]
# terra: a mancha pintada vira só um véu, para o chão da caverna aparecer
m0 = R[0][..., 3] > 90; yy, xx = np.nonzero(m0); lar = [m0[y].sum() for y in range(m0.shape[0])]; cy = int(np.argmax(np.convolve(lar, np.ones(9), 'same'))); cx = (xx.min() + xx.max()) / 2; rx = np.ptp(xx) / 2; ry = yy.max() - cy; Y, X = np.mgrid[0:m0.shape[0], 0:m0.shape[1]]
ro = np.hypot((X - cx) / rx, (Y - cy) / ry); fa = np.where(Y > cy - .2 * ry, 1 - np.clip((ro - .74) / .24, 0, 1) ** 1.5, 1)
for q in R: q[..., 3] *= fa
g = salva(R, 4, 'assets/boss/rei/raizes.webp'); pe = [int(np.nonzero((q[..., 3] > 90).any(1))[0].max()) for q in R[:10]]; D['raizes'] = [R[0].shape[1], R[0].shape[0], 10, int(np.median(pe)), cy, round(float(cx), 1)]; print(D, pe, f.shape, g.shape); json.dump(D, open('data/chefe_rei_golpes.json', 'w'))
def fd(s): x = s.astype(np.float32); a = x[..., 3:] / 255; return (x[..., :3] * a + np.float32([62, 60, 58]) * (1 - a)).astype(np.uint8)
cv2.imwrite('/tmp/gp.jpg', cv2.resize(np.vstack([cv2.copyMakeBorder(fd(f), 0, 0, 0, max(0, g.shape[1] - f.shape[1]), cv2.BORDER_CONSTANT), cv2.copyMakeBorder(fd(g), 0, 0, 0, max(0, f.shape[1] - g.shape[1]), cv2.BORDER_CONSTANT)]), None, fx=.9, fy=.9))
