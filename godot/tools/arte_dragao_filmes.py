"""Monta TODAS as ações do Dragão Vermelho como filmes contínuos (data/dragao.bin/json), só com os vídeos do Samuel, sem pular quadro.
- cada filme é uma lista de [imagem, x, y, w, h] no quadro do jogo (1024 x 576; mundo = canto + q * S), a 30 quadros por segundo;
- nas emendas entre vídeos entram quadros intermediários calculados por fluxo óptico (`morfa`); a mesma imagem serve a vários filmes;
- todo golpe começa e termina na pose A (quadro 0 do "idle"). A decolagem é o pouso do v6 ao contrário; o voo parado é o ciclo de asas do v4.
Fontes: tools/dragao/v3 (sopro na colina), v4 (sopro voando), v6 (chegada, pouso e decolagem) e as cenas antigas guardadas em ANT (idle, rugido, garra, ferido, respeito).
uso: python3 tools/arte_dragao_filmes.py [medir]"""
import sys, os, io, json, cv2, numpy as np
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
import arte_dragao_fogo as F, fogo_real as FR
R = F.R; ANT = os.environ.get("ANT", "/home/claude/marcas/d983/dragao"); CW, CH, OX, OY = 1560, 900, 300, 90          # tela de trabalho no quadro do jogo (px 1:1), com sobra
T6 = (1.10092, -199.93, 5.87); T4 = (1.03692, -217.9, -27.7); T3 = [.88, -64.5, -39.]
s_ = F.s_
def por(z, T, W=CW, H=CH, k=1.):                                       # imagem -> tela de trabalho
    e = T[0] * k; return cv2.warpAffine(np.float32(z), np.float32([[e, 0, (T[1] + OX) * k], [0, e, (T[2] + OY) * k]]), (int(W * k), int(H * k)), flags=cv2.INTER_AREA if e < .8 else cv2.INTER_LINEAR)
def cinza(z): return np.uint8(np.clip(z[..., :3] @ np.float32([.4, .4, .2]) + (255 - z[..., 3]) * .5, 0, 255))
def custo(a, b): return float(np.abs(a - b).mean())
def casa(a, Ta, b, Tb, esc=np.linspace(.9, 1.1, 9)):
    """transformação de b que melhor cai em cima de a (escala e lugar), começando em Tb"""
    k = .25; A = por(a, Ta, k=k); best = None
    for r in range(3):
        for e in (esc if r == 0 else best[1][0] / Tb[0] * np.linspace(1 - .02 / r, 1 + .02 / r, 5)):
            T0 = best[1] if best else Tb; m = b[..., 3] > 128; ys, xs = np.nonzero(m); cx, cy = xs.mean(), ys.mean(); T = (Tb[0] * e, T0[0] * cx + T0[1] - Tb[0] * e * cx, T0[0] * cy + T0[2] - Tb[0] * e * cy)
            for _ in range(2):
                B = por(b, T, k=k); w = np.zeros(A.shape[:2], np.float32); w[:] = 1; d, _q = cv2.phaseCorrelate(np.float32(cinza(B)), np.float32(cinza(A)))
                if np.hypot(*d) < 40: T = (T[0], T[1] + d[0] / k, T[2] + d[1] / k)
            c = custo(por(b, T, k=k), A)
            if best is None or c < best[0]: best = (c, T)
    return best
def fluxo(a, b):
    d = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); d.setFinestScale(1); d.setVariationalRefinementIterations(5); return d.calc(cinza(a), cinza(b), None)
_g = np.mgrid[0:CH, 0:CW].astype(np.float32)
def morfa(a, b, ts):
    """quadros intermediários entre duas telas"""
    f, g = fluxo(a, b), fluxo(b, a); f, g = cv2.GaussianBlur(f, (0, 0), 3), cv2.GaussianBlur(g, (0, 0), 3); o = []; w = lambda z, u: cv2.remap(z, _g[1] + u[..., 0], _g[0] + u[..., 1], cv2.INTER_LINEAR)
    for t in ts: o.append(np.uint8(np.clip(w(a, -(1 - t) * t * f + t * t * g) * (1 - t) + w(b, (1 - t) ** 2 * f - t * (1 - t) * g) * t, 0, 255)))
    return o
def cod(x):
    d, g, q = x; d = np.float32(d); A = d[..., 3:]; d = d * np.clip((A - 16) * 255 / 239, 0, 255) / np.maximum(A, 1); g = None if g is None else cv2.GaussianBlur(np.float32(g), (0, 0), .7);      # sem o véu fraco do fundo (pesava e aparecia de leve)
    W = max(d.shape[1], g.shape[1] if g is not None else 0); h = d.shape[0] + (g.shape[0] + 4 if g is not None else 0); o = np.zeros((h, W, 4), np.float32); o[:d.shape[0], :d.shape[1]] = d
    if g is not None: o[d.shape[0] + 4:, :g.shape[1]] = g
    s = io.BytesIO(); Image.fromarray(F.cru(o)).save(s, "WEBP", quality=q, alpha_quality=72, method=5); return s.getvalue()
def caixa(L, f=10):
    m = np.max([z[..., 3] for z in L], 0) > 8; ys, xs = np.nonzero(m); h, w = m.shape; x, y = max(int(xs.min()) - f, 0), max(int(ys.min()) - f, 0); return x, y, min(int(xs.max()) + f, w) - x, min(int(ys.max()) + f, h) - y
class Rolo:
    def __init__(s, ex): s.ex = ex; s.img = []; s.b = []; s.n = 0; s.k = {}; s.fogo = {}; s.jato = {}
    def poe(s, chaves, L, T, G=None, rf=None, e=1., q=74):
        """guarda as imagens (px premultiplicado) com o mesmo recorte; T = imagem -> quadro do jogo"""
        x, y, w, h = caixa(L); I = [(cv2.resize(z[y:y + h, x:x + w], (round(w * e), round(h * e)), interpolation=cv2.INTER_AREA) if e != 1 else z[y:y + h, x:x + w], None if G is None or G[i] is None else G[i][rf[1]:rf[1] + rf[3], rf[0]:rf[0] + rf[2]], q if G is None or G[i] is None else 68) for i, z in enumerate(L)]; n0 = s.n
        for j in range(0, len(I), 8):
            for c, (d, g, _), b in zip(chaves[j:j + 8], I[j:j + 8], s.ex.map(cod, I[j:j + 8])):
                s.k[c] = (len(s.img), (x, y, w, h), T); s.img.append([s.n, len(b), d.shape[1], d.shape[0], 0 if g is None else g.shape[1], 0 if g is None else g.shape[0]]); s.b.append(b); s.n += len(b)
        print("  ", chaves[0], len(L), (w, h), round((s.n - n0) / 1e6, 1), "MB", flush=True)
    def antiga(s, c, i, J, B):                                            # reaproveita os bytes das cenas antigas
        k = (c, i)
        if k not in s.k: a, n = J[c]["q"][i][:2]; z = Image.open(io.BytesIO(B[a:a + n])); s.k[k] = (len(s.img), tuple(J[c]["r"]), (1, 0, 0)); s.img.append([s.n, n, z.size[0], z.size[1], 0, 0]); s.b.append(B[a:a + n]); s.n += n
        return k
    def q(s, k, T=None): i, (x, y, w, h), T0 = s.k[k]; e, a, b = T or T0; return [i] + [round(float(z), 2) for z in (e * x + a, e * y + b, e * w, e * h)]
def cauda(z, f):
    """no v6 a cauda some numa linha reta, mas a colina é curva: aqui ela escorrega para baixo, para trás da beirada"""
    D = 78 * s_(174, 194, f); solta = s_(184, 189, f); z = np.float32(z); y, x = np.mgrid[0:720, 0:1280].astype(np.float32); m = np.float32((x > 799) & (y > 335) & ~((x > 880) & (y < 362)))
    if f > 196: return np.uint8(z * (1 - np.float32((x > 800) & (x < 960) & (y > 400)))[..., None])      # já está toda atrás da colina
    n, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(z[..., 3] * m > 40)); g = 1 + np.argmax(st[1:, 4]); m = cv2.dilate(np.float32(lb == g), np.ones((5, 5))) * m
    if 184 < f < 188: z = z * (1 - np.float32((x > 775) & (x < 802) & (y > 354) & (y < 371)))[..., None]      # a pontinha que passa rente ao cotovelo
    if f > 184: z = z * (1 - cv2.dilate(np.float32((lb > 0) & (lb != g) & (y > 400) & (x < 890)), np.ones((5, 5))))[..., None]      # farelos junto da pata
    d = D * (s_(799, 855, x) * (1 - solta) + solta); c = cv2.remap(z * m[..., None], x, np.float32(y - d), cv2.INTER_LINEAR); b = z * (1 - m[..., None]); return np.uint8(np.clip(b + c * (1 - b[..., 3:] / 255), 0, 255))
def mist(A, B, t): return (float(np.exp(np.log(A[0]) * (1 - t) + np.log(B[0]) * t)),) + tuple(A[k] * (1 - t) + B[k] * t for k in (1, 2))
def main():
    ex = ProcessPoolExecutor(2); J = json.load(open(ANT + ".json"))["cenas"]; BB = open(ANT + ".bin", "rb").read()
    def ant(c, i): a, n = J[c]["q"][i][:2]; z = np.array(Image.open(io.BytesIO(BB[a:a + n])).convert("RGBA")).astype(np.float32); z[..., :3] *= z[..., 3:] / 255; r = J[c]["r"]; return z, (r[2] / z.shape[1], r[0], r[1])
    v6 = {f: z for f, z in zip(range(1, 241), ex.map(F.limpo, [("v6", f) for f in range(1, 241)], chunksize=4))}
    q4 = lambda f: F.quadro8(("v4", f))[0]; A, TA = ant("idle", 0)
    for f in range(175, 241): v6[f] = cauda(v6[f], f)
    # --- onde cada vídeo encaixa no outro
    lim3 = lambda f: F.quadro8(("v3", f))[0]
    c3 = casa(A, TA, lim3(12), tuple(T3)); c3b = casa(A, TA, lim3(232), tuple(T3)); print("v3 na pose A", c3, c3b, flush=True); T3n = c3[1]
    H = {f: q4(f) for f in list(range(6, 16)) + list(range(206, 241))}; best = None
    for a in range(144, 156, 2):
        for b in range(212, 226, 2): c = casa(v6[a], T6, H[b], (T4[0] * 1.24, T4[1] - 150, T4[2] - 40), np.linspace(.9, 1.12, 7)); best = min(best or (1e9,), (c[0], a, b, c[1]))
    cj, aj, bj, TB = best; b10 = min(range(6, 16), key=lambda f: custo(por(H[f], T4, k=.25), por(H[bj], T4, k=.25))); lp = min(((custo(por(H[i], T4, k=.25), por(H[j], T4, k=.25)), i, j) for i in range(206, 214) for j in range(234, 241)), key=lambda z: z[0]); fim6 = min(range(206, 241), key=lambda f: custo(por(v6[f], T6, k=.25), por(A, TA, k=.25)))
    print("v6", aj, "= v4", bj, "/", b10, "custo", round(cj, 1), TB, "ciclo", lp, "fim do pouso", fim6, flush=True)
    if "medir" in sys.argv: return
    L0, L1 = lp[1], lp[2]; V = Rolo(ex); seq = {}
    # --- parado: 31 quadros + 30 intermediários, vai e volta macio no jogo
    I = [por(*ant("idle", i)) for i in range(31)]; Z = []
    for i in range(30): Z += [np.uint8(np.clip(I[i], 0, 255)), morfa(I[i], I[i + 1], [.5])[0]]
    Z.append(np.uint8(np.clip(I[30], 0, 255))); W0 = (1., -OX, -OY); V.poe([("i", k) for k in range(61)], Z, W0, q=72); seq["idle"] = {"q": [V.q(("i", k)) for k in range(61)]}; A0 = np.float32(Z[0]); I = None
    def ponte(nome, a, b, n):                                             # n quadros entre duas telas
        L = morfa(np.float32(a), np.float32(b), [(k + 1) / (n + 1) for k in range(n)]); V.poe([(nome, k) for k in range(n)], L, W0); return [V.q((nome, k)) for k in range(n)]
    P = lambda c, i: por(*ant(c, i)); old = lambda c, L: [V.q(V.antiga(c, i, J, BB)) for i in L]
    # --- golpes na colina
    seq["garra"] = {"q": ponte("ga", A0, P("garra", 0), 9) + old("garra", range(87)) + ponte("gb", P("garra", 86), A0, 5), "bate": 9 + 64}
    r0 = ponte("ra", A0, P("rugido", 0), 2); r1 = ponte("rb", P("rugido", 77), A0, 9); seq["rugido"] = {"q": r0 + old("rugido", range(78)) + r1}
    m = []; L = [P("rugido", i) for i in range(36, 50)]
    for i in range(13): m += [morfa(L[i], L[i + 1], [.5])[0]]
    V.poe([("ch", i) for i in range(13)], m, W0); v = []
    for i in range(13): v += old("rugido", [36 + i]) + [V.q(("ch", i))]
    v += old("rugido", [49]); seq["chuva"] = {"q": r0 + old("rugido", range(36)) + v + v[-2:0:-1] + v + old("rugido", range(50, 78)) + r1, "cospe": 2 + 34}
    f0 = ponte("fa", A0, P("ferido", 0), 2); seq["ferido"] = {"q": f0 + old("ferido", range(27))}; seq["respeito"] = {"q": ponte("rs", P("ferido", 26), P("respeito", 0), 9) + old("respeito", range(71))}
    seq["levanta"] = {"q": old("respeito", range(70, -1, -1)) + ponte("le", P("respeito", 0), A0, 11)}      # da reverência de volta à pose A
    m = []; L = [P("respeito", i) for i in range(62, 71)]
    for i in range(8): m += morfa(L[i], L[i + 1], [.25, .5, .75])
    V.poe([("rz", i) for i in range(24)], m, W0); v = []
    for i in range(8): v += old("respeito", [70 - i]) + [V.q(("rz", 3 * (7 - i) + k)) for k in (2, 1, 0)]
    seq["respira"] = {"q": v + old("respeito", [62])}
    L = I = None
    # --- decolagem, voo parado e pouso
    fimd, fimp = 204, 216; sob = range(fimd, aj - 1, -1); TT = lambda t: mist(T4, TB, t); a6 = por(v6[aj], T6); b4 = por(H[bj], TB)
    V.poe([("6", f) for f in range(aj, fimp + 1)], [v6[f] for f in range(aj, fimp + 1)], T6, q=72); dec = ponte("da", A0, por(v6[fimd], T6), 4) + [V.q(("6", f)) for f in sob]; pj = morfa(a6, b4, [(k + 1) / 7 for k in range(6)]); V.poe([("dj", k) for k in range(6)], pj, W0); dec += [V.q(("dj", k)) for k in range(6)]
    pou = [V.q(("dj", k)) for k in range(5, -1, -1)] + [V.q(("6", f)) for f in range(aj, fimp + 1)] + ponte("pa", por(v6[fimp], T6), A0, 3); ag = 6 + 169 - aj; nd = len(dec)
    # --- v4 inteiro com o fogo
    V.poe([("h", f) for f in range(L0, 241)], [H[f] for f in range(L0, 241)], T4, q=72); qh = lambda f, t: V.q(("h", f), TT(t)); cic = list(range(L0, L1)); NZ = 26
    ini = list(range(bj, L1)) + cic * 5
    def paira(n, volta=True):                                              # n quadros batendo asas; começa e termina no tamanho do pouso
        while ini[n - 1] != bj - 1 and ini[n - 1] != bj: n += 1
        return [qh(ini[k], max(1 - s_(0, NZ, k), s_(n - 1 - NZ, n - 1, k) if volta else 0)) for k in range(n)]
    p = paira(92); seq["vento"] = {"q": dec + p + pou, "ar0": nd, "ar1": nd + len(p), "agarra": nd + len(p) + ag}
    p = paira(62, False); seq["sai"] = {"q": dec + p, "ar0": nd}; k0 = [k for k in range(len(ini)) if ini[k] == bj][1]; n = len(p); pv = [qh(ini[k], s_(n - 1 - NZ, n - 1, k)) for k in range(n)]; seq["volta"] = {"q": pv + pou, "ar1": n, "agarra": n + ag}
    dk = ponte("dk", b4, por(H[b10], TB), 5); H = None; Q, Fg = cena(ex, "v4", b10, bj + 1); fr = guarda_fogo(V, "v", Q, Fg, b10, T4, 1.)
    ks = list(range(b10, bj + 1)); n = len(ks); mm = [V.q(("v", f), TT(max(1 - s_(0, NZ, k), s_(n - 1 - 13, n - 1, k)))) for k, f in enumerate(ks)]; seq["alto"] = {"q": dec + dk + mm + pou, "ar0": nd + 5, "ar1": nd + 5 + n, "agarra": nd + 5 + n + ag}; Q = Fg = None
    # --- v3 inteiro com o fogo
    Q, Fg = cena(ex, "v3", 12, 233); a3, b3 = por(Q[0][0], T3n), por(Q[-1][0], T3n); guarda_fogo(V, "c", Q, Fg, 12, T3n, .88); Q = Fg = None
    seq["sopro"] = {"q": ponte("sa", A0, a3, 6) + [V.q(("c", f)) for f in range(12, 233)] + ponte("sb", b3, A0, 6)}
    # --- chegada e despedida: o v6 direto, sem emenda (surge e some dentro do redemoinho, tools/arte_vortice.py)
    V.poe([("6", f) for f in range(98, aj)], [v6[f] for f in range(98, aj)], T6, q=72); seq["chega"] = {"q": [V.q(("6", f)) for f in range(101, fimp + 1)] + pou[-3:], "agarra": 169 - 101}
    seq["parte"] = {"q": dec[:4 + len(sob)] + [V.q(("6", f)) for f in range(aj - 1, 97, -1)]}
    for k, z in seq.items(): print(k, len(z["q"]), {a: b for a, b in z.items() if a not in ("q", "boca")})
    # onde ele está no ar (as patas só passam na frente da beirada depois de agarrar)
    n6 = 170 - aj
    for k in seq: seq[k]["ar"] = {"vento": [fimd - 169 + 4, seq["vento"]["agarra"]], "alto": [fimd - 169 + 4, seq["alto"]["agarra"]], "sai": [fimd - 169 + 4, 9999], "volta": [-1, seq["volta"]["agarra"]], "chega": [-1, seq["chega"]["agarra"]], "parte": [fimd - 169 + 4, 9999]}.get(k, [0, 0])
    open(R + "data/dragao.bin", "wb").write(b"".join(V.b)); json.dump({"img": V.img, "fogo": V.fogo, "jato": V.jato, "filmes": seq}, open(R + "data/dragao.json", "w"), separators=(",", ":")); print("total", V.n / 1e6, "MB", len(V.img), "imagens")
def cena(ex, v, a, b): Q = list(ex.map(F.quadro8, [(v, f) for f in range(a, b)], chunksize=4)); return Q, FR.simula(F.guias([q[1:] for q in Q]), chao=782. if v == "v3" else 728.)
def guarda_fogo(V, nome, Q, Fg, a, T, e):
    tem = [bool((g[..., 3] > 10).sum() > 60) for g in Fg]; m = np.max([g[..., 3] for g in Fg], 0) > 10; ys, xs = np.nonzero(m); rf = [int(xs.min()), int(ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)]
    V.poe([(nome, a + i) for i in range(len(Q))], [q[0] for q in Q], T, G=[g if t else None for g, t in zip(Fg, tem)], rf=rf, e=e, q=72); EF = FR.EF; fx = [T[0] * (rf[0] / EF - FR.OX) + T[1], T[0] * rf[1] / EF + T[2], T[0] * rf[2] / EF, T[0] * rf[3] / EF]
    for i, (q, t) in enumerate(zip(Q, tem)):
        k = str(V.k[(nome, a + i)][0])
        if t: V.fogo[k] = [round(float(z), 1) for z in fx]
        if q[2]: z = q[2]; V.jato[k] = [round(T[0] * z[0] + T[1], 1), round(T[0] * z[1] + T[2], 1), [None if l is None else [round(T[0] * l[0] + T[1], 1), round(T[0] * l[1], 1), round(T[0] * y + T[2], 1)] for l, y in zip(z[2], F.LIN)]]
if __name__ == "__main__": main()
