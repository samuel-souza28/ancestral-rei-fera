#!/usr/bin/env python3
"""Colunas do 4o andar (Samuel, 1/1: "a parte de cima da coluna está por baixo da base de outra"). Cada coluna tem ~680 de altura: aqui elas são espalhadas em raias,
e nenhuma base cai em cima do topo ou do corpo de outra; o topo termina em chão livre ou no vazio, nunca no meio de uma parede; longe de trilhos, cristais, escada e do acampamento.
Roda depois do cantos_mirante.py 4 e antes do fecha_salao.py. Saída: data/gruta_4.json (peças coluna1..4 e a lista colunas)"""
import json, pickle, sys, cv2, numpy as np; sys.path.insert(0, 'tools')
p = 'data/gruta_4.json'; d = json.load(open(p)); F = pickle.load(open('/home/claude/gruta_base/par_4.pkl', 'rb'))[1]; D = cv2.distanceTransform(F, cv2.DIST_L2, 5) * 2; r = np.random.default_rng(12); H, W = F.shape
ALT, LB, LF = 676., 185., 92.          # altura da coluna, meia largura da base e do corpo (escala 1)
TRILHO = [[(1648, 2392), (1660, 2560), (1640, 2800), (1560, 3040), (1392, 3300)], [(1448, 3488), (1560, 3680), (1612, 3920), (1620, 4120), (1672, 4368)], [(6240, 1632), (6000, 1920), (5720, 2200)], [(5560, 2352), (5540, 2600), (5560, 2880), (5640, 3120), (5728, 3300)],
          [(5732, 3520), (5672, 3840), (5700, 4160), (5820, 4520), (6000, 4960)], [(4540, 4820), (4920, 4760), (5280, 4780), (5600, 4880), (5960, 5040)], [(3120, 4940), (3440, 5048), (3760, 5088), (4080, 5040), (4320, 4920)]]
T = np.array([(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for l in TRILHO for a, b in zip(l, l[1:]) for t in np.linspace(0, 1, 9)])
OUT = [q for q in d['pecas'] if not q[0].startswith('coluna')]; baixo = ('cascalho', 'musgo', 'folha', 'moita'); O = np.array([(q[1], q[2]) for q in OUT if not q[0].startswith(baixo) and not q[0].startswith(('cipo', 'archote', 'veio'))]); cx, cy = d['campo']; ALVO = [(1330, 2740), (1190, 3760), (2110, 2140), (2100, 2910), (1960, 3700), (2150, 4480), (2832, 1634), (2770, 2420), (2590, 4060), (2740, 4830), (3430, 2080), (3270, 4430), (4060, 4440), (4270, 2150), (5190, 2030), (4870, 2660), (4960, 3420), (4790, 4250), (4440, 5010), (5430, 4370), (5900, 2920), (5930, 3740)]
def dt(x, y): return D[int(np.clip(y / 2, 0, H - 1)), int(np.clip(x / 2, 0, W - 1))]
def custo(x, y, e, L):
    c = 0.; a = ALT * e; t = y - a; b = dt(x, y - 40)
    if b < 235: c += 6 + (235 - b) / 20
    s = F[int(max(0, t - 10) / 2):int((t + 170) / 2), int((x - 105) / 2):int((x + 105) / 2)]; ro = 1 - s.mean(); c += 0 if ro < .004 else (12 * ro * (1 - ro) + 2.5 if ro < .97 else 0)
    if ro < .004 and dt(x, t + 60) < 130: c += 1
    for (u, v, k) in L:          # quem está ao norte não pode pisar no topo nem no corpo de quem está ao sul
        n, m = ((x, y, e), (u, v, k)) if y < v else ((u, v, k), (x, y, e)); dx = abs(n[0] - m[0]); fo = n[1] + 46 - (m[1] - ALT * m[2])
        if dx < LB * n[2] + LF * m[2] + 14 and fo > 0: c += 8 + fo / 40
        if np.hypot(dx, n[1] - m[1]) < 430: c += 4
    if len(O):
        q = (np.abs(O[:, 0] - x) < 225) & (O[:, 1] > y - 160) & (O[:, 1] < y + 46); c += 3 * q.sum(); q = (np.abs(O[:, 0] - x) < 130) & (O[:, 1] > t - 20) & (O[:, 1] < t + 200); c += 1.2 * q.sum(); q = (np.abs(O[:, 0] - x) < 60) & (O[:, 1] >= t + 200) & (O[:, 1] <= y - 160); c += .25 * q.sum()
    q = np.abs(T[:, 0] - x) - LB * .8; c += 5 * ((q < 40) & (T[:, 1] > y - 130) & (T[:, 1] < y + 50)).any()
    if ((x - cx) / 1010) ** 2 + ((y - cy) / 760) ** 2 < 1: c += 20
    if y > cy and abs(x - cx) < 900 and t < cy + 470: c += 6
    for u, v, rx, ry in ((d['desce'][0], d['desce'][1], 420, 380), (d['entrada'][0], d['entrada'][1], 420, 420), (d['mirante'][0], d['mirante'][1] + 260, 900, 330)): c += 20 * (((x - u) / rx) ** 2 + ((y - v) / ry) ** 2 < 1)
    return c
L = []; E = [float(r.uniform(.93, 1.04)) for _ in ALVO]
for i, (x, y) in enumerate(ALVO): L.append((x, y, E[i]))
for volta in range(14):          # cada uma procura em volta do lugar dela, olhando as outras
    for i, (x0, y0) in enumerate(ALVO):
        o = L[:i] + L[i + 1:]; x, y, e = L[i]; m = (custo(x, y, e, [q for q in o if q]) + .004 * np.hypot(x - x0, y - y0), x, y)
        for _ in range(260): a, b = x0 + r.normal(0, 130), y0 + r.normal(0, 130); k = custo(a, b, e, o) + .004 * np.hypot(a - x0, b - y0); m = min(m, (k, a, b))
        L[i] = (m[1], m[2], e)
B = [(custo(*q, L[:i] + L[i + 1:]), q) for i, q in enumerate(L)]; fica = []
for c, q in sorted(B, key=lambda v: v[0]):          # a que ainda atrapalha sai
    if custo(*q, fica) < 2.4: fica.append(q)
    else: print('fora', [round(v) for v in q[:2]], round(custo(*q, fica), 1))
fica.sort(key=lambda q: q[1]); nova = [['coluna%d' % (k % 4 + 1), round(x, 1), round(y, 1), round(e, 3), int(r.random() < .5)] for k, (x, y, e) in enumerate(fica)]; d['pecas'] = OUT + nova; d['colunas'] = [[round(x, 1), round(y, 1), 150., 200.] for x, y, _ in fica]; json.dump(d, open(p, 'w')); print(len(nova), 'colunas', [(round(x), round(y)) for x, y, _ in fica])
