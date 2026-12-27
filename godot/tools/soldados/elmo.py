# Alto do elmo em cada quadro (para o penacho): do topo para baixo, a primeira faixa opaca com largura de elmo; espada e punho erguidos são mais estreitos ou ficam longe da cabeça. Completa data/reino_soldados_anim.json.
import json, cv2, numpy as np, sys
K = '/home/claude/soldados_zip/characters/knight/sheets/'; W, H = 232, 246; J = json.load(open('data/reino_soldados_anim.json')); E = J['esc']
QUAL = dict(anda=('walk', [0, 2, 4, 6, 8, 10]), golpe=('attack_smooth', [0, 1, 3, 4, 5, 6, 8, 10]), dano=('hurt', [1, 2, 4]), cai=('death', [1, 2, 3, 4, 5])); V = []
def elmo(f, perto):
    a = f[..., 3] > 128; g = f[..., :3].astype(int); sat = g.max(2) - g.min(2); melhor = None
    for y in range(20, 190):
        r = a[y]; x = 0
        while x < W:
            if r[x]:
                x1 = x
                while x1 < W and r[x1]: x1 += 1
                if 16 <= x1 - x and abs((x + x1) / 2 - perto[0]) < perto[1]:
                    bl = a[y:y + 14, x:x1]; 
                    if bl.mean() > .93:                       # abaixo continua cheio: é cabeça
                        c = (x + min(x1, x + 40)) / 2 if x1 - x > 44 else (x + x1) / 2; yy = y
                        while yy > 0 and a[yy - 1, max(0, int(c) - 3):int(c) + 4].any(): yy -= 1
                        return c, max(yy, y - 9)
                x = x1
            else: x += 1
    return None
for n, (arq, Q) in QUAL.items():
    if n not in J: continue
    s = cv2.imread(K + arq + '.png', -1); lin = []
    for d in range(8):
        ant = (116, 34)
        for k, t in enumerate(Q):
            f = s[d * H:d * H + H, t * W:t * W + W]; r = elmo(f, ant) if not (n == 'cai' and k > 1) else None; q = J[n]['q'][d * len(Q) + k][:6]
            if r: q += [round((r[0] - 116) * E, 1), round((r[1] - 206) * E, 1)]; ant = (r[0], 40)
            else: q += [None, None]
            J[n]['q'][d * len(Q) + k] = q; v = (f[..., :3] * (f[..., 3:] / 255.) + 150 * (1 - f[..., 3:] / 255.)).astype(np.uint8).copy()
            if r: cv2.circle(v, (int(r[0]), int(r[1])), 5, (0, 0, 255), -1)
            lin.append(v[25:135, 50:182])
    V.append(np.vstack([np.hstack(lin[d * len(Q):(d + 1) * len(Q)]) for d in range(8)]))
json.dump(J, open('data/reino_soldados_anim.json', 'w'), separators=(',', ':')); h = max(v.shape[0] for v in V); cv2.imwrite('/tmp/mz/elmo.png', np.hstack(V))
# nestes o punho erguido engana a medida: média dos quadros vizinhos
q = J['golpe']['q']; n = J['golpe']['n']
for d, ks in ((2, [4]), (4, [2]), (6, [3, 4]), (7, [3, 4])):
    for k in ks:
        a = [i for i in range(k - 1, -1, -1) if i not in ks][0]; b = [i for i in range(k + 1, n) if i not in ks][0]; t = (k - a) / (b - a)
        for c in (6, 7): q[d * n + k][c] = round(q[d * n + a][c] * (1 - t) + q[d * n + b][c] * t, 1)
json.dump(J, open('data/reino_soldados_anim.json', 'w'), separators=(',', ':'))
