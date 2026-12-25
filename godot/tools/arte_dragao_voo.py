"""O dragão voando de frente, articulado: uma asa (tools/dragao/sobe_a.jpg, pose 4) presa a ossos e dobrada nas 6 poses das folhas do Gemini
(decolagem e asas subindo). Sai em assets/dragao/ar.png (corpo + asa, ampliados sem perder o traço) e data/dragao_ar.json (malha em 48 fases).
Também virada (4 poses) e costas (8 poses). O ampliador fica fora do repositório (/home/claude/sr)."""
import os, sys, json, cv2, numpy as np
from PIL import Image
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; sys.path.insert(0, "/home/claude/sr")
Z = 3                                                  # px da textura por px da folha
EIXO = 1003.5
# pontos da asa em cada pose (S ombro, C cotovelo, W pulso, T polegar; dedos 1 a 4: junta, junta, base da garra, ponta; V membranas entre os dedos)
N = "S S2 C W T a1 a2 a3 a4 b1 b2 b3 b4 c1 c2 c3 c4 d1 d3 d4 V1 V2 V3 V4".split()
P = {
 "alto": [(972,530),(955,582),(918,522),(903,440),(893,412),(826,404),(765,400),(718,408),(697,420),(824,446),(780,464),(745,490),(733,509),(843,484),(816,520),(801,553),(800,576),(876,514),(873,572),(880,593),(760,437),(787,500),(850,550),(905,562)],
 "meio": [(968,165),(950,207),(912,170),(872,108),(853,88),(776,132),(722,180),(700,225),(697,250),(813,157),(790,203),(785,238),(787,262),(836,170),(826,212),(824,240),(828,256),(857,173),(863,228),(877,243),(755,205),(806,236),(845,224),(895,209)],
 "baixo": [(303,524),(290,580),(256,546),(214,508),(236,489),(155,572),(135,625),(131,662),(132,681),(165,588),(152,655),(152,716),(165,741),(186,585),(186,640),(197,672),(207,687),(217,577),(233,623),(242,634),(139,658),(170,652),(208,636),(247,598)],
 "dobra": [(303,162),(284,214),(252,192),(215,135),(240,120),(163,212),(160,275),(177,322),(194,341),(197,227),(211,292),(244,344),(263,358),(200,222),(213,284),(240,331),(256,346),(230,212),(247,250),(257,261),(193,310),(224,322),(218,262),(276,217)],
 "dobra2": [(975,152),(957,205),(921,176),(917,98),(944,88),(858,157),(840,212),(841,262),(849,283),(876,178),(872,240),(884,294),(898,313),(880,174),(877,234),(889,286),(900,300),(901,182),(911,232),(920,244),(858,252),(880,280),(893,222),(928,210)],
 "cotovelo": [(303,534),(290,578),(250,518),(252,428),(276,412),(188,484),(167,550),(165,598),(173,619),(205,508),(202,575),(210,628),(221,648),(210,504),(207,568),(215,618),(224,636),(229,515),(232,565),(238,590),(183,588),(206,612),(218,562),(262,560)]}
FASE = [(0., "alto"), (.17, "meio"), (.33, "baixo"), (.47, "dobra"), (.61, "dobra2"), (.76, "cotovelo")]        # desce depressa, sobe dobrada
OSSOS = [("S","C"),("C","W"),("W","T"),("W","a1"),("a1","a2"),("a2","a3"),("a3","a4"),("W","b1"),("b1","b2"),("b2","b3"),("b3","b4"),("W","c1"),("c1","c2"),("c2","c3"),("c3","c4"),("W","d1"),("d1","d3"),("d3","d4")]
VAL = {"V1": ("a3","b3"), "V2": ("b3","c3"), "V3": ("c3","d3"), "V4": ("d3","S2")}
F = 48; ix = {n: i for i, n in enumerate(N)}
def esqueleto():
    """pontos da asa nas 48 fases, com os ossos girando (ângulo e comprimento), relativos ao ombro"""
    K = []
    for _, n in FASE:
        p = np.float64(P[n]); p = p - p[0]; d = {}
        for a, b in OSSOS: v = p[ix[b]] - p[ix[a]]; d[b] = (np.arctan2(v[1], v[0]), np.hypot(*v))
        for v, (a, b) in VAL.items():
            A, B, W = p[ix[a]], p[ix[b]] if b != "S2" else np.float64(P["alto"][1]) - np.float64(P["alto"][0]), p[ix["W"]]; m = np.column_stack([B - A, W - (A + B) / 2]); m += np.eye(2) * 1e-6; d[v] = tuple(np.linalg.solve(m, p[ix[v]] - A))
        K.append(d)
    ks = list(K[0]); T = np.array([f for f, _ in FASE]); M = np.array([[k[n] for n in ks] for k in K])            # poses x pontos x 2
    nb = len(OSSOS); M[:, :nb, 0] = np.unwrap(M[:, :nb, 0], axis=0); M[:, nb:, 0] = np.clip(M[:, nb:, 0], -.2, 1.2); M[:, nb:, 1] = np.clip(M[:, nb:, 1], .02, .7)
    # curva suave e periódica pelas poses
    t = np.concatenate([T - 1, T, T + 1]); Y = np.concatenate([M] * 3).reshape(18, -1); from scipy.interpolate import PchipInterpolator, CubicSpline
    q = np.arange(F) / F; C = .5 * CubicSpline(t, Y)(q) + .5 * PchipInterpolator(t, Y)(q); C = C.reshape(F, len(ks), 2); O = np.zeros((F, len(N), 2)); s2 = np.float64(P["alto"][1]) - np.float64(P["alto"][0])
    for f in range(F):
        O[f, 1] = s2
        for i, (a, b) in enumerate(OSSOS): an, l = C[f, i]; O[f, ix[b]] = O[f, ix[a]] + l * np.float64([np.cos(an), np.sin(an)])
        for i, (v, (a, b)) in enumerate(VAL.items()): A, B, W = O[f, ix[a]], O[f, ix[b]], O[f, ix["W"]]; u, w = C[f, nb + i]; O[f, ix[v]] = A + u * (B - A) + w * (W - (A + B) / 2)
    return O
def limpa(f):
    sys.path.insert(0, R + "tools"); import arte_dragao as D; return D.limpa(cv2.imread(R + "tools/dragao/" + f), True)
_S = None
def amplia(q):                                         # RGBA float -> RGBA Z vezes maior: contorno do ampliador, escamas e olhos da pintura original
    global _S; import sr
    _S = _S or sr.sessao("/home/claude/sr/realesr-animevideov3.pth"); p = np.uint8(np.clip(q, 0, 255))[..., [2, 1, 0, 3]]; o = sr.rgba4(_S, p); T_ = (q.shape[1] * Z, q.shape[0] * Z); c = cv2.resize(o[..., :3][..., ::-1], T_, interpolation=cv2.INTER_AREA)
    a = cv2.resize(np.clip((o[..., 3:] - 26) * 1.18, 0, 255), T_, interpolation=cv2.INTER_AREA); b = cv2.resize(np.float32(sr.sangra(p)[..., ::-1].copy()), T_, interpolation=cv2.INTER_LANCZOS4); f = cv2.GaussianBlur(b, (0, 0), 2.2); b = np.clip(b + (b - f) * .85, 0, 255); c = np.clip(c * .35 + b * .65, 0, 255)
    r = c[..., 0]; beira = np.clip(1 - cv2.distanceTransform(np.uint8(a > 128), cv2.DIST_L2, 5) / 9., 0, 1); esc = cv2.GaussianBlur(beira * np.clip((165 - cv2.GaussianBlur(r, (0, 0), 1.6)) / 60, 0, 1), (0, 0), 1.2); g = np.minimum(c[..., 1], r * .86 + 3); z = np.minimum(c[..., 2], r * .95 + 6)                 # tira o verde do contorno escuro
    g = g * (1 - esc) + np.minimum(g, r * .60) * esc; z = z * (1 - esc) + np.minimum(z, r * .66) * esc; return np.clip(np.dstack([r, g, z, a]), 0, 255)
def poli(H, W, p): return cv2.fillPoly(np.zeros((H, W), np.uint8), [np.int32(np.float64(p) * 8)], 255, cv2.LINE_AA, 3) / 255.
def camadas():
    i = limpa("sobe_a.jpg"); H, W = i.shape[:2]; e = [(957,380),(957,486),(974,491),(979,512),(976,525),(967,540),(962,550),(958,562),(957,580),(944,574),(938,700),(938,756)]; d = [(2 * EIXO - x, y) for x, y in e if y <= 580]
    corpo = poli(H, W, e + [(1160,756),(1160,600),(1066,597)] + d[::-1]); asa = poli(H, W, [(680,380),(925,380),(925,470),(944,510),(966,519),(978,523),(988,535),(986,548),(972,562),(966,600),(680,600)])
    q = limpa("decola.jpg"); y0, x0 = 101, 984; h, w = 30, 44; m = cv2.GaussianBlur(np.pad(np.ones((h - 8, w - 8), np.float32), 4), (0, 0), 2)[..., None]      # os olhos acesos vêm da decolagem
    M = np.float32([[1, 0, -2.5], [0, 1, 0]]); t = cv2.warpAffine(q[y0:y0 + h, x0 - 4:x0 + w + 4], np.float32([[1, 0, 1.5 - 4], [0, 1, 0]]), (w, h)); a = i[y0 + 352:y0 + 352 + h, x0 - 1 - 3:x0 - 4 + w]; a[..., :3] = a[..., :3] * (1 - m) + t[..., :3] * m
    c = i.copy(); c[..., 3] *= corpo; a = i.copy(); a[..., 3] *= asa; return c, a
CB, AB = (930, 392, 1144, 744), (686, 386, 994, 604)      # recortes do corpo e da asa na folha
def malha(alfa, caixa, passo):
    """grade que cobre só o desenho"""
    x0, y0, x1, y1 = caixa; m = cv2.dilate(np.uint8(alfa > 8), np.ones((7, 7))); X = np.arange(x0, x1 + passo, passo); Y = np.arange(y0, y1 + passo, passo); v = {}; T = []; V = []
    def pt(i, j):
        if (i, j) not in v: v[i, j] = len(V); V.append((min(X[i], x1), min(Y[j], y1)))
        return v[i, j]
    for j in range(len(Y) - 1):
        for i in range(len(X) - 1):
            if m[Y[j]:Y[j] + passo + 1, X[i]:X[i] + passo + 1].any(): a, b, c, d = pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1); T += [a, b, c, a, c, d]
    return np.float64(V), T
def dobra_asa(V, O):
    """cada ponto da malha segue os ossos mais próximos: gira e estica no comprimento, guarda a espessura"""
    base = np.float64(P["alto"]); segs = OSSOS + [("S", "S2"), ("V1","b3"), ("V1","a3"), ("V2","b3"), ("V2","c3"), ("V3","c3"), ("V3","d3"), ("V4","d3"), ("V4","S2")]; w = []; L = []
    for k, (a, b) in enumerate(segs):
        A, B = base[ix[a]], base[ix[b]]; u = B - A; l = np.hypot(*u); u = u / l; n = np.float64([-u[1], u[0]]); s = (V - A) @ u; h = (V - A) @ n; d = np.hypot(h, np.maximum(np.maximum(-s, s - l), 0)); w.append((1 if k < len(OSSOS) else .45) / (d + 2.2) ** 3); L.append((s, h, l))
    w = np.array(w); esp = (V[:, 1] < 434) & (V[:, 0] > 884) & (V[:, 1] < 418 + (V[:, 0] - 884) * .75) & (V[:, 0] < 922); w[:, esp] = 0; w[2, esp] = 1                       # o esporão é duro
    w /= w.sum(0); o = np.zeros((F, len(V), 2)); S0 = base[0]
    for f in range(F):
        for k, (a, b) in enumerate(segs):
            A, B = O[f, ix[a]] + S0, O[f, ix[b]] + S0; u = B - A
            if b == 'T':                                                             # gira só um pouco com o antebraço
                g = O[f, ix['W']] - O[f, ix['C']]; g0 = base[ix['W']] - base[ix['C']]; an = np.angle(complex(*g) * np.conj(complex(*g0))) * .6; u0 = base[ix['T']] - base[ix['W']]; u = np.float64([u0[0] * np.cos(an) - u0[1] * np.sin(an), u0[0] * np.sin(an) + u0[1] * np.cos(an)])
            u = np.asarray(u); l = max(np.hypot(*u), 1e-3); u = u / l; n = np.float64([-u[1], u[0]]); s, h, l0 = L[k]; e = l / l0; o[f] += w[k][:, None] * (A + np.outer(s * e, u) + np.outer(h, n))
    return o
def dobra_corpo(V):
    o = np.zeros((F, len(V), 2)); x, y = V.T
    for f in range(F):
        a = 2 * np.pi * f / F; perna = np.clip((y - 600) / 105., 0, 1.3) ** 1.4 * (x < 1035); cauda = np.clip((np.hypot(x - 1035, y - 615)) / 150., 0, 1) ** 1.3 * ((x > 1030) & (y > 600)); cab = np.clip((520 - y) / 110., 0, 1)
        dx = 5. * perna * np.sin(a - 1.2) * np.sign(x - EIXO) * .5 + 9. * cauda * np.sin(a - 1.9); dy = -6. * perna * np.cos(a - .9) + 13. * cauda * np.cos(a - 1.5) + 3.2 * cab * np.cos(a - .2); o[f] = np.column_stack([x + dx, y + dy])
    return o
def desenha(tex, V, T, uv, o, H, W, esc, desl):         # só para conferir aqui
    for i in range(0, len(T), 3):
        t = T[i:i + 3]; d = np.float32((V[t] - desl) * esc); s = np.float32(uv[t]); x0, y0 = np.floor(d.min(0)).astype(int) - 1; x1, y1 = np.ceil(d.max(0)).astype(int) + 2; x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, W), min(y1, H)
        if x1 <= x0 or y1 <= y0: continue
        M = cv2.getAffineTransform(s, d - np.float32([x0, y0])); c = cv2.warpAffine(tex, M, (x1 - x0, y1 - y0), flags=cv2.INTER_LINEAR); m = cv2.fillConvexPoly(np.zeros((y1 - y0, x1 - x0), np.uint8), np.int32((d - [x0, y0]) * 16), 1, 8, 4)[..., None]; k = c[..., 3:] / 255 * m; o[y0:y1, x0:x1] = o[y0:y1, x0:x1] * (1 - k) + c[..., :3] * m
def folha(nome, cw, ch, dy2, cols, sai, zz):
    i = limpa(nome); n = cols * 2; W, H = round(cw * zz), round(ch * zz); o = np.zeros(((H + 2) * 2, (W + 2) * cols, 4), np.float32)
    for k in range(n):
        x, y = round((k % cols) * cw), round((k // cols) * dy2); p = i[y:y + round(ch), x:x + round(cw)]; p = np.pad(p, ((0, round(ch) - p.shape[0]), (0, round(cw) - p.shape[1]), (0, 0))); q = amplia(p); q[..., :3] *= q[..., 3:] / 255; q = cv2.resize(q, (W, H), interpolation=cv2.INTER_AREA); q[..., :3] /= np.maximum(q[..., 3:] / 255, .01); o[(k // cols) * (H + 2):(k // cols) * (H + 2) + H, (k % cols) * (W + 2):(k % cols) * (W + 2) + W] = q
    Image.fromarray(np.uint8(np.clip(o, 0, 255))).save(R + f"assets/dragao/{sai}.png"); print(sai, o.shape)
if __name__ == "__main__":
    c, a = camadas(); x0, y0, x1, y1 = CB; cc = c[y0:y1, x0:x1]; X0, Y0, X1, Y1 = AB; aa = a[Y0:Y1, X0:X1]
    if "rapido" in sys.argv: G = lambda q: cv2.resize(np.float32(q), None, fx=Z, fy=Z, interpolation=cv2.INTER_CUBIC).clip(0, 255)
    else: G = amplia
    cc, aa = G(cc), G(aa); W = cc.shape[1] + aa.shape[1] + 4; H = max(cc.shape[0], aa.shape[0]); at = np.zeros((H, W, 4), np.float32); at[:cc.shape[0], :cc.shape[1]] = cc; ox = cc.shape[1] + 4; at[:aa.shape[0], ox:ox + aa.shape[1]] = aa
    Image.fromarray(np.uint8(at)).save(R + "assets/dragao/ar.png"); O = esqueleto(); VA, TA = malha(a[..., 3], AB, 11); VC, TC = malha(c[..., 3], CB, 16); oa, oc = dobra_asa(VA, O), dobra_corpo(VC)
    ua = np.column_stack([(VA[:, 0] - X0) * Z + ox, (VA[:, 1] - Y0) * Z]); uc = np.column_stack([(VC[:, 0] - x0) * Z, (VC[:, 1] - y0) * Z]); org = np.float64([EIXO, 560])
    json.dump({"tam": [W, H], "fases": F, "asa": {"t": TA, "uv": np.round(ua / [W, H], 5).ravel().tolist(), "p": [np.round((o - org).ravel(), 1).tolist() for o in oa]}, "corpo": {"t": TC, "uv": np.round(uc / [W, H], 5).ravel().tolist(), "p": [np.round((o - org).ravel(), 1).tolist() for o in oc]}}, open(R + "data/dragao_ar.json", "w"), separators=(",", ":")); print("malha", len(VA), len(VC), at.shape)
    pm = at.copy(); pm[..., :3] *= pm[..., 3:] / 255; L = []
    for f in range(0, F, 4):
        o = np.zeros((560, 760, 3), np.float32); o[:] = (150, 185, 220); d = org + [-380, -290]; e = 1.
        for lado in (1, -1): v = oa[f].copy(); v[:, 0] = EIXO + (v[:, 0] - EIXO) * lado; desenha(pm, v, TA, ua, o, 560, 760, e, d)
        desenha(pm, oc[f], TC, uc, o, 560, 760, e, d); L.append(o)
    cv2.imwrite("/tmp/a.jpg", np.vstack([np.hstack(L[i:i + 4]) for i in (0, 4, 8)])[..., ::-1])
    v = oa[18].copy(); o = np.zeros((900, 1500, 3), np.float32); o[:] = (150, 185, 220); d = org + [-200, -190]
    for lado in (1, -1): w = v.copy(); w[:, 0] = EIXO + (w[:, 0] - EIXO) * lado; desenha(pm, w, TA, ua, o, 900, 1500, 2.4, d)
    desenha(pm, oc[18], TC, uc, o, 900, 1500, 2.4, d); cv2.imwrite("/tmp/b.jpg", np.uint8(np.clip(o, 0, 255))[..., ::-1])
    if "rapido" not in sys.argv: folha("virada.jpg", 672, 378, 378, 2, "virada", 2.2); folha("costas.jpg", 336, 378, 378, 4, "costas", 2)
