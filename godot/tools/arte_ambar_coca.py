"""Luvas de Âmbar com o Jin coçando a cabeça (parado, 8 direções): uma luva só por direção, desenhada num quadro-chave com a mão
marcada, que acompanha o braço (ECC). Assim os dedos não alternam entre pedra e pele. Os quadros da mão subindo e descendo são
refeitos um a um pelas caixas de T. Rodar depois de arte_ambar.py (que regrava tudo)."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A, ambar_pinta as P_, arte_ambar as AA
R = A.R; EL = A.EL; dil = lambda m, k: cv2.dilate(np.uint8(m), EL(k)) > 0
# direção: (quadro-chave, bracelete, couro, dedos, polegar, dorso à vista)
K = {0: (45, [(175,66),(187,64),(192,75),(199,84),(200,92),(196,94),(190,85),(178,84),(173,86),(172,72)], [(163,50),(165,46),(176,45),(182,51),(184,57),(189,65),(175,68),(170,70),(163,64)], [(157,44),(166,43),(176,43),(176,46),(165,48),(162,51),(158,49)], [(158,54),(163,55),(163,62),(160,62)], True),
 1: (45, [(155,56),(165,52),(170,55),(178,62),(186,70),(182,75),(172,80),(164,80),(162,74),(157,68),(154,62)], [(144,50),(148,42),(155,38),(161,39),(164,47),(164,53),(156,56),(154,62),(147,63),(146,56),(145,52)], [(134,45),(136,40),(142,37),(148,36),(153,35),(156,37),(150,41),(145,46),(140,47)], [(138,54),(141,55),(146,60),(144,62),(139,58)], True),
 2: (45, [(104,51),(106,45),(110,46),(120,48),(126,50),(125,56),(122,62),(121,71),(116,74),(106,72),(100,69),(98,62),(103,57)], [(109,31),(112,29),(124,31),(130,36),(130,45),(128,48),(121,49),(110,46),(104,46),(105,41),(109,38)], [(111,29),(112,25),(117,23),(125,24),(131,28),(136,34),(136,41),(131,41),(129,36),(124,32),(118,30)], [(104,38),(104,34),(107,31),(109,32),(109,37),(106,40)], True),
 3: (48, [(83,53),(88,48),(94,55),(102,58),(99,66),(96,72),(92,78),(85,76),(77,72),(71,66),(71,62),(78,57)], [(89,42),(92,33),(97,32),(106,32),(108,40),(109,47),(107,52),(101,56),(94,56),(90,51)], [(99,30),(103,27),(108,28),(116,31),(117,38),(119,46),(114,48),(108,45),(106,37),(104,33)], None, False),
 4: (47, [(82,62),(84,56),(88,60),(92,65),(99,66),(97,73),(95,80),(95,90),(83,89),(74,84),(71,80),(72,74),(79,69)], [(88,53),(90,45),(95,41),(99,46),(103,51),(104,55),(101,61),(98,65),(91,64)], [(95,42),(97,38),(100,36),(106,37),(111,41),(112,46),(113,51),(110,53),(104,52),(98,47)], None, False),
 5: (45, [(159,61),(164,56),(173,51),(177,53),(180,63),(184,68),(187,74),(186,81),(180,85),(165,85),(163,78),(162,70),(160,66)], [(152,42),(156,38),(163,35),(168,34),(171,41),(173,50),(165,56),(160,58),(154,52)], [(144,47),(146,40),(149,36),(156,32),(161,29),(165,30),(167,34),(160,36),(154,41),(152,46),(147,49)], None, False),
 6: (45, [(89,51),(95,51),(94,57),(92,61),(93,65),(98,63),(105,64),(106,70),(102,73),(94,72),(86,69),(84,63),(86,57)], [(97,28),(100,22),(103,23),(101,29)], [(100,27),(103,23),(107,20),(112,18),(118,16),(124,18),(127,22),(124,25),(118,27),(112,30),(105,28)], None, False),
 7: (50, [(90,58),(93,53),(101,52),(109,58),(109,64),(105,69),(104,77),(98,78),(84,72),(83,68),(85,62)], [(98,43),(100,38),(104,37),(112,38),(117,42),(117,50),(119,54),(110,58),(103,54),(99,50)], [(101,37),(104,33),(109,30),(115,30),(122,31),(125,34),(120,38),(115,40),(110,37)], [(118,52),(119,47),(124,44),(124,49),(121,53)], True)}
# mão de baixo: quadro em que ela está bem pintada
BAIXO = {0: 45, 1: 45, 2: 57, 3: 50, 4: 50, 5: 60, 6: 45, 7: 50}
# subida e descida: caixas (s = mão, m = bracelete) de cada braço
T = {(0,27): [[('s',163,130,182,146),('m',163,114,184,134)]], (0,28): [[('m',172,112,188,138)]], (0,29): [[('s',163,97,184,120),('m',166,104,190,134)]], (0,30): [[('s',163,90,186,114),('m',170,100,190,132)]], (0,80): [[('s',163,92,186,116),('m',170,102,190,134)]], (0,81): [[('m',174,108,190,140)]],
 (1,27): [[('s',182,82,208,112),('m',160,92,196,130)]], (1,28): [[('s',174,64,206,96),('m',168,82,200,124)]], (1,29): [[('s',164,50,197,80),('m',170,70,198,106)]], (1,30): [[('s',158,43,190,68),('m',168,60,192,98)]], (1,75): [[('s',160,45,195,72),('m',170,64,196,106)]], (1,76): [[('s',161,50,198,76),('m',172,68,198,108)]],
 (2,28): [[('s',132,126,165,160),('m',112,118,146,152)]], (2,34): [[('s',124,42,164,68),('m',122,62,150,98)]], (2,35): [[('s',121,38,158,62),('m',121,56,147,92)]], (2,36): [[('s',117,31,148,53),('m',116,48,140,86)]], (2,80): [[('s',120,47,146,74),('m',107,68,138,104)]], (2,81): [[('s',128,60,155,92),('m',110,78,142,112)]],
 (3,33): [[('s',80,130,112,168),('m',62,114,98,150)]], (3,36): [[('s',84,74,113,112),('m',58,76,98,122)]], (3,79): [[('s',72,46,100,84),('m',58,74,92,118)]], (0,34): [[('s',163,50,196,82),('m',176,74,202,110)]], (0,76): [[('s',156,48,194,82),('m',174,74,202,112)]], (0,77): [[('s',158,58,196,92),('m',176,84,202,120)]],
 (5,27): [[('s',144,130,172,163),('m',158,104,190,142)]], (5,28): [[('s',140,118,166,150),('m',156,116,190,143),('m',170,102,190,143)]], (5,29): [[('s',138,118,166,150),('m',156,118,190,146),('m',170,104,190,146)]], (5,31): [[('s',140,80,172,112),('m',164,92,193,132)]], (5,36): [[('s',155,41,190,74),('m',167,66,196,106)]], (5,75): [[('s',149,36,188,68),('m',165,55,197,100)]], (5,76): [[('s',149,41,186,76),('m',165,68,196,107)]], (4,36): [[('s',74,68,99,100),('m',66,92,96,128)]], (4,37): [[('s',74,64,101,94),('m',68,84,98,126)]], (4,38): [[('s',76,55,99,86),('m',66,76,96,116)]], (4,39): [[('s',78,41,103,72),('m',64,62,96,104)]],
 (5,30): [[('s',138,108,164,131),('m',160,102,187,132)]], (5,32): [[('s',140,75,168,106),('m',161,94,191,127)]], (5,34): [[('s',158,47,192,82),('m',170,72,192,114)]], (5,35): [[('s',157,45,190,80),('m',166,72,190,113)]], (5,77): [[('s',154,47,191,84),('m',167,74,193,112)]],
 (6,26): [[('s',93,140,110,174)]], (6,27): [[('s',87,139,109,171)], [('s',112,140,138,170),('m',126,123,154,152)]], (6,28): [[('s',77,132,104,164)], [('s',104,135,124,164),('m',116,121,148,149)]], (6,29): [[('s',67,124,97,154)], [('s',97,125,120,155),('m',112,117,146,145)]], (6,30): [[('s',60,112,88,142),('m',80,110,99,134)], [('s',97,122,119,153),('m',109,115,143,145)]],
 (6,31): [[('s',55,96,84,126),('m',79,98,105,132)], [('s',96,125,120,157),('m',111,115,145,148)]], (6,32): [[('s',54,76,84,110),('m',72,84,102,125)], [('s',100,128,124,162),('m',115,121,148,152)]], (6,33): [[('s',55,58,88,98),('m',62,76,101,119)], [('s',105,130,132,166),('m',122,119,153,153)]], (6,34): [[('s',59,42,90,80),('m',62,68,99,106)], [('s',112,134,138,167),('m',122,121,152,157)]],
 (6,36): [[('s',76,8,104,50),('m',78,44,100,84)]], (6,37): [[('s',84,8,116,30),('m',78,40,106,82)]], (6,38): [[('s',84,8,118,30),('m',78,40,106,82)]], (6,75): [[('s',84,8,112,46),('m',78,38,101,84)]], (6,81): [[('s',56,104,84,137),('m',80,106,109,138)]], (6,82): [[('s',61,118,92,156),('m',82,118,108,154)]], (6,83): [[('s',76,130,106,168)]], (6,84): [[('s',92,146,108,180)]]}
def cz(q): a = q[..., 3:] / 255.; return cv2.cvtColor(np.uint8(q[..., :3] * a + 90 * (1 - a)), cv2.COLOR_RGB2GRAY).astype(np.float32)
def classes(q):
    hs = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV).astype(int); h, s, v = hs[..., 0], hs[..., 1], hs[..., 2]; r, g, b = [q[..., i].astype(int) for i in range(3)]; a = q[..., 3] > 110; azul = a & (b > r + 12)
    return a, a & ~azul & (s < 62) & (v > 58), a & (r > 178) & (g > 100) & (r - b > 34) & (s < 142), a & ~azul & (v < 124) & (s < 118), azul
def poli(H, W, *ps):
    m = np.zeros((H, W), np.uint8)
    for p in ps:
        if p: cv2.fillPoly(m, [np.int32(p)], 1)
    return m > 0
def pinta(q, metal, mao, costas, esp=True, G=1.):
    M = metal | mao; M = cv2.morphologyEx(np.uint8(M), cv2.MORPH_CLOSE, EL(3)) > 0; mao = mao & ~metal; ym, xm = np.nonzero(metal); yh, xh = np.nonzero(mao)
    if len(xm) > 40 and len(xh) > 20: c = np.float32([xm.mean(), ym.mean()]); u = np.float32([xh.mean(), yh.mean()]) - c; u /= max(float(np.hypot(*u)), 1); so = False
    elif len(xh) > 20: c = np.float32([xh.mean(), yh.mean()]); u = np.float32([0, 1]); so = True
    else: c = np.float32([xm.mean(), ym.mean()]); u = np.float32([0, 1]); so = False
    return P_.luva(q, M, c, u, G, 0, mao, costas, so, esp and len(xm) > 330)
def segue(q0, m0, q, W0, movimento=cv2.MOTION_EUCLIDEAN):
    """transformação do quadro q para o quadro-chave q0, medida só no braço"""
    g0, g = cv2.GaussianBlur(cz(q0), (0, 0), 1), cv2.GaussianBlur(cz(q), (0, 0), 1); melhor = (-1, W0)
    for W1 in (W0, np.float32([[1, 0, 0], [0, 1, 0]])):
        try: cc, w = cv2.findTransformECC(g0, g, W1.copy(), movimento, (3, 80, 1e-5), np.uint8(m0), 1)      # leva q0 -> q
        except cv2.error: continue
        z = cv2.warpAffine(g, w, (256, 256), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP); a, b = z[m0], g0[m0]; n = float(np.corrcoef(a, b)[0, 1]) - .004 * max(float(np.hypot(*(w[:, :2] @ np.float32([m0.nonzero()[1].mean(), m0.nonzero()[0].mean()]) + w[:, 2] - np.float32([m0.nonzero()[1].mean(), m0.nonzero()[0].mean()])))) - 25, 0)
        if n > melhor[0]: melhor = (n, w)
    return melhor
def le_atlas():
    S = np.array(Image.open(R + "assets/jin/ambar_luvas.webp")).astype(np.float32); S[..., :3] *= S[..., 3:] / 255; return S, json.load(open(R + "data/ambar.json"))
def camada(S, D, n, t, c=256):
    z = np.zeros((c, c, 4), np.float32); e = D["luvas"][n].get(str(t))
    if e: x, y, w, h, ox, oy = e[:6]; z[oy:oy + h, ox:ox + w] = S[y:y + h, x:x + w]
    return z
def tira(z, onde):
    """apaga as peças da camada que tocam a região"""
    for c in A.comps(z[..., 3] > 60, 1):
        if (c["m"] & onde).sum() > .12 * c["a"] or (c["m"] & onde).sum() > 60: z = z * (~dil(c["m"], 9))[..., None]
    return z
sobre = lambda a, b: a + b * (1 - a[..., 3:] / 255)
def direcao(d, S, D):
    n = f"idle_{d}"; f, c, co, _ = A.folhas()[n]; le = A.le(f, c, co); kt, pb, pc, pf, pp, dorso = K[d]; q0 = le(kt); a, aco, pele, couro, azul = classes(q0); H = W = 256
    metal = poli(H, W, pb) & a & ~azul & ~pele; mao = poli(H, W, pc, pf, pp) & a & ~metal; g0 = pinta(q0, metal, mao, dorso, d != 0); m0 = metal | mao; zona = dil(m0, 5)
    k2 = BAIXO[d]; q2 = le(k2); L = camada(S, D, n, k2); baixo = np.zeros((H, W), bool)
    for x in A.comps(L[..., 3] > 60, 60):
        if x["c"][1] > 118: baixo |= x["m"]
    b0 = L * dil(baixo, 5)[..., None]; z2 = dil(baixo, 7); out = {}; info = []; I = np.float32([[1, 0, 0], [0, 1, 0]]); Wp = {}; ordem = list(range(kt, 86)) + list(range(kt - 1, 25, -1)); W1 = I; W2 = I
    for t in ordem:
        if t == kt - 1: W1, W2 = Wp.get(kt, (I, I))
        q = le(t); cc, w = segue(q0, zona, q, W1); cb, wb = segue(q2, z2, q, W2) if baixo.any() else (0, I)
        if cc > .80: W1 = w
        if cb > .85: W2 = wb
        Wp[t] = (W1, W2); z = camada(S, D, n, t); at, acot, pelet, courot, azt = classes(q); fr = []
        if d == 6 and (t < 35 or t > 80): pelet = pelet | (at & (q[..., 0] > 135) & (q[..., 1] > 74) & (q[..., 0].astype(int) - q[..., 2] > 30))
        if (d, t) in T and cc < .93:
            for braco in T[d, t]:
                me, ma = np.zeros((H, W), bool), np.zeros((H, W), bool)
                for k, x0, y0, x1, y1 in braco:
                    B = np.zeros((H, W), bool); B[y0:y1, x0:x1] = True
                    if k == 's': ma |= B & (pelet | courot)
                    else: me |= B & acot
                ma = ma & ~me; tot = cv2.morphologyEx(np.uint8(me | ma), cv2.MORPH_OPEN, EL(3)); cs = [x for x in A.comps(cv2.morphologyEx(tot, cv2.MORPH_CLOSE, EL(5)), 25)]
                if not cs: continue
                g = max(cs, key=lambda x: x["a"]); mm = np.zeros((H, W), bool)
                for x in cs:
                    if x is g or (x["a"] > 50 and (dil(x["m"], 9) & g["m"]).any()) or (d == 6 and t in (36, 37, 38, 75)): mm |= x["m"]
                fr.append((pinta(q, me & mm, ma & mm, dorso), dil(mm, 7)))
            tipo = "T"
        elif cc > (.87 if d != 6 else .76): fr = [(np.clip(cv2.warpAffine(g0, w, (W, H), flags=cv2.INTER_CUBIC), 0, 255), dil(cv2.warpAffine(np.uint8(m0), w, (W, H)) > 0, 7))]; tipo = "ok"
        else: tipo = "--"
        for g, onde in fr: z = tira(z, onde)
        if tipo == "ok" or (tipo == "T" and d != 6) or (tipo == "--" and d != 2):
            if cb > .90 and baixo.any(): z = tira(z, dil(cv2.warpAffine(np.uint8(baixo), wb, (W, H)) > 0, 5)); z = sobre(z, np.clip(cv2.warpAffine(b0, wb, (W, H), flags=cv2.INTER_CUBIC), 0, 255))
        if d == 2:                                                                             # a outra mão, atrás do corpo: só os dedos, sem bracelete piscando
            if 32 <= t <= 81: z[118:151, 132:166] = 0
            p2 = pelet & (z[..., 3] < 90); p2[:150] = False; p2[180:] = False; p2[:, :134] = False; p2[:, 168:] = False; p2 = dil(p2, 3) & at if p2.sum() > 8 else p2
            for x in A.comps(cv2.morphologyEx(np.uint8(p2), cv2.MORPH_CLOSE, EL(5)), 14): fr.append((pinta(q, np.zeros((H, W), bool), x["m"] & at, False), x["m"]))
        for g, _ in fr: z = sobre(g, z)
        if fr or cb > .90: out[t] = z
        info.append((t, tipo, round(cc, 2), round(cb, 2)))
    print(n, 'mantidos', [t for t, k, *_ in sorted(info) if k == '--']); return out
def grava(nov):
    S, D = le_atlas(); H0, L = S.shape[:2]; usados = {}; pe = []; x = y = alt = 0
    for (n, t), z in sorted(nov.items()):
        a = z[..., 3] > 6; ys, xs = np.nonzero(a); x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1; p = z[y0:y1, x0:x1]; h, w = p.shape[:2]
        pe.append((n, t, p, int(x0), int(y0)))
    # refaz o atlas: os recortes ainda usados e os novos
    itens = {}; J = {}
    for n, f in D["luvas"].items():
        for t, e in f.items():
            if (n, int(t)) in nov: continue
            k = tuple(e[:4]); itens.setdefault(k, S[e[1]:e[1] + e[3], e[0]:e[0] + e[2]]); J[n, t] = (k, e[4], e[5])
    for i, (n, t, p, ox, oy) in enumerate(pe): itens["n", i] = p; J[n, str(t)] = (("n", i), ox, oy)
    pos = {}
    for k in sorted(itens, key=lambda k: -itens[k].shape[0]):
        h, w = itens[k].shape[:2]
        if x + w + 2 > L: x = 0; y += alt + 2; alt = 0
        pos[k] = (x, y, w, h); x += w + 2; alt = max(alt, h)
    Z = np.zeros((y + alt, L, 4), np.float32)
    for k, (x, y, w, h) in pos.items(): Z[y:y + h, x:x + w] = itens[k]
    a = Z[..., 3:] / 255; Z[..., :3] = np.where(a > .01, Z[..., :3] / np.maximum(a, .01), 0); Image.fromarray(np.uint8(np.clip(Z, 0, 255))).save(R + "assets/jin/ambar_luvas.webp", lossless=True); novo = {}
    for n, f in D["luvas"].items(): novo[n] = {t: [*pos[J[n, t][0]], J[n, t][1], J[n, t][2]] for t in sorted({*f, *[str(b) for a_, b in nov if a_ == n]}, key=int)}
    D["luvas"] = novo; json.dump(D, open(R + "data/ambar.json", "w"), separators=(",", ":")); AA.pontos(); print(Z.shape, len(itens))
# golpe das garras de frente e magia: (bracelete, mão) de cada braço; a peça toda é refeita
E = {("r1_garras", 6): [([(194,194),(212,191),(219,193),(219,212),(200,207),(192,202)], [(219,193),(236,194),(250,197),(262,202),(266,210),(262,219),(250,218),(240,216),(219,211)]), (None, [(254,222),(262,212),(272,207),(274,216),(288,224),(285,240),(276,250),(262,250),(256,242),(250,232)])],
 ("r1_garras", 7): [([(228,220),(250,221),(249,232),(232,230)], None), ([(220,193),(233,191),(248,195),(247,216),(230,215),(218,210)], [(248,195),(262,189),(276,187),(288,193),(292,202),(290,206),(284,209),(274,214),(262,219),(248,216)])],
 ("r1_garras", 9): [([(207,200),(232,199),(232,222),(216,220),(206,214)], [(232,200),(250,203),(272,206),(274,216),(274,225),(283,228),(280,238),(270,246),(258,249),(248,245),(246,236),(236,228),(231,222)])],
 ("r1_garras", 10): [([(196,201),(219,200),(219,222),(205,222),(194,214)], [(219,202),(240,206),(256,212),(252,222),(256,232),(248,246),(236,248),(230,244),(222,226),(219,222)]), (None, [(250,212),(262,209),(268,214),(266,222),(280,226),(282,236),(276,246),(262,252),(252,249),(256,234),(252,222)])]}
E["r1_garras", 8] = E["r1_garras", 7]
_m5 = [(254,216),(262,208),(272,207),(276,216),(288,224),(286,240),(276,250),(262,250),(252,240)]
E["r1_garras", 4] = [(None, _m5)]; E["r1_garras", 5] = [([(238,214),(252,208),(255,222),(250,236),(240,232)], _m5), ([(184,190),(196,187),(212,193),(212,208),(196,204)], [(212,194),(228,190),(244,194),(252,200),(252,208),(246,212),(244,218),(230,216),(214,214)])]
def extras(S, D):
    o = {}; F = A.folhas()
    for (n, t), br in E.items():
        f, c, co, _ = F[n]; q = A.le(f, c, co)(t); H = W = c; z = camada(S, D, n, t, c) if t == 4 else np.zeros((H, W, 4), np.float32); a = (q[..., 3] > 110) & ~((q[..., 0] > 236) & (q[..., 1] > 206) & (q[..., 2] < 215) & (np.mgrid[0:H, 0:W][1] < 226) & (t == 5))
        for pb, pm in br: me = poli(H, W, pb) & a; z = sobre(pinta(q, me, poli(H, W, pm) & a & ~me, False, True, 1.15), z)
        o[n, t] = z
    z = camada(S, D, "cast_walk", 13); z[143:, :149] = 0; o["cast_walk", 13] = z
    f, c, co, _ = F["cast_idle"]; q = A.le(f, c, co)(30); z = camada(S, D, "cast_idle", 30); o["cast_idle", 30] = sobre(pinta(q, np.zeros((c, c), bool), poli(c, c, [(167,57),(168,48),(177,43),(185,48),(187,58),(176,61)]) & (q[..., 3] > 110), False), z); return o
if __name__ == "__main__":
    S, D = le_atlas(); nov = {}
    for d in range(8):
        for t, z in direcao(d, S, D).items(): nov[f"idle_{d}", t] = z
    nov.update(extras(S, D)); grava(nov)
