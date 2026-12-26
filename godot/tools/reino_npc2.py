# Donos dos comércios (atrás do balcão): mesmas ferramentas de reino_npc.py, com um laço por ofício. As poses vêm de reino_npc_molde2.py.
# Gera assets/reino/npc_<nome>.webp e data/reino_lojistas.json. Uso: reino_npc2.py [nome ...]
import sys, json, os
sys.path.insert(0, 'tools')
_s = open('tools/reino_npc.py').read(); exec(_s[:_s.index("if __name__=='__main__':")])
_a = sys.argv; sys.argv = ['x', '/tmp']; import importlib.util as _u; _p = _u.spec_from_file_location('m2', 'tools/reino_npc_molde2.py'); _m = _u.module_from_spec(_p); _p.loader.exec_module(_m); sys.argv = _a
Q.update(_m.Q); POSES.update(_m.POSES)
for n, q in _m.Q.items(): U = q['H'] / 2; RAIO[n] = (q['br'] * U * 1.62, max(q['br'] * U * 1.32, .046 * U))
MAO = dict(pena=(.16, .03), frasco=(.17, -.05), tubo=(.115, .0), joia=(.085, .03), lupa=(.115, .05), agulha=(.10, .05), pano=(.10, -.03), carimbo=(.105, .0), moeda=(.075, -.01), caneca=(.12, 0), espada=(.0, 0))
def item(n, p, s): return p.get('fe' if s < 0 else 'fd')
def zitem(n, p, s, g=0):
    t = item(n, p, s)
    if not t or MAO[t[0]][0] == 0: return np.zeros((H, W), np.float32)
    U = Q[n]['H'] / 2; Z = junta(n, p, s)[2]; r, d = MAO[t[0]]; c = Z + np.float32([0, -d * U]); return np.clip((r * U + g - np.hypot(xx - c[0], yy - c[1])) / 3 + .5, 0, 1)
def zmassa(n, p, g=0):
    for t in p.get('mesa', []):
        if t[0] == 'massa':
            U = Q[n]['H'] / 2; a = junta(n, p, -1)[2]; b = junta(n, p, 1)[2]; c = (a + b) / 2; return np.clip((g - np.maximum(np.abs(xx - c[0]) - (t[3] + .035) * U, np.maximum(c[1] - .07 * U - yy, yy - c[1] - .13 * U))) / 3 + .5, 0, 1)
    return np.zeros((H, W), np.float32)
def zbra(n, p, s, g):                              # braço s: do ombro para fora, antebraço inteiro e o que ele segura
    A = junta(n, p, s)[0]; return np.max([zona(n, p, s, g, False) * np.clip((s * (xx - A[0]) + 20) / 6, 0, 1), zona(n, p, s, g, False, 1), zitem(n, p, s, g)], 0)
BASE = 3
# mãos do Fausto medidas na arte (o Gemini subiu mais que o molde)
for k, d, a in ((3, (.088, .458), -2.4), (4, (.263, .663), .1), (5, (.337, .744), -.15), (6, (.151, .535), .5)): POSES['fausto'][k] = {**POSES['fausto'][k], 'd': d, 'fd': ('agulha', a)}
_cel = cel
def cel(n):                                          # tira pontinhos soltos; o tinteiro da Dália fica só no corpo
    C = _cel(n); o = []
    for k, c in enumerate(C):
        q, L, st, _ = cv2.connectedComponentsWithStats((c[..., 3] > 40).astype(np.uint8)); ok = np.isin(L, [i for i in range(1, q) if st[i, 4] > 260]).astype(np.uint8); c = c * cv2.dilate(ok, np.ones((3, 3)))[..., None]
        if n == 'dalia' and k in (4, 6, 7): x = {4: 353, 6: 324, 7: 346}[k]; c[334:378, {4: 337, 6: 305, 7: 333}[k]:x + 19] = 0
        if n == 'fausto' and k in (4, 5, 6):          # a linha da arte sai: a do jogo é desenhada por cima
            z = np.zeros((H, W), np.uint8); cv2.line(z, (243, 319), {4: (338, 226), 5: (372, 196), 6: (300, 284)}[k], 255, 8); k == 6 and cv2.line(z, (256, 322), (300, 300), 255, 8); u = np.clip(c, 0, 255).astype(np.uint8); c = np.dstack([cv2.inpaint(u[..., :3].copy(), z, 5, cv2.INPAINT_TELEA), cv2.inpaint(u[..., 3].copy(), z, 5, cv2.INPAINT_TELEA)]).astype(np.float32); c[..., 3] = np.where(z > 0, np.where(c[..., 3] > 128, 255, 0), c[..., 3]); c = lim(c)
        o.append(c)
    return o
def difere(a, b, r=5):                               # diferença que aceita o desenho ter andado alguns px
    a8 = np.clip(a, 0, 255).astype(np.uint8); o = np.full((H, W), 255, np.uint8)
    for i in range(-r, r + 1, 2):
        for j in range(-r, r + 1, 2): o = np.minimum(o, cv2.absdiff(a8, np.clip(np.roll(b, (i, j), (0, 1)), 0, 255).astype(np.uint8)).max(2))
    return o.astype(np.float32)
def tapa(c):                                         # furinhos fechados entre o braço e o corpo
    q, L, st, _ = cv2.connectedComponentsWithStats((c[..., 3] < 200).astype(np.uint8), connectivity=4); z = np.isin(L, [i for i in range(1, q) if st[i, 4] < 260]).astype(np.uint8)
    if not z.any(): return c
    z = cv2.dilate(z, np.ones((3, 3))); u = np.clip(c, 0, 255).astype(np.uint8); m = z[..., None] > 0; return np.where(m, np.dstack([cv2.inpaint(u[..., :3].copy(), z, 4, cv2.INPAINT_TELEA), np.full((H, W), 255, np.uint8)]).astype(np.float32), c)
def soltos(c, m): q, L, st, _ = cv2.connectedComponentsWithStats((c[..., 3] > 40).astype(np.uint8)); return c * cv2.dilate(np.isin(L, [i for i in range(1, q) if st[i, 4] > m]).astype(np.uint8), np.ones((3, 3)))[..., None]
def lamina(CO, C, P):                                # espada da Brena inteira: metade de uma pose, metade de outra
    Z = junta('brena', P[BASE], -1)[2]; X = (xx - Z[0]) * math.sin(1.18) - (yy - Z[1]) * math.cos(1.18); Y = (xx - Z[0]) * math.cos(1.18) + (yy - Z[1]) * math.sin(1.18); b = np.clip((15 - np.abs(Y)) / 2, 0, 1)[..., None]; v = np.clip((X - 128) / 3, 0, 1)[..., None]
    return CO * (1 - b * (X > 30)[..., None]) + b * (X > 30)[..., None] * (corpo_vai('brena', C[6], P[6], P[BASE]) * (1 - v) + C[3] * v)
# ---- braços recortados à mão (reino_npc_recortes.py): corpo inteiro por trás, braço limpo por cima, juntas que só giram
from reino_npc_recortes import R, FER, ANT, COR
def poli(L, fof=0.):
    z = np.zeros((H * 4, W * 4), np.uint8)
    for P in L: cv2.fillPoly(z, [np.int32(np.round(np.float32(P) * 4))], 255, cv2.LINE_AA)
    z = cv2.resize(z, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255; return cv2.GaussianBlur(z, (0, 0), fof) if fof else z
def cresce(m, r): k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * abs(r) + 1,) * 2); return cv2.dilate(m, k) if r > 0 else cv2.erode(m, k)
def pinta(q, z, r=4, claro=False):                                # tapa z com o que há em volta (cor e transparência)
    u = np.clip(q, 0, 255).astype(np.uint8); z = (z > .02).astype(np.uint8); c = np.clip(np.where(q[..., 3:] > 4, q[..., :3] * 255 / np.maximum(q[..., 3:], 1), 0), 0, 255).astype(np.uint8)
    lum = c.max(2); op = (u[..., 3] > 200) & (z == 0); escuro = (cv2.dilate(((lum < .62 * np.median(lum[op])) & op).astype(np.uint8), np.ones((3, 3))) if claro and op.any() else np.zeros((H, W), np.uint8))
    fora = ((u[..., 3] < 200) & (z == 0)).astype(np.uint8); al = cv2.dilate(((u[..., 3] >= 200) & (z == 0)).astype(np.uint8), np.ones((3, 3))); c = cv2.inpaint(c, ((cv2.dilate(z, np.ones((3, 3))) | fora | escuro) * cv2.dilate(z, np.ones((61, 61)))).astype(np.uint8), r, cv2.INPAINT_TELEA).astype(np.float32); return np.where(z[..., None] > 0, np.dstack([c, np.full((H, W), 255, np.float32)]), q)
def corpo(n, C):                                     # o corpo sem os braços que se mexem
    r = R[n]; P = POSES[n]; B = r['base']; o = C[B].copy(); buraco = cresce(poli((sum(r['braco'].get(B, {}).values(), []) + ([r['massa'][B]] if 'massa' in r else [])) + r.get('buraco', [])), 4); buraco = (buraco > .01).astype(np.float32); falta = buraco.copy(); o = o * (1 - buraco[..., None])
    for L in r.get('apaga', []): o = o * (1 - poli([L])[..., None])
    for k in r['tapa']:
        if k not in r['braco'] and n != 'zaira': continue
        L = sum(r['braco'][k].values(), []) if k in r['braco'] else [[(120, 160), (320, 160), (380, 260), (330, 350), (100, 350)]]
        z = (cresce(poli(L + ([r['massa'][k]] if 'massa' in r else []) + ([r['moeda'][k]] if k in r.get('moeda', {}) else [])), 4) > .01).astype(np.float32); w = falta * (1 - z); o += corpo_vai(n, C[k], P[k], P[B]) * w[..., None]; falta -= w
    t = poli([r['tronco']]); d = np.zeros((H, W), np.float32)
    for s, (x, y, ra, k) in r['ombro'].items():       # bola do ombro, sempre debaixo da manga
        m = np.clip((ra - np.hypot(xx - x, yy - y)) / 2 + .5, 0, 1) * falta; o += corpo_vai(n, C[k], P[k], P[B]) * m[..., None]; falta -= m
    fe = cv2.morphologyEx((o[..., 3] > 200).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((11, 11))) * (falta > .3) * (np.max([corpo_vai(n, C[k], P[k], P[B])[..., 3] for k in [B, *r['tapa']]], 0) > 200); t = np.maximum(t, fe)
    t = t * (np.max([corpo_vai(n, C[k], P[k], P[B])[..., 3] for k in [B, *r['tapa']]], 0) > 160)      # nunca fora do desenho
    v = falta * t; o = pinta(o * (1 - v[..., None]), v); o = o * (1 - (falta * (1 - t) > .5)[..., None])
    for k, L in r.get('cola', []): m = poli([L])[..., None]; o = o * (1 - m) + corpo_vai(n, C[k], P[k], P[B]) * m
    if n == 'aurelio':                               # lateral do colete refeita: sobrava a sombra do punho; e a ponta no ombro
        m = poli([[(291, 303), (330, 303), (330, 349), (291, 349)]]); o = o * (1 - m[..., None]); m = poli([[(280, 255), (292, 255), (292, 272), (280, 267)]]); o = o * (1 - m[..., None])
        m = poli([[(279, 324), (292, 324), (292, 348), (279, 348)]], 1.); o = o * (1 - m[..., None]) + np.float32([44, 28, 104, 255]) * m[..., None] * (xx < 293)[..., None]
        z = np.zeros((H * 4, W * 4), np.uint8); cv2.polylines(z, [np.int32(np.float32([(288.5, 296), (290.5, 310), (291.5, 330), (292, 352)]) * 4)], False, 255, 9, cv2.LINE_AA); z = cv2.resize(z, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255; o = sobre(np.float32([32, 14, 30, 255]) * z, o)
    if n == 'dalia': L = [(x, y + 26) for x, y in r['cola'][0][1]]; m = poli([r['cola'][0][1]])[..., None]; tin = o * m; o = sobre(np.roll(tin, 26, 0), o * (1 - m))      # o tinteiro fica em cima do balcão
    if 'lamina' in r: k, L = r['lamina']; m = poli([L])[..., None] * np.clip(C[k][..., 3:] / 255, 0, 1) * np.clip((xx - 247) / 3, 0, 1)[..., None]; o = o * (1 - m) + C[k] * m
    ab_ = cv2.morphologyEx((o[..., 3] > 128).astype(np.uint8), cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11))); per = cresce(buraco, 9) * (1 - poli([r['tronco']])) * (yy < 300); o = o * (1 - per * (1 - cresce(ab_.astype(np.float32), 1)))[..., None]      # farpas no ombro
    return soltos(lim(o), 120)
def limpa_borda(n, q, L):                            # o recorte e, na beirada, só o que é traço do desenho
    m = poli(L, .6); lum = q[..., :3].max(2); perto = cresce(poli(L), 2); traco = np.clip((95 - lum) / 30, 0, 1) * np.clip(q[..., 3] / 255, 0, 1); m = np.maximum(m, perto * traco); return m
def bracos(n, C, k, CO):
    global CELS; CELS = C; r = R[n]; o = {}
    for s, L in r['braco'][k].items():
        q = C[k].copy()
        if 'lamina' in r:                            # a manga por baixo da espada
            z = cresce(poli([r['lamina'][1]]), 2) * poli([L[1]]) * (1 - cresce(poli([L[0]]), 1)); q = pinta(q * (1 - z[..., None]), z * (xx < (318 if k == 5 else 311) + (yy - 238) * .8))
            q = q * (1 - (cresce(poli([r['lamina'][1]]), 3) * (1 - poli([L[0]])) * (xx >= 326))[..., None]) if 0 else q
        if n == 'fausto' and k == 4: z = np.zeros((H, W), np.uint8); cv2.polylines(z, [np.int32([(341, 228), (335, 250), (338, 275), (345, 294)])], False, 255, 7); q = pinta(q, (z > 0) * (q[..., 3] > 200) * (yy > 240))
        m = limpa_borda(n, q, L); m = m * (soltos(q * m[..., None], 60)[..., 3] > 0); o['p%d' % s] = pecas(n, k, s, q, m)
    if 'massa' in r:
        z = poli([r['massa'][k]], .6); br = cresce(poli(sum(r['braco'][k].values(), [])), 1) * z; q = pinta(C[k] * (1 - br[..., None]), br); o['m'] = lim(q * np.maximum(z, 0)[..., None])
    if k in r.get('moeda', {}): o['c'] = lim(C[k] * limpa_borda(n, C[k], [r['moeda'][k]])[..., None])
    return o
def J4(n, k, s):
    k = R[n].get('de', {}).get(k, {}).get(s, k); A, E, Z, T = R[n]['J'][k][s]; A, E, Z = map(np.float32, (A, E, Z)); T = np.float32(T) if T else Z + (Z - E) / np.hypot(*(Z - E)) * 22; return A, E, Z, T
def gira(a, b, t):                                   # cada osso gira e muda de tamanho aos poucos: nada estica nem encolhe
    o = [a[0] * (1 - t) + b[0] * t]
    for i in range(3):
        v, w = a[i + 1] - a[i], b[i + 1] - b[i]; x, y = math.atan2(v[1], v[0]), math.atan2(w[1], w[0]); d = (y - x + math.pi) % (2 * math.pi) - math.pi; L = np.hypot(*v) * (1 - t) + np.hypot(*w) * t; o.append(o[-1] + np.float32([math.cos(x + d * t), math.sin(x + d * t)]) * L)
    return o
def pares(j): return [(j[0], j[1]), (j[1], j[2]), (j[2], j[3])]
def pecas(n, k, s, q, m):                            # braço, antebraço e mão, cada um inteiro, com encaixe redondo nas juntas
    A, E, Z, T = J4(n, k, s); ra, rf = RAIO[n][0] * .62, RAIO[n][1] * .62; f = (Z - E) / np.hypot(*(Z - E)); W_ = Z - f * min(15, .35 * np.hypot(*(Z - E))); d1, d2 = dseg(A, E), dseg(E, W_); d3 = np.minimum(np.hypot(xx - Z[0], yy - Z[1]), dseg(Z, T) + 3)
    fer = poli([R[n]['braco'][k][s][FER[n, k, s]]]) if (n, k, s) in FER else np.zeros((H, W), np.float32); u = (xx - W_[0]) * f[0] + (yy - W_[1]) * f[1]
    mao = np.maximum(fer, ((d3 < d2) & (d3 < d1 + 14) & (u > -2)).astype(np.float32)); P_ = cresce(poli([ANT[n, k, s]]), 2 if n == 'zaira' else 1) if (n, k, s) in ANT else None
    if P_ is not None: mao = np.maximum(fer, (P_ > .5) * (u > -2)); ant = (P_ > .5).astype(np.float32) * (1 - (mao > .5))
    else: ant = ((d2 < rf) | (d2 < d1)).astype(np.float32) * (1 - (mao > .5))
    bra = 1 - np.maximum(mao, ant); al = cresce((q[..., 3] > 200).astype(np.float32), 0)
    dE = np.clip((min(ra, rf) + 3 - np.hypot(xx - E[0], yy - E[1])) / 2 + .5, 0, 1); dW = np.clip((rf - np.hypot(xx - W_[0], yy - W_[1])) / 2 + .5, 0, 1); g = lambda z: cv2.GaussianBlur(z.astype(np.float32), (0, 0), .7)
    cob = cresce(1 - bra, 2) * m; bra = 1 - cresce(1 - bra, 2); sob = cob * (d1 < ra + 2) * al; q0 = q * (1 - cob[..., None]); op = (q0[..., 3] > 220) & (m > .5) & (d1 < ra + 6); lum = q0[..., :3].max(2); cl = op & (lum >= np.percentile(lum[op], 62)) if op.sum() > 40 else op      # a manga por baixo da mão: a cor da própria manga, com o contorno
    cor = np.median(q0[cl][:, :3], 0) if cl.any() else np.float32([90, 90, 90]); cor = np.median(CELS[COR[n, k, s][0]][COR[n, k, s][2] - 4:COR[n, k, s][2] + 5, COR[n, k, s][1] - 4:COR[n, k, s][1] + 5, :3].reshape(-1, 3), 0) if (n, k, s) in COR else cor; tot = np.maximum(bra * m, sob * (m > .5)) > .5; bei = tot.astype(np.float32) - cresce(tot.astype(np.float32), -2); z_ = (sob * (m > .5))[..., None]; fl = np.dstack([np.broadcast_to(cor, (H, W, 3)) * (1 - .78 * cv2.GaussianBlur(bei, (0, 0), .7))[..., None], np.full((H, W), 255, np.float32)]); qb = q0 * (1 - z_) + fl.astype(np.float32) * z_; mb = np.maximum(bra * m, sob * (m > .5)); mb = np.maximum(mb, dE * m)
    ma = np.maximum(ant, np.maximum(dE * ((d2 < rf + 6) if P_ is None else cresce(P_, 5) > .5), dW * (1 - (fer > .5)))) * m; mf = np.maximum(fer * m, np.maximum(mao, dW * (u > -8) * ((P_ if P_ is not None else 1))) * m)
    mb = mb * cresce(cv2.morphologyEx((mb > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5))).astype(np.float32), 2)
    return [(soltos(lim(qb * mb[..., None]), 200), 0), (lim(q * ma[..., None]), 1), (lim(q * mf[..., None]), 2)], W_
def move(cam, p0, p1, q0, q1, est=True):             # leva o osso p0-p1 para q0-q1: gira, e só o comprimento muda
    a, b = p1 - p0, q1 - q0; la, lb = np.hypot(*a), np.hypot(*b); a, b = a / la, b / lb; e = la / lb if est else 1.; X = (xx - q0[0]) * b[0] + (yy - q0[1]) * b[1]; Y = -(xx - q0[0]) * b[1] + (yy - q0[1]) * b[0]; X = X * e; return lim(rem(cam, p0[0] + X * a[0] - Y * a[1], p0[1] + X * a[1] + Y * a[0]))
def veste(n, k, s, BR, j):                           # as três peças no esqueleto j; devolve [braço, antebraço, mão]
    P3, W_ = BR['p%d' % s]; A, E, Z, T = J4(n, k, s); f = (j[2] - j[1]) / np.hypot(*(j[2] - j[1])); w = j[2] - f * np.hypot(*(Z - W_)); return [move(P3[0][0], A, E, j[0], j[1]), move(P3[1][0], E, W_, j[1], w), move(P3[2][0], Z, T, j[2], j[3], False)]
def laco(n):
    r = R[n]; K = r['laco']; C = cel(n); P = POSES[n]; CO = corpo(n, C); B = r['base']; BR = {k: bracos(n, C, k, CO) for k in r['braco']}; lados = list(r['ombro']); F = []; U = Q[n]['H'] / 2; de = r.get('de', {})
    for f in range(K[-1][0]):
        i = max(j for j in range(len(K) - 1) if K[j][0] <= f); (fa, a), (fb, b) = K[i], K[i + 1]; t = (f - fa) / (fb - fa); t = t if n == 'magno' else t * t * (3 - 2 * t); fase = f / K[-1][0] * 6.2832; c = a if t < .5 else b
        p = {x: P[a].get(x, 0) * (1 - t) + P[b].get(x, 0) * t for x in ('inc', 'ab')}; q = corpo_vai(n, CO, P[B], p); JJ = {}
        for s in lados:
            j = gira(J4(n, a, s), J4(n, b, s), t); w = {'dalia': (1.3, 1.5, 7 if a in (3, 4) and b == 4 else 0), 'zaira': (1.6, 1.0, 3), 'serena': (.9, 1.2, 2), 'fausto': (.7, .7, 3), 'magno': (0, 0, 1), 'aurelio': (.6, .6, 2)}.get(n, (.5, .6, 2)); D = np.float32([math.sin(fase * w[2]) * w[0], (1 - math.cos(fase * w[2])) * .5 * w[1]]); JJ[s] = [j[0], j[1] + D * .4, j[2] + D, j[3] + D]
        if 'pilha' in r and f < r['pilha'][2]: k, L, _ = r['pilha']; m = poli([L], 1.)[..., None]; q = q * (1 - m) + corpo_vai(n, C[k], P[k], p) * m
        if 'massa' in r:
            cx = (JJ[-1][2] + JJ[1][2]) / 2; ja, jb = [J4(n, c, v)[2] for v in (-1, 1)]; c0 = (ja + jb) / 2; ex = 1 + ((JJ[1][2][0] - JJ[-1][2][0]) / (jb[0] - ja[0]) - 1) * .7; q = sobre(lim(rem(BR[c]['m'], c0[0] + (xx - cx[0]) / ex, yy - cx[1] + c0[1])), q)
        if n == 'zaira':                               # o fio roxo cai do tubo para dentro do frasco
            u = (1. if a == b == 5 and f > 2 else 0.) * min(1, (f - 2) / 3) * min(1, (22 - f) / 2)
            if u > 0:
                T_, G = JJ[1][3] + np.float32([-1, 3]), JJ[-1][3] + np.float32([0, 4]); pt = [T_ * (1 - v) + G * v + np.float32([-3 * math.sin(v * 3.14) + .8 * math.sin(v * 9 - f * 1.3), 0]) for v in np.linspace(0, 1, 14)]
                for lg, co in ((5.2, (70, 25, 60)), (3.4, (190, 70, 130)), (1.3, (235, 160, 205))): z = np.zeros((H * 4, W * 4), np.uint8); cv2.polylines(z, [np.int32(np.float32(pt) * 4)], False, 255, int(lg * 4 * (.4 + .6 * u)), cv2.LINE_AA); z = cv2.resize(z, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255; q = sobre(np.float32([*co, 255]) * z, q)
        for s in lados:
            k = de.get(c, {}).get(s, c); X = veste(n, k, s, BR[k], JJ[s])
            if 'c' in BR[k] and f < r['pilha'][2]: j0 = J4(n, k, s); q = sobre(move(BR[k]['c'], j0[2], j0[3], JJ[s][2], JJ[s][3], False), q)
            q = sobre(X[0], q)
            if 'lamina' in r: m = poli([r['lamina'][1]], .5) * np.clip((xx - 247) / 3, 0, 1); m = m * np.clip(CO[..., 3] / 255, 0, 1); q = q * (1 - m[..., None]) + CO * m[..., None]
            q = sobre(X[2], sobre(X[1], q))
            if 'linha' in r:
                b0 = JJ[s][2] + (JJ[s][3] - JJ[s][2]) * .10; a0 = np.float32([240, 319]); mei = (a0 + b0) / 2 + np.float32([0, max(0, 70 - np.hypot(*(b0 - a0))) * .35]); pt = [((1 - v) ** 2 * a0 + 2 * v * (1 - v) * mei + v * v * b0) * 4 for v in np.linspace(0, 1, 18)]
                for lg, co in ((8, (40, 70, 95)), (4, (120, 200, 235))): z = np.zeros((H * 4, W * 4), np.uint8); cv2.polylines(z, [np.int32(pt)], False, 255, lg, cv2.LINE_AA); z = cv2.resize(z, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255; q = sobre(np.float32([*co, 255]) * z, q)
        F.append(tapa(lim(q)))
    return F, C, CO, BR
CARA = [(160, 118), (320, 118), (320, 250), (284, 250), (272, 252), (266, 246), (258, 250.5), (248, 254), (240, 255), (231, 254), (222, 250), (214, 245), (208, 248), (160, 250)]      # a cabeça da pose de frente, pelo contorno do queixo
def conversa(n, C, CO, BR):                          # o Aurélio atendendo: o rosto de frente, a boca fala e a mão explica (24 quadros, a 12 por segundo)
    dy = 16; m = poli([CARA], .5)[..., None]; head = C[0] * m; base = CO * (1 - np.clip(poli([[(x, y + dy - (3 if y > 240 else 0)) for x, y in CARA]], .5), 0, 1)[..., None]); J = J4(n, 7, 1); F = []
    fala = [0, .5, 1, .6, .15, .8, 1, .4, .1, .7, .9, .3, 0, 0, .6, 1, .5, .2, .9, .7, .2, .5, .2, 0]
    for f in range(24):
        w = f / 24 * 6.2832; ab = fala[f]; g = .5 - .5 * math.cos(w); q = base.copy(); h = head.copy()
        # queixo desce, bigode sobe um nada
        k = np.clip((yy - 231) / 8, 0, 1) * np.clip((254 - yy) / 3, 0, 1) * np.clip((30 - np.abs(xx - 240)) / 10, 0, 1) * ab * 1.6; h = rem(h, xx, yy - k); b = np.clip(1 - ((xx - 240) / 27) ** 2, 0, 1) * np.clip(1 - np.abs(yy - 227) / 11, 0, 1) * ab * 1.1; h = rem(h, xx, yy + b)
        if ab > .12:
            z = np.zeros((H * 8, W * 8), np.uint8); z2 = z.copy(); ey = 238.6 + ab * 1.6; cv2.ellipse(z, (int(240 * 8), int(ey * 8)), (int((6.6 + ab) * 8), int((1.2 + 3.6 * ab) * 8)), 0, 0, 360, 255, -1, cv2.LINE_AA); cv2.ellipse(z2, (int(240 * 8), int((ey + 2.2 * ab) * 8)), (int(4.2 * 8), int(1.5 * ab * 8)), 0, 0, 360, 255, -1, cv2.LINE_AA)
            for y_, co in ((z, (34, 22, 62)), (z2, (96, 96, 196))): a = cv2.resize(y_, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32)[..., None] / 255; h = sobre(np.float32([*co, 255]) * a, h)
        an = math.sin(w * 2) * .022 + math.sin(w) * .012; sy = dy + 1.1 * math.sin(w * 2 + .6); X, Y = xx - 240, yy - sy - 252; h = lim(rem(h, 240 + X * math.cos(an) + Y * math.sin(an), 252 - X * math.sin(an) + Y * math.cos(an)))
        A, E, Z, T = J; E2 = E + np.float32([7 * g, -7 * g]); v = Z - E; a = .42 * g + .10 * math.sin(w * 3) * g; Z2 = E2 + np.float32([v[0] * math.cos(a) - v[1] * math.sin(a), v[0] * math.sin(a) + v[1] * math.cos(a)]); u = T - Z; a2 = a + .30 * g + .16 * math.sin(w * 3 - .7) * g; T2 = Z2 + np.float32([u[0] * math.cos(a2) - u[1] * math.sin(a2), u[0] * math.sin(a2) + u[1] * math.cos(a2)])
        for x in veste(n, 7, 1, BR[7], (A, E2, Z2, T2)): q = sobre(x, q)
        F.append(tapa(lim(sobre(h, q))))
    return F
def folha2(n, F, C, e=.605, A=None):
    if A is None: A = acena(n); A = [A[i] for i in (0, 1, 3, 4)] + A[5:]
    T = F; X = [lim(T[0] * (1 - u) + C[0] * u) for u in (.25, .5, .75)]; U = Q[n]['H'] / 2; lin = 505 - .25 * U; G = T + [C[0], C[1]] + A + X
    G = [cv2.resize(f * np.clip(lin + 8 - yy, 0, 1)[..., None], None, fx=e, fy=e, interpolation=cv2.INTER_AREA) for f in G]; G = [lim(g) for g in G]
    u = np.max([g[..., 3] for g in G], 0) > 6; y, x = np.where(u); x0, x1, y0, y1 = int(x.min()) - 2, int(x.max()) + 3, max(0, int(y.min()) - 2), int(y.max()) + 3; w, h = (x1 - x0 + 1) // 2 * 2, (y1 - y0 + 1) // 2 * 2; col = min(len(G), 2040 // w); lh = -(-len(G) // col); o = np.zeros((lh * h, col * w, 4), np.float32)
    for i, g in enumerate(G): g = g[y0:y0 + h, x0:x0 + w]; o[i // col * h:i // col * h + g.shape[0], i % col * w:i % col * w + g.shape[1]] = g
    a = o[..., 3:]; v = np.dstack([np.clip(np.where(a > 0, o[..., :3] * 255 / np.maximum(a, 1), 0), 0, 255), a]); v[(a < 3)[..., 0]] = 0; cv2.imwrite(f'assets/reino/npc_{n}.webp', v.round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95]); print(n, len(G), w, h, o.shape)
    return dict(w=w, h=h, col=col, px=round(240 * e - x0, 2), py=round(505 * e - y0, 2), trab=len(T), sobe=4, acena=len(A) - 4, passa=3, linha=round((505 - lin) * e / 2, 1))
if __name__ == '__main__':
    J = json.load(open('data/reino_lojistas.json')) if os.path.exists('data/reino_lojistas.json') else {}; V = []
    for n in _a[1:] or list(R):
        F, C, CO, BR = laco(n); J[n] = folha2(n, F, C, A=conversa(n, C, CO, BR) if n == 'aurelio' else None); J[n].update(fala_de=40, fala_n=24) if n == 'aurelio' else None; os.makedirs('/tmp/npc2', exist_ok=True); K = [k for k, _ in R[n]['laco']]; L = sorted({(K[i] + K[i + 1]) // 2 for i in range(len(K) - 1)} | set(K[:-1])); L = [L[i] for i in np.linspace(0, len(L) - 1, 9).round().astype(int)]
        folha([CO] + [F[i] for i in L], 10, f'/tmp/npc2/{n}.jpg', .62)
    json.dump(J, open('data/reino_lojistas.json', 'w'))
