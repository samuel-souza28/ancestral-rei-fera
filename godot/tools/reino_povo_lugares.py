# Onde cada cidadão fica no Reino Nobre: ponto desejado -> chão livre mais perto, com folga em volta e longe das portas. Grava "lugar" em data/reino_povo.json.
import json, zlib, cv2, numpy as np
D = json.load(open('data/reino_cidade.json')); J = json.load(open('data/reino_povo.json')); W, H = D['w'], D['h']; b = open('data/reino_solido.bin', 'rb').read()
try: b = zlib.decompress(b)
except zlib.error: b = zlib.decompress(b, -15)
S = np.unpackbits(np.frombuffer(b, np.uint8).reshape(-1, W // 32), axis=1, bitorder='little')
# x, y desejados e a vista (0 S, 1 SE, 2 L, 3 NE, 4 N, 5 NO, 6 O, 7 SO)
Q = dict(damiao=(7830, 11830, 1), tomas=(8130, 10480, 7), cassio=(8640, 10050, 0), nina=(7520, 8960, 0), rosa=(7480, 8080, 1), bia=(7700, 8080, 2), teo=(7800, 8110, 6), bento=(8270, 7960, 7), nico=(8560, 8060, 7),
    caio=(7180, 7850, 0), kael=(9330, 7880, 0), marta=(5560, 7850, 1), celeste=(3080, 6790, 6), mila=(13180, 6880, 1), silvano=(7820, 6500, 1), livia=(8330, 6660, 7), aurora=(7640, 6440, 3), helena=(5560, 3560, 1), otaviano=(9900, 3560, 7), valdemar=(7010, 2440, 0))
import os
dist = cv2.distanceTransform((S == 0).astype(np.uint8), cv2.DIST_L2, 5) * 4
RU = cv2.resize(cv2.imread('assets/reino/ruas.png')[..., :3], (W // 4, H // 4), interpolation=cv2.INTER_LINEAR); RUA = RU[..., 1:].max(2)          # calçamento (vermelho) ou estrada de terra (verde): gramado fica de fora
_, COMP = cv2.connectedComponents((dist > 14).astype(np.uint8)); PRACA = COMP[8200 // 4, 7700 // 4]                                         # só onde dá para chegar a pé da praça
TP, PO = [], []                                      # o que tapa quem está atrás (x0, x1, topo, pé) e a frente das portas
for p in D['pecas']:
    if p[0].startswith(('pe_', 'hera', 'muro_passeio')): continue
    g = f'assets/reino/{p[0]}.webp'
    if not os.path.exists(g): continue
    h, w = cv2.imread(g, -1).shape[:2]; e = .5 * (abs(float(p[6 if p[4] == 'a' else 5])) if len(p) > 5 else 1.) * (1.54 if p[0].startswith('castelo') else 1); TP.append((p[1] - w * e / 2, p[1] + w * e / 2, p[2] - h * e, p[2]))
    if p[4] == 'f' and '_frente' in p[0] and w > 300: PO.append((p[1] - w * e * .36, p[1] + w * e * .36, p[2] - 30, p[2] + 62))
AR = [(a[1] - a[3] * .52, a[1] + a[3] * .52, a[2] - a[3], a[2] + 26) for a in D['arvores']]                                                  # copa inteira e as raízes
TP = np.array(TP); PO = np.array(PO); AR = np.array(AR)
bate = lambda R, x0, x1, y0, y1: ((R[:, 0] < x1) & (R[:, 1] > x0) & (R[:, 2] < y1) & (R[:, 3] > y0)).any()
def bom(x, y):
    if not (40 < x < W - 40 and 40 < y < H - 40) or dist[y // 4, x // 4] < 40 or RUA[y // 4, x // 4] < 120 or COMP[y // 4, x // 4] != PRACA: return False
    return not bate(TP[TP[:, 3] > y - 2], x - 58, x + 58, y - 130, y + 66) and not bate(AR, x - 34, x + 34, y - 120, y + 40) and not bate(PO, x - 20, x + 20, y - 8, y + 8)
R = np.random.default_rng(26)
def pontos(x, y, raio, quantos=12):                  # o mais perto do desejado primeiro; os outros espalhados em volta
    G = [(int(a), int(c)) for c in range(y - raio, y + raio, 20) for a in range(x - raio, x + raio, 20) if np.hypot(a - x, c - y) < raio and bom(a, c)]
    if not G: return []
    G.sort(key=lambda p: np.hypot(p[0] - x, p[1] - y)); L = [G[0]]; Z = G[1:]; R.shuffle(Z)
    for p in Z:
        if len(L) < quantos and all(np.hypot(p[0] - q[0], p[1] - q[1]) > 170 for q in L): L.append((int(p[0]), int(p[1])))
    return L
# a tropa: (x, y, vista, ronda). Ronda 0 = posto fixo
TROPA = dict(augusto=(8000, 6400, 0, 0), heitor=(8420, 10060, 0, 0), ivana=(8000, 2440, 0, 500), ramiro=(8180, 10640, 0, 0), lucio=(9600, 3500, 0, 0), bras=(8060, 8420, 0, 900), tadeu=(6460, 7860, 0, 900), guto=(7862, 11330, 0, 0), dante=(8138, 11330, 0, 0), vito=(8000, 9400, 0, 1000))
if __name__ == '__main__':
    todos = []
    for n, (x, y, v, ro) in TROPA.items(): L = pontos(x, y, ro or 260, 12 if ro else 1); assert L, n; todos.append(L[0]); J[n] = dict(pontos=[list(p) for p in L], vista=v); print(n, len(L), L[0])
    for n, (x, y, v) in Q.items():
        raio = 800
        while True:
            L = pontos(x, y, raio)
            if len(L) >= 6: break
            raio += 200
        L[1:] = L[1:]; k = next(i for i, p in enumerate(L) if all(np.hypot(p[0] - q[0], p[1] - q[1]) > 90 for q in todos)); L.insert(0, L.pop(k)); todos.append(L[0]); J[n].pop('lugar', None); J[n]['pontos'] = [list(p) for p in L]; J[n]['vista'] = v; print(n, len(L), raio, L[0], 'andou', int(np.hypot(L[0][0] - x, L[0][1] - y)))
    json.dump(J, open('data/reino_povo.json', 'w'), separators=(',', ':'))
