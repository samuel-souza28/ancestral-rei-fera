# Anima os cidadãos a partir das cinco vistas paradas (tools/reino_povo/vistas/<nome>.jpg) com malha e ossos: nada é cortado em peças.
# Cada braço e cada perna é uma camada que se dobra em curva; mão e pé são rígidos. Coordenadas na folha de 1344 x 756.
import sys, os, math, ctypes, subprocess, cv2, numpy as np
VD = 'tools/reino_povo/vistas/'; DIR = ['S', 'SE', 'L', 'NE', 'N']; COLX = [136, 398, 668, 942, 1212]
# juntas: ombro, cotovelo, pulso, ponta da mão / quadril, joelho, tornozelo, ponta do pé.  a = braço da esquerda da imagem, b = da direita (em L: a = o de perto; b não aparece)
J0 = {'S': dict(a=[(76, 312), (52, 392), (38, 448), (36, 488)], b=[(200, 312), (224, 392), (238, 448), (238, 488)], p=[(102, 470), (92, 555), (88, 622), (80, 652)], q=[(172, 470), (184, 555), (190, 622), (196, 652)]),
      'SE': dict(a=[(342, 315), (318, 396), (312, 452), (322, 494)], b=[(460, 312), (480, 392), (492, 448), (492, 482)], p=[(366, 470), (354, 555), (352, 622), (352, 655)], q=[(432, 470), (436, 550), (440, 606), (472, 636)]),
      'L': dict(a=[(640, 315), (622, 396), (626, 452), (634, 494)], b=[], p=[(658, 470), (650, 555), (646, 622), (694, 650)], q=[]),
      'NE': dict(a=[(880, 312), (862, 392), (856, 446), (860, 474)], b=[(985, 312), (1010, 392), (1024, 448), (1030, 486)], p=[(908, 470), (900, 550), (898, 606), (904, 638)], q=[(962, 470), (964, 555), (962, 622), (996, 646)]),
      'N': dict(a=[(1152, 312), (1126, 392), (1112, 448), (1114, 486)], b=[(1266, 312), (1292, 392), (1306, 448), (1306, 486)], p=[(1182, 470), (1170, 555), (1164, 622), (1162, 650)], q=[(1244, 470), (1254, 555), (1258, 622), (1262, 650)])}
def folha(n):
    i = cv2.imread(VD + n + '.jpg'); return cv2.resize(i, (1344, 756), interpolation=cv2.INTER_AREA) if i.shape[1] != 1344 else i
DX = dict(bia=dict(L=12, SE=-2), otaviano=dict(S=8, SE=20, L=8, NE=2, N=0), helena=dict(S=8, SE=20, L=26, NE=4, N=0), aurora=dict(S=8, SE=22, L=16, NE=-2, N=0), cassio=dict(S=14, SE=30, L=22, NE=-4, N=-6), silvano=dict(S=8, SE=22, L=32, NE=-2, N=-6), valdemar=dict(SE=0, L=6), caio=dict(L=4))
# barra: y em que a perna aparece. 1 = a roupa cobre (perna por baixo); 0 = calça (perna nasce do quadril, sem emenda)
BARRA = dict(bia=(578, 1), nico=(470, 0), teo=(500, 1), mila=(480, 0), caio=(470, 0), livia=(566, 1), rosa=(604, 1), damiao=(478, 0), celeste=(607, 1), tomas=(462, 1), marta=(606, 1), bento=(470, 0), kael=(483, 1), nina=(600, 1), valdemar=(588, 1), otaviano=(524, 1), helena=(652, 1), aurora=(653, 1), cassio=(492, 1), silvano=(650, 1))
def juntas(n, d):
    dx = DX.get(n, {}).get(d, 0); return {k: [(x + dx, y) for x, y in v] for k, v in J0[d].items()}
def alfa(i):                                         # magenta -> alfa, sem brilho rosa na beirada
    b, g, r = [i[..., k].astype(np.float32) for k in range(3)]; m = (np.minimum(r, b) - g) / 255; bg = (m > .62).astype(np.uint8); perto = cv2.dilate(bg, np.ones((7, 7))) > 0
    a = np.where(perto, 1 - np.clip((m - .04) / .66, 0, 1), 1.); c = np.stack([b, g, r], 2); c = np.clip((c - (1 - a[..., None]) * np.array([255, 0, 255])) / np.maximum(a[..., None], .1), 0, 255); lim = c[..., 1] + 6
    for k in (0, 2): c[..., k] = np.where(perto & (np.minimum(c[..., 0], c[..., 2]) > lim), np.minimum(c[..., k], lim + (8 if k == 2 else 0)), c[..., k])
    return c, a
def vista(n, d):                                     # recorte de 360 x 640 em volta da figura: cor, alfa e juntas já no recorte
    k = DIR.index(d); i = folha(n)
    if n == 'bia':
        i = cv2.resize(cv2.imread(VD + 'bia_ne.jpg' if d == 'NE' else VD + 'bia.jpg'), None, fx=(560 / 657 if d == 'NE' else 560 / 1264), fy=(560 / 657 if d == 'NE' else 560 / 1264), interpolation=cv2.INTER_AREA); cx = {'S': 330, 'SE': 980, 'L': 1605, 'N': 2247, 'NE': 672}[d] * (560 / 657 if d == 'NE' else 560 / 1264); ty = {'S': 113, 'SE': 118, 'L': 120, 'N': 115, 'NE': 61}[d] * (560 / 657 if d == 'NE' else 560 / 1264) - 105
    else: cx, ty = COLX[k], 0
    x0, y0 = int(round(cx - 180)), int(round(40 + ty)); i = cv2.copyMakeBorder(i, 200, 200, 200, 200, cv2.BORDER_CONSTANT, value=(255, 0, 255))[y0 + 200:y0 + 840, x0 + 200:x0 + 560]; m = ((np.minimum(i[..., 2].astype(int), i[..., 0]) - i[..., 1]) < 130).astype(np.uint8); q, l, st, _ = cv2.connectedComponentsWithStats(m); j = 1 + st[1:, 4].argmax(); fora = (l != j) & (m > 0); i[cv2.dilate(fora.astype(np.uint8), np.ones((5, 5))) > 0] = (255, 0, 255)
    c, a = alfa(i); return c, a, {k_: [(x - COLX[k] + 180., y - 40.) for x, y in v] for k_, v in juntas(n, d).items()}
GR = dict(damiao=26, bento=20)                        # manga estampada: semente mais grossa
LARGA = {'kael', 'aurora', 'silvano', 'valdemar', 'otaviano', 'marta'}                                                              # manga larga
INI = dict(livia=.85, aurora=.95, valdemar=.62, marta=.8, kael=.62)                                                          # onde o braço começa a aparecer (cabelo, xale, capa por cima)
EX = dict(caio=dict(S=[(172, 402), (205, 440), (200, 492)], SE=[(466, 408), (470, 500)], L=[(722, 412), (718, 495)], NE=[(876, 408), (866, 492)], N=[(1168, 405), (1146, 500)]),
          tomas=dict(S=[(198, 412), (205, 468)], SE=[(472, 415), (476, 466)], L=[(727, 420), (727, 465)], NE=[(872, 412), (868, 466)], N=[(1148, 412), (1142, 470)]),
          cassio=dict(S=[(200, 425), (232, 562)], SE=[(480, 425), (484, 432)], L=[(636, 500), (606, 555)], NE=[(866, 480), (835, 562)], N=[(1130, 440), (1108, 568)]),
          mila=dict(S=[(208, 538), (238, 566)], SE=[(322, 505), (275, 535)], L=[(598, 470), (530, 522)], NE=[(905, 445), (815, 502)], N=[(1212, 450), (1262, 545)]),
          kael=dict(S=[(208, 505), (238, 545)], SE=[(325, 495), (280, 525)], L=[(600, 465), (535, 522)], NE=[(905, 445), (830, 505)], N=[(1212, 440), (1295, 535)]))
FUNDO = {('mila', 'S'), ('mila', 'SE'), ('mila', 'L'), ('kael', 'S'), ('kael', 'SE'), ('kael', 'L'), ('caio', 'L'), ('tomas', 'L'), ('cassio', 'L')}      # o extra fica atrás de tudo
def dpoli(P, H, W):                                  # distância até a linha dos ossos
    m = np.ones((H, W), np.uint8); [cv2.line(m, tuple(int(round(v)) for v in p), tuple(int(round(v)) for v in q), 0, 1) for p, q in zip(P, P[1:])]; return cv2.distanceTransform(m, cv2.DIST_L2, 5)
def separa(n, d, c, a, J):                           # rótulos 1 corpo, 2 braço a, 3 braço b, 4 perna p, 5 perna q, 6 extra (rabo, bolsa, bainha), por passeio aleatório a partir dos ossos
    from skimage.segmentation import random_walker
    H, W = a.shape; yb, cobre = BARRA[n]; yb -= 40; dentro = a > .5; M = np.zeros((H, W), np.int32); L = lambda P, r, v: [cv2.line(M, tuple(int(q) for q in p), tuple(int(q) for q in p2), v, r) for p, p2 in zip(P, P[1:])]
    yy = np.mgrid[:H, :W][0]; sil = lambda y: np.where(dentro[int(y)])[0]; lg = n in LARGA; MAO = np.zeros((H, W), int); longe = np.ones((H, W), bool)
    for k in 'ab':
        if J[k]:
            s, e, w, t = J[k]; t2 = (t[0] + (t[0] - w[0]) * .25, t[1] + 12); perto = ~((dpoli([s, e], H, W) > (40 if lg else 37)) & (dpoli([e, w], H, W) > (42 if lg else 32)) & (dpoli([w, t2], H, W) > 34)); longe &= ~perto
            # dentro da faixa do braço, a cor decide: o que tem a cor do corpo ao lado e não a do braço é corpo; o que tem a cor da mão é mão
            lab = cv2.cvtColor(np.clip(cv2.GaussianBlur(c, (0, 0), 1.2) / 255., 0, 1).astype(np.float32), cv2.COLOR_BGR2LAB); anel = (cv2.dilate(perto.astype(np.uint8), np.ones((15, 15))) > 0) & ~perto & dentro & (yy < yb - 6); P_ = [(e[0] + (w[0] - e[0]) * u, e[1] + (w[1] - e[1]) * u) for u in np.linspace(.1, 1, 12)] + [(w[0] + (t[0] - w[0]) * u, w[1] + (t[1] - w[1]) * u) for u in np.linspace(0, .7, 8)]
            AC = np.array([lab[int(y) + dy, int(x) + dx] for x, y in P_ for dx in (-5, 0, 5) for dy in (0,)]); AC = AC[AC[:, 0] > 14]; BC = lab[anel][::23]; BC = BC[BC[:, 0] > 14]; z = np.where(perto & dentro & (yy > e[1] + 4)); V = lab[z]
            if len(AC) and len(BC): dA = np.sqrt(((V[:, None] - AC[None]) ** 2).sum(2)).min(1); dB = np.sqrt(((V[:, None] - BC[None]) ** 2).sum(2)).min(1); cb = (dB < 7) & (dA > 13) & (V[:, 0] > 16); Mc = np.zeros((H, W), np.uint8); Mc[z[0][cb], z[1][cb]] = 1; mao = (dA < 7) & (dB > 15) & (z[0] > w[1] - 6); Mh = np.zeros((H, W), np.uint8); Mh[z[0][mao], z[1][mao]] = 1; MAO[cv2.erode(Mh, np.ones((2, 2))) > 0] = 2 if k == 'a' else 3; Mc = cv2.erode(Mc, np.ones((3, 3))) > 0; M[Mc & (yy < yb - 8)] = 1; M[Mc & (yy > yb + 4)] = (4 if k == 'a' else 5) if not cobre or yb < 460 else 1
    M[longe & (yy < yb - 10) & dentro] = 1
    cx = np.mean([J[k][0][0] for k in 'pq' if J[k]]) + (18 if d == 'L' else 0); M[:215] = 1                                          # cabeça
    y1 = yb - 12; tr = np.array([(cx - 24, 235), (cx + 24, 235), (cx + 26, y1), (cx - 26, y1)] if d != 'L' else [(cx + 16, 250), (cx + 36, 270), (cx + 34, min(y1, 440)), (cx + 14, y1), (cx - 4, y1), (cx + 14, 400)], np.int32); cv2.fillPoly(M, [tr], 1)
    xs = sil(yb - 14); len(xs) and cv2.line(M, (int(xs[0]) + 9, yb - 14), (int(xs[-1]) - 9, yb - 14), 1, 5) if yb > 470 else None
    lp = np.ones((H, W), bool)
    for k, v in (('p', 4), ('q', 5)):
        if J[k]:
            lp &= dpoli(J[k], H, W) > 46; P = [p for p in J[k][1:] if p[1] > yb + 12]; h = J[k][0]; j = J[k][1]
            if not P: P = [J[k][3]]
            yi = yb + 12 if d != 'L' or yb > 470 else max(yb + 12, J['a'][3][1] + 24)
            P = [p for p in P if p[1] > yi] or [J[k][3]]
            x0 = np.interp(yi, [p[1] for p in J[k][:3]], [p[0] for p in J[k][:3]]); L([(x0, yi)] + P, 9, v)
    if d != 'L': M[lp & (yy > yb) & (yy < 575) & dentro] = 1
    if d == 'L':                                     # perna de trás: só para não entrar na da frente
        fx = J['p'][3][0]; cv2.line(M, (int(fx + 20), 588), (int(fx + 28), 594), 5, 7)
        if not cobre or yb < 500: cv2.line(M, (int(J['p'][1][0] + 42), 520), (int(J['p'][2][0] + 44), 570), 5, 5)
    for k, v in (('a', 2), ('b', 3)):
        if J[k]:
            s, e, w, t = J[k]; f = INI.get(n, .35); y_ = np.linspace(s[1] + (e[1] - s[1]) * f, w[1], 9)
            if d == 'L': X_ = np.interp(y_, [s[1], e[1], w[1]], [s[0], e[0], w[0]])
            else:                                    # pela borda de fora da silhueta, que é sempre a do braço
                X_ = np.array([(sil(y)[0] + 13 if s[0] < cx else sil(y)[-1] - 13) if len(sil(y)) else w[0] for y in y_], float); X_ = np.convolve(np.pad(X_, 1, 'edge'), [.25, .5, .25], 'valid')
            L(list(zip(X_, y_)), 9 if d != 'L' else GR.get(n, 11), v); L([(X_[-1], y_[-1]), (w[0] + (t[0] - w[0]) * .75, w[1] + (t[1] - w[1]) * .75)], 9, v)
    M[MAO > 0] = MAO[MAO > 0]
    if n in EX: L([(x - COLX[DIR.index(d)] + 180, y - 40) for x, y in EX[n][d]], 9, 6)
    M[~dentro] = -1; q, l, st, _ = cv2.connectedComponentsWithStats(dentro.astype(np.uint8))
    for z in range(1, q):
        if not (M[l == z] > 0).any(): M[l == z] = 1
    im = cv2.GaussianBlur(c.astype(np.float32), (0, 0), .7) / 255.; ids = np.unique(M[M > 0]); r = random_walker(im, M, beta=900, mode='cg_j', tol=2e-3, channel_axis=-1); r = r.astype(int); o = np.zeros((H, W), int)
    o[r > 0] = np.concatenate([[0], ids])[np.clip(r[r > 0], 0, len(ids))]                                             # o skimage renumera os rótulos em sequência
    q, l, st, _ = cv2.connectedComponentsWithStats((o == 1).astype(np.uint8), connectivity=4)                                       # pedaço de corpo solto da peça principal é dedo ou pé: volta para o membro vizinho
    if q > 2:
        pr = 1 + st[1:, 4].argmax()
        for z in range(1, q):
            if z != pr and st[z, 4] < 2500: b = (cv2.dilate((l == z).astype(np.uint8), np.ones((5, 5))) > 0) & (l != z) & (o > 0); v = np.bincount(o[b], minlength=7); v[0] = 0; o[l == z] = v.argmax() if v.sum() else 1
    for v in (2, 3, 4, 5):                           # e cada membro é uma peça só
        q, l, st, _ = cv2.connectedComponentsWithStats((o == v).astype(np.uint8))
        if q > 2:
            pr = 1 + st[1:, 4].argmax()
            for z in range(1, q):
                if z != pr: b = (cv2.dilate((l == z).astype(np.uint8), np.ones((5, 5))) > 0) & (l != z) & (o > 0); u = np.bincount(o[b], minlength=7); u[0] = 0; o[l == z] = u.argmax() if u.sum() else 1
    return o
# ---- malha
_so = '/tmp/reino_tri.so'
if not os.path.exists(_so): subprocess.check_call(['gcc', '-O3', '-march=native', '-ffast-math', '-shared', '-fPIC', '-o', _so, 'tools/reino_povo/tri.c', '-lm'])
_L = ctypes.CDLL(_so); _f = ctypes.POINTER(ctypes.c_float); pf = lambda a: a.ctypes.data_as(_f)
OW, OH = 440, 680; OX, OY = 40, 25                    # quadro de saída e folga em volta do recorte
PASSO = 8
def grade(H, W): ys, xs = np.mgrid[0:H + PASSO:PASSO, 0:W + PASSO:PASSO]; return np.stack([np.minimum(xs, W - 1), np.minimum(ys, H - 1)], 2).astype(np.float32)
def pinta(tex, G, P, out):
    b = np.zeros((OH, OW, 4), np.float32); P = np.ascontiguousarray((P + (OX, OY)).astype(np.float32)); G = np.ascontiguousarray(G); _L.malha(pf(tex), tex.shape[1], tex.shape[0], pf(G), pf(P), G.shape[1], G.shape[0], pf(b), OW, OH); _L.sobre(pf(b), pf(out), OW * OH)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def camada(c, a, m, tira=None): z = a * m; return np.ascontiguousarray(np.dstack([c / 255. * z[..., None], z]).astype(np.float32))
def pinta_vao(c, falta, bom):                        # completa o que estava escondido com a cor boa mais perto, sem levar o contorno junto
    v = c.max(2); b2 = (cv2.erode(bom.astype(np.uint8), np.ones((7, 7))) > 0) & (v > 60); b2 = b2 if b2.sum() > 50 else bom
    _, id_ = cv2.distanceTransformWithLabels((~b2).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros((id_.max() + 1, 3), np.float32); mp[id_[b2]] = c[b2]; k = cv2.GaussianBlur(np.where(b2[..., None], c, mp[id_]).astype(np.float32), (0, 0), 3); o = c.astype(np.float32).copy(); o[falta] = k[falta]; return o
class Boneco:
    def __init__(s, n):
        s.n = n; s.V = {}
        for d in DIR:
            c, a, J = vista(n, d); H, W = a.shape; r = separa(n, d, c, a, J); yy, xx = np.mgrid[:H, :W]; yb, cobre = BARRA[n]; yb -= 40; dentro = a > .02; r[(r == 0) & dentro] = 0
            if (r == 0).any():                        # beirada transparente segue o rótulo mais perto
                _, id_ = cv2.distanceTransformWithLabels((r == 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros(id_.max() + 1, int); mp[id_[r > 0]] = r[r > 0]; r = np.where(r == 0, mp[id_], r)
            fe = lambda m: np.clip(cv2.GaussianBlur(m.astype(np.float32), (0, 0), .8), 0, 1); C = {}
            # corpo: completa por baixo dos braços e do extra
            corpo = r == 1; bra = np.isin(r, (2, 3, 6)) & (a > .5); sob = np.zeros((H, W), bool)
            for y in range(H):
                x = np.where(corpo[y] & (a[y] > .5))[0]
                if len(x): sob[y, x[0]:x[-1] + 1] = True
            if d == 'L':
                for y in range(int(J['a'][0][1]) - 20, H):
                    x = np.where(corpo[y] & (a[y] > .5))[0]; z = np.where(bra[y] & (r[y] == 2))[0]
                    if len(x) and len(z) and z[0] < x[0]: sob[y, int(z[0] + .30 * (z[-1] - z[0])):x[0] + 1] = True
            ench = cv2.morphologyEx((sob & (bra | corpo)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))) > 0; ench |= (cv2.dilate(corpo.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))) > 0) & np.isin(r, (2, 3)) & (a > .5)
            m = corpo | ench; falta = ench & ~corpo; falta = m & (cv2.dilate(falta.astype(np.uint8), np.ones((7, 7))) > 0); cc = pinta_vao(c, falta, corpo & ~falta)
            fora = cv2.dilate((~(m | (a > .5)) | (~m & bra)).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))) > 0; cc[falta & fora] = cc[falta & fora] * .32; C['corpo'] = camada(cc, np.where(ench & ~corpo, 1, a), fe(m))
            for k, v in (('a', 2), ('b', 3)):
                if J[k]:
                    m = r == v; e = J[k][0]; topo = (yy < J[k][1][1]) & ~m & (cv2.dilate(m.astype(np.uint8), np.ones((9, 9))) > 0)
                    C[k] = camada(c, a, fe(m))
            for k, v in (('p', 4), ('q', 5)):
                if J[k]:
                    m = r == v; h = J[k][0]; mm = m & (a > .5)
                    if not mm.any(): continue
                    if cobre:                          # estica a própria perna para cima, por baixo da roupa
                        cp, ap = c.copy(), (a * m).astype(np.float32); y0 = np.where(mm.sum(1) > 12)[0]; y0 = int(y0[0]) + 7; f = 26; ok = min(f, H - y0 - 30)
                        for y in range(y0 - 1, max(0, y0 - 95), -1): t = (y0 - 1 - y) % (2 * ok); t = t if t < ok else 2 * ok - 1 - t; cp[y] = c[y0 + t]; ap[y] = ap[y0 + t]
                        C[k] = camada(cp, ap, np.ones_like(ap))
                    else:                              # calça: a perna leva junto um pedaço do quadril, que não se mexe, e não aparece emenda
                        mx = (J['p'][0][0] + J['q'][0][0]) / 2 if J['q'] else -1; lado = (xx < mx + 3) if k == 'p' and J['q'] else (xx > mx - 3) if J['q'] else np.ones((H, W), bool); g = m | (corpo & lado & (yy > yb - 40) & (yy < yb + 30)); ex = (r == 6) & lado & (yy > yb) & (cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((61, 41))) > 0); cp = pinta_vao(c, ex, m) if ex.any() else c; C[k] = camada(cp, np.where(ex, 1, a), fe(g | ex))
            if (r == 6).any(): C['ex'] = camada(c, a, fe(r == 6))
            s.V[d] = dict(C=C, J=J, G=grade(H, W), yb=yb, cobre=cobre, cx=np.mean([J[k][2][0] for k in 'pq' if J[k]]), sil=a)
    def quadro(s, d8, fase, modo, forca=1.):         # um quadro: devolve RGBA premultiplicado
        d = DIR[d8 if d8 <= 4 else 8 - d8]; v = s.V[d]; J, G, C = v['J'], v['G'], v['C']; an = DIR.index(d) * math.pi / 4; S, K_ = math.sin(an), math.cos(an); out = np.zeros((OH, OW, 4), np.float32); q = POVO[s.n]; ido = q['a'] == 'v'
        longa = s.n in ('rosa', 'celeste', 'marta', 'nina', 'silvano', 'helena', 'aurora', 'valdemar'); Vv = lambda th: np.array([math.sin(th) * S, math.cos(th) + .36 * math.sin(th) * K_])
        amp, kn, kb, inc = dict(anda=(.40, .06, .85, .025), corre=(.72, .28, 1.35, .13), parado=(0, 0, 0, 0))[modo]; amp *= (.62 if longa else 1) * (.72 if ido else 1); inc *= S
        l1, l2 = 85., 67.; pe = {}; alt = []
        for k, e in (('p', -1), ('q', 1)):
            f = fase + (0 if (e < 0) == (K_ >= -.1) or d == 'L' and e < 0 else math.pi); f = fase + (0 if k == 'p' else math.pi); th = amp * math.sin(f) + (.10 if modo == 'corre' else 0); fl = kn + kb * max(0, math.cos(f + .15)) ** 1.5 * (.75 if longa else 1); fl = fl * (1 - .42 * abs(K_) ** 2) if modo != 'parado' else 0; al = dict(anda=.26, corre=.10, parado=0)[modo] * max(0, math.sin(f + .25)) ** 3 - .52 * fl * (modo != 'parado'); pe[k] = (th, th - fl, al); alt.append(l1 * math.cos(th) + l2 * math.cos(th - fl))
        base = l1 + l2; sobe = base - max(alt); voa = 9 * max(0, abs(math.sin(fase + .35)) - .35) if modo == 'corre' else 0; resp = math.sin(fase) if modo == 'parado' else 0; dy = sobe - voa; gx = 2.6 * math.sin(fase) * K_ * (modo != 'parado')
        hy = 430.; cx = v['cx']
        def corpo(P):                                # corpo: sobe e desce, inclina, a saia balança e a cabeça acompanha com atraso
            x, y = P[..., 0], P[..., 1]; ry = y - hy; X = x + gx - ry * inc * (ry < 0); Y = y + dy + 0.; b = sm(385, 610, y); X = X + b * (5.5 * math.sin(fase - .7) * (modo != 'parado')) * (.55 + .45 * abs(S)) * (1.25 if longa else 1); Y = Y - b * 2.2 * abs(math.sin(fase)) * (modo != 'parado')
            X = X + b * (x - cx) * .035 * abs(math.sin(fase)) * (modo != 'parado'); h = 1 - sm(205, 262, y); X = X + h * (1.6 * math.sin(fase - .9) * K_ + 2.0 * math.sin(2 * fase + .4) * S) * (modo != 'parado'); Y = Y + h * 1.0 * math.sin(2 * fase + .9) * (modo != 'parado')
            if modo == 'parado': Y = Y - 2.0 * resp * (1 - sm(255, 430, y)); X = X + (x - cx) * .010 * resp * sm(230, 300, y) * (1 - sm(380, 440, y))
            return np.stack([X, Y], 2)
        def membro(P, O, D, w0, rig, junta):         # O juntas em repouso, D juntas novas; rig = último osso rígido
            n_ = len(O) - 1; O = np.array(O, float); D = np.array(D, float); T = []; best = None
            for i in range(n_):
                o = O[i + 1] - O[i]; lo = np.hypot(*o); u = o / lo; n1 = np.array([-u[1], u[0]]); w = D[i + 1] - D[i]; ln = max(1e-3, np.hypot(*w)); U = w / ln; N1 = np.array([-U[1], U[0]]); R = P - O[i]; al = R @ u; ac = R @ n1; es = ln / lo if not (rig and i == n_ - 1) else 1; T.append(D[i] + (al * es)[..., None] * U + ac[..., None] * N1); t = np.clip(al, 0 if i else -1e9, lo if i < n_ - 1 else 1e9); T[-1]; dist = np.hypot(al - np.clip(al, 0, lo), ac); best = dist[None] if best is None else np.concatenate([best, dist[None]])
            L = np.concatenate([[0], np.cumsum(np.hypot(*(O[1:] - O[:-1]).T))]); res = corpo(P); w_ = sm(w0[0], w0[1], (P - O[0]) @ ((O[1] - O[0]) / np.hypot(*(O[1] - O[0])))); res = res * (1 - w_[..., None]) + T[0] * w_[..., None]
            for i in range(1, n_):
                b1 = (O[i + 1] - O[i]) / np.hypot(*(O[i + 1] - O[i])); b0 = (O[i] - O[i - 1]) / np.hypot(*(O[i] - O[i - 1])); m = b0 + b1; m /= np.hypot(*m); w_ = sm(-junta[i - 1], junta[i - 1], (P - O[i]) @ m); res = res * (1 - w_[..., None]) + T[i] * w_[..., None]
            return res
        def perna(k, tex, desl=(0, 0), esc=1., src='p'):
            O = J[src]; th, sh, al = pe[k]; h = np.array(O[0], float); H_ = corpo(h[None, None])[0, 0] * [1, 0] + [0, h[1] + dy] + desl; r1 = np.array(O[1]) - O[0]; r2 = np.array(O[2]) - O[1]; r3 = np.array(O[3]) - O[2]
            k1 = H_ + r1 + l1 * (Vv(th) - Vv(0)); t1 = k1 + r2 + l2 * (Vv(sh) - Vv(0)); g = al * S; ca, sa = math.cos(-g), math.sin(-g); r3n = np.array([r3[0] * ca - r3[1] * sa, r3[0] * sa + r3[1] * ca]); D = [H_, k1, t1, t1 + r3n]
            T = tex if esc == 1 else np.ascontiguousarray(tex * np.array([esc * .97, esc * .97, esc, 1], np.float32)); pinta(T, G, membro(G, O, D, (-12, 34) if not v['cobre'] else (-30, 20), True, (20, 11)), out)
        def braco(k, tex, sinal, desl=(0, 0), esc=1., src=None):
            O = J[src or k]; f = fase + (math.pi if sinal > 0 else 0); a_ = dict(anda=.34, corre=.50, parado=0)[modo] * (.72 if ido else 1) * (.8 if longa else 1) * math.sin(f); cot = dict(anda=.20 + .16 * math.sin(f), corre=1.15, parado=.02 * resp)[modo]
            if modo == 'corre': a_ -= .18
            o = np.array(O[0], float); s0 = corpo(o[None, None])[0, 0] + desl; r1 = np.array(O[1]) - O[0]; r2 = np.array(O[2]) - O[1]; r3 = np.array(O[3]) - O[2]; A1, A2 = 84., 57.; e1 = s0 + r1 + A1 * (Vv(a_) - Vv(0)); lado = (1 if O[0][0] < cx else -1) * abs(K_) if d != 'L' else 0
            w1 = e1 + r2 + A2 * (Vv(a_ + cot) - Vv(0)) + (np.array([lado * 16 * max(0, math.sin(a_ + cot)), 0]) if modo == 'corre' else 0); g = math.atan2(*(w1 - e1)[::-1]) - math.atan2(*r2[::-1]); g = g if np.hypot(*(w1 - e1)) > 20 else 0; ca, sa = math.cos(g), math.sin(g); D = [s0, e1, w1, w1 + [r3[0] * ca - r3[1] * sa, r3[0] * sa + r3[1] * ca]]
            T = tex if esc == 1 else np.ascontiguousarray(tex * np.array([esc * .97, esc * .97, esc, 1], np.float32)); pinta(T, G, membro(G, O, D, (2, 46), True, (17, 10)), out)
        extra = lambda: 'ex' in C and pinta(C['ex'], G, corpo(G) + np.stack([3.5 * math.sin(fase - 1.2) * sm(400, 540, G[..., 1]) * (modo != 'parado') + 2 * resp * sm(420, 540, G[..., 1]), 0 * G[..., 1]], 2), out)
        fundo = (s.n, d) in FUNDO
        if fundo: extra()
        if d == 'L':
            braco('b', C['a'], 1, (8, -3), .74, 'a')
            if 'p' in C: perna('q', C['p'], (9, -7), .74); v['cobre'] and perna('p', C['p'])
            pinta(C['corpo'], G, corpo(G), out); 'p' in C and not v['cobre'] and perna('p', C['p']); fundo or extra(); braco('a', C['a'], -(-1))
        else:
            lp = {'S': 'pq', 'N': 'pq', 'SE': 'qp', 'NE': 'pq'}[d]; lp = sorted(lp, key=lambda k: math.sin(fase + (0 if k == 'p' else math.pi)) * K_) if d in 'SN' else lp; tras = {'SE': 'b', 'NE': 'a'}.get(d); sb = lambda k: 1 if k == 'a' else -1
            if tras: braco(tras, C[tras], sb(tras))
            if v['cobre']: [perna(k, C[k], src=k) for k in lp if k in C]
            if d == 'N' and modo == 'corre': [braco(k, C[k], sb(k)) for k in 'ab']
            pinta(C['corpo'], G, corpo(G), out)
            if not v['cobre']: [perna(k, C[k], src=k) for k in lp if k in C]
            if not (d == 'N' and modo == 'corre'): [braco(k, C[k], sb(k)) for k in 'ab' if k != tras]
            fundo or extra()
        return out[:, ::-1] if d8 > 4 else out
sys.path.insert(0, 'tools'); from reino_povo_molde import POVO
if __name__ == '__main__' and sys.argv[1] == 'juntas':
    R = []
    for n in sys.argv[3:]:
        i = cv2.resize(folha(n), None, fx=1.4, fy=1.4, interpolation=3)
        for d in DIR:
            for k, c in zip('abpq', ((0, 255, 255), (0, 255, 255), (255, 255, 0), (255, 255, 0))):
                P = J0[d][k]
                if P: cv2.polylines(i, [(np.array(P) * 1.4).astype(np.int32)], False, c, 2, cv2.LINE_AA); [cv2.circle(i, (int(x * 1.4), int(y * 1.4)), 5, (0, 0, 255), -1) for x, y in P]
        cv2.putText(i, n, (10, 140), 0, .8, (255, 255, 255), 2); R.append(i[120:945])
    k = len(R); h = [np.hstack(R[j:j + 2]) if len(R[j:j + 2]) == 2 else np.hstack([R[j], R[j] * 0]) for j in range(0, k, 2)]; o = np.vstack(h); cv2.imwrite(sys.argv[2], cv2.resize(o, None, fx=.52, fy=.52, interpolation=cv2.INTER_AREA))

if __name__ == '__main__' and sys.argv[1] == 'rotulos':
    R = []; CO = np.array([(0, 0, 0), (200, 200, 200), (60, 60, 255), (60, 200, 255), (255, 120, 40), (60, 220, 60), (230, 60, 230)], np.float32)
    for n in sys.argv[3:]:
        l = []
        for d in DIR: c, a, J = vista(n, d); r = separa(n, d, c, a, J); o = c * .45 + CO[r] * .55; o[a < .3] = (40, 40, 40); l.append(o[60:, 30:330])
        l = np.hstack(l).clip(0, 255).astype(np.uint8).copy(); cv2.putText(l, n, (6, 22), 0, .8, (255, 255, 255), 2); R.append(l)
    h = [np.hstack(R[j:j + 2]) if len(R[j:j + 2]) == 2 else np.hstack([R[j], R[j] * 0]) for j in range(0, len(R), 2)]; cv2.imwrite(sys.argv[2], cv2.resize(np.vstack(h), None, fx=.62, fy=.62, interpolation=cv2.INTER_AREA))

def sobre_cor(q, cor=(189, 214, 204)): return np.clip(q[..., :3] * 255 + np.array(cor) * (1 - q[..., 3:]), 0, 255).astype(np.uint8)
if __name__ == '__main__' and sys.argv[1] == 'tira':  # folha de conferência: 5 direções x 8 fases
    b = Boneco(sys.argv[3]); m = sys.argv[4]; cv2.imwrite(sys.argv[2], np.vstack([np.hstack([sobre_cor(b.quadro(d, 6.2832 * k / 8, m))[50:, 40:400] for k in range(8)]) for d in [int(x) for x in sys.argv[5]]]))
