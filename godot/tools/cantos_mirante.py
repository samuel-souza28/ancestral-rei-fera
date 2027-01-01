#!/usr/bin/env python3
"""4o andar: bordas no padrão aprovado (gruta_bordas.py) e os pedidos do Samuel de 31/12 e 1/1:
- mirante: a arte da fenda fica POR TRÁS da rocha feita por código; a fita de pedras sobe pelos dois lados e dela descem paredes que abrem para o pé (ENCOSTAS);
- esporões: a parede solta perto da entrada tem altura cheia e termina redonda (traço vermelho de 1/1); a ponta da parede leste do mirante também.
Roda depois do gerar_gruta.py 4; em seguida: saia_borda.py 4, colunas_salao.py e fecha_salao.py.
Saída: blocos em /home/claude/gruta_base/a4, data/gruta_4.bin, data/gruta_frente_4.json, assets/pequebite/canto_{e,d}.webp, data/mirante_cantos.json   (SO=--prova: só as camadas do mirante)"""
import sys, os, json, pickle
import cv2, numpy as np
sys.path.insert(0, 'tools'); import gruta_rocha as GR, gruta_bordas as GBO
from scipy.ndimage import gaussian_filter1d as g1
PROVA = '--prova' in os.environ.get('SO', ''); CACHE = '/tmp/g4.pkl'; A_ = GR.Ardosia
if PROVA and os.path.exists(CACHE): import gruta_blocos; g, bin0 = pickle.load(open(CACHE, 'rb')); PAR0 = A_.__new__(A_); PAR0.__dict__.update(g['PAR0_']); PAR0.GB = gruta_blocos; g['PAR'] = PAR0
else:
    g, bin0 = GBO.carrega('4'); PAR0 = g['PAR']; pickle.dump((dict({k: g[k] for k in ('F', 'W', 'H', 'AL', 'pos', 'MIRA', 'MIRY', 'SEM', 'umido', 'LUX', 'BL', 'kS', 'TUFO', 'ex', 'YB')}, PAR0_={k: v for k, v in PAR0.__dict__.items() if k != 'GB'}), bin0), open(CACHE, 'wb'))
F0, W, H, AL = g['F'], g['W'], g['H'], g['AL']; MX, MY = g['pos'][g['MIRA']][0], g['MIRY']
def curva(p, s=14, fecha=False):
    p = np.array(p + p[:1] if fecha else p, float); k = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))]); u = np.arange(0, k[-1], 2.); q = np.stack([np.interp(u, k, p[:, i]) for i in (0, 1)], 1)
    return g1(q, s, axis=0, mode='wrap') if fecha else [tuple(v) for v in g1(np.pad(q, ((60, 60), (0, 0)), mode='reflect', reflect_type='odd'), s, axis=0)[60:-60]]
# ---------------------------------------------------------------- esporões: paredes que terminam soltas no salão
ESPORAO = [[(1502, 1560), (1506, 1500), (1526, 1420), (1562, 1345), (1612, 1306), (1720, 1296), (1800, 1310), (1880, 1312), (1960, 1270), (2036, 1204), (2085, 1180), (2145, 1182), (2205, 1204), (2250, 1246), (2270, 1298), (2256, 1352), (2216, 1390), (2150, 1412), (2060, 1428), (1985, 1446), (1925, 1480), (1870, 1526), (1815, 1574), (1755, 1610), (1690, 1630), (1610, 1628), (1545, 1606)],
           [(5372, 1440), (5384, 1386), (5430, 1350), (5500, 1338), (5560, 1345), (5600, 1420), (5600, 1640), (5540, 1628), (5480, 1600), (5424, 1556), (5386, 1502)]]
F = F0.copy()
for p in ESPORAO: cv2.fillPoly(F, [np.int32(curva(p, 9, True) / 2)], 0)
F = GR.suaviza(F, 9., [(g['ex'] - 330, g['ex'] + 330, 0, g['YB'] + 330)])
# ---------------------------------------------------------------- mirante
x1, y1 = 3409., 934.          # onde a coroa da parede passa a ser fita (conferido embaixo)
fe = [(x1, y1), (3520, y1 + .45 * (900 - y1) + 8), (3600, 905), (3682, 872), (3726, 806), (3720, 745), (3672, 690), (3640, 560), (3700, 405), (3716, 268), (3706, 150), (3706, -60)]; fd = [(5536.5, 1285), (5538, 1236), (5542, 1180), (5540, 1100), (5512, 950), (5484, 800), (5520, 612), (5446, 465), (5488, 340), (5466, 225), (5460, 150), (5462, -60)]
yF = float(np.where(F0[:700, 1720] > 0)[0][np.where(F0[:700, 1720] > 0)[0] > 480].min() * 2)
FRENTE = [((3440, 942), (3440, yF)), ((3520, 921), (3518, .5 * yF + .5 * 1186)), ((3590, 906), (3592, 1199)), ((3640, 889), (3664, 1211)), ((3680, 870), (3722, 1188)), ((3708, 845), (3770, 1148)), ((3724, 815), (3799, 1096)), ((3722, 775), (3800, 1030))]
ESQ = [((3652, 645), (3690, 992)), ((3641, 585), (3738, 975)), ((3647, 530), (3770, 955)), ((3668, 470), (3792, 928)), ((3700, 408), (3798, 888))]          # de trás, à esquerda
CIMA_D = [((5450, 484), (5384, 934)), ((5470, 522), (5396, 962)), ((5498, 560), (5428, 980)), ((5516, 600), (5470, 992)), ((5516, 660), (5520, 1000))]          # direita: a de cima, que acaba arredondada
BAIXO_D = [((5488, 768), (5320, 1142)), ((5485, 800), (5332, 1192)), ((5490, 850), (5368, 1222)), ((5502, 905), (5420, 1243)), ((5516, 965), (5482, 1257)), ((5532, 1040), (5546, 1264))]          # e a de baixo, na frente
GR.Ardosia.ENC = []; PARTES = [PAR0.encosta(fe, -1, ESQ, 1000, .70, 2.4, corta=(0, 1), sem=71, tom=.90), PAR0.encosta(fe, -1, FRENTE, 3440, .66, 2.2, funde=60., corta=(0, 1), sem=72, lasca=.45), PAR0.encosta(fd[::-1], -1, CIMA_D, 4300, .75, 2.8, corta=(1, 0), sem=73, tom=.90), PAR0.encosta(fd[::-1], -1, BAIXO_D, 5010, .58, 1.35, corta=(1, 0), sem=74)]
ENCOSTAS = [v for v, _ in PARTES]; PES = [v for _, v in PARTES]
E = curva([(3708, 0), (3706, 150), (3716, 268), (3700, 405), (3640, 560), (3666, 690), (3714, 790), (3716, 850), (3700, 900)], 17); D = curva([(5462, 0), (5460, 150), (5466, 225), (5488, 340), (5446, 465), (5520, 612), (5484, 800), (5512, 950), (5540, 1100), (5542, 1190), (5542, 1262)], 17)
cv2.fillPoly(F, [np.int32(np.array([(3600, 0), (5560, 0), (5560, 800), (3600, 800)]) / 2)], 1)
cv2.fillPoly(F, [np.int32(np.array(E + [(3400, 1174), (3400, 0)]) / 2)], 0); cv2.fillPoly(F, [np.int32(np.array(D + [(5660, 1262), (5660, 0)]) / 2)], 0)
for v in PES: cv2.fillPoly(F, [np.int32(v / 2)], 0)          # o pé das paredes novas é chão que virou rocha
F[:4] = 0; F &= np.where(np.arange(F.shape[0])[:, None] * 2 > 1290, F, np.where((np.arange(F.shape[1])[None] * 2 < 3380) | (np.arange(F.shape[1])[None] * 2 > 5700), F, 1)).astype(np.uint8); n_, lb = cv2.connectedComponents(F); F = (lb == lb[int(MY / 2) + 60, int(MX / 2)]).astype(np.uint8)
sob = F > 0
for _ in range(AL): sob[:-1] |= sob[1:]
A_.NAO_LAT = [(3300, 3960, 0, 1280), (5260, 5700, 0, 1320)]; A_.SEM_PAREDE = [(3530, 3900, 0, 1260), (3200, 3900, 0, 800), (5280, 5900, 0, 1276)]; PAR = A_(F, ~sob, AL, PAR0.luz, g['SEM'], g['umido'], g['LUX'])
fim = lambda b: b[1] + b[2] * b[4]; cor = [b for b in PAR.PED if b[0] == 0 and 3150 < b[14][0] < 3560 and 820 < b[14][1] < 1010]; cor.sort(key=lambda b: b[14][0]); ult = [b for b in cor if max(b[1][0], fim(b)[0]) < 3480][-1]; x1, y1 = max((b_[0], b_[1]) for b_ in (ult[1], fim(ult))); fe[0] = (x1, y1); fe[1] = (3520, y1 + .45 * (900 - y1) + 8)
des = [b for b in PAR.PED if b[0] == 1 and b[3][0] > .8 and 5500 < b[14][0] < 5600 and 1262 < b[14][1] < 1420]; de_ = min(des, key=lambda b: b[14][1]); xa, ya = min((b_[1], b_[0]) for b_ in (de_[1], fim(de_)))[::-1]; fd[0] = (xa, ya); print('coroa até', x1, y1, 'lado direito desde', xa, ya)
def sai(b):
    x, y = b[14]
    return (y < ya and 5270 < x < 5760) or (b[3][1] < -.3 and b[0] == 1 and y < 1300 and 5270 < x < 5600) or (y < 900 and 3430 < x < 5650) or (b[0] == 0 and max(b[1][0], fim(b)[0]) > x1 + 4 and 3300 < x < 3900 and y < 1010) or (y < 1260 and 3500 < x < 3900) or (b[0] == 1 and y < 1260 and 3380 < x < 3900)
FIM_E, FIM_D = 258, 277          # a fita termina na altura do topo da rocha, nos riscos do Samuel (1/1, 0h34)
PAR.PED = [b for b in PAR.PED if not sai(b)] + [b for b in PAR.fita(fe, [47, 50, 56, 60, 62, 62, 62, 62, 62, 62], -1, 5) if b[14][1] > FIM_E] + [b for b in PAR.fita(fd, [51, 56, 60, 62, 62, 62, 62, 62], 1, 8) if b[14][1] > FIM_D]; PAR.pxy = np.array([b[14] for b in PAR.PED]); A_.ENC = ENCOSTAS
lz = PAR.luz; fo = [k for k, v in enumerate(lz.p) if not (3380 < v[0] < 5720 and v[1] < 940)]; lz.p, lz.r, lz.c = lz.p[fo], lz.r[fo], lz.c[fo]          # as tochas da parede antiga saíram
json.dump(PAR.frente(W, H, g['BL']), open('data/gruta_frente_4.json', 'w'), separators=(',', ':')); pickle.dump((PAR.PED, F, PAR.LAT, PAR.H, PAR.sem), open('/home/claude/gruta_base/par_4.pkl', 'wb')); GBO.troca_chao(g, F, PAR)
# camadas da frente, já com a luz do lugar (ficam acima da camada de luz)
L = cv2.resize(g['LUX'].astype(np.float32), (W, H), interpolation=cv2.INTER_LINEAR)
def camada(a):
    n, x0, x1 = a; cv2.setNumThreads(1)
    h = 1280; C, A = PAR.janela(x0, 0, x1 - x0, h); C, A = PAR.saia(C, A, x0, 0); ro = cv2.resize((F[:h // 2, x0 // 2:x1 // 2] == 0).astype(np.uint8), (x1 - x0, h), interpolation=cv2.INTER_NEAREST); lado = cv2.dilate(ro, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (57, 57))) > 0; A = A * lado; c = np.clip(C * L[:h, x0:x1], 0, 255)[..., ::-1]
    so = cv2.GaussianBlur(np.roll(A, (10, 8 if n == 'e' else -8), (0, 1)), (0, 0), 9) * .62 * (1 - A) * np.clip((1030 - np.arange(h)[:, None]) / 60., 0, 1); al = A + so; c = (c * A[..., None] + np.float32([14, 9, 11]) * so[..., None]) / np.maximum(al, 1e-3)[..., None]          # sombra da rocha sobre a arte de trás
    c[:64], al[:64] = c[64:65], al[64:65]          # a beira do mapa não desenha pedra
    fx = cv2.resize(c.astype(np.float32), None, fx=1, fy=1); cv2.imwrite('assets/pequebite/canto_%s.webp' % n, np.dstack([fx, al * 255]).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95]); return n, [x0, 0, x1 - x0, h]
PAR0.__dict__.clear(); import gc; gc.collect()
if PROVA: cv2.setNumThreads(1); J = dict(camada(a) for a in [('e', 3328, 3840), ('d', 5248, 5760)])
else:
    import multiprocessing as mp; cv2.setNumThreads(1)
    with mp.get_context('fork').Pool(2) as po: J = dict(po.map(camada, [('e', 3328, 3840), ('d', 5248, 5760)]))
json.dump(J, open('data/mirante_cantos.json', 'w'))
# colisão: rocha nova, e ninguém pisa na mureta nem nas pedras da arte
S = GBO.colisao(bin0, F0, F, W, H); a = cv2.imread('assets/pequebite/fenda.webp', -1)[..., 3]; es = json.load(open('data/acampamento.json'))['pecas']['fenda'][5]; x0 = MX - a.shape[1] * es / 2; y0 = MY + 32 - 606
for X in range(int(x0 // 4), int((x0 + a.shape[1] * es) // 4)):
    u = int(np.clip((X * 4 + 2 - x0) / es, 0, a.shape[1] - 1)); k = np.where(a[:, max(0, u - 18):u + 19].max(1) > 250)[0]
    if len(k): S[:int((y0 + k.max() * es + 12) / 4), X] = 1
GBO.grava(S, 'data/gruta_4.bin')
if PROVA:          # refaz só o alto, onde não há chão: a fita e o breu
    for x, y in ((3584, 0), (5120, 0), (5632, 0)):
        f = '/home/claude/gruta_base/a4/b_%d_%d.webp' % (x, y)
        if os.path.exists(f): C, A = PAR.janela(x, y, 512, 512); cv2.imwrite(f, np.dstack([C[..., ::-1], A * 255]).clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90]); print('alto', x, y)
    sys.exit()
tem = GBO.pinta(g, '4', [(x, y) for y in range(0, H, 512) for x in range(0, W, 512)], int(os.environ.get('PROC', 2))); GBO.publica('4', tem); print('PINTADO 4', len(tem), flush=True)
