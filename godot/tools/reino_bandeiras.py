# Bandeiras: separa o pano (que balança) do poste, da corrente e da pedra (que não se mexem) e finca as flâmulas no centro das torres.
# tools/reino_nobre/bandeiras/<n>.webp (arte inteira) -> assets/reino/bandeira_<n>.webp (só o que é duro) + assets/reino/pano/<n>.webp. Rodar de novo depois de reino_mapa.py.
import cv2, json, numpy as np
def poli(s, P): m = np.zeros((s[0] * 4, s[1] * 4), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(P) * 4)], 255); return cv2.resize(m, (s[1], s[0]), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
def grava(f, i):                                     # cor espalhada para fora do recorte: a borda não puxa cor errada
    k = (i[..., 3] < 8).astype(np.uint8); _, l = cv2.distanceTransformWithLabels(k, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros((l.max() + 1, 3), np.float32); mp[l[k == 0]] = i[k == 0][:, :3]; i = i.copy(); i[..., :3] = mp[l]; cv2.imwrite(f, i.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 101])
PANO = dict(rua=[(44, 134.5), (174.5, 134.5), (174.5, 358), (110, 408), (44, 358)], flamula=[(37, 48), (266, 48), (266, 160), (37, 160)], mastro=[(28, 66), (256, 66), (256, 250), (28, 250)], parede=[(0, 33), (233, 33), (233, 523), (0, 523)], varal=[(27, 20), (290, 20), (290, 140), (27, 140)])
def separa():
    for n, P in PANO.items():
        i = cv2.imread(f'tools/reino_nobre/bandeiras/{n}.webp', -1).astype(np.float32); m = poli(i.shape, P); pano = i.copy(); pano[..., 3] *= m; duro = i.copy()
        if n == 'rua':                               # atrás do pano o poste continua: a madeira de baixo, espelhada, sobe até a vara
            for y in range(134, 409):
                k = (408 - y) % 104; ys = 411 + (k if k < 52 else 103 - k); duro[y] = i[ys]
            duro[134:136] = duro[134:136]
        else: duro[..., 3] *= 1 - m
        if n in ('flamula', 'mastro'): pano[..., 3] = np.maximum(pano[..., 3], 0)
        grava(f'assets/reino/bandeira_{n}.webp', duro); grava(f'assets/reino/pano/{n}.webp', pano)
# centro da torre (x) e alto da ameia da frente (y), na arte
TOPO = {'muro_t16': [(206, 167)], 'muro_t34': [(206.5, 165)], 'muro_t59': [(203.5, 167)], 'muro_torre_lisa': [(206, 164)], 'muro_torre_n': [(205.5, 165)], 'muro_portao': [(208.5, 186), (1002, 185)], 'castelo_portao': [(107.5, 117), (521, 117)], 'castelo_rei_frente': [(1135, 1408), (1615, 1408)]}
for k in range(12): TOPO['castelo_t%d' % k] = [(107.5, 87.5)]
def G(n): return 1. if n.startswith('muro') else .75 if 'rei' in n else .56
def sombra(n, k, cx, my, esp):                       # contato da pedra, haste deitada (sempre para a direita) e o escurinho junto do parapeito, só no piso que se vê
    m, c, x0, y0 = piso(n, cx, my); g = G(n); h, w = m.shape; f = f'{n}_{k}_{int(esp)}'
    if esp: m = m[:, ::-1]; x0 = None
    bx = w / 2.; by = my + 22 * g - y0; Y, X = np.mgrid[:h, :w].astype(np.float32); r = np.hypot((X - bx - 4 * g) / (56 * g), (Y - by) / (25 * g)); ct = np.clip(1 - np.clip((r - .35) / .65, 0, 1), 0, 1) ** 1.3
    u = (X - bx) * .848 - (Y - by) * .53; v = np.abs((X - bx) * .53 + (Y - by) * .848); t = np.clip(u / (118 * g), 0, 1); lg = (7 + 5 * t) * g; hs = np.clip(1.3 - v / lg, 0, 1) * np.clip((1 - t) / .4, 0, 1) * (u > 0)
    ao = cv2.GaussianBlur(1 - m, (0, 0), 9 * g) * 1.15; s = np.maximum(np.maximum(ct, hs * .85), np.clip(ao, 0, 1) * .75) * cv2.GaussianBlur(m, (0, 0), .7)
    cv2.imwrite(f'assets/reino/sombra/piso_{f}.png', (s * 255).clip(0, 255).astype(np.uint8)); return f, w, h, y0
def piso(n, cx, my):                                 # chão visível dentro da torre: o que se alcança sem cruzar o contorno escuro das ameias e do parapeito
    i = cv2.imread(f'assets/reino/{n}.webp', -1); g = G(n); x0, x1, y0, y1 = int(cx - 150 * g), int(cx + 150 * g), int(my - 42 * g), int(my + 92 * g); c = i[y0:y1, x0:x1]; luz = c[..., :3].astype(np.float32).mean(2); lim = 92 if g == 1 else 112
    livre = ((luz > lim) & (c[..., 3] > 200)).astype(np.uint8); m = np.zeros_like(livre)
    for dx, dy in ((0, -9), (-52, 28), (52, 28), (-30, -8), (30, -8)):
        x, y = int(cx + dx * g - x0), int(my + dy * g - y0)
        if livre[y, x] and not m[y, x]: q = np.zeros((livre.shape[0] + 2, livre.shape[1] + 2), np.uint8); t = livre.copy(); cv2.floodFill(t, q, (x, y), 2); m |= (t == 2).astype(np.uint8)
    m = cv2.morphologyEx(cv2.copyMakeBorder(m, 9, 9, 9, 9, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8))[9:-9, 9:-9]; return m.astype(np.float32), c, x0, y0
def finca():
    f = 'data/reino_cidade.json'; d = json.load(open(f)); alvo = []
    for p in d['pecas']:
        if p[0] in TOPO:
            i = cv2.imread(f'assets/reino/{p[0]}.webp', -1); h, w = i.shape[:2]; e = d['esc'].get(p[0], .5)
            for k, (cx, my) in enumerate(TOPO[p[0]]): alvo.append((p[1] + (-1 if p[3] else 1) * (cx - w / 2) * e, p[2] - (h - my) * e, p[0], k, cx, my, p[3], e, p[2] - h * e))
    u = set(); mx = 0
    for p in d['pecas']:
        if p[0] != 'bandeira_flamula': continue
        ef = .5 * p[5]; bx, by = p[1] - 102 * ef, p[2]; k = min(range(len(alvo)), key=lambda k: np.hypot(alvo[k][0] - bx, (alvo[k][1] - by) * .7)); assert k not in u, (p, alvo[k]); u.add(k); cx, my, n, kt, ax, ay, esp, e, y00 = alvo[k]; dist = np.hypot(cx - bx, my - by); mx = max(mx, dist); assert dist < 75, (p, alvo[k], dist)
        p[1], p[2] = round(cx + 102 * ef, 2), round(my + 30 * G(n) * e, 2); fs, ws, hs, ys = sombra(n, kt, ax, ay, esp); p[7:] = [round(305 - (30 * G(n) - 1) * e / ef, 1), fs, round(cx - ws * e / 2, 2), round(y00 + ys * e, 2), e]      # o pé fica no meio do piso e some atrás da ameia da frente; depois do corte: sombra do piso, lugar e escala
    print('bandeiras no centro:', len(u), 'torres:', len(alvo), 'maior correção', round(mx, 1)); json.dump(d, open(f, 'w'), separators=(',', ':'))
if __name__ == '__main__': separa(); finca()
