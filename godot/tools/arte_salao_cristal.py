#!/usr/bin/env python3
"""Monstros dos Salões de Cristal (5º andar): vídeos do Samuel com as 5 vistas em /home/claude/salao_cristal (v1..v4.mp4) -> assets/mon/cr_*_rN.png.
Caminhada: cada vista tem o seu próprio ciclo (as vistas do vídeo saem fora de compasso). Morte: o cristal se estilhaça. A Slime de Diamante é feita em slime_monta.py."""
import sys, json, gc; sys.path.insert(0, 'tools'); sys.path.insert(0, '/home/claude/sr'); sys.path.insert(0, '/tmp')
import cv2, numpy as np
from scipy import ndimage as nd
import arte_cogumelos as A
FRIO = False
D_ = '/home/claude/salao_cristal/'; C, CHAO = A.C, A.CHAO
MON = dict(saltadora=('v1.mp4', 1.18, (130, 134, 138), (18, 34), (182, 187, 191, 199, 202, 205, 213, 217, 222), True),
           tecela=('v2.mp4', 1.12, (126, 129, 132), (22, 38), (134, 138, 142, 146, 149, 152, 164, 169, 175), False),
           couracada=('v3.mp4', 1.16, (124, 127, 130), (22, 46), (131, 136, 140, 145, 149, 152, 156, 160, 168), False),
           golem=('v4.mp4', .90, (126, 130, 134), (30, 46), (141, 149, 154, 160, 163, 167, 171, 177, 186), False))
def limpa(o):
    b, g, r = o[..., 0], o[..., 1], o[..., 2]; sp = np.minimum(b, r) - g; k = np.clip(sp / 12, 0, 1); o[..., 2] = r * (1 - k) + np.minimum(r, g) * k; o[..., 0] = b * (1 - k) + np.minimum(b, g * 1.22 + 6) * k; return o
def quadro(v, q, k, c, e, ses, ref, pe=False):
    """uma vista de um quadro -> casa C x C com contorno nítido, na cor da arte parada. pe: encosta a ponta mais baixa no chão"""
    import sr
    i = A.fundo(A.le(v, q)); w = C / 2 / e; x0, x1 = int(max(0, c[0] - w)), int(min(1280, c[0] + w)); y0, y1 = int(max(0, c[2] - CHAO / e)), int(min(720, c[2] + (C - CHAO) / e))
    g = sr.x4(ses, i[y0:y1, x0:x1].clip(0, 255).astype(np.uint8)); g = cv2.GaussianBlur(g.astype(np.float32), (0, 0), .40 * 4 / e); M = np.float32([[e / 4, 0, C / 2 - (c[0] - x0) * e], [0, e / 4, CHAO - (c[2] - y0) * e]])
    t = cv2.warpAffine(g, M, (C, C), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=(255, 0, 255)); o = limpa(A.chave(t)); a = o[..., 3]; lb, n = nd.label(a > 70); z = nd.sum(a > 70, lb, range(1, n + 1))
    dist = nd.distance_transform_edt(lb != 1 + np.argmax(z)); fica = [j + 1 for j in range(n) if z[j] >= 40 and (z[j] == z.max() or (dist[lb == j + 1].min() < 5 and z[j] > 90))]; o[~nd.binary_dilation(np.isin(lb, fica), iterations=2)] = 0          # só o corpo: fio de teia solto e a perna da vizinha saem
    if ref is not None:
        L = cv2.cvtColor(o[..., :3].clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2LAB).astype(np.float32); u, d, u0, d0 = ref[k]; L = (L - u0) * np.clip(d / d0, .9, 1.25) + u; o[..., :3] = cv2.cvtColor(L.clip(0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)
    if FRIO:                     # cristal puro: a beirada nunca fica roxa
        bd = (nd.distance_transform_edt(o[..., 3] > 60) < 5) & (o[..., 1] < 215); o[..., 2] = np.where(bd, np.minimum(o[..., 2], o[..., 1] * .84), o[..., 2]); o[..., 0] = np.where(bd, np.minimum(o[..., 0], o[..., 1] * 1.24 + 4), o[..., 0])
    if pe:
        y = np.nonzero((o[..., 3] > 120).sum(1) > 1)[0].max(); o = nd.shift(o, (CHAO - 2 - y, 0, 0), order=0) if abs(CHAO - 2 - y) > 1 else o
    return o
def nitido(v, q, k, c, j=2):
    """o quadro mais nítido perto de q, nesta vista"""
    f = lambda i: cv2.Laplacian(cv2.cvtColor(A.le(v, i)[int(c[1] - 60):int(c[2] + 10), int(c[3]):int(c[4])], cv2.COLOR_BGR2GRAY), cv2.CV_32F).var() * (1 - .04 * abs(i - q)); return max(range(q - j, q + j + 1), key=f)
def ciclo(v, k, c, fx):
    """melhor emenda desta vista: (começo, tamanho)"""
    F = [cv2.resize(A.le(v, q)[int(c[1] - 20):int(c[2] + 12), int(c[3] - 14):int(c[4] + 14)], None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).astype(np.float32) for q in range(8, 124)]; r = []
    for L in range(*fx):
        for s in range(0, len(F) - L - 3): r.append((np.mean([abs(F[s + j] - F[s + L + j]).mean() for j in (0, 1, 2)]), s + 8, L))
    b = min(r); mov = np.mean([abs(F[j + 5] - F[j]).mean() for j in range(0, 100, 5)]); print('  vista', k, 'ciclo', b[1:], 'emenda %.2f' % (b[0] / mov), flush=True); return b[1:]
def quebra(o, sem):
    """7 quadros: racha, estoura em cacos que voam, caem e somem"""
    rg = np.random.default_rng(sem); a = o[..., 3] > 90; ys, xs = np.nonzero(a); n = 26; i = rg.choice(len(ys), n, replace=False); P = np.stack([ys[i], xs[i]], 1).astype(np.float32); yy, xx = np.mgrid[0:C, 0:C]; dd = np.stack([(yy - p[0]) ** 2 + (xx - p[1]) ** 2 for p in P]); V = dd.argmin(0); s = np.sort(np.sqrt(dd), 0); racha = np.exp(-((s[1] - s[0]) / 1.6) ** 2) * a
    cy, cx = ys.mean(), xs.mean(); r = []; vel = [(rg.uniform(.7, 1.5), rg.uniform(-60, -18), rg.uniform(-1.4, 1.4)) for _ in range(n)]
    for f in range(7):
        if f == 0: q = o.copy(); q[..., :3] = q[..., :3] * (1 - racha[..., None] * .9) + 255 * racha[..., None] * .9; r.append(q); continue
        t = f / 6.; T = np.zeros((C, C, 4), np.float32)
        for j in range(n):
            m = (V == j) & a
            if m.sum() < 12: continue
            p = o.copy(); p[~m] = 0; p[..., :3] = p[..., :3] * (1 - .55 * racha[..., None]) + 255 * .55 * racha[..., None]; p[..., :3] *= p[..., 3:] / 255; dy, dx = P[j, 0] - cy, P[j, 1] - cx; v, sobe, g = vel[j]; X = dx * v * t * .95; Y = min(dy * .35 * t + sobe * t * 1.5 + 175 * t * t, CHAO + 3 - P[j, 0]); k = 1 - .35 * t
            R = cv2.getRotationMatrix2D((float(P[j, 1]), float(P[j, 0])), g * 95 * t, k); R[:, 2] += (X, Y); w = cv2.warpAffine(p, R, (C, C)); al = w[..., 3:] / 255; T = w + T * (1 - al)
        al = T[..., 3:]; T = np.dstack([np.clip(T[..., :3] / np.maximum(al / 255, .03), 0, 255), al * (1 if f < 4 else (.72, .42, .15)[f - 4])]); r.append(T)
    return r
if __name__ == '__main__':
    import sr; from slime import figs
    ses = sr.sessao('/home/claude/sr/realesr-animevideov3.pth'); an = lambda row, seq, fps: dict(row=row, n=len(seq), seq=seq, fps=fps)
    for n in sys.argv[1:] or MON:
        arq, e, par, fx, bate, pe = MON[n]; FRIO = n in ('saltadora', 'tecela'); v = D_ + arq; ce = A.centros(v); print(n, [[round(x) for x in c] for c in ce], flush=True); R = figs(D_ + n + '.jpg', 1, 5)[0]; ref = []
        for k in range(5): ref.append((*A.media(R[k]), *A.media(quadro(v, 2, k, ce[k], e, ses, None))))
        Q = lambda qs, p=False: [[quadro(v, nitido(v, q, k, ce[k]), k, ce[k], e, ses, ref, p) for q in qs] for k in range(5)]
        idl = Q(par); A.grava('assets/mon/cr_%s_r0.png' % n, idl); and_ = []
        for k in range(5): s, L = ciclo(v, k, ce[k], fx); and_.append([quadro(v, round(s + L * j / 12), k, ce[k], e, ses, ref) for j in range(12)])
        A.grava('assets/mon/cr_%s_r1.png' % n, and_); A.grava('assets/mon/cr_%s_r2.png' % n, Q(bate, pe)); A.grava('assets/mon/cr_%s_r3.png' % n, [quebra(idl[k][0], 11 + k) for k in range(5)])
        D = json.load(open('data/mon_sheets.json')); D['cr_' + n] = dict(cell=C, esp=True, ground=CHAO - 4, cx=C // 2, anims=dict(Idle=an(0, [0, 1, 2, 1], 5), Walk=an(1, list(range(12)), 9), Run=an(1, list(range(12)), 15), Attack=an(2, list(range(9)), 10), Hurt=an(0, [0, 1], 10), Death=an(3, list(range(7)), 12)))
        json.dump(D, open('data/mon_sheets.json', 'w'), separators=(',', ':')); print(n, 'pronto', flush=True); gc.collect()
