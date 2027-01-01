#!/usr/bin/env python3
"""Rainha de Cristal, chefe do 5º andar (arte e vídeos do Samuel, 1/1): r1.mp4 (caminhada e magia dos braços; a câmera se afasta na metade) e r2.mp4 (cajado) -> assets/boss/rainha/<ação>.webp
(recortes justos, sem sobras) e data/chefe_rainha.json: {ação: {"q": [[vista][quadro] = [x, y, w, h, dx, dy]]}}, dx, dy = canto do recorte em relação ao pé (px da arte). Vistas: frente, 3/4, lado, 3/4 costas, costas."""
import sys, json, gc; sys.path[:0] = ['tools', '/home/claude/sr']
import cv2, numpy as np
from scipy import ndimage as nd
import arte_cogumelos as A, arte_salao_cristal as S
D = '/home/claude/salao_cristal/'; ALT = 360.          # altura dela parada (da coroa ao pé), em px da arte
def centros(v, q):
    a = A.chave(A.fundo(A.le(v, q)))[..., 3] > 120; lb, n = nd.label(a); z = nd.sum(a, lb, range(1, n + 1)); b = nd.find_objects(lb); g = sorted(np.argsort(-z)[:5], key=lambda i: b[i][1].start); r = []
    for i in g: s = b[i]; r.append([s[1].start, s[1].stop, s[0].start, s[0].stop])
    return r
def figura(v, q, k, cx, pe, e, ses, meia, alto):
    """recorte da vista k: x do meio (cx), chão (pe) e escala (e) fixos na ação inteira"""
    import sr
    i = A.fundo(A.le(v, q)); x0, x1 = int(max(0, cx - meia)), int(min(1280, cx + meia)); y0, y1 = int(max(0, pe - alto)), int(min(720, pe + 26)); g = sr.x4(ses, i[y0:y1, x0:x1].clip(0, 255).astype(np.uint8)).astype(np.float32)
    f = e / 4; W, H = int((x1 - x0) * e), int((y1 - y0) * e); g = cv2.GaussianBlur(g, (0, 0), max(.3, .38 / f)) if f < .8 else g; t = cv2.resize(g, (W, H), interpolation=cv2.INTER_AREA if f < 1 else cv2.INTER_CUBIC); o = S.limpa(A.chave(t)); al = o[..., 3]
    sat = o[..., :3].max(2) - o[..., :3].min(2); pal = (al < 190) & nd.binary_opening(al < 190, iterations=2); al[pal] = 0          # poeira e rastro são véus claros: saem; a figura é sólida
    lb, n = nd.label(al > 70); z = nd.sum(al > 70, lb, range(1, n + 1)); C0 = (cx - x0) * e; mei = [abs((s[1].start + s[1].stop) / 2 - C0) for s in nd.find_objects(lb)]; p = 1 + int(np.argmax(np.array(z) - np.array(mei) * 200)); ds = nd.distance_transform_edt(lb != p); fica = [p] + [j + 1 for j in range(n) if j + 1 != p and z[j] > 400 and ds[lb == j + 1].min() < 9]
    o[~nd.binary_dilation(np.isin(lb, fica), iterations=2)] = 0; a = o[..., 3] > 60; bd = (nd.distance_transform_edt(a) < 5) & (o[..., 1] < 215); o[..., 2] = np.where(bd, np.minimum(o[..., 2], o[..., 1] * .86), o[..., 2]); o[..., 0] = np.where(bd, np.minimum(o[..., 0], o[..., 1] * 1.26 + 4), o[..., 0])
    ys, xs = np.nonzero(o[..., 3] > 8); a0, a1, b0, b1 = max(0, xs.min() - 2), xs.max() + 3, max(0, ys.min() - 2), ys.max() + 3; return o[b0:b1, a0:a1].clip(0, 255), a0 - C0, b0 - (pe - y0) * e
def folha(nome, F):
    """empacota [vista][quadro] em linhas, grava a folha e devolve as caixas"""
    it = sorted([(f[0].shape[0], k, j) for k, l in enumerate(F) for j, f in enumerate(l)], reverse=True); W = 2048; x = y = lin = 0; R = [[None] * len(l) for l in F]
    for h, k, j in it:
        w = F[k][j][0].shape[1]
        if x + w + 2 > W: x = 0; y += lin + 2; lin = 0
        R[k][j] = [x, y, w, h, round(F[k][j][1], 1), round(F[k][j][2], 1)]; x += w + 2; lin = max(lin, h)
    o = np.zeros((y + lin, W, 4), np.float32)
    for k, l in enumerate(F):
        for j, f in enumerate(l): x, y, w, h = R[k][j][:4]; o[y:y + h, x:x + w] = f[0]
    s = o.round().astype(np.uint8); s[s[..., 3] < 8] = 0; v = s[..., 3] > 8; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite('assets/boss/rainha/%s.webp' % nome, s, [cv2.IMWRITE_WEBP_QUALITY, 95]); print(nome, s.shape, flush=True); return R
if __name__ == '__main__':
    import sr, os; os.makedirs('assets/boss/rainha', exist_ok=True); ses = sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); J = {}
    v1, v2 = D + 'r1.mp4', D + 'r2.mp4'; c0, c1 = centros(v1, 0), centros(v1, 239); c2 = centros(v2, 128)
    print(c0, c1, c2, flush=True); e0, e1 = (ALT / np.median([c[3] - c[2] for c in q]) for q in (c0, c1)); coroa = 0
    M0, M1 = [(c[0] + c[1]) / 2 for c in c0], [(c[0] + c[1]) / 2 for c in c1]; M2 = [130., 383., 639.5, 895., 1152.]          # no vídeo do cajado ela tem o mesmo tamanho do fim do vídeo 1 (medido por encaixe)
    an = [[] for _ in range(5)]
    for k in range(5):
        cc = [0, 0, 0, c0[k][0], c0[k][1]]; cc[1], cc[2] = c0[k][2], c0[k][3]; s, L = S.ciclo(v1, k, cc, (22, 46)); an[k] = [figura(v1, round(s + L * j / 10), k, M0[k], c0[k][3], e0, ses, 132, c0[k][3] - c0[k][2] + 26) for j in range(10)]
    J['anda'] = folha('anda', an); gc.collect()
    J['braco'] = folha('braco', [[figura(v1, q, k, M1[k], c1[k][3], e1, ses, 126, 300) for q in (180, 184, 187, 191, 194, 198, 203, 207, 211, 216)] for k in range(5)]); gc.collect()
    C = lambda qs: [[figura(v2, q, k, M2[k], 516, e1, ses, 150, 400) for q in qs] for k in range(5)]
    for n, qs in (('batida', (54, 58, 62, 70, 76, 79, 82, 86, 98, 108)), ('giro', (148, 153, 158, 162, 166, 170, 174, 178, 182, 187, 196, 204, 210))): J[n] = folha(n, C(qs)); gc.collect()
    json.dump(J, open('data/chefe_rainha.json', 'w'), separators=(',', ':'))
    # fica só o corpo em cada casa (os floquinhos do vídeo que encostaram saem) e tudo desce para 78%, para pesar menos no celular
    K = .78
    for n in J:
        i = cv2.imread('assets/boss/rainha/%s.webp' % n, -1).astype(np.float32); F = []
        for l in J[n]:
            F.append([])
            for x, y, w, h, dx, dy in l:
                c = i[y:y + h, x:x + w].copy(); lb, m = nd.label(c[..., 3] > 60); z = nd.sum(lb > 0, lb, range(1, m + 1)); c[~nd.binary_dilation(np.isin(lb, [j + 1 for j in range(m) if z[j] == z.max() or z[j] > 2600]), iterations=2)] = 0
                c[..., :3] *= c[..., 3:] / 255; c = cv2.resize(c, None, fx=K, fy=K, interpolation=cv2.INTER_AREA); c[..., :3] /= np.maximum(c[..., 3:] / 255, .03); F[-1].append((c.clip(0, 255), dx * K, dy * K))
        J[n] = folha(n, F)
    J['k'] = K; json.dump(J, open('data/chefe_rainha.json', 'w'), separators=(',', ':'))
    # o cajado solto, que flutua ao lado dela: da vista de lado da folha parada, com a mão coberta pela própria haste
    i = cv2.imread(D + 'rainha_cajado.jpg'); o = S.limpa(A.chave(A.fundo(i)[530:1020, 1400:1540])).clip(0, 255); cx = lambda y: 69 - 6.5 * (y - 200) / 250.
    for y in range(213, 253): o[y] = np.roll(o[y + 41], int(round(cx(y) - cx(y + 41))), 0)
    yy, xx = np.mgrid[0:o.shape[0], 0:o.shape[1]]; o[(yy > 196) & (np.abs(xx - cx(yy)) > np.where(yy > 424, 12, 9))] = 0; ys, xs = np.nonzero(o[..., 3] > 20); o = o[ys.min() - 2:ys.max() + 3, 14:118]
    b, g = o[..., 0], o[..., 1]; o[..., 2] = np.minimum(o[..., 2], np.where(g < 215, g * .9, 255)); o[..., :3] *= o[..., 3:] / 255; o = cv2.resize(o, None, fx=.822, fy=.822, interpolation=cv2.INTER_AREA); o[..., :3] /= np.maximum(o[..., 3:] / 255, .03); cv2.imwrite('assets/boss/rainha/cetro.webp', o.clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 96]); print('cetro', o.shape)
