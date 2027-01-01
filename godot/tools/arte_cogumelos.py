#!/usr/bin/env python3
"""Monstros do Bosque de Cogumelos: vídeos do Samuel (5 vistas, magenta) -> assets/mon/<nome>_rN.png, 5 linhas N NE L SE S (o resto é espelho no jogo).
Aceita as 5 vistas em uma linha (frente, diagonal, lado, diagonal de costas, costas) ou em duas (3 em cima, 2 embaixo).
funções: vistas(video, quadros) -> {quadro: [5 recortes com o pé em comum]}"""
import cv2, numpy as np
from scipy import ndimage as nd
C = 288; CHAO = 262; ROXO = False
_s = open('tools/arte_morcego.py').read(); exec(_s[_s.index('def chave'):_s.index('for n, f in')])
def fundo(i):
    i = i.astype(np.float32); b = np.median(np.r_[i[:24].reshape(-1, 3), i[-24:].reshape(-1, 3)], 0); m = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]
    k = np.clip(m / (min(b[0], b[2]) - b[1]), 0, 1)[..., None]; return np.clip(i + k * (np.float32([255, 0, 255]) - b), 0, 255)
def le(v, q):
    V = cv2.VideoCapture(v); V.set(cv2.CAP_PROP_POS_FRAMES, q); ok, i = V.read(); assert ok, (v, q); return i
def centros(v, q=2):
    a = chave(fundo(le(v, q)))[..., 3] > 90; lb, n = nd.label(a); z = nd.sum(a, lb, range(1, n + 1)); g = np.argsort(-z)[:5] + 1; b = nd.find_objects(lb); r = []
    for i in g: s = b[i - 1]; r.append([(s[1].start + s[1].stop) / 2, s[0].start, s[0].stop, s[1].start, s[1].stop])
    dois = np.ptp([x[2] for x in r]) > 150; r.sort(key=lambda x: ((x[2] > 420) if dois else 0, x[0])); return r
def limpa(o):
    """perna e braço de trás vêm translúcidos sobre o magenta: ficam sólidos e na cor da madeira, mais escuros"""
    sp = np.minimum(o[..., 0], o[..., 2]) - o[..., 1]; k = np.clip(sp / 14, 0, 1); g = o[..., 1] * .92
    for c, t in ((0, .80), (1, 1.), (2, 1.16)): o[..., c] = o[..., c] * (1 - k) + g * t * k
    return o
def separa(a, ce):
    """mãos que se tocam: cada pixel fica com o corpo mais perto, andando por dentro do desenho"""
    M = cv2.resize((a > 60).astype(np.uint8), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); L = np.zeros(M.shape, np.uint8); K = cv2.getStructuringElement(cv2.MORPH_CROSS, (3, 3))
    for k, c in enumerate(ce): x = int(c[0] / 2); L[int(c[1] / 2):int((c[1] + .6 * (c[2] - c[1])) / 2), x - 9:x + 9] = k + 1
    L *= M
    while True:
        d = np.where((L == 0) & (M > 0), cv2.dilate(L, K), L)
        if (d == L).all(): break
        L = d
    return cv2.resize(L, a.shape[::-1], interpolation=cv2.INTER_NEAREST)
def recorta(v, q, ce, tira_farelo=60):
    o = limpa(chave(fundo(le(v, q)))); a = o[..., 3]; lb, n = nd.label(a > 60); z = nd.sum(a > 60, lb, range(1, n + 1)); bx = nd.find_objects(lb); dono = {}; ruim = []
    for i in range(1, n + 1):
        if z[i - 1] < tira_farelo: continue
        s = bx[i - 1]; x = (s[1].start + s[1].stop) / 2; y = (s[0].start + s[0].stop) / 2
        k = int(np.argmin([abs(x - c[0]) + 1.2 * max(0, c[1] - 40 - y, y - c[2] - 40) for c in ce])); dono.setdefault(k, []).append(i)
        if z[i - 1] > 3000 and sum(s[1].start < c[0] < s[1].stop and s[0].start < (c[1] + c[2]) / 2 < s[0].stop for c in ce) > 1: ruim.append(k)
    r = []; S = separa(a, ce) if ruim else None; J = [i for k in ruim for i in dono[k] if z[i - 1] > 3000]
    for k in range(5):
        m = np.isin(lb, [i for i in dono.get(k, []) if i not in J])
        if ruim: m |= np.isin(lb, J) & (S == k + 1)
        m = nd.binary_dilation(m, iterations=2); p = o.copy(); p[~m] = 0; r.append(p)
    return r, ruim
def casa(p, c, e):
    """põe o recorte na casa C x C, com o pé da vista (c) em (C/2, CHAO)"""
    M = np.float32([[e, 0, C / 2 - c[0] * e], [0, e, CHAO - c[2] * e]]); q = p.copy(); q[..., :3] *= q[..., 3:] / 255
    s = .42 / e if e < .8 else 0; q = cv2.GaussianBlur(q, (0, 0), s) if s > .3 else q
    t = cv2.warpAffine(q, M, (C, C), flags=cv2.INTER_CUBIC); a = np.clip(t[..., 3:], 0, 255); return np.dstack([np.clip(t[..., :3] / np.maximum(a / 255, .03), 0, 255), a])
def grava(arq, linhas):
    """linhas: [5][n] casas na ordem frente, diag, lado, diag costas, costas"""
    o = np.vstack([np.hstack(linhas[k]) for k in (4, 3, 2, 1, 0)]); s = o.clip(0, 255).round().astype(np.uint8); s[s[..., 3] < 8] = 0; v = s[..., 3] > 8
    j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite(arq, s); return s

def do_video(v, q, ce, e, sess, ref):
    """um quadro do vídeo espaçado -> 5 casas C x C, restauradas (contorno nítido) e na cor da arte parada"""
    import sr
    i = fundo(le(v, q)); r = []
    for k, c in enumerate(ce):
        w = C / 2 / e; x0 = int(max(0, c[0] - w)); x1 = int(min(1280, c[0] + w)); y0 = int(max(0, c[2] - CHAO / e)); y1 = int(min(720, c[2] + (C - CHAO) / e))
        g = sr.x4(sess, i[y0:y1, x0:x1].clip(0, 255).astype(np.uint8)); g = cv2.GaussianBlur(g.astype(np.float32), (0, 0), .42 * 4 / e)
        M = np.float32([[e / 4, 0, C / 2 - (c[0] - x0) * e], [0, e / 4, CHAO - (c[2] - y0) * e]])
        t = cv2.warpAffine(g, M, (C, C), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(255, 0, 255))
        s = np.minimum(t[..., 0], t[..., 2]) - t[..., 1]; yy = np.arange(C)[:, None]
        som = (s > .42 * t.max(2)) & (yy > CHAO - 26)                  # poça de sombra no chão (magenta escuro): sai
        o = chave(t); o[som, 3] = 0; o = limpa(o); a = o[..., 3]; lb, n = nd.label(a > 40); z = nd.sum(a > 40, lb, range(1, n + 1)); fica = np.isin(lb, [j + 1 for j in range(n) if z[j] >= 26])
        o[~nd.binary_dilation(fica, iterations=2)] = 0
        if ref is not None:
            m = o[..., 3] > 230; L = cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32)
            u, d, u0, d0 = ref[k]; L = (L - u0) * np.clip(d / d0, .9, 1.3) + u
            o[..., :3] = cv2.cvtColor(L.clip(0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)
            if ROXO:                     # Lanterna: braço e perna de trás na cor da madeira
                q3 = o[..., :3]; w = np.clip((q3[..., 0] - np.minimum(q3[..., 1], q3[..., 2]) * .92) / 10, 0, 1) * (q3[..., 1] - q3[..., 2] < 16) * (np.arange(C)[:, None] > CHAO - 172); g3 = q3.mean(2)
                for j3, t3 in ((0, .70), (1, .90), (2, 1.06)): q3[..., j3] = q3[..., j3] * (1 - w) + g3 * t3 * w
        r.append(o)
    return r
def media(o):
    L = cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32)[o[..., 3] > 230]; return L.mean(0), L.std(0)
def morre(o, sem):
    """6 quadros: murcha e se desfaz em esporos, do chapéu para os pés"""
    rg = np.random.default_rng(sem); N = cv2.GaussianBlur(rg.random((C, C)).astype(np.float32), (0, 0), 2.2); N = (N - N.min()) / np.ptp(N); r = []
    ys = np.nonzero(o[..., 3] > 60)[0]; y0, y1 = ys.min(), ys.max()
    for k in range(6):
        f = (0, .16, .36, .48, .60, .78)[k]; sy = 1 - .42 * f; sx = 1 + .10 * f; M = np.float32([[sx, 0, C / 2 * (1 - sx)], [0, sy, CHAO * (1 - sy)]]); p = o.copy(); p[..., :3] *= p[..., 3:] / 255; p = cv2.warpAffine(p, M, (C, C))
        a = p[..., 3:]; p = np.dstack([np.clip(p[..., :3] / np.maximum(a / 255, .03), 0, 255), a]); h = np.clip((np.arange(C)[:, None] - (CHAO - (y1 - y0) * sy)) / max(1, (y1 - y0) * sy), 0, 1)
        d = N * .55 + h * .45 - (f * 1.02 - .12); m = np.clip(d / .035, 0, 1); bo = np.exp(-(d / .05) ** 2) * (d > 0) * (f > .12)
        p[..., 3] *= m; p[..., :3] = p[..., :3] * (1 - bo[..., None] * .8) + np.float32([170, 240, 150]) * bo[..., None] * .8; r.append(p)
    return r
MON = dict(     # altura do corpo na casa, caminhada (começo, ciclo), golpe (quadros), linha do acerto
    bruto=(196, (75, 42), (136, 141, 145, 150, 155, 159, 164, 174, 182)),
    geleia=(178, (77, 40), (136, 141, 145, 149, 153, 156, 161, 165, 200)),
    esqueleto=(226, (59, 35), (129, 135, 140, 145, 150, 154, 157, 163, 192)),
    espinhento=(214, (65, 40), (131, 135, 139, 142, 148, 151, 156, 162, 194)),
    lanterna=(228, None, (121, 124, 128, 134, 143, 147, 150, 150, 206)))
if __name__ == '__main__':
    import sys, json, gc; sys.path.insert(0, '/home/claude/sr'); import sr; A = '/home/claude/cogu_artes/'; ses = sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
    ART = dict(bruto='Cogumelo-Bruto', geleia='Geleia-Cogumelo', esqueleto='Esqueleto-Dominado', lanterna='Cogumelo-Lanterna', espinhento='Cogumelo-Espinhento'); an = lambda row, seq, fps: dict(row=row, n=len(seq), seq=seq, fps=fps)
    for n in sys.argv[1:] or MON:
        H, ida, bate = MON[n]; ROXO = n == 'lanterna'; v = A + n + '.mp4'; ce = centros(v); e = H / np.median([c[2] - c[1] for c in ce]); print(n, 'escala %.2f' % e, [[round(x) for x in c[:3]] for c in ce])
        R = cv2.imread('/home/claude/envio/cogu/Espacada-%s.png' % ART[n]); i0 = do_video(v, 2, ce, e, ses, None); ref = []
        for k, (cx, by) in enumerate([(450, 640), (1280, 640), (2110, 640), (850, 1370), (1710, 1370)]):
            o = limpa(chave(R[max(0, by - 520):by + 10, cx - 300:cx + 300])); u, d = media(o); ref.append((u, d, *media(i0[k])))
        F = lambda qs: [list(x) for x in zip(*[do_video(v, q, ce, e, ses, ref) for q in qs])]
        idl = F((2, 12, 22, 32)); grava('assets/mon/cg_%s_r0.png' % n, idl)
        if ida: and_ = F([round(ida[0] + ida[1] * k / 10) for k in range(10)])
        else:
            hv = A + 'lanterna_anda.mp4'; hc = centros(hv); he = H / (hc[0][2] - hc[0][1]); hr = None; and_ = [[] for _ in range(5)]
            for k in range(10):
                r, _ = recorta(hv, round(67 + 4.2 * k), hc)
                for j in range(5): and_[j].append(casa(r[j], hc[j], he))
        grava('assets/mon/cg_%s_r1.png' % n, and_); grava('assets/mon/cg_%s_r2.png' % n, F(bate)); grava('assets/mon/cg_%s_r3.png' % n, [morre(idl[k][0], 7 + k) for k in range(5)])
        D = json.load(open('data/mon_sheets.json')); D['cg_' + n] = dict(cell=C, esp=True, ground=CHAO - 6, cx=C // 2, anims=dict(Idle=an(0, [0, 1, 2, 3, 2, 1], 5), Walk=an(1, list(range(10)), 7), Run=an(1, list(range(10)), 12), Attack=an(2, list(range(9)), 10), Hurt=an(2, [6, 7, 8], 10), Death=an(3, list(range(6)), 8)))
        json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':')); gc.collect()
