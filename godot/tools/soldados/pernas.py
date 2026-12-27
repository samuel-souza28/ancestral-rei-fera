"""NÃO USADO no jogo (27/12): o Samuel preferiu pedir a caminhada em vídeo. Fica como reserva.
Caminhada de lado e nas diagonais. O pacote desenha sempre a mesma perna na frente nessas seis direções; aqui o corpo de um quadro limpo fica inteiro e as pernas (canela e bota recortadas) andam alternadas, com joelho e pé no chão.
Rodar por último, depois de limpa_pano.py. Entrada: atlas da caminhada (6 quadros); saída: o mesmo atlas com 6 quadros em S e N e 10 nas outras (data/reino_soldados_anim.json: anda.ini, anda.nd, anda.ciclo)."""
import cv2, json, numpy as np, sys, os
O = sys.argv[1] if len(sys.argv) > 1 else '/tmp/mz/anda0'; J = json.load(open(O + '/j.json')); A = cv2.imread(O + '/a.webp', -1); M = cv2.imread(O + '/m.png', -1); G = cv2.resize(M, (A.shape[1], A.shape[0]), interpolation=cv2.INTER_LINEAR); Q = J['anda']['q']; NQ = 10; W, H, OX, OY = 340, 340, 170, 312
def quadro(d, k): x, y, w, h = map(int, Q[d * 6 + k][:4]); return A[y:y + h, x:x + w].astype(np.float32), G[y:y + h, x:x + w].astype(np.float32), Q[d * 6 + k]
def rec(sh, pol, s=4):
    m = np.zeros((sh[0] * s, sh[1] * s), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(pol) * s)], 255); return cv2.resize(m, (sh[1], sh[0]), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
PER = {6: (6, 1, (115, 189), (103, 232), [(100, 180), (108, 176), (122, 183), (131, 189), (137, 193), (134, 206), (126, 219), (114, 233), (107, 240), (90, 228), (99, 215), (101, 203), (99, 190)], [(86, 226), (94, 228), (106, 239), (113, 231), (118, 238), (114, 251), (85, 256), (60, 251), (60, 239), (75, 231)]),
       7: (7, 0, (62, 190), (67, 251), [(45, 178), (60, 174), (76, 181), (84, 191), (87, 205), (85, 225), (81, 250), (74, 259), (55, 251), (55, 225), (51, 208), (45, 193)], [(53, 250), (58, 249), (74, 258), (81, 250), (84, 268), (70, 279), (42, 284), (26, 281), (28, 267), (44, 257)]),
       3: (3, 1, (146, 200), (151, 253), [(127, 220), (136, 218), (152, 208), (160, 203), (162, 225), (161, 252), (150, 259), (140, 256), (134, 238)], [(139, 255), (150, 259), (162, 250), (170, 242), (187, 237), (190, 250), (175, 264), (160, 275), (146, 276), (140, 268)])}
# corpo: quadro, meio do quadril, chão, barra da túnica (o que está abaixo é perna), espada que passa por cima da perna, de que perna usa e se vira
COR = {1: (5, 97, 279, [(44, 172), (55, 186), (66, 188), (75, 184), (104, 189), (113, 202), (126, 187), (141, 171)], [(28, 181), (46, 168), (98, 254), (93, 259)], 7, True),
       2: (4, 86, 279, [(9, 199), (31, 206), (63, 217), (72, 212), (75, 190), (77, 186), (117, 190), (119, 184), (127, 187), (134, 176)], [(48, 184), (61, 170), (161, 249), (158, 252)], 6, True),
       3: (4, 82, 277, [(18, 194), (29, 203), (45, 218), (83, 224), (103, 220), (107, 221), (138, 200)], None, 3, False),
       5: (4, 100, 273, [(43, 197), (54, 206), (83, 212), (101, 212), (140, 204), (160, 184)], None, 3, True),
       6: (2, 90, 258, [(40, 179), (49, 190), (74, 186), (83, 178), (98, 199), (114, 215), (125, 199), (131, 180), (136, 184), (155, 169)], None, 6, False),
       7: (4, 84, 282, [(39, 174), (51, 184), (81, 199), (89, 200), (96, 208), (123, 199), (128, 191), (138, 181)], [(12, 162), (28, 154), (58, 233), (54, 236)], 7, False)}
# cantos da área apagada, fora da barra: [à direita..., à esquerda...]
CANTO = {3: ([(138, 228), (260, 228)], [(-20, 206)]), 5: ([(200, 196)], [(43, 216), (-20, 216)]), 6: ([(200, 186)], [(38, 226), (-20, 226)]), 7: ([(140, 186), (160, 198), (181, 207), (220, 207)], [(38, 238), (-20, 238)])}
def pre(a): b = a.copy(); b[..., :3] *= b[..., 3:] / 255; return b
def peca(d):
    n, k, joe, tor, cane, bota = PER[d]; a, g, _ = quadro(n, k); r = []
    for p in (cane, bota): m = rec(a.shape, p); c = a.copy(); c[..., 3] *= m; r.append((pre(c), g))
    return r, joe, tor
def gira(im, piv, em, ang, esc=1., vira=False, lam=1.):          # leva o pivô da peça ao ponto "em" da tela
    s, c = np.sin(ang), np.cos(ang); f = -1 if vira else 1; R = np.array([[c, -s], [s, c]]) @ np.diag([f * lam, esc]); t = np.array(em) - R @ np.array(piv); return cv2.warpAffine(im, np.float32(np.column_stack([R, t])), (W, H), flags=cv2.INTER_CUBIC, borderValue=(0,) * 4)
def sobre(b, f): f = np.clip(f, 0, 255); return f + b * (1 - f[..., 3:] / 255)
def monta(d, t):
    k, hx, chao, barra, espada, dl, vira = COR[d]; a, g, q = quadro(d, k); ox, oy = q[4], q[5]; (cane, bota), joe, tor = peca(dl); lado = d in (2, 6); sx = 1 if d in (1, 2, 3) else -1; frente = d in (1, 7)
    R, E = CANTO.get(d, ([], [])); pol = barra + R + [((R or barra)[-1][0], 400), ((E or barra)[-1 if E else 0][0], 400)] + E[::-1]; m = 1 - rec(a.shape, pol)
    if espada: m = np.maximum(m, rec(a.shape, espada))
    c = a.copy(); c[..., 3] *= m; corpo = pre(c); cx, cy = OX + ox, OY + oy
    Lc = np.hypot(tor[0] - joe[0], tor[1] - joe[1]); Lt = 50; bob = -2.2 * np.cos(4 * np.pi * t) * -1; desce = 2.0 + 1.6 * np.cos(4 * np.pi * (t - .05)); pe = {6: 24, 7: 30, 3: 22}[dl]
    ax, ay = (34, 0) if lado else (25, 10 if frente else -10); tela = np.zeros((H, W, 4), np.float32); pano = np.zeros((H, W, 3), np.float32); restc = np.arctan2(tor[0] - joe[0], tor[1] - joe[1]) * (-1 if vira else 1)
    for perto in (0, 1):
        f = (t + .5 * perto) % 1; lat = (0, 5) if lado else (9, 4); s = 1 if perto else -1; TS = .6
        if f < TS: u = f / TS; pos = 1 - 2 * u; alto = 0; ang = -.20 * max(0, 1 - u / .16) + .50 * max(0, (u - .66) / .34) ** 1.3; alto = 11 * max(0, (u - .66) / .34) ** 1.4
        else: u = (f - TS) / (1 - TS); v = u * u * (3 - 2 * u); pos = -1 + 2 * v; alto = 11 * (1 - u) ** 1.2 + 11 * np.sin(np.pi * u); ang = .50 * (1 - u) ** .8 * np.cos(u * 1.2) - .20 * max(0, (u - .55) / .45)
        base = np.array([cx + hx + s * lat[0], cy + chao - pe + (s - 1) * lat[1] * .5 + (0 if lado else 2)]); tz = base + [sx * ax * pos, ay * pos - alto]; hip = np.array([cx + hx + s * lat[0] * .8, cy + chao - pe - Lc - Lt + 4 + desce + (s - 1) * lat[1] * .5])
        v = tz - hip; L = np.hypot(*v); a1 = Lt; a2 = Lc; Lm = min(L, a1 + a2 - .4); ca = (a1 * a1 + Lm * Lm - a2 * a2) / (2 * a1 * Lm); h2 = np.sqrt(max(0, 1 - ca * ca)) * a1; e = v / L; nrm = np.array([e[1], -e[0]]) * sx; dob = 1 if lado else .55; joelho = hip + e * a1 * ca * L / Lm + nrm * h2 * dob
        w = tz - joelho; angc = np.arctan2(w[0], w[1]); r = -(angc - restc); esc = np.hypot(*w) / Lc; luz = 1. if perto else .74; angb = sx * ang * (1 if lado else .55)
        P = np.zeros((H, W, 4), np.float32); cor = np.array([62, 60, 62, 255], np.float32) * luz; cor[3] = 255; x = np.zeros((H * 2, W * 2), np.uint8)
        dd = (joelho - hip) / max(1, np.hypot(*(joelho - hip))); n = np.array([dd[1], -dd[0]]); cv2.fillPoly(x, [np.int32(np.array([hip + n * 14, joelho + n * 12 + dd * 4, joelho - n * 12 + dd * 4, hip - n * 14]) * 2)], 255, cv2.LINE_AA); P += cv2.resize(x, (W, H), interpolation=cv2.INTER_AREA)[..., None] / 255. * cor
        B = gira(bota[0], tor, tz, angb, 1, vira); C = gira(cane[0], joe, joelho, r, esc, vira)
        for z in (B, C): z = z.copy(); z[..., :3] *= luz; P = sobre(P, z)
        tela = sobre(tela, P)
    b = np.float32([[1, 0, cx], [0, 1, cy + desce * .8 - 1.6]]); cb = cv2.warpAffine(corpo, b, (W, H), flags=cv2.INTER_CUBIC); mg = cv2.warpAffine(g * m[..., None] if g.ndim == 3 else g, b, (W, H)); aco = np.clip(tela[..., 3:] / 255, 0, 1); tela = sobre(tela, cb); kb = np.clip(cb[..., 3:] / 255, 0, 1)
    ms = np.zeros((H, W, 3), np.float32); ms[..., 1:2] = 235 * aco; ms = ms * (1 - kb) + mg[..., :3]
    o = tela.copy(); al = o[..., 3:]; o[..., :3] = np.where(al > 0, o[..., :3] * 255 / np.maximum(al, 1), 0); return np.clip(o, 0, 255).astype(np.uint8), np.clip(ms, 0, 255).astype(np.uint8), (q[6], q[7] + desce * .8 - 1.6)
if __name__ == '__main__':
    from folhas_base import espalha
    L = []; ini = []; nd = []
    for d in range(8):
        ini.append(len(L))
        if d in COR:
            nd.append(NQ)
            for k in range(NQ): a, m, tp = monta(d, k / NQ); ys, xs = np.where(a[..., 3] > 8); x0, x1, y0, y1 = xs.min() - 1, xs.max() + 2, ys.min() - 1, ys.max() + 2; L.append((espalha(a[y0:y1, x0:x1]) if 0 else a[y0:y1, x0:x1], m[y0:y1, x0:x1], x0 - OX, y0 - OY, tp))
        else:
            nd.append(6)
            for k in range(6): a, g, q = quadro(d, k); L.append((a.astype(np.uint8), g.astype(np.uint8), q[4], q[5], (q[6], q[7])))
    LARG = 2040; x = y = h = 0; qs = []; lug = []
    for a, m, ox, oy, tp in L:
        hh, ww = a.shape[:2]; ww += ww % 2; hh += hh % 2
        if x + ww + 4 > LARG: x = 0; y += h + 4; h = 0
        lug.append((x, y)); h = max(h, hh); qs.append([x, y, a.shape[1], a.shape[0], round(float(ox), 1), round(float(oy), 1), None if tp[0] is None else round(float(tp[0]), 1), None if tp[0] is None else round(float(tp[1]), 1)]); x += ww + 4
    T = np.zeros((y + h + 4 + (y + h) % 2, LARG, 4), np.uint8); N = np.zeros((*T.shape[:2], 3), np.uint8)
    for (x, y), (a, m, *_) in zip(lug, L): T[y:y + a.shape[0], x:x + a.shape[1]] = a; N[y:y + a.shape[0], x:x + a.shape[1]] = m[..., :3]
    # borda sem halo: a cor dos vizinhos passa para os pontos transparentes
    k0 = T[..., 3] == 0; cz = cv2.blur(T[..., :3] * (~k0[..., None]).astype(np.uint8), (5, 5)).astype(np.float32); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]; T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3]).clip(0, 255)
    cv2.imwrite('assets/reino/sold_anda.webp', T, [cv2.IMWRITE_WEBP_QUALITY, 100]); cv2.imwrite('assets/reino/sold_anda_m.png', cv2.resize(N, (LARG // (G.shape[1] // M.shape[1]), T.shape[0] // (G.shape[0] // M.shape[0])), interpolation=cv2.INTER_AREA)); print(T.shape)
    e = J['esc'] * .0 + 1; J2 = json.load(open('data/reino_soldados_anim.json')); J2['anda'] = dict(n=6, nd=nd, ini=ini, q=qs); json.dump(J2, open('data/reino_soldados_anim.json', 'w'), separators=(',', ':'))
