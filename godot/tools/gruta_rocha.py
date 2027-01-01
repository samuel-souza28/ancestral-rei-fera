"""Rocha das cavernas: cada pedra é um sólido talhado (interseção de planos), com normal por ponto, e recebe a luz de verdade dos cristais, tochas e cogumelos.
Regras tiradas do estudo de 29/12 (imagem do Samuel, Pixel Logic cap. 3 e 7, guia de luz 2D da Unity, Slynyrd 43, DJ Fenix):
 parede = coroa de blocos altos com a face de cima clara + corpo de pedras ovais em pé + pé de pedras maiores que avançam no chão; vão escuro entre elas (oclusão);
 formas limpas em poucos tons, sem ruído; sombra puxa para o azul, luz para a cor da fonte; o breu nunca é preto puro e engole as pedras aos poucos; chão com menos contraste que a parede."""
import cv2, numpy as np
from scipy.ndimage import gaussian_filter1d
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
        s._encontros()
    MURETA = 32       # altura das pedras da borda: sul e diagonais tapam os pés de quem está atrás (Samuel, 31/12)
    ARO = 54          # largura da borda do chão de cima; o paredão de baixo só começa depois dela
    ENC = []          # encostas: paredes que descem da fita de pedras e dão a volta nas quinas (ver encosta)
    SAIDA = 1
    LATERAL = True          # False: como era antes da 2.2.1 (serve só para saber o que mudou)
    NAO_LAT = []          # retângulos (x0, x1, y0, y1) onde a borda em zigue-zague guarda todas as lajes
    SEM_PAREDE = []          # retângulos onde a rocha só tem a fita de pedras, sem paredão embaixo
    def _encontros(s):
        """onde duas cavernas se encostam (Samuel, 31/12): a borda do chão de cima fica inteira e o paredão desce a partir dela, seguindo a curva"""
        F = cv2.GaussianBlur(s.F.astype(np.float32), (0, 0), 1.1) > .5; h, w = F.shape; B, Hm = s.ARO / 2, s.H / 2
        T = np.zeros((h, w), np.float32); c = np.full(w, 9999, np.float32)          # espessura da rocha na coluna, entre o chão de cima e o de baixo
        for y in range(h): c = np.where(F[y], 0, c + 1); T[y] = c
        ab = np.full((h, w), 9999, np.float32); c = np.full(w, 9999, np.float32); t = c.copy()
        for y in range(h - 1, -1, -1): t = np.where(F[y], 9999, np.where(c == 0, T[y], t)); c = np.where(F[y], 0, c + 1); T[y] = t; ab[y] = c
        r_ = np.full(w, 9999, np.float32); Fs = np.zeros((h, w), bool)          # chão que tem rocha logo abaixo: é o de cima
        for y in range(h - 1, -1, -1): r_ = np.where(F[y], r_ + 1, 0); Fs[y] = F[y] & (r_ < 34)
        # lateral de um paredão (Samuel, 31/12): ali a parede vai inteira até a quina, sem laje de borda descendo por ela
        g_ = cv2.GaussianBlur(F.astype(np.float32), (0, 0), 9); gx, gy = np.abs(cv2.Sobel(g_, cv2.CV_32F, 1, 0)), cv2.Sobel(g_, cv2.CV_32F, 0, 1); ing = gx > 1.15 * np.abs(gy)
        esp = np.zeros((h, w), np.float32); c = np.zeros(w, np.float32)          # quanto de rocha há logo abaixo deste chão
        for y in range(h - 1, -1, -1): c = np.where(F[y], np.where((y + 1 < h) & ~F[min(y + 1, h - 1)], ab[min(y + 1, h - 1)], c), 0); esp[y] = c
        ja = np.ones((h, w), bool)
        for a_, b_, c_, d_ in s.NAO_LAT: ja[c_ // 2:d_ // 2, a_ // 2:b_ // 2] = False
        bei = ja & Fs & ~cv2.erode(F.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool); lat = cv2.dilate((bei & ((ing & (esp < Hm)) | (esp < .42 * Hm)) & s.LATERAL).astype(np.uint8), np.ones((5, 5), np.uint8)); nl, lb, st, _ = cv2.connectedComponentsWithStats(lat)          # só quina de parede alta; saliência pequena continua com a sua laje
        vale_ = np.zeros(nl, bool); np.maximum.at(alt_ := np.zeros(nl, np.float32), lb[bei], esp[bei]); vale_[1:] = alt_[1:] > .50 * Hm; lat = cv2.dilate((vale_[lb] & (lat > 0)).astype(np.uint8), np.ones((5, 5), np.uint8)) > 0; lat &= F; c = np.zeros(w, bool); cs_ = np.zeros((h, w), bool)
        for y in range(h - 1, -1, -1): c = F[y] & (lat[y] | c); cs_[y] = c
        s.LAT = cs_ & Fs; Fs = Fs & ~cs_
        du = np.minimum(cv2.distanceTransform((~Fs).astype(np.uint8), cv2.DIST_L2, 5), 4000.) if Fs.any() else np.full((h, w), 4000., np.float32)
        g = T - B - Hm; so = np.where(g < -8, 0, np.where(g < 45, g + 8, np.clip(53 - (g - 45) * .8, 0, 53))) * (T < 9000) * ~F          # rocha um pouco mais grossa que o paredão: ele cresce até a borda, e volta aos poucos ao tamanho normal
        for y in range(1, h): so[y] = np.where(F[y] & (so[y - 1] > .5), so[y - 1] - .4, so[y])
        so = np.maximum(so, 0); m = (so > 0) | (~F & (ab < Hm + 60)); so = cv2.GaussianBlur(so.astype(np.float32), (0, 0), sigmaX=9, sigmaY=2) / np.maximum(cv2.GaussianBlur(m.astype(np.float32), (0, 0), sigmaX=9, sigmaY=2), .15)
        fa = ~F & (ab < Hm + so) & (du > B); per = fa & (T < Hm + B + 60); c = np.zeros(w, np.float32); alt = np.zeros((h, w), np.float32)
        for y in range(h): c = np.where(fa[y], c + 1, 0); alt[y] = c
        t = np.zeros(w, np.float32); ant = np.zeros(w, bool)
        for y in range(h - 1, -1, -1): t = np.where(fa[y] & ~ant, alt[y], t); ant = fa[y]; alt[y] = np.where(fa[y], t, 0)
        bom = cv2.morphologyEx((fa & ((alt > 11) | ~per)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 33), np.uint8)); n, lb, st, _ = cv2.connectedComponentsWithStats(bom); bom = (bom > 0) & (st[lb, 4] > 420)          # paredão que sobrou fininho não existe: ali é só pedra de borda
        fora = fa & ~(cv2.dilate(bom.astype(np.uint8), np.ones((13, 9), np.uint8)) > 0) | (~F & (ab < Hm + so) & (du <= B) & (T < Hm + B + 60))
        for y in range(1, h): fora[y] |= fora[y - 1] & F[y] & (np.arange(w) >= 0) & (~F[max(0, y - 13)])
        for a_, b_, c_, d_ in s.SEM_PAREDE: q_ = (slice(c_ // 2, d_ // 2), slice(a_ // 2, b_ // 2)); fora[q_] |= ~F[q_]
        perto = cv2.dilate(s.LAT.astype(np.uint8), np.ones((25, 25), np.uint8)) > 0; fora &= ~perto; s.PERTO = cv2.dilate(s.LAT.astype(np.uint8), np.ones((13, 13), np.uint8)) > 0
        s.du = du * 2; s.sobe_ = (so * 2).astype(np.float32); s.sem_face = fora.astype(np.float32); s.T = np.minimum(T * 2, 4000)
        s.muda = cv2.dilate((~F & (T < Hm + B + 120) & (ab < Hm + 130)).astype(np.uint8), np.ones((9, 41), np.uint8)) > 0; print('encontros: %.1f%% da rocha' % (100 * s.muda.sum() / max(1, (~F & (ab < Hm)).sum())), flush=True)
        s.FACE = ~F & (ab < Hm + so) & (du > B) & ~fora
        s._pedras(F, Fs, (~F & (ab < Hm + so) & (du > B) & ~fora), ~F & (du <= B + 1) & (T < Hm + B + 60) & (ab < Hm + B + 60))
    def _pedras(s, F, Fs, face, faixa):
        """as pedras da borda, uma a uma: (camada, a, t, n, comprimento, curva de dentro, inclinação das duas pontas, largura, ladrilho, tom)"""
        r = np.random.default_rng(s.sem + 990); h, w = F.shape; GB = s.GB; P_ = cv2.GaussianBlur((F | face | faixa).astype(np.float32), (0, 0), 3.2) > .5; P_ |= F; dF = cv2.distanceTransform((~F).astype(np.uint8), cv2.DIST_L2, 5); L = []
        le = lambda m, q: m[np.clip(np.round(q[..., 1] / 2 - .5).astype(int), 0, h - 1), np.clip(np.round(q[..., 0] / 2 - .5).astype(int), 0, w - 1)]
        for camada, reg in ((0, P_), (1, F)):
            for c in cv2.findContours(reg.astype(np.uint8), cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)[0]:
                p = c[:, 0].astype(np.float64) * 2 + 1
                if len(p) < 40: continue
                borda = (p[:, 0] < 9) | (p[:, 0] > w * 2 - 9) | (p[:, 1] < 9) | (p[:, 1] > h * 2 - 9); q = np.stack([gaussian_filter1d(p[:, i], 5, mode='wrap') for i in (0, 1)], 1); t = np.stack([gaussian_filter1d(np.roll(q[:, i], -3) - np.roll(q[:, i], 3), 3, mode='wrap') for i in (0, 1)], 1); t /= np.hypot(t[:, 0], t[:, 1])[:, None] + 1e-9; n = np.stack([-t[:, 1], t[:, 0]], 1)
                if le(reg, q + n * 9).mean() > .5: n = -n
                if camada == 0: vale = le(dF, q) > 7                                          # coroa e pontas do paredão: longe do chão
                else: vale = ~(le(face, q + n * 7) & (n[:, 1] < .35)) | le(faixa, q + n * 9)          # borda do chão: onde não nasce paredão
                vale &= ~borda; vale = gaussian_filter1d(vale.astype(float), 4, mode='wrap') > .5
                if not vale.any(): continue
                if not vale.all(): g = int(np.argmin(vale)); q, t, n, vale = (np.roll(v, -g, 0) for v in (q, t, n, vale))
                m = np.concatenate([[0], vale.astype(int), [0]]); ini, fim = np.where(np.diff(m) == 1)[0], np.where(np.diff(m) == -1)[0]
                for i0, i1 in zip(ini, fim):
                    qq, tt, nn = q[i0:i1], t[i0:i1], n[i0:i1]
                    if camada == 0: e = 5; qq = np.concatenate([qq[:1] - tt[:1] * np.arange(e, 0, -1)[:, None] * 2, qq, qq[-1:] + tt[-1:] * np.arange(1, e + 1)[:, None] * 2]); tt = np.concatenate([tt[:1]] * e + [tt] + [tt[-1:]] * e); nn = np.concatenate([nn[:1]] * e + [nn] + [nn[-1:]] * e)
                    u = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(qq, axis=0).T))])
                    if u[-1] < 16: continue
                    an = np.unwrap(np.arctan2(tt[:, 1], tt[:, 0])); cortes = [0]; alvo = r.uniform(74, 112)
                    for k in range(1, len(qq)):
                        d = u[k] - u[cortes[-1]]
                        if d > alvo or (d > 34 and abs(an[k] - an[cortes[-1]]) > .75): cortes.append(k); alvo = r.uniform(74, 112)
                    if u[-1] - u[cortes[-1]] < 30 and len(cortes) > 1: cortes[-1] = len(qq) - 1
                    else: cortes.append(len(qq) - 1)
                    for a, b in zip(cortes, cortes[1:]):
                        A, Bp = qq[a], qq[b]; ch = Bp - A; Lc = float(np.hypot(*ch))
                        if Lc < 9: continue
                        t_ = ch / Lc; n_ = np.array([-t_[1], t_[0]]); n_ = n_ if n_ @ nn[(a + b) // 2] > 0 else -n_; o = qq[a:b + 1] - A; cu, cv_ = o @ t_, o @ n_; od = np.argsort(cu); kl, kr = [float(np.clip((v @ t_) / max(.35, v @ n_), -.7, .7)) for v in (nn[a], nn[b])]; meio = A + ch / 2 + n_ * float(np.interp(Lc / 2, cu[od], cv_[od]))
                        if camada == 1 and le(s.PERTO, A + ch / 2) and sum(bool(le(face, v + n_ * z)) for v in (A + ch * .15, A + ch / 2, A + ch * .85) for z in (10, 22)) >= 5: continue          # lateral de parede: a face vai até a quina, sem laje
                        if camada == 1 and n_[1] < -.45 and (Lc < 30 or le(face, meio + n_ * 16) or le(face, meio + n_ * 36)): continue          # pé de paredão não leva borda
                        sul = n_[1] > .5; la = 47. if camada == 0 else (54. if sul else 51.); la *= r.uniform(.97, 1.04); rn = s.MURETA * float(np.clip(n_[1], 0, 1)) if camada == 1 else 0.; rn = rn if rn > 4 else 0.; dentro = -9. if camada == 0 and n_[1] < -.4 else (-3. if camada == 0 else 1. - rn)
                        if camada == 1:
                            if le(faixa, meio + n_ * 14): la = s.ARO + 7.          # assenta em cima do paredão de baixo
                            else:                     # parede fina: cada lado fica com a sua metade
                                for z in range(20, 100, 4):
                                    if le(F, meio + n_ * z): la = min(la, z / 2 + 2); break
                        hor = abs(t_[0]) > abs(t_[1]) * .9; ti = int(r.choice(GB.MUSGO)) if r.random() < .14 else int(r.choice(GB.LISO)); L.append((camada, A, t_, n_, Lc, cu[od].astype(np.float32), cv_[od].astype(np.float32), kl, kr, float(la), dentro, ti, float(r.uniform(.93, 1.06)), hor, meio, rn))
        L.sort(key=lambda b: (b[0], b[3][1] > .2, b[14][1])); s.PED = L; s.pxy = np.array([b[14] for b in L]); print(len(L), 'pedras de borda', flush=True)
    def _aro(s, X, Y, livre):
        """cor e máscara das pedras de borda neste pedaço"""
        C = np.zeros(X.shape + (3,), np.float32); M = np.zeros(X.shape, np.uint8); x0, x1, y0, y1 = X.min(), X.max(), Y.min(), Y.max(); pas = X[0, 1] - X[0, 0]
        for k in np.where((s.pxy[:, 0] > x0 - 150) & (s.pxy[:, 0] < x1 + 150) & (s.pxy[:, 1] > y0 - 150) & (s.pxy[:, 1] < y1 + 150))[0]:
            _, A, t, n, L, cu, cv_, kl, kr, la, de, ti, tom, hor, me, rn = s.PED[k]; ra = L / 2 + la + 30; a0, a1, b0, b1 = (int(v) for v in ((me[0] - ra - x0) / pas, (me[0] + ra - x0) / pas, (me[1] - ra - y0) / pas, (me[1] + ra - y0) / pas)); sl = (slice(max(0, b0), max(0, min(X.shape[0], b1))), slice(max(0, a0), max(0, min(X.shape[1], a1)))); x, y = X[sl], Y[sl]
            if not x.size: continue
            dx, dy = x - A[0], y - A[1]; u = (dx * t[0] + dy * t[1]).astype(np.float32); v = (dx * n[0] + dy * n[1]).astype(np.float32) - np.interp(u, cu, cv_).astype(np.float32) - de; lt = la - de; e0, e1 = kl * (v + de), L + kr * (v + de); fv = v; v = v * (1 + .035 * np.sin(u * .11 + k)); f = np.minimum(np.minimum(u - e0, e1 - u), np.minimum(v, lt - v)); qn = np.minimum(np.minimum(u - e0, e1 - u) + (lt - v), 99); f = np.minimum(f, (qn - 9) * .7)
            dentro = (f > 0) & (livre[sl] | (rn > 0))
            if not dentro.any(): continue
            Lw = np.maximum(e1 - e0, 8); uu = (u - e0) / Lw * L; ua = uu if (t[0] if hor else t[1]) > 0 else L - uu; va = v if (n[1] if hor else n[0]) > 0 else lt - v; q = s.GB.pega(np.full(x.shape, ti), *((ua * 2, va * 2, np.full(x.shape, L * 2), np.full(x.shape, lt * 2)) if hor else (va * 2, ua * 2, np.full(x.shape, lt * 2), np.full(x.shape, L * 2))), 26., None, dentro) * tom; q = q if not rn else np.where((fv > lt - rn - 4)[..., None], np.where((fv < lt - rn - 1.5)[..., None], q * 1.30 + 6, q * .60), q * 1.06); q = np.where((f < 1.5)[..., None], TRACO, q); C[sl] = np.where(dentro[..., None], q, C[sl]); M[sl] |= dentro
        return C, M > 0
    def _k(s, t, i, Y, passo=104.): q = Y / passo; j = np.floor(q).astype(int); f = (q - j).astype(np.float32); return t[i, j % 256] * (1 - f) + t[i, (j + 1) % 256] * f
    def janela(s, x0, y0, W, H_, P=256, PH=512):
        e = s.SAIDA; C, A = np.zeros((H_ * e, W * e, 3), np.float32), np.zeros((H_ * e, W * e), np.float32)          # em quartos, para caber na memória
        PH = PH if H_ % PH == 0 else P
        for b in range(0, H_, PH):
            for a in range(0, W, P): q = (slice(b * e, (b + PH) * e), slice(a * e, (a + P) * e)); C[q], A[q] = s._janela(x0 + a, y0 + b, P, PH)
        return C, A
    def _janela(s, x0, y0, W, H_):
        if not (s.F[max(0, y0 // 2 - 30):(y0 + H_ + s.H + 60) // 2, max(0, x0 // 2 - 30):(x0 + W) // 2 + 30] > .5).any(): return np.zeros((H_, W, 3), np.float32) + BREU, np.ones((H_, W), np.float32)
        q = s.SS; H = s.H; mg = 84; ab = H + 150; X, Y = np.meshgrid((np.arange((W + 2 * mg) * q) + .5) / q + x0 - mg, (np.arange((H_ + mg + ab) * q) + .5) / q + y0 - mg); X, Y = X.astype(np.float32), Y.astype(np.float32)
        am = lambda a, x, y, e=2.: cv2.remap(a, (x / e - .5).astype(np.float32), (y / e - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        f = cv2.GaussianBlur(am(s.F, X, Y), (0, 0), 2.2 * q) > .5; hh, ww = f.shape
        # colunas entre fendas de linha quebrada
        i = np.clip(np.searchsorted(s.b, X.ravel()).reshape(X.shape) - 1, 1, len(s.b) - 3); bd = lambda i: s.b[i] + 6 * s._k(s.kn, i, Y); e, d_ = bd(i), bd(i + 1); i = np.where(X < e, i - 1, np.where(X >= d_, i + 1, i)); e, d_ = bd(i), bd(i + 1); la = d_ - e; p = (X - e) / la; sai = s.sai[i]
        k = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh - 1, -1, -1): c = np.where(f[y], 0, c + 1 / q); k[y] = c
        cima = np.zeros((hh, ww), np.float32); c = np.full(ww, 1e4, np.float32)
        for y in range(hh): c = np.where(f[y], c + 1 / q, 0); cima[y] = c
        de0, dd0 = X - e, d_ - X; cunha = np.minimum(1, np.minimum(p, 1 - p) / .22); pe = 3 + 12 * sai * cunha + 3 * _quebra(X, 17, s.sem + 5); jag = 10 * (sai - .6) + (s.meia[i, 1] - .5) * .12 * (X - (e + d_) / 2); z = np.where(f, -cima, k) + pe; alto = H + jag + pe; du = am(s.du, X, Y); dv = du - s.ARO - 5 * (sai - .5); alto = np.where(f, alto + am(s.sobe_, X, Y), np.minimum(alto + am(s.sobe_, X, Y), z + dv)); sf = cv2.GaussianBlur(am(s.sem_face, X, Y), (0, 0), 1.6 * q) > .5
        face = (z > 0) & (z < alto) & (cima < 40) & ~sf & ~((~f) & (k > H + 150)); alto = np.maximum(alto, 1); t = np.clip(z / alto, 0, 1); sobe = ~f & ~face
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
        # quina de cima: friso claro contínuo; fendas em cunha; traço no pé
        at = alto - z; fr = face & (at < 2.4 + 1.2 * v[..., 0]); c = np.where(fr[..., None], np.minimum(LUZ_ * 1.30 * (1 + .8 * S), 255), c); c = np.where((face & (at < 1.3))[..., None], TRACO, c)
        lgf = lambda j: s.lg[j] * (.55 + .75 * t) * (1 + .5 * s._k(s.kn, (j * 7 + 3) % len(s.b), Y, 37.)); de, dd = X - e, d_ - X; fe = (de < lgf(i) * .5) | (dd < lgf(i + 1) * .5); br = (de < lgf(i) * .5 + 2.4) & ~fe & (s.lg[i] > 4); c = np.where((face & br)[..., None], c * 1.20, c)
        pm = .30 + .4 * s.meia[i, 0] + .10 * s._k(s.kn, (i * 5 + 1) % len(s.b), Y, 31.); t0 = .30 + .5 * s.meia[i, 1]; tem = (s.meia[i, 2] < .30) & (la > 58); baixo = s.meia[i, 1] > .55; ex = np.where(baixo, t0 - t, t - t0); lm = np.clip(ex * 13, 0, 4.2); fm = tem & (np.abs(p - pm) * la < lm * .5) & (lm > .8); fml = tem & (lm > .8) & ((p - pm) * la > lm * .5) & ((p - pm) * la < lm * .5 + 1.8); c = np.where((face & fml)[..., None], c * 1.22, c)
        c = np.where((face & (fe | fm))[..., None], TRACO, c); c = np.where((face & (z < 2.6))[..., None], TRACO, c)
        c = np.where(sobe[..., None], BREU, c); en = np.zeros_like(f)
        for z_ in s.ENC: c, en = s._veste(c, en, X, Y, S, z_)
        ct = (slice(max(0, (mg - 4) * q), (mg + H_ + 4) * q), slice((mg - 4) * q, (mg + W + 4) * q)); cp, mp_ = s._aro(X[ct], Y[ct], ~f[ct]); pd = np.zeros_like(f); pd[ct] = mp_; c[ct] = np.where(mp_[..., None], cp * (1 + 1.10 * S[ct]) + 18 * S[ct], c[ct])
        lu = np.maximum(am(s.div, X, Y, 16.), .3); c = np.where((sobe & ~pd & ~en)[..., None], c, c / lu * 1.16)
        A = (face | sobe | pd | en).astype(np.float32); o = np.dstack([c * A[..., None], A]).astype(np.float32)[mg * q:(mg + H_) * q, mg * q:(mg + W) * q]; o = cv2.resize(o, (W * s.SAIDA, H_ * s.SAIDA), interpolation=cv2.INTER_AREA); return np.clip(o[..., :3] / np.maximum(o[..., 3:], 1e-3), 0, 255), o[..., 3].copy()
    def contorno(s, b):
        """as quatro beiradas de uma pedra de borda, no chão do jogo"""
        _, A, t, n, L, cu, cv_, kl, kr, la, de, _, _, _, me, rn = b; u = np.linspace(0, L, max(4, int(L / 9) + 2)); c = np.interp(u, cu, cv_); g = 6.
        def P(v): v = np.broadcast_to(np.asarray(v, float), u.shape); return A + t * (u + (kl + (kr - kl) * u / L) * v)[:, None] + n * (c + v)[:, None]
        i, e = P(de + .5), P(la - .5); i[0], i[-1] = P(de + g)[0], P(de + g)[-1]; e[0], e[-1] = P(la - g)[0], P(la - g)[-1]; return np.concatenate([i, e[::-1]])
    def quina(s, C, A, x0, y0):
        """a parede vira a quina (Samuel, 31/12: sem isto parecia um papel cortado): face lateral na sombra, em facetas empilhadas, aresta clara e beirada irregular; some no alto e abre para o pé"""
        q = 2; h, w = A.shape; m = 60; Hm = s.H; ax, bx, ay, by = max(0, (x0 - m) // 2), (x0 + w + m) // 2 + 1, max(0, (y0 - m) // 2), (y0 + h + m + Hm + 80) // 2
        L_ = s.LAT[ay:by, ax:bx]; F_ = s.F[ay:by, ax:bx] > .5
        if not L_.any(): return C, A
        HH, WW = L_.shape; gr = np.zeros(WW, np.float32) + 999; ab = np.zeros((HH, WW), np.float32)          # altura até o pé
        for y in range(HH - 1, -1, -1): gr = np.where(F_[y], 0, gr + 2); ab[y] = gr
        dl = cv2.distanceTransform((~L_).astype(np.uint8), cv2.DIST_L2, 5) * 2; dr = cv2.distanceTransform(F_.astype(np.uint8), cv2.DIST_L2, 5) * 2; pe = cv2.dilate(np.where(F_, 0, ab) * (dl < 8), np.ones((15, 15)))
        X, Y = np.meshgrid((np.arange(w * q) + .5) / q + x0, (np.arange(h * q) + .5) / q + y0); am = lambda a: cv2.remap(a.astype(np.float32), (X / 2 - ax - .5).astype(np.float32), (Y / 2 - ay - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        f = am(F_) > .5; d = np.where(f, -am(dr), am(dl)); al = np.where(f, am(pe), am(np.where(ab > 900, 0, ab))); u = np.clip(al / Hm, 0, 1.2); X, Y = X.astype(np.float32), Y.astype(np.float32)
        es = am(cv2.Sobel(cv2.GaussianBlur(F_.astype(np.float32), (0, 0), 7), cv2.CV_32F, 1, 0)) < 0          # chão à esquerda da parede: este lado olha para a luz
        lar = (11 + 30 * np.clip(1 - u, 0, 1) ** .8) * (1 + .30 * _quebra(Y, 41, s.sem + 61)); cs = Y + .55 * X + 7 * _quebra(X, 23, s.sem + 62); B = [y0 - 260. + (y0 - 260) % 1]; r = np.random.default_rng(s.sem + 63); b = [-9000.]          # fiadas de facetas, inclinadas
        r = np.random.default_rng(s.sem + 63); b = np.concatenate([[0], np.cumsum(r.uniform(30, 62, 600))]); k = np.searchsorted(b, cs.ravel() - 0).reshape(cs.shape); k = np.clip(k, 1, 599); v = (cs - b[k - 1]) / (b[k] - b[k - 1]); t1, t2, t3 = (r.random(600)[k] for _ in range(3))
        foge = 2.5 + 8.5 * t1 * np.sin(np.pi * np.clip(v, 0, 1)) ** .5 + 5 * np.clip(1 - u, 0, 1); sil = d > -foge          # a beirada entra e sai com cada faceta
        na = sil & (d < lar) & (u < 1.02) & (am(dl) < 60) & (~f | (am(dl) < 26)); na &= ~(f & (al < 3))
        if na.sum() < 40: return C, A
        C2 = cv2.resize(C, (w * q, h * q), interpolation=cv2.INTER_LINEAR); A2 = cv2.resize(A, (w * q, h * q), interpolation=cv2.INTER_LINEAR)
        meio_ = .42 + .22 * t2; p = np.clip((d + foge) / (lar + foge), 0, 1); corta = p > meio_ + .18 * (v - .5)          # cada faceta tem dois planos
        tom = np.where(corta, .66 + .20 * t3, .40 + .14 * t2) * (1 + .16 * (v < .16)) * (.60 + .40 * np.clip(u / .35, 0, 1)); tom = tom * np.where(es, 1.38, 1.); cor = np.float32([118, 116, 132]) * tom[..., None]; ref = cv2.blur(C2, (61, 61)); cor = cor * np.clip(ref.mean(-1, keepdims=True) / 92, .75, 1.35)
        ris = (np.minimum(v, 1 - v) * (b[k] - b[k - 1]) < 1.3) | (d < -foge + 2.0) | (np.abs(lar - d) < 1.2); cor = np.where(ris[..., None], TRACO, cor); cor = np.where(((v * (b[k] - b[k - 1]) > 1.3) & (v * (b[k] - b[k - 1]) < 3.) & ~ris)[..., None], cor * 1.30 + 6, cor)
        C2 = np.where(na[..., None], cor, C2); A2 = np.where(na, 1, A2); cl = (d >= lar + 1.2) & (d < lar + 4) & ~f & (u < 1.0) & (am(dl) < 60); C2 = np.where(cl[..., None], np.minimum(C2 * 1.35 + 14, 255), C2)          # aresta iluminada
        som = np.clip(1 - (-d - foge) / 20, 0, 1) * (f & ~na & (am(dl) < 40)) * .5; C2 = np.where((som > 0)[..., None], (C2 * A2[..., None] * (1 - som[..., None]) + np.float32([16, 13, 20]) * som[..., None]) / np.maximum(A2 * (1 - som) + som, 1e-3)[..., None], C2); A2 = np.where(som > 0, A2 * (1 - som) + som, A2)
        return cv2.resize(C2.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA), cv2.resize(A2.astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
    def saia(s, C, A, x0, y0, e0=19., e1=11.):
        """espessura das pedras de borda (Samuel, 31/12: "nas curvas, perspectiva"): cada pedra é uma laje, com a face de cima clara e a lateral escura virada para o sul;
        nunca cobre outra pedra: a fileira é uma fita só. C, A: pintura já pronta; devolve as duas mudadas"""
        q = 2; h, w = A.shape; m = 70; HH, WW = (h + 2 * m) * q, (w + 2 * m) * q; ks = np.where((s.pxy[:, 0] > x0 - 170) & (s.pxy[:, 0] < x0 + w + 170) & (s.pxy[:, 1] > y0 - 170) & (s.pxy[:, 1] < y0 + h + 170))[0]
        if not len(ks): return C, A
        pol = {k: np.int32(np.round((s.contorno(s.PED[k]) - [x0 - m, y0 - m]) * q * 16)) for k in ks}; T = np.zeros((HH, WW), np.int32)
        for k in ks: cv2.fillPoly(T, [pol[k]], int(k) + 1, cv2.LINE_8, 4)
        if getattr(s, 'LAT', None) is not None and s.LATERAL:
            C1, A1 = s.quina(C, A, x0, y0); ja = cv2.resize((T[m * q:-m * q, m * q:-m * q] > 0).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)[..., None]; C = C * ja + C1 * (1 - ja); A = A * ja[..., 0] + A1 * (1 - ja[..., 0])
        B = np.pad(np.dstack([C, A]).astype(np.float32), ((m, m), (m, m), (0, 0)), mode='edge'); B = cv2.resize(B, (WW, HH), interpolation=cv2.INTER_LINEAR); O = B.copy(); py = s.pxy
        sobre = np.zeros((HH, WW), bool)
        for k in sorted(ks, key=lambda k: py[k, 1]):
            if s.PED[k][15]: continue          # mureta do sul já tem altura própria
            e = int(round((e0 if s.PED[k][0] == 0 else e1) * q)); v = pol[k] / 16.; a0, b0 = np.floor(v.min(0)).astype(int) - 4; a1, b1 = np.ceil(v.max(0)).astype(int) + 4; b1 += e; a0, b0, a1, b1 = max(0, a0), max(0, b0), min(WW, a1), min(HH, b1)
            if a1 - a0 < 4 or b1 - b0 < 4: continue
            z = np.zeros((b1 - b0, a1 - a0), np.uint8); cv2.fillPoly(z, [pol[k] - np.int32([a0 * 16, b0 * 16])], 1, cv2.LINE_AA, 4); t = T[slice(b0, b1), slice(a0, a1)]; cheia = z > 0; z = (cheia & (t == k + 1)).astype(np.uint8); z = cv2.morphologyEx(z, cv2.MORPH_OPEN, np.ones((3, 9), np.uint8)); c = np.cumsum(z, 0); dl = np.pad(c, ((e, 0), (0, 0)))[:len(c)]; var = ((c - dl) > 0) & (t != k + 1); sl = (slice(b0, b1), slice(a0, a1))
            # quanto desceu desde a beirada de cima
            prof = np.zeros(z.shape, np.float32); cc = np.full(z.shape[1], 999., np.float32)
            for y in range(len(z)): cc = np.where(z[y] > 0, 0, cc + 1); prof[y] = cc
            ou = t - 1; id_ = np.unique(t[var & (t > 0)]) - 1; deixa = (t == 0)
            for j in id_:
                if j == k: continue
                dx, dy = abs(py[j, 0] - py[k, 0]), py[j, 1] - py[k, 1]
                continue
            f = var & deixa
            if f.sum() < 30: continue
            yy, xx = np.where(f); src = np.clip(yy + b0 - np.maximum(prof[yy, xx], 1).astype(int) * 1 - ((prof[yy, xx] * .9).astype(int) + 5), 0, HH - 1); fim = np.where(t[yy, xx] == 0, e, (11 if s.PED[k][0] == 0 else 9) * q); u = prof[yy, xx] / fim
            cor = B[src, xx + a0, :3] * (.50 - .17 * u)[:, None] * np.float32([.96, .97, 1.06])
            ln = (prof[yy, xx] <= 2.2) | (prof[yy, xx] >= fim - 2.6); viz = cv2.erode(var.astype(np.uint8), np.ones((1, 5), np.uint8))[yy, xx] == 0; cor = np.where((ln | viz)[:, None], TRACO * 1.0, cor); O[b0 + yy, a0 + xx, :3] = cor; O[b0 + yy, a0 + xx, 3] = 1
            # fio claro na quina de cima
            q_ = (z > 0) & (np.pad(var, ((0, 5), (0, 0)))[5:] | np.pad(var, ((0, 3), (0, 0)))[3:]) & (t == k + 1); O[sl][q_, :3] = np.minimum(O[sl][q_, :3] * 1.22 + 8, 255)
            so = (~var) & (z == 0) & (np.pad(f, ((9, 0), (0, 0)))[:len(f)]) & (t == 0); O[sl][so, :3] *= .55          # sombra logo embaixo
        o = cv2.resize(O, (w + 2 * m, h + 2 * m), interpolation=cv2.INTER_AREA)[m:m + h, m:m + w]; return o[..., :3], o[..., 3]
    def junta(s, velha, extra=None):
        """aproveita as pedras de borda já pintadas onde nada mudou: devolve a máscara do que mudou (1 ponto = 2 px) e troca as pedras de lá"""
        m = (s.FACE != velha.FACE) | ((s.sem_face > 0) != (velha.sem_face > 0)) | s.LAT; m = cv2.morphologyEx(m.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); m = m if extra is None else (m | extra.astype(np.uint8)); z = cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (61, 61))); z2 = cv2.dilate(z, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (71, 71)))
        em = lambda z, b: z[int(np.clip(b[14][1] / 2, 0, s.h - 1)), int(np.clip(b[14][0] / 2, 0, s.w - 1))] > 0
        n = [b for b in s.PED if em(z2, b)]; v = [b for b in velha.PED if not em(z, b)]; s.PED = [b for b in n if not em(z, b)] + sorted([b for b in n if em(z, b)] + v, key=lambda b: (b[0], b[3][1] > .2, b[14][1])); s.pxy = np.array([b[14] for b in s.PED]); print(len(n), 'pedras de borda novas,', len(v), 'como estavam', flush=True); return cv2.dilate(z2, np.ones((61, 61), np.uint8)) > 0
    def trilha(s, pts, lado):
        """curva suave que passa pelos pontos: (pontos de 2 em 2, normal para dentro da rocha, comprimento)"""
        p = np.array(pts, float); k = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))]); u = np.arange(0, k[-1], 2.); q = np.stack([np.interp(u, k, p[:, i]) for i in (0, 1)], 1); m = np.pad(q, ((60, 60), (0, 0)), mode='reflect', reflect_type='odd'); q = gaussian_filter1d(m, 17, axis=0)[60:-60]; t = np.gradient(q, axis=0); t /= np.hypot(t[:, 0], t[:, 1])[:, None]; return q, np.stack([-t[:, 1], t[:, 0]], 1) * lado, u
    def _tira(s, u0, L):
        """a parede do andar desenrolada num plano reto (pé em y = 600), com as mesmas colunas: dela saem as encostas e os rochedos"""
        import os, pickle; arq = '/tmp/tira_%d_%d_%d.pkl' % (s.sem, int(u0), L); x0 = int(u0) - 20; y0 = 600 - 320
        if os.path.exists(arq): return (*pickle.load(open(arq, 'rb')), x0, y0)
        k = type(s); gu = (k.ENC, k.NAO_LAT, k.SEM_PAREDE, k.LATERAL); k.ENC, k.NAO_LAT, k.SEM_PAREDE, k.LATERAL = [], [], [], False; h = 420; F = np.zeros((h, s.w), np.uint8); F[300:] = 1; sob = F > 0; sob[300 - s.H // 2:] = True; Z = k.__new__(k)
        Z.__init__(F, ~sob, s.H // 2, Luzes([]), s.sem, np.zeros((h, s.w), np.float32), np.ones((h // 8 + 1, s.w // 8 + 1, 3), np.float32)); Z.PED = []; Z.pxy = np.zeros((0, 2)); Z.SAIDA = 2; C, A = Z.janela(x0, y0, L, 512); k.ENC, k.NAO_LAT, k.SEM_PAREDE, k.LATERAL = gu; pickle.dump((C, A), open(arq, 'wb')); return C, A, x0, y0
    def encosta(s, fita, lado, pares, u0, estica=.62, abre=1.7, funde=0., corta=(0, 1), sem=1, tom=1., lasca=1.):
        """parede que desce da fita de pedras até o chão, acompanhando a curva e abrindo em leque para o pé (desenhos do Samuel, 31/12, 23h42 e 23h58).
        pares: [(alto x, y), (pé x, y)] na ordem da fita; u0: de que coluna da rocha começa; estica: colunas por comprimento onde a parede fica de lado; abre: quanto a abertura se concentra no pé;
        funde: quantos pontos do começo se misturam com a parede que já existe; corta: que pontas têm silhueta própria. Devolve também o contorno, para o chão e a colisão"""
        from scipy.interpolate import LinearNDInterpolator, PchipInterpolator
        q, n, _ = s.trilha(fita, lado); T = np.array([a for a, _ in pares], float); P = np.array([b for _, b in pares], float); j = np.array([np.argmin(np.hypot(*(q - a).T)) for a in T]); sg = np.sign(j[-1] - j[0]); j = np.maximum.accumulate(j * sg) * sg; v = np.linspace(0, 1, len(pares)); N = 320; w = np.linspace(0, 1, N)
        jj = np.clip(np.interp(w, v, j), 0, len(q) - 1).astype(int); liso_ = lambda a, e: gaussian_filter1d(np.pad(a, ((40, 40), (0, 0)), mode='reflect', reflect_type='odd'), e, axis=0)[40:-40]; T = liso_(q[jj] + n[jj] * 13, 5); P = liso_(np.stack([PchipInterpolator(v, P[:, i])(w) for i in (0, 1)], 1), 7)
        dT, dP = np.hypot(*np.diff(T, axis=0).T), np.hypot(*np.diff(P, axis=0).T); nr = np.gradient(P, axis=0); nr /= np.hypot(nr[:, 0], nr[:, 1])[:, None] + 1e-9; nr = np.stack([-nr[:, 1], nr[:, 0]], 1); nr = nr if ((P - T) * nr).sum() > 0 else -nr; fr = np.clip(gaussian_filter1d(nr[:, 1], 8), 0, 1)
        e = estica + (1 - estica) * fr[1:] ** 2; U = u0 + np.concatenate([[0], np.cumsum((.35 * dT + .65 * dP) * e)]); comp = np.hypot(*(P - T).T); alt = np.minimum(comp, s.H + 4); dirp = (P - T) / comp[:, None]; dirp = dirp * .45 + np.array([0, .55]); SOBRA = 17.
        g = np.linspace(0, 1, 56); Q = np.stack([T[:, None, 0] + (P - T)[:, None, 0] * g[None] ** abre, T[:, None, 1] + (P - T)[:, None, 1] * g[None]], -1); Z = (1 - g)[None] * alt[:, None]; Qs = np.concatenate([Q, (P + dirp * SOBRA)[:, None]], 1); Z = np.concatenate([Z, np.full((N, 1), -SOBRA)], 1)
        bx = (np.floor(Qs.reshape(-1, 2).min(0)) - 32).astype(int); fx = (np.ceil(Qs.reshape(-1, 2).max(0)) + 32).astype(int); gx, gy = np.meshgrid(np.arange(bx[0], fx[0], 2), np.arange(bx[1], fx[1], 2)); ss = np.repeat(np.arange(N, dtype=float), Qs.shape[1]); m = LinearNDInterpolator(Qs.reshape(-1, 2), np.stack([ss, Z.ravel()], 1))(gx + .5, gy + .5).astype(np.float32); m = np.nan_to_num(m, nan=-99.)
        borda = lambda q: np.concatenate([q[:, 0], q[-1, 1:], q[::-1, -1], q[0, ::-1][1:]]); M = np.zeros((fx[1] - bx[1], fx[0] - bx[0]), np.uint8); cv2.fillPoly(M, [np.int32(np.round((borda(Qs) - bx) * 16))], 255, cv2.LINE_AA, 4); fora = cv2.distanceTransform((M < 128).astype(np.uint8), cv2.DIST_L2, 5)
        L = int(np.ceil((U[-1] - u0 + 60) / 256)) * 256; C, A, x0, y0 = s._tira(u0, L)
        b = s.b; k = np.clip(np.searchsorted(b, U) - 1, 0, len(b) - 2); meio = np.interp((b[k] + b[k + 1]) / 2, U, np.arange(N)); luz = np.interp(meio, np.arange(N), fr); nx = np.interp(meio, np.arange(N), gaussian_filter1d(nr[:, 0], 8)); luz = ((.62 + .38 * luz ** .8) + np.where(nx < 0, .55, 0) * (.38 - .38 * luz ** .8)) * tom          # um tom por coluna: quem olha para o sul é claro; quem vira para a direita fica na sombra
        return dict(bx=bx, m=m, M=M, fora=fora, U=U.astype(np.float32), comp=comp.astype(np.float32), alt=alt.astype(np.float32), luz=luz.astype(np.float32), C=C / 1.16, A=A, x0=x0, y0=y0, pe=600, funde=funde, corta=corta, sem=sem, lasca=lasca, N=N), borda(Q)
    def _veste(s, c, en, X, Y, S, z):
        """pinta uma encosta neste pedaço (X, Y: pontos do jogo; S: luz das fontes)"""
        (bx, by), M = z['bx'], z['M']; hh, ww = M.shape
        if X.max() < bx or X.min() > bx + ww or Y.max() < by or Y.min() > by + hh: return c, en
        px, py = (X - bx - .5).astype(np.float32), (Y - by - .5).astype(np.float32); ma = cv2.remap(M, px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=0) > 127; fr_ = cv2.remap(z['fora'], px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_CONSTANT, borderValue=99.)
        if en.any(): c = np.where((en & (fr_ > 0) & (fr_ < 30))[..., None], c * (.42 + .58 * liso(0, 30, fr_))[..., None], c)          # sombra desta massa na que está atrás
        if not ma.any(): return c, en
        sm = s.sem + z['sem']; Xq = X + z['lasca'] * (6. * _quebra(Y + 1.1 * X, 53, sm + 5) + 3. * _quebra(Y - .9 * X, 21, sm + 6)); q = cv2.remap(z['m'], ((Xq - bx) / 2 - .5).astype(np.float32), ((Y - by) / 2 - .5).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); q0 = cv2.remap(z['m'], ((X - bx) / 2 - .5).astype(np.float32), ((Y - by) / 2 - .5).astype(np.float32), cv2.INTER_NEAREST, borderMode=cv2.BORDER_REPLICATE); q = np.where(q[..., 1:] > -25, q, q0); ma &= q0[..., 1] > -40; k = np.clip(q[..., 0], 0, z['N'] - 1); i = np.arange(z['N'], dtype=np.float32); U = z['U']; u = np.interp(k, i, U).astype(np.float32); al = np.interp(k, i, z['alt']).astype(np.float32); cm = np.interp(k, i, z['comp']).astype(np.float32); zz = q[..., 1]; t = 1 - zz / al
        # pontas: silhueta quebrada, em lascas
        fo = np.full(X.shape, 99., np.float32); jg = (2.5 * _quebra(zz, 31, s.sem + z['sem']) + 5 * np.abs(_quebra(zz, 73, s.sem + z['sem'] + 1))) * liso(0, .25, t)
        if z['corta'][0]: fo = np.minimum(fo, u - U[0] - 1 - jg)
        if z['corta'][1]: fo = np.minimum(fo, U[-1] - u - 1 - jg)
        px, py = ((u - z['x0']) * 2 - .5).astype(np.float32), ((z['pe'] - zz - z['y0']) * 2 - .5).astype(np.float32); a = cv2.remap(z['A'], px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); ma &= (a > .5) & (fo > 0)
        if not ma.any(): return c, en
        co = cv2.remap(z['C'], px, py, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE); lu = np.interp(k, i, z['luz']); lu = lu * (.46 + .54 * liso(4, 42, t * cm)); w = liso(0, z['funde'], u - U[0]) if z['funde'] else np.ones_like(u); lu = 1 + (lu - 1) * w
        if z['lasca'] > 0:          # lascas: planos quebrados por cima das dobras, para ler como rocha e não como pano
            _, _, v, bo = _celulas(X + 9 * _quebra(Y, 61, sm + 7), Y + 13 * _quebra(X, 27, sm + 8), 50, 104, sm + 9, .46); fl = z['lasca'] * liso(10, 60, t * cm); lu = lu * (1 + fl * (.34 * v[..., 0] - .17)); ris = (v[..., 1] < .62); co = np.where((ris & (bo < 1.1) & (fl > .3))[..., None], co * .42, co); co = np.where((ris & (bo >= 1.1) & (bo < 2.9) & (fl > .3))[..., None], co * 1.30 + 5, co)
        co = co * lu[..., None]; co = co * (1 + 1.10 * S) + 14 * S; co = np.where((fo < 1.6)[..., None], TRACO, co); co = np.where(((fo >= 1.6) & (fo < 3.4))[..., None], co * 1.25 + 6, co); w = (w * ma)[..., None].astype(np.float32); return (c * (1 - w) + co * w).astype(np.float32), en | (ma & (w[..., 0] > .5))
    def fita(s, pts, larg, lado, sem, quebra=(78, 112)):
        """fileira de lajes ao longo de uma curva suave (beirada de dentro em pts): juntas divididas, largura contínua. lado: 1 = rocha à direita de quem caminha, -1 = à esquerda"""
        r = np.random.default_rng(sem); q, n, u = s.trilha(pts, lado); L = np.interp(u, np.linspace(0, u[-1], len(larg)), larg); O = []; c = [0]
        while c[-1] < len(q) - 1:
            x = c[-1] + int(r.uniform(*quebra) / 2); c.append(len(q) - 1 if len(q) - 1 - x < 26 else x)
        for a, b in zip(c, c[1:]):
            A, B = q[a], q[b]; ch = B - A; Lc = float(np.hypot(*ch)); t_ = ch / Lc; n_ = np.array([-t_[1], t_[0]]); n_ = n_ if n_ @ n[(a + b) // 2] > 0 else -n_; o = q[a:b + 1] - A; cu, cv_ = o @ t_, o @ n_; kl, kr = [float(np.clip((v @ t_) / max(.35, v @ n_), -.9, .9)) for v in (n[a], n[b])]; GB = s.GB
            O.append((0, A, t_, n_, Lc, cu.astype(np.float32), cv_.astype(np.float32), kl, kr, float(L[(a + b) // 2]), -3., int(r.choice(GB.MUSGO)) if r.random() < .12 else int(r.choice(GB.LISO)), float(r.uniform(.95, 1.05)), abs(t_[0]) > abs(t_[1]) * .9, A + ch / 2 + n_ * float(np.interp(Lc / 2, cu, cv_)), 0.))
        return O
    def frente(s, W, H, BL=512):
        """contorno das pedras que passam na frente de quem anda: [y de ordem, bloco x, bloco y, pontos...], cortadas nos blocos de 512"""
        O = []
        for b in s.PED:
            _, A, t, n, L, cu, cv_, kl, kr, la, de, _, _, _, me, rn = b
            if not rn: continue
            u = np.linspace(0, L, max(3, int(L / 16) + 2)); c = np.interp(u, cu, cv_); g = 7.
            def P(v): v = np.broadcast_to(np.asarray(v, float), u.shape); return A + t * (u + (kl + (kr - kl) * u / L) * (v - 0))[:, None] + n * (c + v)[:, None]
            i, e = P(de + .5), P(la - .5); i[0], i[-1] = P(de + g)[0], P(de + g)[-1]; pol = np.concatenate([i, e[::-1]]); y = float(P(0)[:, 1].max()) + 5
            for by in range(int(pol[:, 1].min() // BL) * BL, int(pol[:, 1].max()) + 1, BL):
                for bx in range(int(pol[:, 0].min() // BL) * BL, int(pol[:, 0].max()) + 1, BL):
                    q = [tuple(v) for v in pol]
                    for ei, lim, si in ((0, bx, 1), (0, bx + BL, -1), (1, by, 1), (1, by + BL, -1)):
                        r = []
                        for a, z in zip(q, q[1:] + q[:1]):
                            da, dz = (a[ei] - lim) * si, (z[ei] - lim) * si
                            if da >= 0: r.append(a)
                            if da * dz < 0: f = da / (da - dz); r.append((a[0] + (z[0] - a[0]) * f, a[1] + (z[1] - a[1]) * f))
                        q = r
                        if not q: break
                    if len(q) > 2: O.append([round(y, 1), bx, by] + [round(float(v), 1) for p in q for v in p])
        return O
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
def suaviza(F, e=9., guarda=()):
    """arredonda o contorno do chão (meia resolução), para a fileira de pedras correr em curva; paredes finas entre duas salas e os retângulos de guarda (x0, x1, y0, y1, em pontos do jogo) ficam como estão"""
    F = (F > 0).astype(np.uint8); R = 1 - F; k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (39, 39)); ab_ = cv2.morphologyEx(np.pad(R, 60, constant_values=1), cv2.MORPH_OPEN, k)[60:-60, 60:-60]; n, lb, st, _ = cv2.connectedComponentsWithStats(R & (1 - ab_)); fina = np.zeros_like(F)
    for i in range(1, n):
        x, y, a, b, q = st[i]; s = (slice(max(0, y - 3), y + b + 3), slice(max(0, x - 3), x + a + 3)); m = lb[s] == i; v = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
        if cv2.connectedComponents((v & (ab_[s] > 0)).astype(np.uint8))[0] - 1 > 1: fina[s][m] = 1
    G = (cv2.GaussianBlur(F.astype(np.float32), (0, 0), e) > .5).astype(np.uint8); perto = (cv2.distanceTransform(R, cv2.DIST_L2, 5) < 13) & (cv2.distanceTransform(F, cv2.DIST_L2, 5) < 13); mexe = perto & (cv2.dilate(fina, np.ones((15, 15), np.uint8)) == 0)
    for a, b, c, d in guarda: mexe[max(0, int(c // 2)):int(d // 2), max(0, int(a // 2)):int(b // 2)] = False
    G = np.where(mexe, G, F).astype(np.uint8); G[:4] = 0; G[:, :4] = 0; G[:, -4:] = 0; n, lb = cv2.connectedComponents(G); z = np.bincount(lb[F > 0].ravel(), minlength=n); z[0] = 0; return (lb == int(z.argmax())).astype(np.uint8)
