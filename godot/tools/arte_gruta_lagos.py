#!/usr/bin/env python3
"""Lagoas afundadas no chão (desenho do Samuel, 29/12): beirada de lajes com a pedra da fachada e, no fundo e nos lados, a paredinha de blocos que desce até a água; na frente ela some.
uso: arte_gruta_lagos.py 1 -> assets/cavernas/a1_lago_K.webp (2 px por unidade) e data/gruta_lagos_1.json (canto e contorno da água)"""
import cv2, json, sys, numpy as np
sys.path.insert(0, 'tools'); import gruta_blocos as GB
RIOS = {}
N = int(sys.argv[1]); D = json.load(open('data/gruta_%d.json' % N)); Q = 4; DESCE, LADO, LAJE = 31., 7., 17.; TR = np.float32([13, 12, 17]); S = []
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def perto(m):
    d, lb = cv2.distanceTransformWithLabels((~m).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); yy, xx = np.where(m); lut = np.zeros(lb.max() + 1, np.int64); lut[lb[m]] = np.arange(len(yy)); j = lut[lb]; return d / Q, xx[j], yy[j]
for K, l in enumerate(D['lagoas']):
    l = np.float32(l).reshape(-1, 2); r = np.random.default_rng(700 + K); x0, y0 = np.floor(l.min(0) - 46); x1, y1 = np.ceil(l.max(0) + 46); w, h = int(x1 - x0), int(y1 - y0); P = (l - [x0, y0]) * Q; hh, ww = h * Q, w * Q
    a = np.zeros((hh, ww), np.uint8); cv2.fillPoly(a, [np.int32(P)], 1); a = a > 0
    Y, X = np.mgrid[0:hh, 0:ww].astype(np.float32); cx = float(P[:, 0].mean()); kk = LADO * Q / (np.ptp(P[:, 0]) / 2); T = np.linspace(0, 1.04, 53); f_ = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.5 * Q); so_ = np.full((hh, ww), 9., np.float32); ant = f_ * 0 + 1
    for k_, t_ in enumerate(T):          # cada ponto da paredinha sobe quase na vertical até a beirada (traços vermelhos do Samuel): as divisões descem retas, puxando um pouco para o meio
        v_ = cv2.remap(f_, (cx + (X - cx) / (1 - t_ * kk)).astype(np.float32), (Y - t_ * DESCE * Q).astype(np.float32), cv2.INTER_LINEAR, borderValue=0); c_ = (so_ > 8) & (v_ < .5); so_[c_] = (t_ - (T[1] * np.clip((.5 - v_) / np.maximum(ant - v_, 1e-3), 0, 1) if k_ else 0))[c_] if k_ else 0; ant = v_
    agua = a & (so_ > 1); agua = (cv2.GaussianBlur(agua.astype(np.float32), (0, 0), 1.5 * Q) > .5) & a
    abre = np.zeros((hh, ww), np.uint8)          # pedaço da beirada aberta que também vira lagoa: a água chega até a pedra cortada
    # comprimento de arco no contorno, levado a todo ponto por perto
    c = max(cv2.findContours(a.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]; u = np.r_[0, np.cumsum(np.hypot(*np.diff(c.astype(float), axis=0).T))] / Q; per = u[-1]; fio = np.zeros((hh, ww), bool); fio[c[:, 1], c[:, 0]] = True; arc = np.zeros((hh, ww), np.float32); arc[c[:, 1], c[:, 0]] = u
    d, ix, iy = perto(fio); U = arc[iy, ix]; da, _, _ = perto(agua); nx, ny = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 5 * Q), None; gy, gx = cv2.Sobel(nx, cv2.CV_32F, 0, 1), cv2.Sobel(nx, cv2.CV_32F, 1, 0); g = np.hypot(gx, gy) + 1e-6; sul = np.clip(-gy / g, -1, 1)[iy, ix]          # 1 na frente, -1 no fundo
    sq = np.clip(so_, 0, 1); ux, uy = cx + (X - cx) / (1 - sq * kk), Y - sq * DESCE * Q; Ub = U[np.clip(uy.round().astype(int), 0, hh - 1), np.clip(ux.round().astype(int), 0, ww - 1)]; U = np.where(a & ~agua, Ub, U)
    cs = [0.]
    while cs[-1] < per - 34: cs.append(cs[-1] + r.uniform(34, 62))
    cs[-1] = per; cs = np.float32(cs); n = len(cs) - 1; i = np.clip(np.searchsorted(cs, U.ravel()).reshape(U.shape) - 1, 0, n - 1); po = U - cs[i]; cp = cs[i + 1] - cs[i]; jd = np.minimum(po, cp - po); v = r.random((n, 4)).astype(np.float32)[i]
    z = cv2.resize(r.normal(size=(h // 5 + 2, w // 5 + 2)).astype(np.float32), (ww, hh), interpolation=cv2.INTER_CUBIC); lado = np.where(r.random(n) < .5, 1, 0)[i]; uu = np.where(lado > 0, po, cp - po) * 2
    tl = lambda q, mus: np.where(q > 1 - mus, np.array(GB.MUSGO)[(v[..., 1] * 97).astype(int) % 2], np.array(GB.LISO)[(v[..., 1] * 997).astype(int) % len(GB.LISO)])
    C = np.zeros((hh, ww, 3), np.float32); A = np.zeros((hh, ww), np.float32)
    # paredinha
    par = a & ~agua; q = sq; t = GB.pega(tl(v[..., 2], .12), uu, q * 92, cp * 2, np.full_like(q, 92), 24., 26.)
    t = t * (.80 - .42 * liso(.15, 1., q))[..., None] * np.float32([.94, 1., 1.05]); t = np.where((jd < 1.0 + .3 * q)[..., None], TR, t); t = np.where((da < 1.6)[..., None], TR * .8, t); t = np.where(((da >= 1.6) & (da < 3.2))[..., None], t * .7 + np.float32([24, 62, 70]) * .6, t); C[par], A[par] = t[par], 1
    # laje da beirada, rente ao chão
    larg = LAJE * (.84 + .32 * v[..., 0]) + .3 * z - np.maximum(0, 6 - jd) * .55; laj = ~a & (d < larg); q = np.clip(d / np.maximum(larg, 1), 0, 1); q = np.where(sul > 0, q, 1 - q); s = GB.pega(tl(v[..., 3], .20), uu, q * 72, cp * 2, np.full_like(q, 72), 24., 16.)
    s = s * (1.0 - .10 * np.maximum(0, sul))[..., None] * np.float32([1.03, .99, .95]) * (.92 + .16 * v[..., 1:2]); s = np.where(((d < 2.2) & (sul < .3))[..., None], s * 1.22 + 6, s); s = np.where((jd < 1.0)[..., None], TR, s); s = np.where((d < .9)[..., None], TR, s); s = np.where((d > larg - 1.5)[..., None], TR, s); C[laj], A[laj] = s[laj], 1
    # na frente a laje mostra só a quina de dentro, em sombra
    fr = a & (d < 4.5 * liso(.25, .7, sul)); C[fr] = np.where((d < 3.2)[..., None], np.float32([44, 43, 54]), TR)[fr]; A[fr] = 1
    # sombras: da laje no chão e da paredinha na água
    so = np.where(~a & ~laj, np.exp(-np.maximum(0, d - larg) / 7.) * .55, 0); dd_ = cv2.distanceTransform(agua.astype(np.uint8), cv2.DIST_L2, 5) / Q; sa = np.where(agua & ~fr, np.exp(-dd_ / 11.) * .66, 0) ; m = A < 1; k = (so + sa) * m; C = np.where((m & (k > 0))[..., None], np.float32([7, 9, 14]), C); A = np.where(m, k, A)
    for iR, R_ in enumerate(D.get('rios', [])):          # onde um riacho entra, a beirada se abre em leque e ele segue até a água de verdade
        q = np.float32(R_['p']).reshape(-1, 2); lr = np.float32(R_['l']); e = RIOS.setdefault(iR, dict(p=q, l=lr, b=[None, None], q=[None, None]))
        for lado_ in (0, 1):
            q, lr = e['p'], e['l']; q, lr = (q[::-1], lr[::-1]) if lado_ == 0 else (q, lr)          # sempre com a boca no fim
            if e['b'][lado_] is not None or cv2.pointPolygonTest(l.reshape(-1, 1, 2), (float(q[-1][0]), float(q[-1][1])), False) < 0: continue
            dr = q[-1] - q[-3]; dr /= np.hypot(*dr) + 1e-6; q = np.concatenate([q, q[-1] + dr * np.arange(6, 170, 6)[:, None]]); lr = np.concatenate([lr, np.full(len(q) - len(lr), lr[-1])])
            c_ = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]; ss = np.arange(0, c_[-1], 1.); ptx, pty = np.interp(ss, c_, q[:, 0]), np.interp(ss, c_, q[:, 1]); ix_, iy_ = np.clip(((ptx - x0) * Q).astype(int), 0, ww - 1), np.clip(((pty - y0) * Q).astype(int), 0, hh - 1); den = agua[iy_, ix_] & (ptx > x0) & (ptx < x1) & (pty > y0) & (pty < y1)
            if not den.any(): continue
            sb = float(ss[np.argmax(den)]); u_ = np.append(np.arange(0, sb + 48, 7.), sb + 48); q = np.stack([np.interp(u_, c_, q[:, 0]), np.interp(u_, c_, q[:, 1])], 1); lr = np.interp(u_, c_, lr) * (1 + .30 * liso(sb - 46, sb + 4, u_) + .22 * liso(sb, sb + 48, u_))
            e['p'], e['l'] = (q[::-1], lr[::-1]) if lado_ == 0 else (q, lr); e['b'][lado_] = 48.; mp_ = a[iy_, ix_] & (ptx > x0) & (ptx < x1) & (pty > y0) & (pty < y1); e['q'][lado_] = 48. + max(0., sb - float(ss[np.argmax(mp_)]))          # b = até a água; q = até a quina onde ela dobra para cair
        R_ = dict(p=e['p'].ravel(), l=e['l'])
        q = np.float32(R_['p']).reshape(-1, 2); lr = np.float32(R_['l']) - 2; t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-6; g = np.stack([-t[:, 1], t[:, 0]], 1); fx_ = np.zeros((hh, ww), np.uint8); cv2.fillPoly(fx_, [np.int32((np.concatenate([q + g * lr[:, None], (q - g * lr[:, None])[::-1]]) - [x0, y0]) * Q)], 255, cv2.LINE_AA)
        for z_ in (0, 1):
            if e['b'][z_] is not None:
                k_ = slice(0, 9) if z_ == 0 else slice(-9, None); qz, lz = q[k_], lr[k_] + 3; gz = g[k_]; cv2.fillPoly(abre, [np.int32((np.concatenate([qz + gz * lz[:, None], (qz - gz * lz[:, None])[::-1]]) - [x0, y0]) * Q)], 1)
        if fx_.any():          # a pedra aberta ganha a quina: traço escuro e um fio de luz
            fo_ = cv2.distanceTransform(255 - fx_, cv2.DIST_L2, 5) / Q; ped = (A > .95) & (fx_ < 128); C = np.where((ped & (fo_ < 4.5))[..., None], C * .62, C); C = np.where((ped & (fo_ < 1.6))[..., None], TR, C); fm_ = fx_.astype(np.float32) / 255; A = A * (1 - np.where(agua, cv2.GaussianBlur(fm_, (0, 0), 5 * Q) * np.clip(1.15 - dd_ / 20, 0, 1), fm_))
    p = np.dstack([C * A[..., None], A]); p = cv2.resize(p, (w * 2, h * 2), interpolation=cv2.INTER_AREA); o = np.dstack([(p[..., :3] / np.maximum(p[..., 3:], 1e-3))[..., ::-1], p[..., 3] * 255]).clip(0, 255).round().astype(np.uint8); cv2.imwrite('assets/cavernas/a%d_lago_%d.webp' % (N, K), o, [cv2.IMWRITE_WEBP_QUALITY, 92])
    e = max(cv2.findContours(cv2.dilate((agua | ((abre > 0) & a)).astype(np.uint8), np.ones((9, 9), np.uint8)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0]; e = e[np.linspace(0, len(e), 96, endpoint=False).astype(int)] / Q + [x0, y0]; S.append(dict(p=[float(x0), float(y0)], agua=np.round(e, 1).ravel().tolist())); print(K, w, h, n, 'blocos')
for e in RIOS.values():          # a água sempre escorre para baixo da tela (sul, sudoeste ou sudeste)
    if e['p'][0][1] > e['p'][-1][1]: e['p'], e['l'], e['b'], e['q'] = e['p'][::-1], e['l'][::-1], e['b'][::-1], e['q'][::-1]
if RIOS: json.dump([dict(q=[-1 if b is None else round(b, 1) for b in e['q']], p=np.round(np.float64(e['p']), 1).ravel().tolist(), l=np.round(np.float64(e['l']), 1).tolist(), b=[-1 if b is None else b for b in e['b']]) for _, e in sorted(RIOS.items())], open('data/gruta_rios_%d.json' % N, 'w'))
json.dump(S, open('data/gruta_lagos_%d.json' % N, 'w'))
