"""Rocha das cavernas: cada pedra é um sólido talhado (interseção de planos), com normal por ponto, e recebe a luz de verdade dos cristais, tochas e cogumelos.
Regras tiradas do estudo de 29/12 (imagem do Samuel, Pixel Logic cap. 3 e 7, guia de luz 2D da Unity, Slynyrd 43, DJ Fenix):
 parede = coroa de blocos altos com a face de cima clara + corpo de pedras ovais em pé + pé de pedras maiores que avançam no chão; vão escuro entre elas (oclusão);
 formas limpas em poucos tons, sem ruído; sombra puxa para o azul, luz para a cor da fonte; o breu nunca é preto puro e engole as pedras aos poucos; chão com menos contraste que a parede."""
import cv2, numpy as np
BREU = np.array([5, 5, 8], np.float32); VAO = np.array([9, 8, 11], np.float32)
CEU = np.array([.55, .54, .60], np.float32); SOLO = np.array([.13, .12, .17], np.float32)      # luz ambiente: fria de cima, quase nada de baixo
liso = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def tons(l, n=7.):
    """poucos tons, com passagem curta entre eles (forma limpa, sem degradê borrado)"""
    q = l * n; i = np.floor(q); f = np.clip((q - i - .5) / .42 + .5, 0, 1); return (i + f * f * (3 - 2 * f)) / n
def _ruido(e, sem, n=512):
    """ruído liso que emenda, -1..1"""
    a = np.random.default_rng(sem).normal(0, 1, (n, n)).astype(np.float32); m = int(e * 4); a = cv2.GaussianBlur(np.pad(a, m, mode='wrap'), (0, 0), e)[m:m + n, m:m + n]; return np.clip(a / (a.std() * 2.2), -1, 1)
R1, R2 = _ruido(3.2, 1), _ruido(8, 2)
class Luzes:
    """lista de fontes: x, y (chão), altura, raio, cor, força"""
    def __init__(s, l): s.p = np.array([q[:3] for q in l], np.float32).reshape(-1, 3); s.r = np.array([q[3] for q in l], np.float32); s.c = np.array([np.array(q[4]) * q[5] for q in l], np.float32).reshape(-1, 3)
    def em(s, x, y, z, parede):
        """[(direção na imagem, cor)] das fontes que alcançam o ponto; parede: a pedra está em pé, virada para o sul"""
        d = s.p - np.array([x, y, z], np.float32); k = np.hypot(np.hypot(d[:, 0], d[:, 1] * 1.15), d[:, 2]) / s.r; i = np.where(k < 1.55)[0]
        if not len(i): return []
        i = i[np.argsort(k[i])[:4]]; o = []
        for j in i:
            v = np.array([d[j, 0], -d[j, 2], d[j, 1] + 34]) if parede else np.array([d[j, 0], d[j, 1], max(40., d[j, 2] + 46)]); v = v / (np.linalg.norm(v) + 1e-6); o.append((v, s.c[j] * float(np.exp(-k[j] ** 2 * 1.9))))
        return o
def pedra(C, A, x0, y0, cx, cy, rx, ry, r, luz, tipo='corpo', cor=(118, 108, 100), some=1., escuro=1., musgo=0., gira=0., vao=3.4, div=None, veio=False):
    """desenha uma pedra na tela C (h, w, 3) com cobertura A; x0, y0 = canto da tela no mundo"""
    h, w = A.shape; m = 6; X0, X1, Y0, Y1 = int(cx - rx - m - x0), int(cx + rx + m + 1 - x0), int(cy - ry - m - y0), int(cy + ry + m + 1 - y0)
    na = r.uniform(0, 6.28); n = int(r.integers(7, 10)); raio = r.uniform(.84, 1.04, n); dec = r.uniform(1.5, 2.7, n); jit = r.uniform(-.2, .2, n); f1, f2, f3 = r.uniform(-.16, .16), r.uniform(-.08, .20), r.uniform(-.25, .25); alt = r.uniform(.17, .30); tom = r.normal(1, .075); quente = r.normal(.005, .018); q2 = r.uniform(.3, .75); lado = r.choice([-1, 1]); ond = r.uniform(0, 6, 3)
    if X1 <= 0 or Y1 <= 0 or X0 >= w or Y0 >= h: return
    a0, a1, b0, b1 = max(0, X0), min(w, X1), max(0, Y0), min(h, Y1); v_, u_ = np.mgrid[b0:b1, a0:a1].astype(np.float32); U, V = u_ + x0 - cx, v_ + y0 - cy
    if gira: c, s = np.cos(gira), np.sin(gira); U, V = U * c + V * s, -U * s + V * c
    u, v = U / rx, V / ry; dep = min(rx, ry) * .80; Z, NU, NV = [], [], []
    def plano(z0, du, dv): Z.append(z0 + du * u + dv * v); NU.append(du * dep / rx); NV.append(dv * dep / ry)
    plano(.62, f1, f2)                                                                    # face da frente
    plano(.62 + q2 * .30, -lado * q2 * .9, .10 + f3 * .5)                                 # quebra: um lado cai para a sombra
    if tipo == 'coroa': plano(2.7 * (1 - 1.9 * alt) + .62, f3 * .8, 2.7)          # topo chato e claro
    elif tipo == 'coluna': plano(1.9 * (.80 - alt * .9) + .62, f3 * 1.1, 1.9)          # ombro inclinado, corpo alto
    elif tipo == 'beira': plano(.95, f3 * .3, .55)          # vista de cima, quase plana
    elif tipo == 'chata': plano(1.35 * .22 + .62, f3 * .4, 1.35)
    else: plano(1.15 * (.42 + alt * .5) + .62, f3 * .6, 1.15)
    if tipo in ('coroa', 'coluna'): plano(1.95, f3 * .8, -2.1)                              # pé chato: não termina em ponta
    for k in range(n):
        t = na + k * 6.2832 / n + jit[k]; c, s = np.cos(t), np.sin(t); e = 1 / (abs(c) ** 2.9 + abs(s) ** 2.9) ** (1 / 2.9) * raio[k] * (1.10 if tipo in ('coroa', 'coluna') and s > .25 else 1); plano(dec[k] * e, -dec[k] * c, -dec[k] * s)
    Z = np.stack(Z); mn = Z.min(0); W = np.exp(-(Z - mn) * 60); W /= W.sum(0); nu, nv = (np.tensordot(np.array(q, np.float32), W, 1) for q in (NU, NV)); z = mn * dep; nn = np.sqrt(nu * nu + nv * nv + 1); N = np.stack([-nu, -nv, np.ones_like(nu)], -1) / nn[..., None]
    ix, iy = (u_ + x0 + ond[0] * 80).astype(int) % 512, (v_ + y0 + ond[1] * 80).astype(int) % 512; r1, r2 = R1[iy, ix], R2[iy, ix]; pass          # face gasta
    est = R1[(iy // 5 + (iy % 5 > 2)) % 512, ix] if tipo in ('coroa', 'coluna') else r1;           # estrias verticais
    if gira: N = np.stack([N[..., 0] * np.cos(gira) - N[..., 1] * np.sin(gira), N[..., 0] * np.sin(gira) + N[..., 1] * np.cos(gira), N[..., 2]], -1)
    s = (slice(b0, b1), slice(a0, a1))
    som = liso(-vao, 0, z)[..., None] * .95 * some; C[s] = C[s] * (1 - som) + VAO * som; A[s] = np.maximum(A[s], som[..., 0])          # vão escuro em volta
    al = liso(-.2, 1.1, z)
    if al.max() <= 0: return
    ceu = np.clip(.5 - .62 * N[..., 1] + .10 * N[..., 2], 0, 1)[..., None]; L = SOLO + (CEU - SOLO) * ceu ** 1.7 * 1.22
    for v3, c3 in luz: d = np.clip((N @ v3.astype(np.float32) + .16) / 1.16, 0, 1)[..., None]; L = L + d * c3
    k = L.max(-1, keepdims=True); L = L * (np.floor(k * 6 + .5) / 6 + .04) / np.maximum(k, 1e-3)          # poucos tons
    L = L / (1 + .34 * np.maximum(0, L.max(-1, keepdims=True) - .35))
    ao = (.45 + .55 * liso(0, .10, mn))[..., None]; b = np.array(cor, np.float32) * tom * np.array([1 + quente, 1, 1 - quente * 1.4]); c = b * L * ao * escuro * 1.52 * (1 + (.70 if tipo == 'coroa' else .42) * liso(.40, .62, -N[..., 1]))[..., None]
    qb = np.sort(Z, 0); fio = np.exp(-((qb[1] - qb[0]) / .030) ** 2) * liso(.10, .25, mn) * (N[..., 1] < .12); c = c * (1 + .15 * fio[..., None])          # quina iluminada
    if min(rx, ry) > 15 and r.random() < .42:                                             # racha: risco escuro com a beira de baixo clara
        t = r.uniform(-.7, .7); h0 = (U * np.cos(t) + V * np.sin(t) - r.uniform(-.3, .3) * rx) + 2.6 * np.sin(V * .19 + ond[1]) + 1.3 * np.sin(V * .53 + ond[2]); vi = r.uniform(-.7, .1); m_ = liso(vi - .1, vi + .1, v) * (1 - liso(vi + .55, vi + .95, v)) * liso(.05, .2, mn); c = c * (1 - .50 * np.exp(-(h0 / 1.05) ** 2) * m_ + .16 * np.exp(-((h0 - 2.1) / 1.0) ** 2) * m_)[..., None]
    if musgo > 0: g = liso(.22, .40, -.72 * N[..., 1] - .22 * v + .26 * r2 + .12 * r1 + (musgo - .5) * .5) * .85; g = g[..., None]; c = c * (1 - g) + np.array([74, 104, 48], np.float32) * L * 1.45 * ao * escuro * (1 + .30 * r1)[..., None] * g
    if div is not None: c = c / div
    c = BREU + (c - BREU) * some; al = al[..., None]; C[s] = C[s] * (1 - al) + np.clip(c, 0, 255) * al; A[s] = np.maximum(A[s], al[..., 0])
class Parede:
    """pedras de todo o andar: listas prontas, desenhadas por janela"""
    def __init__(s, F, topo, AL, luzes, sem, umido=None, div=None):
        """F: chão, topo: rocha vista de cima (meia resolução); AL: altura da parede em pontos de meia resolução"""
        s.div = div; s.h, s.w = F.shape; s.F, s.topo, s.H, s.luz, s.sem = F, topo, AL * 2, luzes, sem; r = np.random.default_rng(sem + 900); L = []; H = s.H
        # corpo: fiadas de pedras em pé, desencontradas; crescem para baixo
        for j, x in enumerate(range(8, s.w * 2 - 8, 33)):
            col = topo[:, x // 2]; rim = np.where(col[:-1] & ~col[1:])[0]
            for y in rim:
                yr = (y + 1) * 2; py = yr + r.uniform(58, 92)
                while py < yr + H - 26:          # cada prumada empilha poucas pedras altas, de tamanhos bem diferentes
                    g = (py - yr) / H; rx, ry = r.uniform(20, 30), r.uniform(30, 56); px = x + r.uniform(-8, 8)
                    if not topo[min(s.h - 1, int(py / 2)), min(s.w - 1, int(px / 2))]: L.append((0, py, px, py, rx, ry, 'coluna' if r.random() < .8 else 'corpo', yr + H, H - (py - yr), 1., 1.0 - .34 * g, r.uniform(-.13, .13)))
                    py += ry * r.uniform(1.15, 1.45)
                if r.random() < .8:               # pé: pedras maiores avançando no chão, e uma ou outra solta
                    L.append((1, yr + H + 4, x + r.uniform(-9, 9), yr + H - 9 + r.uniform(-6, 9), r.uniform(21, 38), r.uniform(20, 33), 'corpo', yr + H + 12, 12, 1., .84, r.uniform(-.15, .15)))
                elif r.random() < .22: e = r.uniform(5, 12); L.append((2, yr + H + 30, x + r.uniform(-10, 10), yr + H + r.uniform(12, 34), e * 1.25, e, 'corpo', yr + H + 30, 6, 1., .92, r.uniform(-.4, .4)))
        # borda: contorno da rocha
        g2 = cv2.resize(topo.astype(np.uint8), (s.w * 2, s.h * 2), interpolation=cv2.INTER_LINEAR); fd = cv2.distanceTransform(topo.astype(np.uint8), cv2.DIST_L2, 3); cs, _ = cv2.findContours(topo.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        from scipy.ndimage import gaussian_filter1d
        for c in cs:
            p = c[:, 0].astype(np.float64) * 2 + 1
            if len(p) < 60: continue
            fora = (p[:, 0] < 6) | (p[:, 0] > s.w * 2 - 6) | (p[:, 1] < 6) | (p[:, 1] > s.h * 2 - 6); q = np.stack([gaussian_filter1d(p[:, i], 4, mode='wrap') for i in (0, 1)], 1); t = np.roll(q, -4, 0) - np.roll(q, 4, 0); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; nn = np.stack([-t[:, 1], t[:, 0]], 1)
            am = np.clip(((p + nn * 9) / 2).astype(int), 0, [s.w - 1, s.h - 1])[~fora]
            if not len(am): continue
            if topo[am[:, 1], am[:, 0]].mean() > .5: nn = -nn          # aponta para fora da rocha
            cum = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(q, axis=0).T))]); d = 0
            while d < cum[-1]:
                i = min(len(q) - 1, int(np.searchsorted(cum, d))); nx, ny = nn[i]; x, y = q[i]; a_ = np.arctan2(t[i, 1], t[i, 0])
                if fora[i]: d += 12; continue
                if ny > .42:                      # coroa: blocos altos de topo claro, sobre a parede
                    rx, ry = r.uniform(21, 35), r.uniform(42, 66); L.append((3, y + 1e4, x + nx * 2, y + ry * .70 + r.uniform(-9, 9), rx, ry, 'coroa', y + H, H - 10, 1., 1.12, r.uniform(-.07, .07))); d += rx * 1.62
                elif ny < -.42:                   # borda sul: o vazio está abaixo do chão, então só uma beirada fina e escura (sem face vertical)
                    rx, ry = r.uniform(24, 46), r.uniform(10, 14); g = a_ if abs(a_) < 1.57 else a_ - np.sign(a_) * np.pi; L.append((4, y + 1e4, x - nx * 2, y - ny * 2, rx, ry, 'beira', y, 10, 1., .66, float(np.clip(g, -.8, .8)))); d += rx * 1.74; continue
                else: rx, ry = r.uniform(21, 34), r.uniform(26, 44); L.append((2.7, y, x - nx * 34 + r.uniform(-6, 6), y + r.uniform(-14, 14), rx * .85, ry * .9, 'corpo', y, 20, .66, .85, r.uniform(-.2, .2))); L.append((3.5, y + 1e4, x - nx * 6, y, rx, ry, 'chata' if ny < 0 else 'corpo', y + (H * max(0., ny)), 30, 1., .98, r.uniform(-.25, .25))); d += ry * 1.55
                for _ in range(2):                # cascalho que o breu engole, atrás da borda
                    z = r.exponential(11) + 15
                    if z > 58 or r.random() < .25: continue
                    e = r.uniform(5, 13) * (1.15 - z / 110); px, py = x - nx * z + r.uniform(-24, 24), y - ny * z + r.uniform(-10, 10); jx, jy = int(px / 2), int(py / 2)
                    if 0 < jx < s.w and 0 < jy < s.h and topo[jy, jx]: f_ = float(np.exp(-fd[jy, jx] * 2 / 26)); L.append((2.5 if ny > -.42 else 3.9, py, px, py, e * 1.2, e, 'corpo', py, 20, f_, .86, r.uniform(-.5, .5)))
        cob = np.zeros((s.h, s.w), np.uint8); face = (~topo) & (F == 0)          # onde a parede ficou sem pedra
        for q in L:
            if q[9] > .9: cv2.ellipse(cob, (int(q[2] / 2), int(q[3] / 2)), (max(1, int(q[4] * .46)), max(1, int(q[5] * .46))), 0, 0, 360, 1, -1)
        for y in range(6, s.h - 6, 17):
            for x in range(6 + (y // 17 % 2) * 7, s.w - 6, 14):
                if face[y, x] and not cob[y - 5:y + 6, x - 4:x + 5].any(): col = F[y:y + AL + 2, x]; k = int(np.argmax(col)) * 2 if col.any() else 40; L.append((0, y * 2, x * 2 + r.uniform(-5, 5), y * 2, r.uniform(20, 29), r.uniform(28, 46), 'coluna', y * 2 + k, k, 1., 1.02 - .34 * (1 - k / H), r.uniform(-.2, .2)))
        L.sort(key=lambda q: (q[0], q[1])); s.L = L; s.xy = np.array([(q[2], q[3]) for q in L], np.float32); s.n = r.integers(1 << 30, size=len(L)); s.umido = umido; print(len(L), 'pedras', flush=True)
    def janela(s, x0, y0, W, H_):
        """(rgb, alfa) do pedaço; o alto da rocha é breu"""
        yy, xx = np.mgrid[y0:y0 + H_, x0:x0 + W]; q = cv2.remap(s.topo.astype(np.float32), ((xx + .5) / 2 - .5).astype(np.float32), ((yy + .5) / 2 - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); f = cv2.remap(s.F.astype(np.float32), ((xx + .5) / 2 - .5).astype(np.float32), ((yy + .5) / 2 - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        A = 1 - liso(.35, .65, f); C = np.where((q > .5)[..., None], BREU, VAO).astype(np.float32); i = np.where((s.xy[:, 0] > x0 - 60) & (s.xy[:, 0] < x0 + W + 60) & (s.xy[:, 1] > y0 - 60) & (s.xy[:, 1] < y0 + H_ + 60))[0]
        for j in i:
            _, _, cx, cy, rx, ry, tp, pe, alt, some, esc, gi = s.L[j]; r = np.random.default_rng(int(s.n[j])); mu = 0.
            if (s.umido is not None and tp != 'corpo') or r.random() < .10: um = s.umido[min(s.h - 1, max(0, int(cy / 2))), min(s.w - 1, max(0, int(cx / 2)))] if s.umido is not None else 0; mu = float(um) * .8 if r.random() < um * .45 else 0.
            c = np.array([116, 102, 92]) + np.array([7, 2, -5]) * float(np.clip(r.normal(0, 1), -1, 1.6)); pedra(C, A, x0, y0, cx, cy, rx, ry, r, s.luz.em(cx, pe, alt, s.L[j][0] < 2.4 or tp == 'coroa'), tp, c, some, esc, mu, gi, div=None if s.div is None else s.div(cx, cy))
        return C, A
def chao(n, sem):
    """chão que se repete: calçamento natural de pedras gastas de vários tamanhos, juntas escuras e finas, trechos de terra; pouco contraste (o olho descansa)"""
    from scipy.spatial import cKDTree
    r = np.random.default_rng(sem + 40); K = np.array([1., 1 / .70]); dn = _ruido(60, sem + 3, n); P = []; cel = {}; g = 24
    for a, t in ((38, 260), (29, 2600), (21, 9000), (15, 26000), (10, 40000)):          # grandes primeiro, pequenas nos vãos
        for _ in range(t):
            x, y = r.uniform(0, n, 2); b = a * (1 + .25 * dn[int(y), int(x)]); ok = True; i, j = int(x // g), int(y // g); m = 4; w = n // g
            for jj in range(j - m, j + m + 1):
                for ii in range(i - m, i + m + 1):
                    for q in cel.get((ii % w, jj % w), ()):
                        dx, dy = (x - q[0] + n / 2) % n - n / 2, ((y - q[1] + n / 2) % n - n / 2) / .70
                        if dx * dx + dy * dy < ((b + q[2]) * .92) ** 2: ok = False; break
                    if not ok: break
                if not ok: break
            if ok: q = (x, y, b); P.append(q); cel.setdefault((i % w, j % w), []).append(q)
    P = np.array(P); Q = np.concatenate([P + [a * n, b * n, 0] for a in (-1, 0, 1) for b in (-1, 0, 1)]); idx = np.tile(np.arange(len(P)), 9); e1, e2 = _ruido(14, sem + 1, n), _ruido(14, sem + 2, n); yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); X, Y = xx + 6 * e1, yy + 5 * e2
    d, i = cKDTree(Q[:, :2] * K).query(np.stack([X.ravel(), Y.ravel()], 1) * K, k=6, workers=-1); pd = d ** 2 - Q[i, 2] ** 2; o = np.argsort(pd, 1); pd, i = np.take_along_axis(pd, o, 1), np.take_along_axis(i, o, 1)
    sep = lambda k: (pd[:, k] - pd[:, 0]) / (2 * np.maximum(1, np.hypot(*((Q[i[:, k], :2] - Q[i[:, 0], :2]) * K).T))); f = -np.log(np.exp(-sep(1) / 2.6) + np.exp(-sep(2) / 2.6) + np.exp(-sep(3) / 2.6)) * 2.6          # distância à junta, com canto arredondado
    j = idx[i[:, 0]]; R_ = P[j, 2]; ox, oy = (X.ravel() - Q[i[:, 0], 0]) / R_, (Y.ravel() - Q[i[:, 0], 1]) / R_ / .7; tom = r.normal(1, .075, len(P))[j]; qu = r.normal(0, 1, len(P))[j]; fo = r.random(len(P))[j]; gx, gy = r.uniform(-1, 1, len(P))[j], r.uniform(-1, 1, len(P))[j]; r1 = R1[(yy.ravel().astype(int) % 512), (xx.ravel().astype(int) % 512)]
    b = np.array([96, 87, 78]) * (1 + (tom[:, None] - 1) * .8) + np.array([3, 0, -3]) * qu[:, None]; l = 1 + .13 * liso(.1, .9, -oy) * (1 - liso(3, 8, f)) - .16 * liso(0, .9, oy + .3 * ox) * (1 - liso(2, 9, f)) + .05 * ((ox * gx + oy * gy) > .15) + .045 * r1; al = liso(.4, 2.4, f)[:, None]; terra = np.array([80, 69, 60]) * (1 + .10 * r1 + .10 * e1.ravel())[:, None]
    lj = liso(.25, .75, _ruido(130, sem + 9, n).ravel() + .25 * (fo - .5))[:, None]; b = b * (1 - lj) + np.array([104, 100, 112]) * (1 + (tom[:, None] - 1) * .7) * lj
    junta = np.array([50, 43, 39]); c = junta * (1 - al) + b * l[:, None] * al; t = (liso(-.10, .50, dn.ravel() + .4 * e2.ravel() + .6 * (fo - .5)) * .55)[:, None]; c = c * (1 - t) + terra * t * 1.12
    return np.clip(c.reshape(n, n, 3), 0, 255)

def ambar(C, A, x0, y0, cx, cy, e, r, div):
    """veio de âmbar brotando da parede: prismas em leque, com face clara e face funda"""
    k = [(a, r.uniform(26, 58) * e, r.uniform(6.5, 11.5) * e) for a in np.linspace(-1.15, 1.15, int(r.integers(4, 7))) + r.uniform(-.16, .16)]; k.sort(key=lambda q: -q[1])
    k += [(r.uniform(-1.6, 1.6), r.uniform(12, 20) * e, r.uniform(4.5, 6.5) * e) for _ in range(3)]
    def mk(p, cor, op=1.):
        m = np.zeros(A.shape, np.uint8); cv2.fillPoly(m, [np.round((np.array(p) - [x0, y0]) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = m[..., None].astype(np.float32) / 255 * op; C[:] = C * (1 - m) + np.array(cor, np.float32) * m
    if not (-90 < cx - x0 < A.shape[1] + 90 and -90 < cy - y0 < A.shape[0] + 90): return
    for a, l, w in k:
        d = np.array([np.sin(a), -np.cos(a)]); n = np.array([-d[1], d[0]]); b = np.array([cx, cy]) + d * 4 * e; o = b + d * l * .74; P = b + d * l; q = r.uniform(-.25, .25) * w; k_ = r.uniform(.9, 1.08); f = lambda c: np.minimum(np.array(c) * k_ / div, 255)
        g = 1.9; mk([b - n * (w + g) - d * 3, o - n * (w + g), P + d * g * 1.6, o + n * (w + g), b + n * (w + g) - d * 3], np.array([66, 30, 14]))
        mk([b - n * w, o - n * w, P, o + n * w, b + n * w], f((226, 126, 30))); mk([b - n * w, o - n * w, o + n * q, b + n * q], f((250, 176, 62))); mk([o - n * w, P, o + n * q], f((255, 226, 142))); mk([o + n * q, P, o + n * w], f((250, 172, 70))); mk([b - n * w, b + d * l * .3 - n * w, b + d * l * .22 + n * w, b + n * w], f((176, 80, 20)), .55)
def tufo(J, x, y, r, e=1.):
    """tufo de capim ralo ao pé da parede"""
    if not (-30 < x - J.x0 < J.w + 30 and -40 < y - J.y0 < J.h + 30): return
    for _ in range(int(r.integers(6, 12))):
        a = r.uniform(-.75, .75); l = r.uniform(9, 21) * e; b = np.array([x + r.uniform(-8, 8) * e, y + r.uniform(-3, 3)]); m = b + [np.sin(a) * l * .5, -l * .62]; p = b + [np.sin(a) * l * 1.15, -l]; c = np.array([74, 104, 48]) * r.uniform(.72, 1.2)
        for g, cor in ((1.6, np.array([20, 24, 18])), (.95, c)): q = J.recorte(np.array([b - [g * 1.2, 0], m - [g, 0], p, m + [g, 0], b + [g * 1.2, 0]])); q and J.mistura(q[0], q[2][q[1]], cor.astype(np.float32))
def estaca(C, A, x0, y0, cx, cy, l, w, r, luz, div):
    """estalagmite: cone de pedra em anéis, com a luz do lugar; cy = pé"""
    X0, X1, Y0, Y1 = int(max(0, cx - w * 1.5 - 4 - x0)), int(min(A.shape[1], cx + w * 1.5 + 4 - x0)), int(max(0, cy - l - 4 - y0)), int(min(A.shape[0], cy + w * .5 + 5 - y0))
    if X1 <= X0 or Y1 <= Y0: return
    V, U = np.mgrid[Y0:Y1, X0:X1].astype(np.float32); f = r.uniform(0, 6.28, 3); t = (V + y0 - (cy - l)) / l; U = U + x0 - cx - 2.2 * np.sin(t * 5 + f[0]) * (1 - t); q = np.clip(t, 0, 1); on = np.sin(t * l * .30 + f[1] + .6 * np.sin(U * .3)); hw = w * (q ** 1.15 * .92 + .05) * (1 + .05 * on + .05 * R1[(V + y0).astype(int) % 512, 7])
    b = np.sqrt(np.clip(1 - (U / w) ** 2, 0, 1)) * w * .34; d = np.minimum(np.minimum(hw - np.abs(U), (t * l + 1)), (cy + b) - (V + y0)); som = liso(-3, 0, d)[..., None] * .92; s = (slice(Y0, Y1), slice(X0, X1)); C[s] = C[s] * (1 - som) + VAO * som; A[s] = np.maximum(A[s], som[..., 0])
    nx = np.clip(U / np.maximum(hw, 1), -1, 1); rr = R1[(V + y0).astype(int) % 512, (U + 300).astype(int) % 512]; N = np.stack([nx * .9 + .25 * rr, -.22 - .13 * np.cos(t * l * .30 + f[1]) + .2 * rr, np.sqrt(np.clip(1.05 - nx * nx, 0, 1))], -1); N /= np.linalg.norm(N, axis=-1, keepdims=True); L = SOLO + (CEU - SOLO) * np.clip(.5 - .62 * N[..., 1:2] + .1 * N[..., 2:], 0, 1) ** 1.7 * 1.22
    for v3, c3 in luz: L = L + np.clip((N @ v3.astype(np.float32) + .16) / 1.16, 0, 1)[..., None] * c3
    L = L / (1 + .34 * np.maximum(0, L.max(-1, keepdims=True) - .35)); c = np.array([122, 107, 96], np.float32) * L * 1.75 * (.45 + .55 * liso(0, 5, d))[..., None] / div; al = liso(-.2, 1.1, d)[..., None]; C[s] = C[s] * (1 - al) + np.clip(c, 0, 255) * al; A[s] = np.maximum(A[s], al[..., 0])
_T2 = {}
def _tex(nome, sx, sy, sem, n=2048):
    """ruído que emenda, esticado: sx, sy = tamanho das manchas na horizontal e na vertical"""
    if nome not in _T2: a = np.random.default_rng(sem).normal(0, 1, (n, n)).astype(np.float32); m = int(max(sx, sy) * 4); m = min(m, n); a = cv2.GaussianBlur(np.pad(a, m, mode='wrap'), (0, 0), sigmaX=sx, sigmaY=sy)[m:m + n, m:m + n]; _T2[nome] = np.clip(a / (a.std() * 2.2), -1.3, 1.3)
    return _T2[nome]
def _le(t, x, y): n = t.shape[0]; return cv2.remap(t, np.mod(x, n - 1).astype(np.float32), np.mod(y, n - 1).astype(np.float32), cv2.INTER_LINEAR)
class Macico:
    """paredão contínuo (regras do Samuel, 29/12): uma massa de rocha só, com nervuras e fendas verticais da quina de cima até o pé;
    luz de volume único: quina superior clara, corpo sóbrio, base no escuro. Contorno forte só contra o breu e contra o chão.
    Norte: face alta. Lados: beirada média. Sul: beirada fina e escura."""
    SS = 2
    def __init__(s, F, topo, AL, luzes, sem, umido, div):
        s.h, s.w = F.shape; s.F, s.H, s.luz, s.sem, s.umido, s.div = F.astype(np.float32), AL * 2, luzes, sem, umido, div; r = np.random.default_rng(sem + 950)
        b = [-200.]
        while b[-1] < s.w * 2 + 200: b.append(b[-1] + (r.uniform(20, 34) if r.random() < .38 else r.uniform(38, 86)))
        s.b = np.array(b); n = len(b); s.sai, s.fo, s.pu = r.uniform(.25, 1., n), np.where(r.random(n) < .55, r.uniform(.75, 1., n), r.uniform(.25, .6, n)), r.uniform(.32, .68, n)
    def janela(s, x0, y0, W, H_):
        q = s.SS; H = s.H; mg = 46; ab = H + 60; X, Y = np.meshgrid((np.arange((W + 2 * mg) * q) + .5) / q + x0 - mg, (np.arange((H_ + mg + ab) * q) + .5) / q + y0 - mg); X, Y = X.astype(np.float32), Y.astype(np.float32)
        am = lambda a, x, y: cv2.remap(a, (x / 2 - .5).astype(np.float32), (y / 2 - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        N = lambda nome, sx, sy, sm, kx=1., ky=1., o=0: _le(_tex(nome, sx, sy, s.sem + sm), X * kx + o, Y * ky + o)
        f = cv2.GaussianBlur(am(s.F, X, Y), (0, 0), 3 * q) > .5; hh, ww = f.shape
        # nervuras: faixas irregulares que serpenteiam de cima a baixo
        u = X + 15 * N('v1', 38, 90, 1) + 5 * N('v2', 11, 34, 2); i = np.clip(np.searchsorted(s.b, u.ravel()).reshape(u.shape) - 1, 0, len(s.b) - 2); la = (s.b[i + 1] - s.b[i]).astype(np.float32); p = ((u - s.b[i]) / la).astype(np.float32); pu = s.pu[i].astype(np.float32); sai = s.sai[i].astype(np.float32)
        perf = np.where(p < pu, p / pu, (1 - p) / (1 - pu)); perf = 1 - (1 - perf) ** 1.7; lado = p > .5; dc = np.minimum(p, 1 - p) * la; forca = np.where(lado, s.fo[i + 1], s.fo[i]).astype(np.float32) * liso(-.75, .15, N('m', 30, 70, 3))
        # altura até o chão de baixo, coluna por coluna; o pé avança onde a nervura sai
        k = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh - 1, -1, -1): c = np.where(f[y], 0, c + 1 / q); k[y] = c
        pe = 5 + 11 * perf * sai + 4 * N('v2', 11, 34, 2, 1, 1, 700); cima = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh): c = np.where(f[y], c + 1 / q, 0); cima[y] = c
        jag = 9 * (perf * sai - .5) + 5 * N('v2', 11, 34, 2, 1, .3, 300); z = np.where(f, -cima, k) + pe; face = (z > 0) & (z < H + jag + pe) & (cima < 40); face &= ~((~f) & (k > H + 30))
        sobe = ~f & ~face                                                          # rocha vista de cima
        fora = (f | face); d, lb = cv2.distanceTransformWithLabels((~fora).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); d /= q; yy, xx = np.where(fora); lut = np.zeros(lb.max() + 1, np.int64); lut[lb[fora]] = np.arange(len(yy))
        if len(yy): j = lut[lb]; ox, oy = (np.arange(ww)[None] - xx[j]) / q, (np.arange(hh)[:, None] - yy[j]) / q; nn = np.hypot(ox, oy) + 1e-3; dx, dy = cv2.GaussianBlur((ox / nn).astype(np.float32), (0, 0), 3 * q), cv2.GaussianBlur((oy / nn).astype(np.float32), (0, 0), 3 * q)
        else: dx = dy = np.zeros((hh, ww), np.float32); d[:] = 1e4
        # relevo
        cr = np.abs(N('c1', 13, 52, 5)); cr2 = np.abs(N('c2', 7, 24, 6)); h = 15 * sai * perf + 13 * N('v1', 38, 90, 1, 1, 1, 900) + 7.5 * np.minimum(cr, .7) + 3.2 * np.minimum(cr2, .7) + 1.1 * N('g', 2.2, 5.5, 7)
        fen = forca * (1 - liso(.6, 3.2 + 3.4 * liso(-.2, .9, N('m', 30, 70, 3, 1, 1, 500)), dc)); fina = (1 - liso(.012, .060, np.abs(N('c3', 17, 62, 8)))) * liso(.10, .45, N('m', 30, 70, 3, 1, 1, 1100)); h = h - 7 * fen - 2.5 * fina
        gx, gy = cv2.Sobel(h, cv2.CV_32F, 1, 0, scale=q / 8), cv2.Sobel(h, cv2.CV_32F, 0, 1, scale=q / 8)
        yb = np.where(f, Y - cima, Y + k); yb = np.where(face, yb, np.nan); m = face.astype(np.float32); w_ = cv2.blur(m, (41 * q, 1)); bl = cv2.blur(np.nan_to_num(yb - Y.mean()) * m, (41 * q, 1)) / np.maximum(w_, 1e-3); sl = np.clip(cv2.Sobel(bl, cv2.CV_32F, 1, 0, scale=q / 8), -2.2, 2.2) * m
        nz = 1 / np.sqrt(1 + sl * sl); mx = -sl * nz; Nf = np.stack([mx * .85 - gx, -gy * .8 + .02, nz + .25], -1); Nf /= np.linalg.norm(Nf, axis=-1, keepdims=True)
        # topo: mesma rocha, vista de cima
        ht = 5 * np.minimum(np.abs(N('t1', 20, 15, 9)), .7) + 2.4 * np.minimum(np.abs(N('t2', 8, 6, 10)), .7) + .9 * N('t3', 2.6, 2, 11); larg = np.where(dy < 0, 30, 15) * liso(0, 1, np.abs(dy)) + 25 * (1 - liso(0, 1, np.abs(dy))); larg = larg * (1 + .34 * N('t1', 20, 15, 9, 1, 1, 400)) + 5 * N('t2', 8, 6, 10, 1, 1, 200); sul = liso(.25, .8, dy)
        bo = d / np.maximum(larg, 4); tx, ty = cv2.Sobel(ht, cv2.CV_32F, 1, 0, scale=q / 8), cv2.Sobel(ht, cv2.CV_32F, 0, 1, scale=q / 8); ro = (liso(.45, 1.1, bo) - .55 * (1 - liso(0, .32, bo)) * (1 - liso(-.9, -.4, -dy) * 0)); Nt = np.stack([-tx + dx * ro * .9, -ty * .9 + dy * ro * .9 - .30, np.ones_like(tx)], -1); Nt /= np.linalg.norm(Nt, axis=-1, keepdims=True)
        Nn = np.where(face[..., None], Nf, Nt).astype(np.float32); zz = np.where(face, np.clip(z, 0, H), 40.).astype(np.float32); py = np.where(face, np.nan_to_num(yb), Y + 10).astype(np.float32)
        ceu = np.clip(np.where(face, .40 - .55 * Nf[..., 1] + .16 * Nf[..., 2] - .22 * Nf[..., 0], .74 - .4 * Nt[..., 1] - .25 * Nt[..., 0]), 0, 1).astype(np.float32); L = SOLO + (CEU - SOLO) * (ceu ** 1.5)[..., None] * 1.25
        lx = s.luz; R = lx.r; lim = (lx.p[:, 0] > x0 - R * 1.5) & (lx.p[:, 0] < x0 + W + R * 1.5) & (lx.p[:, 1] > y0 - R * 1.5) & (lx.p[:, 1] < y0 + H_ + ab + R * 1.5)
        for g in np.where(lim)[0]:
            ax, ay, az = lx.p[g, 0] - X, lx.p[g, 1] - py, lx.p[g, 2] - zz; e = np.exp(-(ax * ax + 1.3 * ay * ay + az * az) / R[g] ** 2 * 1.9)
            if e.max() < .02: continue
            v = np.where(face, np.stack([ax, -az, ay + 40]), np.stack([ax, ay, np.full_like(ax, lx.p[g, 2] + 50)])); v /= np.linalg.norm(v, axis=0) + 1e-6; di = np.clip((Nn[..., 0] * v[0] + Nn[..., 1] * v[1] + Nn[..., 2] * v[2] + .18) / 1.18, 0, 1); L = L + (di * e)[..., None] * lx.c[g]
        L = L / (1 + .34 * np.maximum(0, L.max(-1, keepdims=True) - .35))
        # cor única, com manchas largas; quina clara contínua, corpo, base escura
        al = np.array([116, 102, 92], np.float32) * (1 + .09 * N('v1', 38, 90, 1, 1, 1, 1500) + .05 * N('g', 2.2, 5.5, 7, 1, 1, 300))[..., None]; t = np.clip(z / (H + jag + pe), 0, 1); a_topo = (H + jag + pe) - z
        vol = np.where(face, (.34 + .66 * liso(.0, .46, t)) * (1 + .12 * liso(.6, 1, t)), 1.); vol = vol * np.where(face, (1 - .80 * fen) * (1 - .42 * fina) * (.80 + .20 * liso(0, .5, perf)), 1.); quina = np.where(face, np.exp(-(a_topo / 3.4) ** 2) * .85 + .22 * np.exp(-a_topo / 16), 0)
        vol = np.where(sobe, (1.28 - .62 * sul) * (1 - liso(.55, 1.02, bo)) * (1 - .55 * sul * (1 - liso(0, .3, bo))), vol) * (1 + .55 * quina); vol = np.where(face, vol * liso(-1, 5, z) * .75 + vol * .25, vol)
        c = al * L * (1.58 * vol)[..., None]
        um = am(s.umido, X, Y); gm = np.where(face, liso(.55, .95, um + .42 * N('c1', 13, 52, 5, 1, 1, 1300) + .55 * liso(.72, 1., t) - .28 + .10 * N('g', 2.2, 5.5, 7)), liso(.45, .8, um + .45 * N('t1', 20, 15, 9, 1, 1, 800) + .12 * N('t3', 2.6, 2, 11)) * (1 - .5 * sul)) * .74; c = c * (1 - gm[..., None]) + np.array([72, 100, 48], np.float32) * L * (1.7 * vol * (1 + .22 * N('g', 2.2, 5.5, 7, 1, 1, 800)))[..., None] * gm[..., None]
        lu = np.maximum(cv2.remap(s.div, (X / 16 - .5).astype(np.float32), (Y / 16 - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE), .3); c = c / lu; c = np.where((face | sobe)[..., None], np.maximum(c, 0), 0); c = np.where(sobe[..., None], BREU + c, c); c = np.where(face[..., None], np.maximum(c, VAO * .8), c)
        A = (face | sobe).astype(np.float32); o = np.dstack([c * A[..., None], A]).astype(np.float32)[mg * q:(mg + H_) * q, mg * q:(mg + W) * q]; o = cv2.resize(o, (W, H_), interpolation=cv2.INTER_AREA); return np.clip(o[..., :3] / np.maximum(o[..., 3:], 1e-3), 0, 255), o[..., 3].copy()
# ---------------------------------------------------------------- estilo dos sprites (regras do Samuel, 29/12, 17h34): planos facetados, 3 tons chapados, ardósia fria
LUZ_, BASE_, SOMBRA_, TRACO = (np.array(q, np.float32) for q in ((99, 98, 111), (71, 70, 82), (42, 41, 51), (13, 12, 17)))
def _celulas(X, Y, sx, sy, sem, jit=.42):
    """polígonos de bordas retas; devolve (centro x, centro y, três sorteios por polígono, distância à borda)"""
    n = 512; r = np.random.default_rng(sem); g = r.uniform(-jit, jit, (n, n, 2)).astype(np.float32); v = r.random((n, n, 3)).astype(np.float32); gx, gy = np.floor(X / sx).astype(int), np.floor(Y / sy).astype(int); d1 = np.full(X.shape, 9e9, np.float32); d2 = d1.copy(); cx = np.zeros_like(X); cy = cx.copy(); c2x, c2y = cx.copy(), cx.copy(); val = np.zeros(X.shape + (3,), np.float32)
    for j in (-1, 0, 1):
        for i in (-1, 0, 1):
            a, b = gx + i, gy + j; q = g[b % n, a % n]; px, py = (a + .5 + q[..., 0]) * sx, (b + .5 + q[..., 1]) * sy; d = ((X - px) / sx) ** 2 + ((Y - py) / sy) ** 2; m = d < d1; m2 = ~m & (d < d2)
            d2 = np.where(m, d1, np.where(m2, d, d2)); c2x, c2y = np.where(m, cx, np.where(m2, px, c2x)), np.where(m, cy, np.where(m2, py, c2y)); d1 = np.where(m, d, d1); cx, cy = np.where(m, px, cx), np.where(m, py, cy); val = np.where(m[..., None], v[b % n, a % n], val)
    return cx.astype(np.float32), cy.astype(np.float32), val, ((d2 - d1) / (2 * np.hypot((cx - c2x) / sx ** 2, (cy - c2y) / sy ** 2) + 1e-9)).astype(np.float32)
def _quebra(v, passo, sem, n=2048):
    """linha quebrada (retas entre pontos sorteados), -1..1"""
    t = np.random.default_rng(sem).uniform(-1, 1, n).astype(np.float32); q = v / passo; i = np.floor(q).astype(int); f = (q - i).astype(np.float32); return t[i % n] * (1 - f) + t[(i + 1) % n] * f
class Ardosia(Macico):
    pele = True          # paredão com a pele da fachada
    def __init__(s, *a):
        super().__init__(*a); r = np.random.default_rng(s.sem + 960); b = [-240.]
        while b[-1] < s.w * 2 + 240: b.append(b[-1] + (r.uniform(30, 44) if r.random() < .38 else r.uniform(50, 92)))
        s.b = np.array(b, np.float32); n = len(b); s.kn = r.uniform(-1, 1, (n, 256)).astype(np.float32); s.k1 = r.uniform(.14, .34, (n, 256)).astype(np.float32); s.k2 = r.uniform(.62, .86, (n, 256)).astype(np.float32); s.lg = np.where(r.random(n) < .6, r.uniform(3.2, 5.5, n), r.uniform(1.8, 2.8, n)).astype(np.float32); s.meia = r.random((n, 3)).astype(np.float32); s.sai = r.uniform(.2, 1, n).astype(np.float32)
        s.arc = np.zeros((s.h, s.w), np.float32); pos = 0.; cs, _ = cv2.findContours((s.F > .5).astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE); fio = np.ones((s.h, s.w), np.uint8)
        for c in cs:
            c = c[:, 0]; u = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c.astype(float), axis=0).T))]) * 2; s.arc[c[:, 1], c[:, 0]] = pos + u; fio[c[:, 1], c[:, 0]] = 0; pos += u[-1] + 40
        d, lb = cv2.distanceTransformWithLabels(fio, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); yy, xx = np.where(fio == 0); lut = np.zeros(lb.max() + 1, np.float32); lut[lb[yy, xx]] = s.arc[yy, xx]; s.arc = lut[lb]
        c = [0.]
        while c[-1] < pos + 100: c.append(c[-1] + (r.uniform(56, 76) if r.random() < .3 else r.uniform(84, 132)))
        s.c = np.array(c); s.vb = r.random((len(c) + len(b) + 9, 3)).astype(np.float32)
        import gruta_blocos as GB; s.GB = GB; n = len(s.c); s.rumo = np.zeros((n, 2), np.float32); g = cv2.GaussianBlur(s.F.astype(np.float32), (0, 0), 6); gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0), cv2.Sobel(g, cv2.CV_32F, 0, 1); pos = 0.; s.tan = np.zeros((n, 2), np.float32)
        for c in cs:          # para fora (contra o chão) e sentido da caminhada, médios por bloco
            c = c[:, 0]; u = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(c.astype(float), axis=0).T))]) * 2 + pos; k = np.clip(np.searchsorted(s.c, u) - 1, 0, n - 1); np.add.at(s.rumo, k, -np.stack([gx[c[:, 1], c[:, 0]], gy[c[:, 1], c[:, 0]]], 1)); np.add.at(s.tan, k, np.roll(c, -6, 0) - np.roll(c, 6, 0)); pos = u[-1] + 40
        s.rumo /= np.linalg.norm(s.rumo, axis=1, keepdims=True) + 1e-6
    def _k(s, t, i, Y, passo=104.): q = Y / passo; j = np.floor(q).astype(int); f = (q - j).astype(np.float32); return t[i, j % 256] * (1 - f) + t[i, (j + 1) % 256] * f
    def janela(s, x0, y0, W, H_, P=512):
        C, A = np.zeros((H_, W, 3), np.float32), np.zeros((H_, W), np.float32)          # em quartos, para caber na memória
        for b in range(0, H_, P):
            for a in range(0, W, P): C[b:b + P, a:a + P], A[b:b + P, a:a + P] = s._janela(x0 + a, y0 + b, P, P)
        return C, A
    def _janela(s, x0, y0, W, H_):
        if not (s.F[max(0, y0 // 2 - 30):(y0 + H_ + s.H + 60) // 2, max(0, x0 // 2 - 30):(x0 + W) // 2 + 30] > .5).any(): return np.zeros((H_, W, 3), np.float32) + BREU, np.ones((H_, W), np.float32)
        q = s.SS; H = s.H; mg = 84; ab = H + 60; X, Y = np.meshgrid((np.arange((W + 2 * mg) * q) + .5) / q + x0 - mg, (np.arange((H_ + mg + ab) * q) + .5) / q + y0 - mg); X, Y = X.astype(np.float32), Y.astype(np.float32)
        am = lambda a, x, y, e=2.: cv2.remap(a, (x / e - .5).astype(np.float32), (y / e - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        f = cv2.GaussianBlur(am(s.F, X, Y), (0, 0), 2.2 * q) > .5; hh, ww = f.shape
        # colunas entre fendas de linha quebrada
        i = np.clip(np.searchsorted(s.b, X.ravel()).reshape(X.shape) - 1, 1, len(s.b) - 3); bd = lambda i: s.b[i] + 6 * s._k(s.kn, i, Y); e, d_ = bd(i), bd(i + 1); i = np.where(X < e, i - 1, np.where(X >= d_, i + 1, i)); e, d_ = bd(i), bd(i + 1); la = d_ - e; p = (X - e) / la; sai = s.sai[i]
        k = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh - 1, -1, -1): c = np.where(f[y], 0, c + 1 / q); k[y] = c
        cima = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh): c = np.where(f[y], c + 1 / q, 0); cima[y] = c
        de0, dd0 = X - e, d_ - X; cunha = np.minimum(1, np.minimum(p, 1 - p) / .22); pe = 3 + 12 * sai * cunha + 3 * _quebra(X, 17, s.sem + 5); jag = 24 * (sai - .6) + (s.meia[i, 1] - .5) * .34 * (X - (e + d_) / 2); z = np.where(f, -cima, k) + pe; alto = H + jag + pe; face = (z > 0) & (z < alto) & (cima < 40) & ~((~f) & (k > H + 30)); t = np.clip(z / alto, 0, 1); sobe = ~f & ~face; fora = f | face
        d, lb = cv2.distanceTransformWithLabels((~fora).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); d /= q; yy, xx = np.where(fora)
        if len(yy): lut = np.zeros(lb.max() + 1, np.int64); lut[lb[fora]] = np.arange(len(yy)); j = lut[lb]; j_ = j; ox, oy = (np.arange(ww)[None] - xx[j]) / q, (np.arange(hh)[:, None] - yy[j]) / q; nn = np.hypot(ox, oy) + 1e-3; dx, dy = cv2.GaussianBlur((ox / nn).astype(np.float32), (0, 0), 3 * q), cv2.GaussianBlur((oy / nn).astype(np.float32), (0, 0), 3 * q)
        else: dx = dy = np.zeros((hh, ww), np.float32); d[:] = 1e4
        # três planos por coluna (esquerdo, frente, direito) e lascas grandes; cada plano tem uma normal só
        p1, p2 = s._k(s.k1, i, Y), s._k(s.k2, i, Y); pl = np.where(p < p1, 0, np.where(p > p2, 2, 1)); cx, cy, v, bor = _celulas(X, Y, 46, 84, s.sem + 11); nx = np.array([-.72, -.06, .72], np.float32)[pl] + (v[..., 0] - .5) * .62; ny = (v[..., 1] - .5) * .85
        ybf = np.where(face, Y + z, 0); m = face.astype(np.float32); bx = (61 * q, 1); w_ = cv2.blur(m, bx); mY = float(Y.mean()); bl = cv2.blur((ybf - mY) * m, bx) / np.maximum(w_, 1e-3); sl = np.clip(cv2.Sobel(bl, cv2.CV_32F, 1, 0, scale=q / 8), -2.2, 2.2) * m; nz = 1 / np.sqrt(1 + sl * sl); mx = -sl * nz
        kx, ky, kv, kb = _celulas(X, Y, 34, 25, s.sem + 12); tnx, tny = (kv[..., 0] - .5) * .9, (kv[..., 1] - .5) * .9
        N = np.stack([np.where(face, mx * .7 + nx, tnx), np.where(face, ny, tny), np.where(face, nz * .9 + .25, 1.)], -1).astype(np.float32); N /= np.linalg.norm(N, axis=-1, keepdims=True)
        # tom: três planos sóbrios por coluna; a massa inteira escurece para a base
        g = np.where(face, -.55 * N[..., 0] - .34 * N[..., 1] + .42 * N[..., 2] + .10 * (sai - .5), .5); esc = lambda g: np.where((g < .30)[..., None], SOMBRA_ + (BASE_ - SOMBRA_) * np.clip((g + .28) / .58, 0, 1)[..., None], BASE_ + (LUZ_ - BASE_) * np.clip((g - .30) / .62, 0, 1)[..., None]); c = esc(np.floor(g * 7 + .5) / 7)
        c = c * np.where(face, (.36 + .64 * liso(-.02, .52, t)) * (1 + .10 * liso(.6, 1, t)), 1)[..., None]
        # luz das fontes: suave no espaço, partida pelos planos
        yb = np.where(face, ybf, Y + 10); zz = np.where(face, np.clip(z, 0, H), 40); L = np.ones(X.shape + (3,), np.float32); lx = s.luz; R = lx.r; lim = (lx.p[:, 0] > x0 - R * 1.5) & (lx.p[:, 0] < x0 + W + R * 1.5) & (lx.p[:, 1] > y0 - R * 1.5) & (lx.p[:, 1] < y0 + H_ + ab + R * 1.5); S = np.zeros_like(L)
        for a in np.where(lim)[0]:
            ax, ay, az = lx.p[a, 0] - X, lx.p[a, 1] - yb, lx.p[a, 2] - zz; e_ = np.exp(-(ax * ax + 1.3 * ay * ay + 1.7 * az * az) / R[a] ** 2 * 4.2)
            if e_.max() < .02: continue
            w3 = np.where(face, np.stack([ax, -az, ay + 70]), np.stack([ax, ay, np.full_like(ax, lx.p[a, 2] + 50)])); w3 /= np.linalg.norm(w3, axis=0) + 1e-6; di = np.clip((N[..., 0] * w3[0] + N[..., 1] * w3[1] + N[..., 2] * w3[2] + .45) / 1.45, 0, 1); S = S + (di * e_)[..., None] * (lx.c[a] ** 1.55)
        S = S / (1 + .22 * S.max(-1, keepdims=True)); c = c * (1 + 1.45 * S) + 40 * S * np.where(face, .35 + .65 * liso(.0, .3, t), .25)[..., None]
        # pele da fachada: cada coluna é um bloco dela em pé, com chanfro, miolo pintado e lascas
        GB = s.GB; tc = np.array(GB.COL)[(s.meia[i, 0] * 977).astype(int) % len(GB.COL)]; vv_ = (alto - z) * 2; vv_ = np.where(s.meia[i, 1] > .5, vv_, alto * 2 - vv_); pele = GB.pega(tc, (X - e) * 2, vv_, la * 2, alto * 2, 22., 30., face); cv_ = pele * .76 * ((.40 + .60 * liso(-.02, .50, t)) * (.93 + .14 * sai))[..., None] * (1 + 1.15 * S) + 26 * S * np.where(face, .35 + .65 * liso(.0, .3, t), .25)[..., None]; c = (np.where(face[..., None], cv_, c) if s.pele else c).astype(np.float32); del pele, cv_, vv_, tc
        # rachaduras em losango dentro das colunas: traço escuro com a quina de baixo clara
        _, _, w1, b1 = _celulas(X + 15 * _quebra(Y + 1.7 * X, 71, s.sem + 21), Y + 34 * _quebra(X, 47, s.sem + 23), 54, 168, s.sem + 22, .47); viva = face & (w1[..., 0] < .55) & (t < .90 - .25 * w1[..., 1]); gr = .55 + .9 * w1[..., 2]; c = np.where((viva & (b1 < gr))[..., None], c * .50, c); c = np.where((viva & (b1 >= gr) & (b1 < gr + 1.9) & (w1[..., 1] < .75))[..., None], c * 1.36 + 7, c); c = np.where((viva & (b1 >= gr + 1.9))[..., None], c * (.86 + .28 * w1[..., 2:3]), c)
        # aro: uma fileira de blocos cortados; ao norte seguem as colunas, nos lados e no sul seguem o contorno
        if len(yy):
            nx_, ny_ = xx[j_], yy[j_]; ft = face[ny_, nx_]; ft = cv2.GaussianBlur(ft.astype(np.float32), (0, 0), 6 * q) > .5; fn = ft & (cv2.GaussianBlur(((alto - z)[ny_, nx_] < 9).astype(np.float32), (0, 0), 6 * q) > .5); Xn, Yn = X[ny_, nx_], Y[ny_, nx_]; i2 = i[ny_, nx_]; jn = np.minimum(de0[ny_, nx_], dd0[ny_, nx_]); u = am(s.arc, Xn, Yn) if 0 else s.arc[np.clip((Yn / 2).astype(int), 0, s.h - 1), np.clip((Xn / 2).astype(int), 0, s.w - 1)]; u = np.where(ft, Yn + 7000, u); ic = np.clip(np.searchsorted(s.c, u.ravel()).reshape(u.shape) - 1, 0, len(s.c) - 2); ja = np.minimum(u - s.c[ic], s.c[ic + 1] - u).astype(np.float32); jd = np.where(fn, jn, ja); bl_ = np.where(fn, i2 + len(s.c), ic); vb = s.vb[bl_]
            # cada bloco: um pouco torto em relação ao vizinho; face clara, lado de fora em sombra, lateral à mostra na emenda
            us = cv2.GaussianBlur(u.astype(np.float32), (0, 0), 5 * q); u = np.where(np.abs(us - u) < 9, us, u); ic = np.clip(np.searchsorted(s.c, u.ravel()).reshape(u.shape) - 1, 0, len(s.c) - 2); ja = np.minimum(u - s.c[ic], s.c[ic + 1] - u).astype(np.float32); jd = np.where(fn, jn, ja); vb = s.vb[np.where(fn, i2 + len(s.c), ic)]
            sul = liso(.25, .75, dy) * ~fn; cp = np.where(fn, la[ny_, nx_], (s.c[ic + 1] - s.c[ic])).astype(np.float32); po = np.where(fn, de0[ny_, nx_], u - s.c[ic]).astype(np.float32); me = po - cp / 2; tor = (vb[..., 2] - .5) * np.where(fn, .05, np.where(ft, 0., .13)); di = np.where(fn, 0, 3.5 * vb[..., 1] + np.maximum(0, tor * me)); larg = (np.where(fn, 38, 42) * (1 - sul) + 57 * sul) * (.90 + .20 * vb[..., 0]) + tor * me * 1.5
            ch = 11 + 9 * vb[..., 1]; larg = larg - np.maximum(0, ch - jd) * .75; tn = (BASE_ * .42 + LUZ_ * .58) * (1 + .07 * fn - .05 * sul)[..., None]; tn = tn * (.94 + .12 * vb[..., :1]) * (.93 + .14 * kv[..., :1]) * (1 + 1.10 * S) + 18 * S          # as mesmas cores e a mesma resposta à luz do paredão
            rel = (d - di) / np.maximum(larg - di, 1); qb = _quebra(po + 90 * vb[..., 0], 17, s.sem + 33); bx_ = rel > (.60 + .10 * qb) - .16 * (me * (vb[..., 0] - .5) > 0); q_ = np.where(bx_[..., None], tn * .70, tn); cu = (np.abs(me - (vb[..., 0] - .5) * cp * .5 - (d - 20) * (vb[..., 2] - .5) * 1.6)); q_ = np.where((((me - (vb[..., 0] - .5) * cp * .5 - (d - 20) * (vb[..., 2] - .5) * 1.6) > 0) & (cp > 78))[..., None], q_ * .88, q_); q_ = np.where(((cu < .8) & (cp > 78) & (vb[..., 1] > .55))[..., None], tn * .42, q_)
            _, _, w2, b2 = _celulas(X + 9 * _quebra(Y, 29, s.sem + 41), Y + 9 * _quebra(X, 31, s.sem + 42), 62, 54, s.sem + 43, .46); vv = (w2[..., 0] < .62) & (d > di + 5) & (d < larg - 4); q_ = np.where((vv & (b2 < .55 + .5 * w2[..., 2]))[..., None], q_ * .50, q_); q_ = np.where((vv & (b2 >= .55 + .5 * w2[..., 2]) & (b2 < 2.3))[..., None], q_ * 1.30 + 5, q_)          # rachaduras com a quina clara, como na parede
            lt_ = (po < 9 + 5 * vb[..., 2] + rel * 7) & ~fn; q_ = np.where(lt_[..., None], tn * .56, q_); q_ = np.where(((np.abs(po - (9 + 5 * vb[..., 2] + rel * 7)) < .9) & ~fn)[..., None], tn * 1.12, q_); q_ = np.where(((d > di + 2.4) & (d < di + 5.0) & ~lt_)[..., None], tn * 1.20, q_)
            # pele da fachada no aro: o alto do bloco dela fica sempre para cima na tela
            ld = ft & ~fn; ru = s.rumo[ic]; ta = s.tan[ic]; hor = np.where(fn, True, np.where(ld, False, np.abs(ru[..., 1]) > .62)); La = cp * 2; Lb = np.maximum(larg - di, 8) * 2; pa_ = np.where(ld, True, np.where(hor, ta[..., 0] > 0, ta[..., 1] > 0)) | fn; al_ = np.where(pa_, po * 2, La - po * 2); de_ = np.where(fn, False, np.where(ld, dx > 0, np.where(hor, ru[..., 1] > 0, ru[..., 0] > 0))); be_ = np.where(de_, (d - di) * 2, Lb - (d - di) * 2)
            sm_ = (vb[..., 1] * 997).astype(int); tl = np.where(vb[..., 0] > .84, np.array(GB.MUSGO)[sm_ % 2], np.array(GB.LISO)[sm_ % len(GB.LISO)]); q_ = GB.pega(tl, np.where(hor, al_, be_), np.where(hor, be_, al_), np.where(hor, La, Lb), np.where(hor, Lb, La), 26., None, sobe & (d < 110)) * (.95 + .12 * vb[..., 2:3]) * (1 + 1.10 * S) + 18 * S
            q_ = np.where((jd < 1.3 + .07 * np.maximum(0, d - di))[..., None], TRACO, q_); q_ = np.where((d < np.where(fn, .9, di + 2.4))[..., None], TRACO, q_); q_ = np.where((d > larg - 2.6)[..., None], TRACO * 1.4, q_); q_ = np.where((d > larg)[..., None], BREU, q_); c = np.where(sobe[..., None], q_, c); fim = d > larg
        else: c = np.where(sobe[..., None], BREU, c); fim = np.ones_like(face)
        # quina de cima: friso claro contínuo; fendas em cunha; traço no pé
        at = alto - z; fr = face & (at < 2.4 + 1.2 * v[..., 0]); c = np.where(fr[..., None], np.minimum(LUZ_ * 1.30 * (1 + .8 * S), 255), c); c = np.where((face & (at < 1.3))[..., None], TRACO, c)
        lgf = lambda j: s.lg[j] * (.55 + .75 * t) * (1 + .5 * s._k(s.kn, (j * 7 + 3) % len(s.b), Y, 37.)); de, dd = X - e, d_ - X; fe = (de < lgf(i) * .5) | (dd < lgf(i + 1) * .5); br = (de < lgf(i) * .5 + 2.4) & ~fe & (s.lg[i] > 4); c = np.where((face & br)[..., None], c * 1.20, c)
        pm = .30 + .4 * s.meia[i, 0] + .10 * s._k(s.kn, (i * 5 + 1) % len(s.b), Y, 31.); t0 = .30 + .5 * s.meia[i, 1]; tem = (s.meia[i, 2] < .30) & (la > 58); baixo = s.meia[i, 1] > .55; ex = np.where(baixo, t0 - t, t - t0); lm = np.clip(ex * 13, 0, 4.2); fm = tem & (np.abs(p - pm) * la < lm * .5) & (lm > .8); fml = tem & (lm > .8) & ((p - pm) * la > lm * .5) & ((p - pm) * la < lm * .5 + 1.8); c = np.where((face & fml)[..., None], c * 1.22, c)
        c = np.where((face & (fe | fm))[..., None], TRACO, c); c = np.where((face & (z < 2.6))[..., None], TRACO, c)
        lu = np.maximum(am(s.div, X, Y, 16.), .3); c = np.where((sobe & fim)[..., None], c, c / lu * 1.16)
        A = (face | sobe).astype(np.float32); o = np.dstack([c * A[..., None], A]).astype(np.float32)[mg * q:(mg + H_) * q, mg * q:(mg + W) * q]; o = cv2.resize(o, (W, H_), interpolation=cv2.INTER_AREA); return np.clip(o[..., :3] / np.maximum(o[..., 3:], 1e-3), 0, 255), o[..., 3].copy()
def chao_liso(n, sem):
    """piso dessaturado e quieto: terra em dois tons quase iguais e poucas lajes poligonais; emenda nas bordas (n múltiplo dos passos)"""
    q = 2; Y, X = np.mgrid[0:n * q, 0:n * q].astype(np.float32); X, Y = (X + .5) / q, (Y + .5) / q
    def cel(sx, sy, sm):
        nx, ny = int(n / sx), int(n / sy); r = np.random.default_rng(sm); g = r.uniform(-.4, .4, (ny, nx, 2)).astype(np.float32); v = r.random((ny, nx, 4)).astype(np.float32); from scipy.spatial import cKDTree; P = np.array([((a + .5 + g[b % ny, a % nx, 0]) * sx, (b + .5 + g[b % ny, a % nx, 1]) * sy, (b % ny) * nx + a % nx) for b in range(-2, ny + 2) for a in range(-2, nx + 2)]); K = np.array([1 / sx, 1 / sy]); d, i = cKDTree(P[:, :2] * K).query(np.stack([X.ravel(), Y.ravel()], 1) * K, k=2, workers=-1); s = (d[:, 1] ** 2 - d[:, 0] ** 2) / (2 * np.hypot(*((P[i[:, 0], :2] - P[i[:, 1], :2]) * K * K).T) + 1e-9); o = P[i[:, 0]]; return v.reshape(-1, 4)[o[:, 2].astype(int)].reshape(n * q, n * q, 4), s.reshape(n * q, n * q), (X.ravel() - o[:, 0]).reshape(n * q, n * q), (Y.ravel() - o[:, 1]).reshape(n * q, n * q)
    g1 = 1 / .61; terra = np.array([46, 44, 55], np.float32) * g1; laje = np.array([56, 53, 66], np.float32) * g1; v, _, _, _ = cel(192, 128, sem + 1); c = terra * (1 + .07 * (v[..., :1] > .5)); v, b, ox, oy = cel(96, 64, sem + 2); L_ = v[..., 0] < .36; folga = 3 + 5 * v[..., 1]; den = L_ & (b > folga); lado = -(ox / 96 + oy / 64)
    c = np.where((L_ & (b > folga - 2.2))[..., None], terra * .70, c); c = np.where(den[..., None], laje * (.95 + .10 * v[..., 2:3]), c); c = np.where((den & (b < folga + 2.0) & (lado > .10))[..., None], laje * 1.17, c); c = np.where((den & ((ox * (v[..., 3] - .5) * 2 + oy * .7) > 9))[..., None], c * .93, c)
    v, b, ox, oy = cel(32, 32, sem + 3); pq = (v[..., 0] < .055) & (np.hypot(ox, oy * 1.4) < 4 + 5 * v[..., 1]) & (b > 1); c = np.where((pq & (oy > 1.2))[..., None], terra * .72, np.where(pq[..., None], laje * 1.12, c)); return np.clip(cv2.resize(c.astype(np.float32), (n, n), interpolation=cv2.INTER_AREA), 0, 255)
def estaca(C, A, x0, y0, cx, cy, l, w, r, luz, div):
    """estalagmite facetada: três planos chapados e contorno, como as da folha"""
    n = int(r.integers(3, 5)); ts = np.concatenate([[0], np.sort(r.uniform(.22, .85, n - 1)), [1]]); hw = np.array([0] + [w * (t ** 1.05) * r.uniform(.86, 1.1) for t in ts[1:]]); xs = cx + np.array([r.uniform(-2, 2) * (1 - t) for t in ts]); ys = cy - l + ts * l; m1 = xs - hw * r.uniform(.25, .5); m2 = xs + hw * r.uniform(.2, .45)
    L = np.ones(3, np.float32); lad = [0., 0., 0.]
    for v3, c3 in luz: L = L + c3 * .5 * max(0, .3 + v3[2]); lad[0] += float(c3.max()) * max(0, -v3[0]); lad[2] += float(c3.max()) * max(0, v3[0])
    if not (-60 < cx - x0 < A.shape[1] + 60 and -30 < cy - y0 < A.shape[0] + 130): return
    def mk(p, cor):
        m = np.zeros(A.shape, np.uint8); cv2.fillPoly(m, [np.round((np.array(p) - [x0, y0]) * 16).astype(np.int32)], 255, cv2.LINE_AA, 4); m = m.astype(np.float32) / 255; C[:] = C * (1 - m[..., None]) + np.array(cor, np.float32) * m[..., None]; A[:] = np.maximum(A, m)
    f = lambda c, g: np.minimum(c * (L * .62 + .38 * L.mean()) * g / div, 255); E, D = np.stack([xs - hw, ys], 1), np.stack([xs + hw, ys], 1); M1, M2 = np.stack([m1, ys + (ts == 1) * w * .22], 1), np.stack([m2, ys + (ts == 1) * w * .22], 1); ct = np.array([cx, cy - l * .4]); fo = np.concatenate([E, M1[-1:], M2[-1:], D[::-1]]); mk(np.concatenate([E + [-2.4, 0], [M1[-1] + [0, 2.4], M2[-1] + [0, 2.4]], D[::-1] + [2.4, 0], [[xs[0], ys[0] - 4]]]), TRACO)
    mk(np.concatenate([E, M1[::-1]]), f(LUZ_ * 1.28, 1 + .25 * lad[0])); mk(np.concatenate([M1, M2[::-1]]), f(BASE_ * 1.30, 1.05)); mk(np.concatenate([M2, D[::-1]]), f(SOMBRA_ * 1.45, 1 + .5 * lad[2]))
    j = int(r.integers(1, n)); mk([M1[j], M2[j], (M1[j + 1] * .4 + M2[j + 1] * .6)], f(BASE_ * .80, 1.))
def bloco(C, A, x0, y0, pts, sem, tons_=None, musgo=0., luz=None, div=None, contra=None, brilho=None):
    """pedra talhada no estilo da folha: contorno, planos chapados, quina de cima clara; contra=(x, y): abertura atrás, a quina virada para lá estoura em luz (vai para brilho)"""
    a, b = np.floor(pts.min(0)).astype(int) - 3, np.ceil(pts.max(0)).astype(int) + 4; q = 3
    if b[0] <= x0 or b[1] <= y0 or a[0] >= x0 + A.shape[1] or a[1] >= y0 + A.shape[0]: return
    m = np.zeros(((b[1] - a[1]) * q, (b[0] - a[0]) * q), np.uint8); cv2.fillPoly(m, [np.int32((pts - a) * q)], 1); d = cv2.GaussianBlur(cv2.distanceTransform(np.pad(m, 1), cv2.DIST_L2, 5)[1:-1, 1:-1] / q, (0, 0), 1.2 * q); gx, gy = cv2.Sobel(d, cv2.CV_32F, 1, 0, scale=q / 8), cv2.Sobel(d, cv2.CV_32F, 0, 1, scale=q / 8)          # aponta para dentro
    Y, X = np.mgrid[0:m.shape[0], 0:m.shape[1]].astype(np.float32); X, Y = (X + .5) / q + a[0], (Y + .5) / q + a[1]; r = np.random.default_rng(sem); o = r.uniform(0, 4000, 2); tm = float(np.clip(min(b - a) * .55, 14, 46)); cx, cy, v, bo = _celulas(X + o[0], Y + o[1], tm, tm * 1.15, 77, .46)
    L_, B_, S_ = tons_ or (LUZ_, BASE_, SOMBRA_); beira = np.minimum(8., tm * .26); al = (d < beira + 3 * v[..., 0]); t = .52 + (v[..., 1] - .5) * .55 + np.where(al, .55 * np.clip(gy, -1, 1) + .22 * np.clip(gx, -1, 1), 0) - .20 * ((Y - a[1]) / (b[1] - a[1]) > .72); t = np.floor(np.clip(t, 0, 1) * 5 + .5) / 5
    c = np.where((t < .5)[..., None], S_ + (B_ - S_) * (t * 2)[..., None], B_ + (L_ - B_) * (t * 2 - 1)[..., None]) * r.uniform(.94, 1.06); rs = (bo < .8) & (v[..., 2] < .5) & ~al; c = np.where(rs[..., None], c * .55, c); c = np.where(((bo >= .8) & (bo < 1.9) & (v[..., 2] < .5) & ~al)[..., None], c * 1.22, c)
    G_ = np.ones(3, np.float32)
    if luz is not None:
        ct = pts.mean(0)
        for v3, c3 in luz: G_ = G_ + (np.asarray(c3, np.float32) ** 1.3) * .75
    c = c * G_
    if musgo > 0:
        tp = np.full(m.shape[1], 0.); tp = np.argmax(m, 0) / q; pf = (Y - a[1]) - tp[None]; lim = (b[1] - a[1]) * musgo * .55 + 5 * _quebra(X, 5.5, sem % 997) + 3.5 * _quebra(X, 2.7, sem % 991); g = (pf < lim) & (m > 0); cl = pf < lim * .5; c = np.where(g[..., None], np.where(cl[..., None], np.float32([112, 142, 52]), np.float32([72, 100, 42])) * (.62 + .38 * np.minimum(G_, 1.6)), c); c = np.where((g & (pf > lim - 1.6))[..., None], np.float32([34, 46, 28]), c)
    c = np.where((d < 2.1)[..., None], TRACO, c); c = c / div * 1.16 if div is not None else c
    def cola(C, A, c, k):
        z = cv2.resize(np.dstack([c * k[..., None], k]).astype(np.float32), (b[0] - a[0], b[1] - a[1]), interpolation=cv2.INTER_AREA); X0, Y0, X1, Y1 = max(0, a[0] - x0), max(0, a[1] - y0), min(A.shape[1], b[0] - x0), min(A.shape[0], b[1] - y0); s = (slice(Y0, Y1), slice(X0, X1)); z = z[Y0 + y0 - a[1]:Y1 + y0 - a[1], X0 + x0 - a[0]:X1 + x0 - a[0]]; k = z[..., 3:]; an = A[s][..., None]; so = k + an * (1 - k); C[s] = (np.clip(z[..., :3], 0, 255 * np.maximum(k, 1e-3)) + C[s] * an * (1 - k)) / np.maximum(so, 1e-4); A[s] = so[..., 0]
    cola(C, A, c, (m > 0).astype(np.float32))
    if contra is not None:
        vx, vy = contra[0] - X, contra[1] - Y; n = np.hypot(vx, vy) + 1e-3; f = -(gx * vx + gy * vy) / n / (np.hypot(gx, gy) + 1e-3); k = np.where(m > 0, liso(.35, .7, f) * (liso(.8, 2., d) * (1 - liso(3.4, 5.2 + 2 * v[..., 0], d)) + .28 * (1 - liso(4, 17, d))), 0); cola(brilho[0], brilho[1], np.zeros(m.shape + (3,), np.float32) + np.float32([255, 230, 168]), np.clip(k, 0, 1).astype(np.float32))
def _cola(C, A, x0, y0, a, c, k, q):
    h, w = k.shape; z = cv2.resize(np.dstack([c * k[..., None], k]).astype(np.float32), (w // q, h // q), interpolation=cv2.INTER_AREA); X0, Y0, X1, Y1 = max(0, a[0] - x0), max(0, a[1] - y0), min(A.shape[1], a[0] + w // q - x0), min(A.shape[0], a[1] + h // q - y0)
    if X0 >= X1 or Y0 >= Y1: return
    s = (slice(Y0, Y1), slice(X0, X1)); z = z[Y0 + y0 - a[1]:Y1 + y0 - a[1], X0 + x0 - a[0]:X1 + x0 - a[0]]; k = np.clip(z[..., 3:], 0, 1); an = A[s][..., None]; so = k + an * (1 - k); C[s] = (np.clip(z[..., :3], 0, 255 * np.maximum(k, 1e-3)) + C[s] * an * (1 - k)) / np.maximum(so, 1e-4); A[s] = so[..., 0]
def massa(C, A, x0, y0, m, div=None):
    """massa alta de rocha lascada, atrás do paredão: poucos planos grandes, quina clara e contorno. m: dict(esq, dir: linhas laterais de cima para baixo; topo: crista; sem)"""
    pts = np.concatenate([m['topo'], m['dir'], m['esq'][::-1]]); q = 3; a, b = np.floor(pts.min(0)).astype(int) - 4, np.ceil(pts.max(0)).astype(int) + 5
    if b[0] <= x0 or b[1] <= y0 or a[0] >= x0 + A.shape[1] or a[1] >= y0 + A.shape[0]: return
    r = np.random.default_rng(m['sem']); sh = ((b[1] - a[1]) * q, (b[0] - a[0]) * q); M = np.zeros(sh, np.uint8); cv2.fillPoly(M, [np.int32((pts - a) * q)], 1); c = np.zeros(sh + (3,), np.float32) + np.float32([66, 62, 66]); E, D, T = m['esq'], m['dir'], m['topo']; P2 = lambda p: np.int32((np.array(p) - a) * q)
    n = len(E); tt = np.linspace(0, 1, n)[:, None]; lin = lambda u, am: E * (1 - u) + D * u + np.stack([np.interp(tt[:, 0], np.linspace(0, 1, 5), r.normal(0, am, 5)), np.zeros(n)], 1); u1, u2 = r.uniform(.28, .44), r.uniform(.62, .80); L1, L2 = lin(u1, 5), lin(u2, 5); up_ = lambda L: np.concatenate([[L[0] - [0, 60]], L])
    pl = lambda p, cor: cv2.fillPoly(c, [P2(p)], tuple(float(v) for v in cor)); claro, medio, esc = (np.array(v, np.float32) * r.uniform(.93, 1.07) for v in ((80, 77, 85), (62, 60, 68), (39, 37, 44)))
    pl(np.concatenate([up_(E - [6, 0]), up_(L1)[::-1]]), claro); pl(np.concatenate([up_(L1), up_(L2)[::-1]]), medio); pl(np.concatenate([up_(L2), up_(D + [6, 0])[::-1]]), esc)
    k = lambda L, t: np.array([np.interp(t, tt[:, 0], L[:, 0]), np.interp(t, tt[:, 0], L[:, 1])]); f1, f2, f3 = r.uniform(.30, .46), r.uniform(.52, .68), r.uniform(.80, .96)
    pl([k(E, f1) - [6, 0], k(L1, f1 + .10), k(L1, f3), k(E, f3) - [6, 0]], claro * .80); pl([k(E, f1 + .04), (k(E, f1) + k(L1, f1)) / 2, k(L1, f2), (k(E, f3) + k(L1, f3)) / 2], np.array([92, 85, 82]))          # lasca quente
    pl([k(L1, f1), k(L2, f2), k(L2, 1), k(L1, 1)], medio * .78); pl([k(L1, f1 + .05), (k(L1, f1) + k(L2, f2)) / 2, k(L2, f2 + .1), (k(L1, f3) + k(L2, f3)) / 2, k(L1, f2)], medio * 1.10)
    c = cv2.GaussianBlur(c, (0, 0), .8 * q); Y = np.linspace(0, 1, sh[0])[:, None, None]; c = c * (1.10 - .40 * Y ** 1.5)
    ln = lambda p, cor, w: cv2.polylines(c, [P2(p)], False, tuple(float(v) for v in cor), max(1, int(round(w * q))), cv2.LINE_AA); tr = (19, 17, 21); cr = [k(L1, f1), (k(L1, f1) + k(L2, f2)) / 2 + r.normal(0, 3, 2), k(L2, f2)]
    ln(np.array(cr) + [0, 1.6], (112, 105, 104), .8); ln(cr, tr, 1.1); ln(L2[n // 5:] + [-1.5, 0], (96, 90, 92), .8); ln(L2[n // 5:], tr, 1.1); ln(np.concatenate([[k(E, f1)], [(k(E, f1) + k(L1, f1 + .1)) / 2], [k(L1, f1 + .10)]]), tr, .9); ln(L1[:int(n * f2)] + [1.2, 0], (108, 101, 101), .9)
    ln(T + [0, 3.4], (124, 118, 120), 1.6); ln(E + [2.6, 0], (112, 106, 107), 1.1); ln(np.concatenate([T, D, E[::-1], T[:1]]), tr, 3.4)
    _cola(C, A, x0, y0, a, c if div is None else c / div * 1.16, M.astype(np.float32), q)
def bisel(C, A, x0, y0, pts, sem, ton=(100, 97, 108), musgo=0., contra=None, brilho=None, canto=6., div=None, topo_claro=1.):
    """bloco lavrado: cantos redondos, chanfro em volta (claro em cima, escuro embaixo), face lisa; a quina virada para a abertura fica dourada"""
    q = 3; a, b = np.floor(pts.min(0)).astype(int) - 4, np.ceil(pts.max(0)).astype(int) + 5
    if b[0] <= x0 or b[1] <= y0 or a[0] >= x0 + A.shape[1] or a[1] >= y0 + A.shape[0]: return
    r = np.random.default_rng(sem); M = np.zeros(((b[1] - a[1]) * q, (b[0] - a[0]) * q), np.uint8); cv2.fillPoly(M, [np.int32((pts - a) * q)], 1); k = int(canto * q) * 2 + 1; M = cv2.morphologyEx(M, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))); d = cv2.distanceTransform(np.pad(M, 1), cv2.DIST_L2, 5)[1:-1, 1:-1] / q; ds = cv2.GaussianBlur(d, (0, 0), 1.6 * q); gx, gy = cv2.Sobel(ds, cv2.CV_32F, 1, 0, scale=q / 8), cv2.Sobel(ds, cv2.CV_32F, 0, 1, scale=q / 8); nn = np.hypot(gx, gy) + 1e-3; gx, gy = gx / nn, gy / nn
    Y, X = np.mgrid[0:M.shape[0], 0:M.shape[1]].astype(np.float32); X, Y = (X + .5) / q + a[0], (Y + .5) / q + a[1]; v = (Y - pts[:, 1].min()) / np.ptp(pts[:, 1]); ton = np.array(ton, np.float32) * r.uniform(.94, 1.06); bv = 8.5 + 1.6 * _quebra(X + Y, 13, sem % 997); lu = .5 + .5 * gy + .22 * gx; c = ton * (1.04 - .20 * v)[..., None]; j = r.uniform(.3, .7); c = np.where((((X - pts[:, 0].min()) / np.ptp(pts[:, 0]) - j) * .8 + v > .72 + .06 * _quebra(X, 11, sem % 991))[..., None], c * .86, c)
    c = np.where((d < bv)[..., None], ton * (.62 + .66 * topo_claro * np.floor(np.clip(lu, 0, 1) * 4 + .5) / 4)[..., None], c); c = np.where(((d >= bv) & (d < bv + 1.4) & (lu > .35))[..., None], ton * 1.36, c)
    if contra is not None:
        vx, vy = contra[0] - X, contra[1] - Y; f = -(gx * vx + gy * vy) / (np.hypot(vx, vy) + 1e-3); kk = liso(.45, .72, f) * (M > 0) * (d > 2.); g = kk * np.where(d < bv + 1, 1., .42 * np.exp(-np.maximum(0, d - bv) / 7)); _cola(brilho[0], brilho[1], x0, y0, a, np.zeros(M.shape + (3,), np.float32) + np.float32([246, 224, 164]), np.clip(g * .92, 0, 1), q)
    if musgo > 0:
        tp = np.argmax(M, 0) / q; pf = (Y - a[1]) - tp[None]; lim = 6 + np.ptp(pts[:, 1]) * musgo * .42 + 4.5 * _quebra(X, 5.5, sem % 983) + 3 * _quebra(X, 2.6, sem % 977); g = (pf < lim) & (pf > 1.5) & (M > 0); c = np.where(g[..., None], np.where((pf < lim * .55)[..., None], np.float32([104, 134, 56]), np.float32([70, 98, 44])), c); c = np.where((g & (pf > lim - 1.6))[..., None], np.float32([38, 50, 28]), c)
    c = np.where((d < 2.0)[..., None], TRACO, c); _cola(C, A, x0, y0, a, c if div is None else c / div * 1.16, M.astype(np.float32), q)
