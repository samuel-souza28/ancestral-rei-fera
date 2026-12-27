#!/usr/bin/env python3
"""Planta do Reino Nobre a pé: muralha em círculo, colina do castelo no meio (gerar_reino_colina.py, rodar antes), ruas, prédios, plantas e colisão.
Medidas em px de mundo, origem no canto da cidade. Saída: data/reino_cidade.json, data/reino_solido.bin (1 bit por 4 px), assets/reino/ruas.png
(R rua, G terra, B pé das casas; 8 px por ponto), assets/hud/mapas/reino*.webp e /tmp/planta.png para conferir."""
import glob, gzip, json, os, shutil, zlib, cv2, numpy as np
RES = 'tools/reino_nobre/pecas/'                               # peças prontas que a cidade ainda não usa: ficam fora do APK
ACHA = lambda n: next(d + n + '.webp' for d in ('assets/reino/', RES) if os.path.exists(d + n + '.webp'))
PES = {}; PRED = json.load(open('data/reino_predios.json')); R = np.random.default_rng(2612); W, H = 16000, 12800; CX, CY = 8000, 6200; RX, RY = 7300, 5000; OX = 90112
T = json.load(open('data/reino_pecas.json')); ESC = {'castelo_rei_frente': 1 / 1.3, **{n: 1 / 1.3 for n in T if n.startswith(('castelo_t', 'castelo_m', 'castelo_portao'))}, 'pe_0': .8, 'pe_1': .8, 'pe_2': .8, 'pe_s': .8, 'pe_e': .8, 'pe_d': .8, 'pe_ed': .8, 'pe_t': 1., 'pe_ts': 1.}; TAM = lambda n: (T[n][0] * ESC.get(n, .5), T[n][1] * ESC.get(n, .5))
E = 4; w4, h4 = W // E, H // E
pecas = []; solido = np.zeros((h4, w4), np.uint8); cheio = np.zeros((h4, w4), np.uint8); pe = np.zeros((h4, w4), np.uint8)
P4 = lambda p: np.int32(np.round(np.float32(p) / E))
def poli(m, p, v=1): cv2.fillPoly(m, [P4(p)], v)
def elipse(m, x, y, rx, ry, v=1): cv2.ellipse(m, (int(x / E), int(y / E)), (max(1, int(rx / E)), max(1, int(ry / E))), 0, 0, 360, v, -1)
# ------------------------------------------------------------------ colina do castelo
M = json.load(open('data/reino_montanha.json'))[0]; lv = np.frombuffer(gzip.decompress(open('data/mtn_reino.bin', 'rb').read()), np.uint8).reshape(M['h'], M['w'])[::2, ::2]
morro = np.zeros((h4, w4), np.uint8); mx, my = (M['x'] - OX) // E, M['y'] // E; MOR = (slice(my, my + lv.shape[0]), slice(mx, mx + lv.shape[1])); morro[MOR] = lv; tem = (morro > 0).astype(np.uint8)
dmorro = (cv2.distanceTransform(1 - tem, cv2.DIST_L2, 5) - cv2.distanceTransform(tem, cv2.DIST_L2, 5)) * E; cheio |= (dmorro < 26).astype(np.uint8)
cam = np.full((h4, w4), -128., np.float32); cam[MOR] = cv2.imread('tools/reino_nobre/caminho.png', 0)[::2, ::2].astype(np.float32) - 128
# ------------------------------------------------------------------ muralha: dezesseis lados, uma torre em cada quina
V = [(CX + RX * np.cos((i + .5) * np.pi / 8), CY + RY * np.sin((i + .5) * np.pi / 8)) for i in range(16)]; LR = T['muralha_reta'][0] / 2 - 1; ALTO = 285
def bandeira(n, x, y, alto, e, sort, esp=0): pecas.append(['bandeira_' + n, x, y - alto, esp, 'b', e, sort])
MU = json.load(open('data/reino_muro.json')); FP = .42              # peças cortadas da arte dele (reino_corta.py) e o achatamento do chão
def pe_torre(x, y, k=1.):
    elipse(solido, x, y, 92 * k, 41 * k); elipse(cheio, x, y, 130, 85); bandeira('flamula', x + 34 * k, y + 41 * k, 549 * k, .82 * k, y + 41 * k + 3)
def torre(n, x, y, esp=0, k=1.): pecas.append([n, x, y + MU[n]['pe'], esp, 'm', 1.]); pe_torre(x, y, k)
def muro(n, x, y, esp=0):
    """x, y: quina de onde o muro sai (a de baixo, na diagonal)"""
    m = MU[n]; pecas.append([n, x + (-1 if esp else 1) * m['dx'], y + m['dy'], esp, 'a', 1., 1., m['incl']])
def faixa(a, b, e=1.):
    """o muro no chão, com a grossura que a arte mostra"""
    u = np.float64((b[0] - a[0], (b[1] - a[1]) / FP)); u /= np.hypot(*u); v = np.float64((-u[1], u[0] * FP)) * 60 * e; a, b = np.float64(a), np.float64(b); poli(solido, [a + v, b + v, b - v, a - v]); v = v * 1.35
    q = np.float32([a + v, b + v, b - v, a - v]); poli(cheio, q); poli(cheio, q - (0, 340 * e)); poli(cheio, [a, b, b - (0, 340 * e), a - (0, 340 * e)])
def anel(V):
    for i in range(16):
        a, b = V[i], V[(i + 1) % 16]; dx, dy = abs(b[0] - a[0]), abs(b[1] - a[1]); p, q = (a, b) if a[1] > b[1] else (b, a); esp = int(q[0] < p[0])
        if i in (3, 11): continue
        faixa(a, b)
        if dx < 5:                                             # para o norte: passeio, torre quadrada, passeio
            x, n0, n1 = a[0], q[1], p[1]; G = (n0 + n1) / 2 + 227; esp = int(x > CX); h = TAM('muro_passeio_a')[1]; y = n0 + MU['muro_passeio_a']['y']
            pecas.append(['muro_passeio_a', x, y, esp, 't', h, 1, n0 + 60 - y - ALTO]); h = TAM('muro_passeio_b')[1]; y = G + MU['muro_passeio_b']['y']; pecas.append(['muro_passeio_b', x, y, esp, 't', h, 1, G + 4 - y - ALTO])
            pecas.append(['muro_quadrada', x, G, esp, 'f', 0]); poli(solido, [(x - 108, G - 96), (x + 108, G - 96), (x + 108, G), (x - 108, G)]); bandeira('parede', x, G, 520, .38, G + 2); elipse(cheio, x, G - 40, 190, 130); continue
        nm = '59' if dy / dx > 1.1 else '34' if dy / dx > .5 else '16'; c = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
        for u, w in ((p, c), (c, q)): muro('muro_m' + nm, *u, esp); torre('muro_t' + nm, *w, esp)
    for g in (-1, 1): torre('muro_torre_n', CX + g * abs(V[7][0] - CX), V[8][1], int(g > 0)); torre('muro_torre_lisa', CX + g * abs(V[3][0] - CX), V[3][1], int(g < 0))
def reto(x0, x1, y, fim=True):
    """muro de frente: a ponta que encosta na torre e o pedaço que se repete"""
    d = MU['muro_reta']['dy']; lp = TAM('muro_reta_p')[0] - 1; l = TAM('muro_reta')[0] - 1; sg = 1 if x1 > x0 else -1; n = max(1, round((abs(x1 - x0) - lp * (2 if fim else 1)) / l)); kx = (abs(x1 - x0) - lp * (2 if fim else 1)) / n / l
    pecas.append(['muro_reta_p', x0, y + d, int(sg < 0), 'a', 1., 1., 0]); m = min(x0 + sg * lp, x0 + sg * (lp + n * l * kx))
    for k in range(n): pecas.append(['muro_reta', m + k * l * kx, y + d, 0, 'a', 1., kx, 0])
    if fim: pecas.append(['muro_reta_p', x1, y + d, int(sg > 0), 'a', 1., 1., 0])
SUL = V[3][1]; anel(V); NO = V[11][1]; reto(V[11][0], V[12][0], NO); faixa(V[11], V[12])
for g in (-1, 1):
    reto(CX + g * abs(V[3][0] - CX), CX + g * 198, SUL, False); faixa((CX + g * 92, SUL), (CX + g * abs(V[3][0] - CX), SUL)); pe_torre(CX + g * 198, SUL + 31); bandeira('parede', CX + g * 198, SUL + 72, 330, .6, SUL + 75)
pecas.append(['muro_portao', CX, SUL + MU['muro_portao']['pe'], 0, 'm', 1.]); poli(cheio, [(CX - 390, SUL - 420), (CX + 390, SUL - 420), (CX + 390, SUL + 90), (CX - 390, SUL + 90)])
dentro = np.zeros((h4, w4), np.uint8); poli(dentro, V)
def largura(y): c = np.where(dentro[int(y / E)])[0]; return c[0] * E, c[-1] * E
# ------------------------------------------------------------------ ruas
RUA = []; TERRA = []
def curva(p, amp=30, hw=110, fase=0., lista=RUA):
    q = []
    for a, b in zip(p, p[1:]):
        a, b = np.float32(a), np.float32(b); n = max(2, int(np.hypot(*(b - a)) / 60)); nr = np.float32([-(b - a)[1], (b - a)[0]]) / max(1, np.hypot(*(b - a)))
        for i in range(n): c = a + (b - a) * i / n; q.append(c + nr * amp * np.sin((c[0] + c[1]) / 520 + fase))
    q.append(np.float32(p[-1])); lista.append((np.float32(q), hw))
FILA = [(2400, 500), (3500, 350), (4600, 150), (5700, 0), (6800, -100), (7900, -250), (9000, -400), (10100, -550)]
yf = lambda k, x: FILA[k][0] + FILA[k][1] * ((x - CX) / 7000) ** 2 + 26 * np.sin(x / 610 + k * 1.7)
for k in range(8):
    a, b = largura(FILA[k][0] + FILA[k][1] * .5); xs = np.arange(a + 430, b - 429, 60); RUA.append((np.float32([(x, yf(k, x)) for x in xs]), 140 if k in (5, 4) else 112))
VERT = [(1500, 5, 7), (1500, 0, 1), (3350, 0, 7), (5250, 1, 6)]
for s in (-1, 1):
    for d, k0, k1 in VERT: x = CX + s * d; curva([(x, yf(k0, x)), (x, yf(k1, x))], 28, 104, d / 900 + s)
curva([(CX, SUL + 330), (CX, 6400)], 0, 175); curva([(CX, 2400), (CX, 3500)], 20, 120, 1)
RUA.append((np.float32([(CX + (x - CX) * (1 - 500 / RX), CY + (y - CY) * (1 - (560 if y > CY else 330) / RY)) for x, y in V + V[:1]]), 88))
PRA = [(CX, 7900, 900, 480), (7930, 6560, 640, 215), (CX - 5250, 6740, 470, 300), (CX + 5250, 6740, 470, 300)]
curva([(CX, SUL + 300), (CX - 70, SUL + 800), (CX, H + 60)], 40, 125, 0, TERRA); curva([(CX, SUL + 760), (5600, SUL + 900), (2600, SUL + 560), (-100, SUL + 760)], 70, 85, 1, TERRA); curva([(CX, SUL + 760), (10500, SUL + 930), (13600, SUL + 540), (W + 100, SUL + 800)], 70, 85, 2, TERRA)
def dist(lista, disc=()):
    m = np.ones((h4, w4), np.uint8); d = np.full((h4, w4), -400., np.float32)
    for hw in {q[1] for q in lista}:
        m[:] = 1
        for q, h in lista:
            if h == hw: cv2.polylines(m, [P4(q)], False, 0, 1)
        d = np.maximum(d, hw - cv2.distanceTransform(m, cv2.DIST_L2, 5) * E)
    for x, y, rx, ry in disc: m[:] = 0; elipse(m, x, y, rx, ry); d = np.maximum(d, (cv2.distanceTransform(m, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - m, cv2.DIST_L2, 5)) * E)
    return d
drua = np.maximum(dist(RUA, PRA), 105 - np.abs(dmorro - 140)); drua = np.minimum(drua, dmorro - 14); dter = dist(TERRA)
def rua_y(y, x):                                               # beirada de cima da rua que passa em (x, y)
    x = int(np.clip(x, 0, W - 1)) // E; c = drua[max(0, int(y) - 560) // E:int(y) // E, x]; f = np.where(c < 0)[0]; return int(y) - len(c) * E + (f[-1] if len(f) else 0) * E
# ------------------------------------------------------------------ prédios
postas = []; _d = {}
def base_diag(n, x, y, e):
    """pé em V da peça na diagonal, medido no próprio desenho: [esquerda, canto da frente, direita]"""
    if (n, e) not in _d:
        a = cv2.imread(ACHA(n), -1)[..., 3] > 128; a = a[:, ::-1] if e else a; h, w = a.shape; col = a.any(0); b = np.where(col, h - 1 - np.argmax(a[::-1], 0), 0); m = int(w * .04) + 6; xs = np.where(col)[0]; c = int(xs[np.argmax(b[xs])]); _d[n, e] = [(q / 2 - w / 4, (h - b[q]) / 2) for q in (xs[0] + m, c, xs[-1] - m)]
    return [(x + a, y - b) for a, b in _d[n, e]]
FOLGA = 105; KC = TAM('castelo_rei_frente'); DES = [(CX - KC[0] / 2 - 60, 4130 - KC[1] - 30, CX + KC[0] / 2 + 60, 4130)]      # retângulos dos desenhos: um prédio nunca cobre o outro (pedido do Samuel)
def poe(n, x, y, e=0, onde=None):
    w, h = TAM(n); ret = (x - w / 2 - FOLGA / 2, y - h, x + w / 2 + FOLGA / 2, y + 20)
    if onde is None and not n.startswith('mansoes') and not all(dentro[int((y - h * .7) / E), int(np.clip(x + g * w * .5, 0, W - 1) / E)] for g in (-1, 1)): return False      # nem a muralha
    if any(ret[0] < d[2] and d[0] < ret[2] and ret[1] < d[3] and d[1] < ret[3] for d in DES): return False
    if tem[int((y - h * .93) / E):int(y / E), int((x - w * .45) / E):int((x + w * .45) / E)].mean() > .015: return False      # não tapa a colina
    diag = n.endswith('_diagonal'); onde = dentro if onde is None else onde
    if diag: l, c, r = base_diag(n, x, y, e); f = [l, c, r, (l[0] + r[0] - c[0], l[1] + r[1] - c[1])]
    else:
        m = w * .045 + 8; a, b = x - w / 2 + m, x + w / 2 - m
        if n.startswith(('lojas', 'equip', 'oficinas')): a, b = (a, b - 72) if e else (a + 72, b)
        pw = PRED[n]['pe'] if n in PRED else 0; frente = pw if n.startswith(('mansoes', 'casas', 'ricos', 'predios')) else 0; f = [(a, y - frente - 8), (b, y - frente - 8), (b, y - pw - 150), (a, y - pw - 150)]
    q = np.float32(f); x0, y0 = [max(0, int(v) // E - 14) for v in q.min(0)]; x1, y1 = [int(v) // E + 14 for v in q.max(0)]; s = (slice(y0, y1), slice(x0, x1)); t = np.zeros((y1 - y0, x1 - x0), np.uint8); cv2.fillPoly(t, [P4(f) - [x0, y0]], 1)
    if t.shape != solido[s].shape or (t & cheio[s]).any() or drua[s][t > 0].max() > -5 or dter[s][t > 0].max() > -5 or not onde[s][t > 0].all(): return False
    solido[s][t > 0] = 1; pe[s][t > 0] = 1; pe[s] = np.where((t > 0) & (np.mgrid[y0:y1, 0:1][0] * E > y - (PRED[n]['pe'] if n in PRED else 0) - 6), 0, pe[s]); cheio[s][cv2.dilate(t, np.ones((9, 9), np.uint8)) > 0] = 1
    pecas.append([n, x, y, int(e), 'd' if diag else 'f', 0]); postas.append((n, x, y, e, f)); DES.append(ret); return True
def na_rua(n, k, x, e=0):
    l = TAM(n)[0]; y = yf(k, x); return poe(n, x, min(rua_y(y, x + v * l) for v in (-.42, -.2, 0, .2, .42)) - (34 if n.endswith('diagonal') else 26) - R.integers(0, 12), e)
def perto(n, k, x, e=0):
    for d in range(0, 1500, 30):
        for s in ((1, -1) if d else (1,)):
            if na_rua(n, k, x + s * d, e): return
    print('SEM LUGAR', n, k, x)
for a in (('guilda_guilda_frente', 5, 6640), ('guilda_bar_frente', 5, 9350, 1), ('predios_quartel_frente', 7, 8600), ('predios_banco_frente', 1, 9700), ('predios_templo_frente', 1, 6300), ('mansoes_dourada_frente', 0, 6900), ('mansoes_azul_frente', 0, 9200),
          ('lojas_geral_frente', 5, 5900), ('lojas_alquimia_frente', 5, 5250), ('lojas_padaria_frente', 6, 7300), ('equip_armas_frente', 5, 10000, 1), ('equip_alfaiate_frente', 6, 8700), ('equip_joias_frente', 1, 6000), ('oficinas_ferreiro_frente', 4, 12000), ('oficinas_carpinteiro_frente', 4, 12700), ('oficinas_carroceiro_frente', 4, 13900),
          ('lojas_padaria_frente', 3, 3600, 1), ('lojas_geral_frente', 3, 12400, 1), ('mansoes_dourada_frente', 1, 11200), ('mansoes_azul_frente', 1, 4300)): perto(*a)
CASA = ['casas_palha_frente', 'casas_telha_frente', 'casas_madeira_frente', 'casas_dupla_frente', 'casas_palha_lado', 'casas_telha_lado', 'casas_madeira_lado']
RICA = ['ricos_azul_frente', 'ricos_tijolo_frente', 'ricos_azul_lado', 'ricos_tijolo_lado']
ult = []
for k in range(8):
    a, b = largura(FILA[k][0] + FILA[k][1] * .5); x = a + 380; vazio = 0
    while x < b - 300:
        nobre = k < 2 or (k == 2 and abs(x - CX) < 4300); L = RICA if nobre and (k < 2 or R.random() < .9) else CASA; L = [n for n in L if n not in ult[-(len(L) // 2):]]; ok = False
        for n in [L[i] for i in R.permutation(len(L))[:4]] + ['casas_telha_frente', 'casas_madeira_frente']:
            l = TAM(n)[0]
            if na_rua(n, k, x + l / 2, R.random() < .5): ult.append(n); x += l + R.choice([90, 130, 190, 280], p=[.3, .3, .25, .15]); ok = True; break
        if not ok: x += 32
n_cid = len(postas); fora = 1 - cv2.dilate(dentro, np.ones((61, 61), np.uint8))
for n, x, y, e in (('casas_palha_frente', 4200, SUL + 560, 0), ('casas_madeira_frente', 1500, SUL + 470, 0), ('casas_madeira_frente', 11900, SUL + 520, 1), ('casas_palha_frente', 14600, SUL + 420, 1), ('casas_telha_frente', 6300, SUL + 700, 0), ('casas_palha_frente', 13300, SUL + 420, 0), ('casas_madeira_frente', 2700, SUL + 330, 0)):
    if not poe(n, x, y, e, fora): print('sítio sem lugar', n)
sitios = postas[n_cid:]
# ------------------------------------------------------------------ castelo e colina
pecas.append(['castelo_rei_frente', CX, 4130, 0, 'k', 0]); poli(solido, [(CX - 1050, 4085), (CX + 1050, 4085), (CX + 1050, 3700), (CX - 1050, 3700)]); poli(solido, [(CX - 200, 4120), (CX + 200, 4120), (CX + 200, 3900), (CX - 200, 3900)])
for g in (-1, 1): bandeira('flamula', CX + g * 185 + 30, 4061, 560, .84, 4134)       # nas torres do portão do castelo
# a muralha do castelo: a mesma, menor, em volta dele no patamar de cima
VC = [(CX + 1235 * np.cos((i + .5) * np.pi / 6), 4190 + 425 * np.sin((i + .5) * np.pi / 6)) for i in range(12)]; CP = VC[2][1]
for i in range(12):
    torre('castelo_t%d' % i, *VC[i], 0, .8); a, b = VC[i], VC[(i + 1) % 12]
    if i == 2: muro('castelo_m2', *a); muro('castelo_m2b', CX - 158.4, CP)
    else: faixa(a, b, .8)
    if i not in (2, 5, 11): muro('castelo_m%d' % i, *a)
for g in (-1, 1): faixa((CX + g * 74, CP), (CX + g * abs(VC[2][0] - CX), CP), .8); pe_torre(CX + g * 158.4, CP + 25, .8); bandeira('parede', CX + g * 158.4, CP + 58, 266, .48, CP + 61)
pecas.append(['castelo_portao', CX, CP + MU['castelo_portao']['pe'], 0, 'm', 1.])
arv = []; NOMES = [('carvalho', 5, 400), ('torta', 6, 390), ('salgueiro', 4, 390), ('macieira', 5, 300), ('laranjeira', 5, 300)]; AT = json.load(open('data/arvores.json')); NOMES = [n for n in NOMES if n[0] in AT]
def arvore(x, y, i=None, h=0):
    n, v, a = NOMES[R.integers(len(NOMES)) if i is None else i]; arv.append([n, round(x), round(y), h or a, v]); elipse(solido, x, y - 8, 40, 17); elipse(cheio, x, y, 130, 90); elipse(pe, x, y - 8, 30, 12)
topo = np.zeros_like(tem); topo[(morro >= 1) & (morro <= 9)] = 1; dtopo = cv2.distanceTransform(topo, cv2.DIST_L2, 5) * E; ocup = np.zeros_like(tem); poli(ocup, [(CX - 1380, 4760), (CX + 1380, 4760), (CX + 1380, 3500), (CX - 1380, 3500)])
def na_colina(n, r, cb):
    c = 0
    for _ in range(6000):
        x, y = R.uniform(5000, 11000), R.uniform(4000, 6200); i = (int(y / E), int(x / E))
        if dtopo[i] > r and cam[i] < -r and not ocup[i] and not solido[i]: cb(x, y); elipse(ocup, x, y, r * 4.2, r * 2.6); c += 1
        if c >= n: break
na_colina(34, 62, lambda x, y: arvore(x, y, None, int(R.integers(270, 350))))
# ------------------------------------------------------------------ praças e miudezas
toca = []
def obj(n, x, y, rx, ry, e=0, fala='', forca=False):
    if rx and not fala and not forca and (solido[int((y - ry) / E), int(x / E)] or cheio[int(np.clip(y / E, 0, h4 - 1)), int(x / E)]): return False
    pecas.append([n, x, y, int(e), 'o', 0])
    if rx: elipse(solido, x, y - ry * .8, rx, ry); elipse(cheio, x, y - ry * .8, rx + 24, ry + 16)
    if fala: toca.append([x, y - ry * .8, rx, ry, fala])
    return True
pecas.append(['praca_fonte', CX, 7990, 0, 'o', 0]); elipse(solido, CX, 7890, 178, 96); elipse(cheio, CX, 7890, 204, 116); toca.append([CX, 7890, 178, 96, 'A água da fonte é fresca. No fundo brilham moedas de quem fez um pedido.'])      # a base inteira (pedido do Samuel)
obj('praca_estatua', 8180, 6640, 76, 26, 0, 'Rei Davi, metade homem e metade leão. O primeiro a unir os povos de Gaia.')
obj('praca_quadro', 7290, 8200, 120, 14, 0, 'O quadro de missões da guilda. Ainda não há nenhum pedido para Jin.')
for s in (-1, 1): obj('praca_poco', CX + s * 5250 + 150, 6760, 92, 34, 0, 'Um poço fundo. O balde volta cheio de água gelada.')
for n, x, y in (('praca_barraca_frutas', 7560, 8300), ('praca_barraca_peixe', 8460, 8300), ('praca_barraca_barro', 8740, 8130), ('praca_carroca', 7160, 7800), ('praca_barraca_frutas', 2560, 6880), ('praca_barraca_barro', 13040, 6890), ('praca_barraca_peixe', 13480, 6870), ('praca_carroca', 2980, 6900)): obj(n, x, y, 104 if 'barraca' in n else 88, 24)
for s in (-1, 1):
    for x, y in ((330, 7640), (560, 8060)): obj('praca_banco', CX + s * x, y, 90, 14)
    for q in range(3): obj('rua_vaso', 7930 + s * (500 + 40 * q), 6500 + 55 * q, 24, 9)
    for y in np.arange(8560, SUL - 200, 440):
        obj('praca_poste', CX + s * 196, y, 12, 6); obj('bandeira_rua', CX + s * 204, y + 220, 26, 10)
    for x, y in ((700, 7560), (760, 8240), (430, 6480)): obj('praca_poste', CX + s * x, y, 12, 6)
    obj('praca_poste', CX + s * 215, SUL + 165, 12, 6, 0, '', True); obj('praca_poste', CX + s * 215, SUL + 480, 12, 6, 0, '', True); obj('bandeira_mastro', CX + s * 435 + 55, SUL + 210, 12, 6); obj('bandeira_mastro', CX + s * 435 + 55, SUL + 420, 12, 6)
    for n, x, y in (('praca_poste', 300, 4235), ('praca_poste', 700, 4250), ('praca_poste', 205, 4735), ('praca_poste', 390, 6330)): obj(n, CX + s * x, y, 12, 6, 0, '', True)
obj('bandeira_varal', 7560, 8130, 0, 0); obj('bandeira_varal', 8420, 8110, 0, 0)
for k in range(8):                                             # postes no lado de baixo das ruas
    a, b = largura(FILA[k][0] + FILA[k][1] * .5)
    for x in np.arange(a + 700, b - 600, 520):
        y = yf(k, x); c = drua[int(y) // E:int(y + 330) // E, int(x) // E]; f = np.where(c < -8)[0]
        if len(f) and abs(x - CX) > 420 and f[0] > 12 and not cheio[int(y) // E + f[0], int(x) // E]: obj('praca_poste', x, y + f[0] * E + 6, 12, 6)
na_colina(16, 24, lambda x, y: None)
for _ in range(9000):                                          # e na beira do caminho da colina
    x, y = R.uniform(5200, 10800), R.uniform(4250, 6200); i = (int(y / E), int(x / E))
    if -34 < cam[i] < -14 and dtopo[i] > 20 and not ocup[i]: obj('praca_poste', x, y, 12, 6); elipse(ocup, x, y, 330, 190)
for x, y in ((CX - 90, 9500), (CX - 3350, 5200), (CX + 3350, 8420), (CX + 5250, 5200), (CX - 5250, 7400), (CX + 1500, 8500)): pecas.append(['rua_bueiro', x, y, 0, 'c', 0])
obj('rua_placa', CX - 240, SUL + 330, 16, 7, 0, 'Reino Nobre. A capital de Gaia fica logo depois do portão.')
MIUDO = {'rua_barril': (30, 11), 'rua_caixas': (50, 14), 'rua_sacos': (50, 14), 'rua_lenha': (48, 12), 'rua_vaso': (24, 9), 'rua_feno': (42, 15)}
for n, x, y, e, f in list(postas):                             # ao lado das portas
    pobre = n.split('_')[0] in ('casas', 'oficinas', 'lojas', 'guilda'); L = list(MIUDO) if pobre else ['rua_vaso']; dg = n.endswith('diagonal')
    for s in (-1, 1):
        if R.random() < (.62 if pobre else .85):
            q = L[R.integers(len(L))]; X, Y = f[0] if s < 0 else (f[2] if dg else f[1]); rx, ry = MIUDO[q]; X += s * (rx + 14); Y += 14
            if 0 < X < W and drua[int(Y / E), int(X / E)] < 22: obj(q, X, Y, rx, ry, R.random() < .5)
    if n == 'predios_quartel_frente':
        w = TAM(n)[0]
        for s in (-1, 1): bandeira('parede', x + s * 188, y, 366, .56, y + 2)
def livre(x, y, r, rua=20):
    a, b = int((x - r) / E), int((x + r) / E); c, d = int((y - r * .7) / E), int((y + r * .5) / E)
    return a > 0 and c > 0 and b < w4 and d < h4 and not cheio[c:d, a:b].any() and drua[c:d, a:b].max() < -rua and dter[c:d, a:b].max() < -rua
for n, x, y, e, f in list(postas):
    if n.startswith('casas') and R.random() < .6 and livre(x + 160, y - 250, 110): obj('rua_varal', x + 160, y - 250, 100, 8)
for n, x, y, e, f in sitios:
    for i in range(5): obj('rua_cerca', x + 340 + 92 * i, y - 60, 46, 7); obj('rua_cerca', x - 340 - 92 * i, y - 60, 46, 7)
    for i in range(2): obj('rua_feno', x + 380 + 110 * i, y + 60 + 20 * i, 42, 15)
# ------------------------------------------------------------------ árvores (as do Bosque)
for _ in range(26000):
    x, y = R.uniform(150, W - 150), R.uniform(420, H - 120); de = dentro[int(y / E), int(x / E)]
    if len(arv) > 560: break
    if livre(x, y, 140 if de else 116, 34) and (de or R.random() < .45): arvore(x, y)
# ------------------------------------------------------------------ plantas e capim: um recorte do Bosque repetido, cada vez espelhado
B = json.load(open('data/world.json'))['plants']; TG = json.load(open('data/tallgrass.json'))['tufts']; plantas = []; tufos = []
SEMP = np.zeros((h4, w4), np.uint8); [poli(SEMP, [(q[1] - TAM(q[0])[0] / 2, q[2] - 95), (q[1] + TAM(q[0])[0] / 2, q[2] - 95), (q[1] + TAM(q[0])[0] / 2, q[2] + 5), (q[1] - TAM(q[0])[0] / 2, q[2] + 5)]) for q in postas]      # degraus e varandas dos prédios
def lugar(x, y, m): i = (int(y / E), int(x / E)); return not SEMP[i] and drua[i] < -m and dter[i] < -m and not solido[i] and not tem[i]
for j in range(3):
    for i in range(3):
        for p in B:
            x, y = (7835 - p[0] if (i + j) % 2 else p[0]) + i * 7835, p[1] + j * 4600
            if x < W - 4 and y < H - 4 and lugar(x, y, 12) and not (cheio[int(y / E), int(x / E)] and R.random() < .55): plantas.append([OX + round(x), round(y)] + p[2:7] + [1 - int(p[7]) if (i + j) % 2 else p[7]] + p[8:])
        for p in TG:
            x, y = p[0] + i * 6100, p[1] + j * 4300
            if x < W - 4 and y < H - 4 and lugar(x, y, 40) and (not dentro[int(y / E), int(x / E)] or R.random() < .45): tufos.append([OX + round(x), round(y)] + p[2:])
def pes(n):
    a = cv2.imread(ACHA(n), -1)[..., 3] > 128; h, w = a.shape; b = np.where(a.any(0), h - np.argmax(a[::-1], 0), 0); r = []
    for i in range(12): c = b[int(i * w / 12):int((i + 1) * w / 12)]; r.append(int(np.percentile(c[c > 0], 50)) if (c > 0).mean() > .3 else -1)
    return r
# ------------------------------------------------------------------ o que cresce no pé e nas paredes: hera, terra, capim e plantas do Bosque
N1 = cv2.resize(R.random((60, 74)).astype(np.float32), (w4, h4), interpolation=cv2.INTER_CUBIC); MOITA = lambda x, y: float(N1[min(h4 - 1, max(0, int(y / E))), min(w4 - 1, max(0, int(x / E)))])
def pavi(x, y, m=4): i = (min(h4 - 1, max(0, int(y / E))), min(w4 - 1, max(0, int(x / E)))); return drua[i] > m
def verde(x, y, forca=1., alto=True):
    """uma touceira ou planta com o pé em (x, y)"""
    if pavi(x, y + 6, 6): return
    v = MOITA(x, y); 
    if alto and (v > .47 if alto == 1 else True) and R.random() < forca: tufos.append([OX + round(x), round(y), int(R.integers(7)), round(float(R.uniform(0, 6.2)), 3)])
    elif R.random() < forca * (.55 if v > .4 else .28): p = B[R.integers(len(B))]; plantas.append([OX + round(x), round(y)] + p[2:4] + [round(float(R.uniform(.62, .95)), 2)] + p[5:])
def barra(x0, y0, x1, s, k=1.):
    """terra ao longo do pé do muro"""
    l = 320 * .8 - 1; n = max(1, round((x1 - x0) / l)); kx = (x1 - x0) / n / l
    C_ = [MOITA(x0 + (i + .5) * l * kx, y0 + s * (i + .5) * l * kx) > .46 for i in range(n)]; global CAPIM; CAPIM = [(x0 + i * l * kx + 14, x0 + (i + 1) * l * kx - 14) for i in range(n) if C_[i]]
    for i in range(n):
        x = x0 + i * l * kx; e_, d_ = i and C_[i - 1], i < n - 1 and C_[i + 1]; nm = 'pe_s' if C_[i] else 'pe_ed' if e_ and d_ else 'pe_e' if e_ else 'pe_d' if d_ else 'pe_%d' % R.integers(3); pecas.append([nm, x, y0 + s * (x - x0) - 26 * .8, 0, 'g', kx, s])
SEM_HERA = 0
for p in list(pecas):
    n, x, y = p[:3]
    if p[4] == 'a' and n.startswith(('muro_', 'castelo_m')) and n not in ('castelo_m2', 'castelo_m2b'):
        w, h = TAM(n); sg = -1 if p[3] else 1; s = p[7] / p[6] * sg; cas = n.startswith('castelo'); k = .8 if cas else 1.; ponta = n == 'muro_reta_p'; inc = abs(s)
        ini = (45 + 88 * k) if 'reta' not in n else 86 if ponta else 4; fim = w - (45 if 'reta' not in n else 0) - (4 if 'reta' in n else 0); X = lambda u: x + sg * u; Y = lambda u: y + p[7] / p[6] * u - 3; xa, xb = sorted((X(ini - 30), X(fim))); barra(xa, y + s * (xa - x) - 3, xb, s)
        u = ini + R.uniform(0, 120)
        while u < fim - 40:                                    # hera: manchas, com vãos de parede limpa
            i = R.integers(4); nm = 'hera_s%d' % i; c = (.62 if inc > 1.1 else .85 if inc > .5 else 1.) * R.uniform(.85, 1.12) * k; lw = TAM(nm)[0] * c
            if u + lw < fim - 14 and R.random() < .62: e = R.uniform(.82, 1.08) * k; pecas.append([nm, X(u), Y(u) + 1.6, p[3], 'a', e, c / e, p[7] / p[6] * c / e]); u += lw
            u += R.uniform(110, 520) * (.55 if inc > 1.1 else 1)
        u = ini + R.uniform(60, 420)
        while u < fim - 60:                                    # e a que cai da cornija
            nm = 'hera_c%d' % R.integers(3); c = (.62 if inc > 1.1 else .85 if inc > .5 else 1.) * k; lw = TAM(nm)[0] * c
            if u + lw < fim - 14: e = k; pecas.append([nm, X(u), Y(u) + 1.6, p[3], 'a', e, c / e, p[7] / p[6] * c / e, (R.uniform(318, 330) * k - TAM(nm)[1] * k)])
            u += lw + R.uniform(260, 900) * (.55 if inc > 1.1 else 1)
        u = ini - 20
        while u < fim: verde(X(u) + R.normal(0, 3), Y(u) + 3 + 26 * R.random() ** 1.6 * min(1, MOITA(X(u), Y(u)) * 1.5), .95, 2 if any(a_ < X(u) < b_ for a_, b_ in CAPIM) else 0); u += R.uniform(5, 26) * (1.5 - min(1, MOITA(X(u), Y(u)) * 1.3)) * (.6 if inc > 1.1 else .8 if inc > .5 else 1)
    elif 'torre' in n or n.startswith(('muro_t', 'castelo_t')):
        k = .8 if n.startswith('castelo') else 1.; cy = y - 41 * k; pecas.append(['pe_ts' if MOITA(x, cy + 45 * k) > .47 else 'pe_t', x, cy + 13 * k, int(R.integers(2)), 'g', k, 0, 1])
        if R.random() < .45 and 'quadrada' not in n and n not in ('muro_torre_n', 'castelo_t6', 'castelo_t11'): nm = 'hera_t%d' % R.integers(2); u = R.uniform(4, 30) * k * (-1 if p[3] else 1); w = TAM(nm)[0] * k; pecas.append([nm, x + u - w / 2, y - 2, 0, 'a', k, 1., 0])
        for a in np.arange(-80, 81, 11): b = np.radians(a + R.normal(0, 3)); verde(x + np.sin(b) * 97 * k, cy + np.cos(b) * 45 * k + R.uniform(0, 7), .7, 2 if MOITA(x, cy + 45 * k) > .47 else 0)
    elif p[4] in 'fd' and n != 'muro_quadrada':                # prédios: capim e plantas no pé da parede, nunca na frente da porta
        w = TAM(n)[0]; c = PES.setdefault(n, pes(n)); h = T[n][1]; m = len(c); u = 8.
        while u < w - 8:
            j = min(m - 1, int(u / w * m)); yb = y - (h - c[m - 1 - j if p[3] else j]) * ESC.get(n, .5); ux = (u - w / 2) * (-1 if p[3] else 1); meio = any(abs(ux - c_) < l_ / 2 + 22 for c_, l_ in PRED.get(n, {}).get('portas', [])) or n.startswith(('mansoes', 'predios')) and abs(ux) < (150 if n.startswith('mansoes') else 95)
            if not meio and c[m - 1 - j if p[3] else j] > 0: verde(x - w / 2 + u, yb + R.uniform(1, 9), 1.3 if u < 46 or u > w - 46 else .8, False)
            u += R.uniform(7, 20)
        if n in ('casas_palha_frente', 'casas_palha_frente_b', 'predios_templo_frente') and R.random() < .8:   # hera nas casas de pedra
            g = 1 if R.random() < .5 else -1; a_ = cv2.imread(ACHA(n), -1)[..., 3]; ln = np.where(a_[-60] > 200)[0]; bx = (ln[0] if g < 0 else ln[-1]) * .5; bx = w - bx if p[3] else bx; g = -g if p[3] else g; nm = 'hera_s1'; e = .5 if 'casas' in n else .85; lw = TAM(nm)[0] * e
            pecas.append([nm, x - w / 2 + bx - (lw * .86 if bx > w / 2 else lw * .14), y - 1, 0, 'a', e, 1., 0])
    elif n == 'muro_quadrada':
        for g in (-1, 1):
            for u in np.arange(70, 118, 12): verde(x + g * u, y + R.uniform(2, 9), .9)
            for v in np.arange(0, 96, 14): verde(x + g * R.uniform(108, 116), y - v, .6)
# ------------------------------------------------------------------ grava
solido[:, :8] = 1; solido[:, -8:] = 1; solido[:430 // E] = 1; solido[-2:] = 1
gordo = cv2.dilate(solido, np.ones((3, 5), np.uint8)); open('data/reino_solido.bin', 'wb').write(zlib.compress(np.packbits(gordo, axis=1, bitorder='little').tobytes(), 9))
m = 1 - cv2.dilate(pe, np.ones((3, 3), np.uint8)); m[tem > 0] = 1; dter2 = np.maximum(dter, 30 - cv2.distanceTransform(m, cv2.DIST_L2, 5) * E); dter2 = np.maximum(dter2, 20 - np.abs(dmorro - 6))
som = cv2.GaussianBlur((pe * (1 - tem)).astype(np.float32), (0, 0), 9) * 255
red = lambda a: cv2.resize(a, (W // 8, H // 8), interpolation=cv2.INTER_AREA); cod = lambda d: np.clip(128 + red(d) * .6, 0, 255)
cv2.imwrite('assets/reino/ruas.png', np.dstack([np.clip(red(som), 0, 255), cod(dter2), cod(drua)]).astype(np.uint8))
lado = [[i, j] for j in range((H + 511) // 512) for i in range((W + 511) // 512) if max(drua[j * 128:(j + 1) * 128, i * 128:(i + 1) * 128].max(), dter2[j * 128:(j + 1) * 128, i * 128:(i + 1) * 128].max()) > -70]
f = lambda v: [round(float(a), 3) if isinstance(a, (float, np.floating)) else (int(a) if isinstance(a, np.integer) else a) for a in v]
json.dump({'w': W, 'h': H, 'pes': {n: pes(n) for n in {p[0] for p in pecas if p[4] == 'd'}}, 'esc': ESC, 'tam': {p[0]: [round(v, 1) for v in TAM(p[0])] for p in pecas if p[4] == 'a'}, 'pecas': [f(p) for p in pecas], 'arvores': [f(a) for a in arv], 'toca': [f(t) for t in toca], 'ruas': lado, 'plantas': plantas, 'tufts': tufos}, open('data/reino_cidade.json', 'w'), separators=(',', ':'))
print(len(pecas), 'peças', len(postas), 'prédios', len(arv), 'árvores', len(plantas), 'plantas', len(tufos), 'tufos; blocos de rua', len(lado), 'sul', SUL)
usadas = {p[0] for p in pecas} | {'rua', 'terra'}
for g in glob.glob('assets/reino/*.webp'):
    if os.path.basename(g).startswith(('npc_', 'forja_', 'fonte_', 'sala_', 'mob_', 'povo_', 'sold_')): continue          # usadas direto pelos scripts, não são peças do mapa
    n = os.path.basename(g)[:-5]
    if n not in usadas:
        shutil.move(g, RES + n + '.webp')
        for z in (g + '.import', 'assets/reino/luz/%s.webp.import' % n):
            if os.path.exists(z): os.remove(z)
        if os.path.exists('assets/reino/luz/%s.webp' % n): shutil.move('assets/reino/luz/%s.webp' % n, RES + n + '.luz.webp')
for n in usadas:
    if not os.path.exists('assets/reino/%s.webp' % n): shutil.move(RES + n + '.webp', 'assets/reino/%s.webp' % n)
    if os.path.exists(RES + n + '.luz.webp'): shutil.move(RES + n + '.luz.webp', 'assets/reino/luz/%s.webp' % n)
print(len(usadas), 'peças em uso')
# ------------------------------------------------------------------ planta para conferir (e o mapa do medalhão)
s = 1 / 4.; ru = lambda c: cv2.resize(R.random((h4 // c + 2, w4 // c + 2)).astype(np.float32), (w4, h4), interpolation=cv2.INTER_CUBIC)
im = np.zeros((h4, w4, 3), np.float32); im[:] = (44, 98, 62); im *= (.82 + .22 * ru(90) + .14 * ru(12))[..., None]; k = np.clip(dter2 / 20 + .5, 0, 1)[..., None]; im = im * (1 - k) + np.float32([92, 124, 152]) * k; k = np.clip(drua / 12 + .5, 0, 1)[..., None]; im = im * (1 - k) + np.float32([138, 148, 156]) * (.9 + .2 * ru(4))[..., None] * k
for x, y in json.load(open('data/reino_blocos.json')):
    b = cv2.imread('assets/mountains/b_%d_%d.png' % (x, y), -1).astype(np.float32); b = cv2.resize(b, (128, 128), interpolation=cv2.INTER_AREA); a, c = y // 4, (x - OX) // 4; A = b[..., 3:] / 255; im[a:a + 128, c:c + 128] = im[a:a + 128, c:c + 128] * (1 - A) + b[..., :3] * A
cache = {}; TR = {}
for n in {a[0] for a in arv}:
    q = cv2.imread('assets/arvores/%s_tronco.png' % n, -1).astype(np.float32); c = cv2.imread('assets/arvores/%s_copa.png' % n, -1).astype(np.float32); A = c[..., 3:] / 255; o = np.dstack([c[..., :3] * A + q[..., :3] * q[..., 3:] / 255 * (1 - A), np.maximum(c[..., 3], q[..., 3])]); TR[n] = o
def warp(q, Mt):
    h, w = q.shape[:2]; c = np.float32([[0, 0, 1], [w, 0, 1], [0, h, 1], [w, h, 1]]) @ Mt.T; x0, y0 = np.floor(c.min(0)).astype(int); x1, y1 = np.ceil(c.max(0)).astype(int) + 1; x0c, y0c = max(0, x0), max(0, y0); x1c, y1c = min(w4, x1), min(h4, y1)
    if x1c <= x0c or y1c <= y0c: return
    Mt = Mt.copy(); Mt[:, 2] -= (x0c, y0c); z = cv2.warpAffine(q, Mt, (x1c - x0c, y1c - y0c), flags=cv2.INTER_AREA); t = im[y0c:y1c, x0c:x1c]; t[:] = z[..., :3] + t * (1 - z[..., 3:] / 255)
def peca(p):
    n = p[0]
    if n not in cache: q = cv2.imread(ACHA(n), -1).astype(np.float32); q[..., :3] *= q[..., 3:] / 255; cache[n] = cv2.resize(q, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
    q = cache[n]; h, w = q.shape[:2]; k = ESC.get(n, .5) * 4 * s; k *= p[5] if p[4] in 'am' else p[6] if p[4] == 't' else 1; sg = -1 if p[3] else 1
    if p[4] == 'g': k = ESC.get(n, .5) * 4 * s; return warp(q, np.float32([[(-1 if p[3] and len(p) > 7 else 1) * k * p[5], 0, (p[1] - (0 if len(p) < 8 else (-1 if p[3] else 1) * 150 * p[5])) * s], [k * p[5] * p[6], k * (p[5] if len(p) > 7 else 1), (p[2] - (85 * p[5] if len(p) > 7 else 0)) * s]]))
    if p[4] == 'a': r = 14.5 if 'diagonal' in n else 0; return warp(q, np.float32([[sg * k * p[6], 0, p[1] * s - sg * k * p[6] * r], [k * p[7], k, (p[2] - (p[8] if len(p) > 8 else 0)) * s - k * h - k * p[7] * r]]))
    if p[4] == 't': q = q[:max(1, int(p[5] * s / k))]; return warp(q, np.float32([[sg * k, 0, p[1] * s - sg * k * w / 2], [0, k, p[2] * s]]))
    if p[4] == 'b': k *= p[5]; return warp(q, np.float32([[sg * k, 0, p[1] * s - sg * k * w / 2], [0, k, p[2] * s - (k * h if 'flamula' in n else 0)]]))
    warp(q, np.float32([[sg * k, 0, p[1] * s - sg * k * w / 2], [0, k, p[2] * s - k * h]]))
def sy(p): return p[6] if p[4] == 'b' else -9999 if p[4] in 'cg' else (p[2] - 40 if abs(p[7]) < .02 else p[2] - abs(p[7]) * p[5] * (T[p[0]][0] / 2 - 1) + 45 * p[5] if p[7] < 0 else p[2] + 45 * p[5]) if p[4] == 'a' else p[2] + ALTO * p[6] + p[7] if p[4] == 't' else p[2]
for _, t, p in sorted([(sy(p), 0, p) for p in pecas] + [(a[2], 1, a) for a in arv], key=lambda v: v[:2]):
    if t: i = AT[p[0]]; k = p[3] / i['h'] * s; warp(TR[p[0]], np.float32([[k, 0, p[1] * s - i['pe'][0] * k], [0, k, p[2] * s - i['pe'][1] * k]]))
    else: peca(p)
im = np.clip(im, 0, 255).astype(np.uint8); cv2.imwrite('/tmp/planta.png', im); cv2.imwrite('/tmp/planta_p.jpg', cv2.resize(im, (2000, 1600), interpolation=cv2.INTER_AREA))
cv2.imwrite('assets/hud/mapas/reino.webp', cv2.resize(im, (3200, 2560), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 80]); cv2.imwrite('assets/hud/mapas/reino_p.webp', cv2.resize(im, (640, 512), interpolation=cv2.INTER_AREA), [cv2.IMWRITE_WEBP_QUALITY, 80])
