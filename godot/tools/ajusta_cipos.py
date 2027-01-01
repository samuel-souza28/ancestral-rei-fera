#!/usr/bin/env python3
"""Depois de repintar as bordas (31/12): os cipós descem para baixo da pedra de borda, no lugar em que o paredão começa. Antes: gerar_gruta.py N --encontros. uso: ajusta_cipos.py N"""
import json, sys, numpy as np
n = int(sys.argv[1]); a = 'data/gruta_%d.json' % n; d = json.load(open(a)); z = np.load('/tmp/enc_%d.npz' % n); f = z['face']; pn = int(d.get('arte', n)); T = None
for l in ('', 'b', 'c', 'd', 'e', 'f'):
    j = json.load(open('data/gruta_pecas_%d%s.json' % (pn, l)))
    if 'cipo' in j: T = [v * j['_e'] for v in j['cipo']]
def topo(x, pe):
    c = f[:, int(x / 2)]; j = int(pe / 2) - 2
    while j > 0 and not c[j] and pe / 2 - j < 26: j -= 1
    k = j
    while k > 0 and c[k]: k -= 1
    return pe - k * 2
P = []; mex = fora = 0
for q in d['pecas']:
    if q[0] == 'cipo':
        al, la = T[3] * q[3], T[2] * q[3]; pe = q[2] + 236 - 2 - al * .5 if len(q) < 6 else q[5]; t = [topo(q[1] + dx, pe) for dx in np.linspace(-la * .48, la * .48, 9)]; m = min(t)
        if m < al * .8 + 20: fora += 1; continue
        y = round(pe - m + 8 + al * .5, 1); mex += abs(y - q[2]) > 3; q[2] = y
    P.append(q)
d['pecas'] = P; json.dump(d, open(a, 'w')); print(n, 'cipós mexidos', mex, 'tirados', fora)
