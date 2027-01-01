#!/usr/bin/env python3
"""Vídeos de 5 vistas (magenta, 3 em cima e 2 embaixo) -> folha recortada com o pé em comum: Pequebites e Lince de Âmbar.
saída: assets/pequebite/NOME.webp e data/pequebite.json {NOME: {alt, anims: {anim: [vista: [[x, y, w, h, ox, oy], ...]]}}}; vistas: 0 frente, 1 diagonal, 2 lado, 3 diagonal de costas, 4 costas (viradas para a direita)"""
import json, os, sys
import cv2, numpy as np
import arte_cogumelos as AC
B, L_ = '/home/claude/pequebites/videos/', '/home/claude/bichos_ambar/'
# alt: altura do corpo parado em pontos da folha (o jogo desenha com 0.5); anims: nome -> (vídeo, quadros, casa, chão, restaura)
cic = lambda i, p, n: [round(i + p * k / n) for k in range(n)]
Q = dict(
    guerreiro=(216, dict(parado=('guerreiro', [2]), anda=('guerreiro', cic(108, 32, 12)), marreta=('marreta_guerreiro', [30, 38, 44, 48, 60, 78, 90, 96, 100, 103, 106, 114, 134, 144, 156, 174, 194, 206]))),
    guerreira=(212, dict(parado=('guerreira', [2]), anda=('guerreira', cic(76, 33, 12)), marreta=('marreta_guerreira', [31, 36, 43, 49, 58, 70, 84, 92, 100, 104, 108, 114, 128, 138, 156, 168, 188, 210, 160, 162, 164, 176]))),
    ancia=(200, dict(parado=('ancia', [2]), anda=('ancia', cic(132, 37, 12)))),
    lince=(176, dict(parado=('lince', [204, 210, 216, 222, 228, 234]), anda=('lince', cic(44, 33, 12)), bote=('lince', [126, 134, 142, 148, 152, 156, 160, 166, 174, 184]))))
os.makedirs('assets/pequebite', exist_ok=True); arq = 'data/pequebite.json'; J = json.load(open(arq)) if os.path.exists(arq) else {}
def camin(n): return (L_ if n == 'lince' else B) + n + '.mp4'
# no vídeo da guerreira, de costas, nasce uma marreta em cada mão: o lado esquerdo volta a ser o do braço abaixado (quadro 26) e a marreta só existe na mão direita; onde as duas se cruzam, usa o quadro seguinte
TROCA = {('guerreira', 'marreta', 4, 6): 88}; MEIO = {('guerreira', 'marreta', 4): (26, -12, range(0, 6))}
def certas(ce):
    """a anciã vem com a diagonal de costas virada para a esquerda: diz quais vistas espelhar"""
    return ce
if __name__ == '__main__':
    sys.path.insert(0, '/home/claude/sr'); import sr; ses = None; MEMO = {}
    for nome in sys.argv[1:] or Q:
        alt, an = Q[nome]; cortes = []; J[nome] = dict(alt=alt, anims={})
        for a, (v, qs) in an.items():
            v = camin(v); ce = AC.centros(v); hs = [c[2] - c[1] for c in ce]; h0 = np.median(hs) if nome != 'lince' else hs[0]; e = alt / h0; print(nome, a, 'escala %.2f' % e, [[round(x) for x in c] for c in ce], flush=True)
            if e > .9:          # vídeo espaçado e pequeno: restaura
                AC.C, AC.CHAO = 480, 350; ses = ses or sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
            else: AC.C, AC.CHAO = 400, 330
            for k, q in enumerate(qs):
                if e > .9: R = AC.do_video(v, q, ce, e, ses, None)
                else: r, ruim = AC.recorta(v, q, ce); R = [AC.casa(r[j], ce[j], e) for j in range(5)]
                for j in range(5):
                    o = R[j]; tr = TROCA.get((nome, a, j, k)); me = MEIO.get((nome, a, j))
                    if tr is not None: o = AC.do_video(v, tr, ce, e, ses, None)[j]
                    if me and k in me[2]:
                        m0 = MEMO.setdefault((nome, a, j), None)
                        if m0 is None: m0 = MEMO[nome, a, j] = AC.do_video(v, me[0], ce, e, ses, None)[j].astype(np.float32)
                        w = np.clip((np.arange(AC.C)[None, :, None] - (AC.C / 2 + me[1])) / 3 + .5, 0, 1); p1, p0 = (np.dstack([q[..., :3] * (q[..., 3:] / 255), q[..., 3:]]).astype(np.float32) for q in (o, m0)); z = p1 * w + p0 * (1 - w); o = np.dstack([z[..., :3] / np.maximum(z[..., 3:] / 255, .003), z[..., 3:]])
                    if nome == 'ancia' and j == 3: o = o[:, ::-1]
                    o = o.clip(0, 255).round().astype(np.uint8); o[o[..., 3] < 8] = 0; ys, xs = np.where(o[..., 3] > 0)
                    cortes.append((a, j, k, o[ys.min():ys.max() + 1, xs.min():xs.max() + 1], int(xs.min() - AC.C // 2), int(ys.min() - AC.CHAO)))
        LG = 2040; x = y = h = 0; lug = []
        for c in sorted(range(len(cortes)), key=lambda i: -cortes[i][3].shape[0]):
            hh, ww = cortes[c][3].shape[:2]
            if x + ww + 4 > LG: x = 0; y += h + 4; h = 0
            lug.append((c, x, y)); x += ww + 4; h = max(h, hh)
        T = np.zeros((y + h + 4, LG, 4), np.uint8); A = {a: [[None] * len(q[1]) for _ in range(5)] for a, q in an.items()}
        for c, x, y in lug: a, j, k, im, ox, oy = cortes[c]; T[y:y + im.shape[0], x:x + im.shape[1]] = im; A[a][j][k] = [x, y, im.shape[1], im.shape[0], ox, oy]
        from scipy import ndimage as nd
        i_ = nd.distance_transform_edt(T[..., 3] < 8, return_distances=False, return_indices=True); T[..., :3] = T[..., :3][tuple(i_)]
        cv2.imwrite('assets/pequebite/%s.webp' % nome, T, [cv2.IMWRITE_WEBP_QUALITY, 94]); J[nome]['anims'] = A; json.dump(J, open(arq, 'w'), separators=(',', ':')); print(nome, T.shape, flush=True)
