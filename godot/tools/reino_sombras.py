# Sombra deitada de cada prédio já borrada e pequena (1/6): no jogo é uma leitura de textura por ponto, em vez de cinco na arte grande. assets/reino/<nome>.webp -> assets/reino/sombra/<nome>.png
import cv2, json, os, numpy as np
d = json.load(open('data/reino_cidade.json')); os.makedirs('assets/reino/sombra', exist_ok=True); n = 0
for nome, tipo in sorted({(p[0], p[4]) for p in d['pecas']}):
    if tipo not in 'ofdma' or nome.startswith('hera') or not os.path.exists(f'assets/reino/{nome}.webp'): continue
    a = cv2.imread(f'assets/reino/{nome}.webp', -1)[..., 3]; pn = f"assets/reino/pano/{nome.replace('bandeira_', '')}.webp"; a = (np.maximum(a, cv2.imread(pn, -1)[..., 3]) if nome.startswith('bandeira') else a).astype(np.float32); h, w = a.shape; g = np.pad(a, 18, mode='edge')
    v = lambda dx, dy: g[18 + dy:18 + dy + h, 18 + dx:18 + dx + w]
    if tipo == 'o': s = cv2.GaussianBlur(a, (0, 0), 3.2)      # poste, banco, barraca: sombra firme, que sai do pé
    else: s = v(0, 0) * .28 + (v(9, 0) + v(-9, 0)) * .18 + (v(0, 18) + v(0, -18)) * .18
    K = 3 if tipo == 'o' else 6
    cv2.imwrite(f'assets/reino/sombra/{nome}.png', cv2.resize(s, (max(2, round(w / K)), max(2, round(h / K))), interpolation=cv2.INTER_AREA).clip(0, 255).round().astype(np.uint8)); n += 1
print(n)
# ---- sombra de contato: o escuro macio onde a peça encosta no chão. data/reino_pes.json {nome: [[x do meio, y do chão, largura], ...]} em px da arte, um por pé (varal e cerca têm vários)
J = {}
for nome, tipo in sorted({(p[0], p[4]) for p in d['pecas'] if p[4] == 'o'}):
    a = cv2.imread(f'assets/reino/{nome}.webp', -1)[..., 3]; h, w = a.shape; ys = np.where((a > 128).any(1))[0]; yb = ys[-1]; f = max(7, int(h * .05)); col = (a[yb - f:yb + 1] > 128).any(0); L = []; x = 0
    while x < w:
        if col[x]:
            x1 = x
            while x1 < w and col[x1:x1 + 14].any(): x1 += 1
            if x1 - x > 5: g = np.where((a[yb - f:yb + 1, x:x1] > 128).any(1))[0]; L.append([round((x + x1) / 2, 1), int(yb - f + g[-1]), int(x1 - x)])
            x = x1
        x += 1
    J[nome] = L; print(nome, (w, h), L)
json.dump(J, open('data/reino_pes.json', 'w'), separators=(',', ':'))
yy, xx = np.mgrid[:128, :256]; r = np.hypot((xx - 127.5) / 126, (yy - 63.5) / 62); cv2.imwrite('assets/reino/sombra/contato.png', (np.clip(1 - np.clip((r - .30) / .70, 0, 1), 0, 1) ** 1.6 * 255).astype(np.uint8))
