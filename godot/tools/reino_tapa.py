# Que peças ficam na frente de cada janela acesa e de cada lampião: data/reino_tapa.json {peça: {janela: [[peça da frente, 6 números do lugar para o UV], ...]}}. Janela 0 = vidro do lampião; -1 = o clarão dele no alto e no chão (só o que é grande tapa).
# As contas de lugar são as de cidade.gd (_nasce). Rodar depois de mudar peças, bandeiras ou a arte dos prédios.
import json, cv2, numpy as np, os, collections
d = json.load(open('data/reino_cidade.json')); P = d['pecas']; PR = json.load(open('data/reino_predios.json')); _a = {}
def arte(n):
    if n not in _a:
        i = cv2.imread(f'assets/reino/{n}.webp', -1)[..., 3]; f = f"assets/reino/pano/{n.replace('bandeira_', '')}.webp"
        if n.startswith('bandeira') and os.path.exists(f): i = np.maximum(i, cv2.imread(f, -1)[..., 3])
        _a[n] = i
    return _a[n]
def lugar(p):                                        # (matriz px da arte -> mundo, y da fila, tamanho) ou None
    n, x, y, esp, t = p[:5]
    if t in 'cgt': return None
    h, w = arte(n).shape; e = d['esc'].get(n, .5); sg = -1 if esp else 1
    if t in 'ma': e *= p[5] if p[5] > 0 else 1
    if t == 'b': e *= p[5]
    if t == 'a':
        if n.startswith('muralha_diagonal') or n.startswith('hera'): return None
        ex = np.array([sg * e * p[6], e * p[7]]); sobe = p[8] if len(p) > 8 else 0; O = np.array([x, y - sobe - e * h]); s = p[7] * e; return np.array([[ex[0], 0, O[0]], [ex[1], e, O[1]]]), min(y, y + s * w) - 4, (w, h)
    x0 = x - sg * w * e / 2
    if t == 'b': y0 = y - (h * e if n == 'bandeira_flamula' else 0); fila = p[6]
    elif t == 'd': y0 = y - h * e; fila = y - (h - min(d['pes'][n])) / 2 - 3
    else:
        par = PR[n]['pe'] if t == 'f' and n in PR else -1; y0 = y - h * e; fila = y - (par + 5 if par >= 0 else 14 if t == 'f' else 3) - (100 if n == 'praca_fonte' else 0)
    return np.array([[sg * e, 0, x0], [0, e, y0]]), fila, (w, h)
L = [lugar(p) for p in P]; B = []
for l in L:
    if l is None: B.append(None); continue
    M, f, (w, h) = l; c = M[:, :2] @ np.array([[0, w, 0, w], [0, 0, h, h]]) + M[:, 2:]; B.append((c[0].min(), c[1].min(), c[0].max(), c[1].max()))
J = {}; cont = collections.Counter(); N = 0
for i, p in enumerate(P):
    if L[i] is None: continue
    n = p[0]; sg = -1 if p[3] else 1; jan = []
    if n in PR:
        for j, l in enumerate(PR[n]['luz'], 1): jan.append((j, p[1] + l[4] if sg > 0 else p[1] - l[4] - l[2], p[2] + l[5], l[2], l[3]))
    if n == 'praca_poste': jan += [(0, p[1] - 38.25, p[2] - 247.5, 76.5, 135), (-1, p[1] - 290, p[2] - 375, 580, 509)]
    for j, x, y, w, h in jan:
        r = []; X, Y = np.meshgrid(np.linspace(x, x + w, 24 if j >= 0 else 60), np.linspace(y, y + h, 24 if j >= 0 else 60)); peso = np.exp(-(((X - x - w / 2) / (w * .3)) ** 2 + ((Y - y - h / 2) / (h * .3)) ** 2)) if j > 0 else np.exp(-((X - p[1]) / 130) ** 2 - ((Y - p[2] - 4) / 58) ** 2) + np.exp(-((X - p[1]) / 76) ** 2 - ((Y - p[2] + 205) / 76) ** 2) * .6 if j < 0 else np.exp(-(((X - p[1]) / 14) ** 2 + ((Y - p[2] + 200) / 18) ** 2))
        for k, b in enumerate(B):
            if j < 0 and P[k][4] in 'ob': continue
            if k == i or b is None or L[k][1] <= L[i][1] or b[0] > x + w or b[2] < x or b[1] > y + h or b[3] < y: continue
            M = np.vstack([L[k][0], [0, 0, 1]]); I = np.linalg.inv(M); W, H = L[k][2]; U = I[0, 0] * X + I[0, 1] * Y + I[0, 2]; V = I[1, 0] * X + I[1, 1] * Y + I[1, 2]; ok = (U >= 0) & (V >= 0) & (U < W) & (V < H); a = np.zeros_like(X); a[ok] = arte(P[k][0])[V[ok].astype(int), U[ok].astype(int)] / 255.
            c = (a * peso).sum() / peso.sum()
            if c > (.004 if j >= 0 else .012): r.append((c, k, I))
        if r:
            r.sort(key=lambda q: -q[0]); r = r[:3]; N += 1; J.setdefault(str(i), {})[str(j)] = [[k] + [float('%.8g' % v) for v in (I[0, 0] / L[k][2][0], I[0, 1] / L[k][2][0], I[0, 2] / L[k][2][0], I[1, 0] / L[k][2][1], I[1, 1] / L[k][2][1], I[1, 2] / L[k][2][1])] + [round(float(c), 3)] for c, k, I in r]
            for c, k, I in r: cont[(n if j > 0 else 'lampiao' if j == 0 else 'clarao', P[k][0])] += 1
json.dump(J, open('data/reino_tapa.json', 'w'), separators=(',', ':')); print(N, 'luzes com algo na frente'); print(cont.most_common(40))
