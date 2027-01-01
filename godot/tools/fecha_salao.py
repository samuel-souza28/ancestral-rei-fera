#!/usr/bin/env python3
"""Arremate do 4o andar, depois do cantos_mirante.py e do colunas_salao.py: pedaços que são só chão (o jogo não os tapa de preto); pedrinhas e plantas no pé do mirante."""
import sys; sys.path.insert(0, 'tools')
import gzip, json, numpy as np
p = 'data/gruta_4.json'; d = json.load(open(p)); f = (d['sw'] + 7) // 8; S = np.unpackbits(np.frombuffer(gzip.decompress(open('data/gruta_4.bin', 'rb').read()), np.uint8)[:f * d['sh']], bitorder='little').reshape(d['sh'], f * 8)[:, :d['sw']]
T = {tuple(b) for b in d['blocos']}; import pickle; F_ = pickle.load(open('/home/claude/gruta_base/par_4.pkl', 'rb'))[1]; d['liso'] = [[x, y] for y in range(0, d['h'], 512) for x in range(0, d['w'], 512) if (x, y) not in T and F_[y // 2:(y + 512) // 2, x // 2:(x + 512) // 2].mean() > .02]
x, y = d['mirante']; d['pecas'] = [q for q in d['pecas'] if not (abs(q[1] - x) < 1030 and -400 < q[2] - y < 250 and (q[2] - y < 175 or abs(q[1] - x) > 700))]          # a rocha do mirante toma a parede inteira: sai o que estava pendurado ou encostado nela
r = np.random.default_rng(4); pe = []          # pedrinhas, musgo e folhas no pé da mureta: casam a pedra com o chão
for k, u in enumerate(np.linspace(-395, 395, 15)):
    n, e = (('cascalho', .34), ('moita', .42), ('cascalho2', .30), ('samambaia2', .46), ('cascalho', .28), ('musgo2', .20))[k % 6]
    if abs(abs(u) - 184) < 34: n, e = 'cascalho2', .22
    pe.append([n, round(float(x + u + r.uniform(-14, 14)), 1), round(float(y + 44 + r.uniform(-3, 8)), 1), e, int(r.random() < .5)])
for u in (-742, -628, -536, 520, 610, 722):          # e no pé das rochas da arte, que vêm para a frente
    n, e = (('cascalho', .40), ('samambaia2', .52), ('cascalho2', .36), ('moita', .46))[abs(u) // 10 % 4]; t = max(0, abs(u) - 660) * .24; pe.append([n, x + u, round(float(y + 128 + t + r.uniform(4, 16)), 1), e, int(u > 0)])
pe += [['samambaia2', 3566., 1216., .50, 0], ['cascalho', 3696., 1228., .38, 1], ['moita', 3812., 1146., .42, 0], ['cascalho2', 3838., 1044., .34, 0], ['samambaia2', 3836., 972., .46, 1],          # no pé das paredes que abrem dos dois lados
       ['samambaia2', 5350., 1000., .46, 0], ['cascalho', 5296., 1100., .36, 0], ['moita', 5304., 1204., .44, 1], ['samambaia2', 5356., 1250., .50, 0], ['cascalho2', 5448., 1272., .36, 1]]
d['pecas'] += pe
# nada dentro da rocha nem encostado nela: vai para o chão livre mais perto, ou sai
import cv2, pickle; D = cv2.distanceTransform(pickle.load(open('/home/claude/gruta_base/par_4.pkl', 'rb'))[1], cv2.DIST_L2, 5) * 2; fica = []
for q in d['pecas']:
    if q[0].startswith(('cipo', 'archote', 'veio', 'coluna')): fica.append(q); continue
    X, Y = int(q[1] / 2), int(q[2] / 2)
    if D[min(Y, D.shape[0] - 1), min(X, D.shape[1] - 1)] >= 15: fica.append(q); continue
    a, b = max(0, X - 75), max(0, Y - 75); v = D[b:Y + 76, a:X + 76]; yy, xx = np.where(v >= 24)
    if len(yy): k = np.argmin(np.hypot(yy + b - Y, xx + a - X)); print('muda', q[0], q[1:3], '->', (xx[k] + a) * 2, (yy[k] + b) * 2); q[1], q[2] = float((xx[k] + a) * 2), float((yy[k] + b) * 2); fica.append(q)
    else: print('sai', q)
d['pecas'] = fica
json.dump(d, open(p, 'w')); print(len(d['liso']), 'pedaços de chão liso', len(d['pecas']), 'peças')
