"""Ícones das missões: recorta as três folhas do Gemini (/home/claude/missoes_arte/{drops,peixes,objetos}.jpg, 5x4, cinza liso) para assets/missoes/<nome>.png de 160 px. O cinza sai por alfa a partir da borda; o brilho em volta vira transparência."""
import cv2, numpy as np, os
A = '/home/claude/missoes_arte/'; S = 160; os.makedirs('assets/missoes', exist_ok=True)
N = {'drops': 'gel ossinho brasa seiva lasca pinca casco placadourada perola musgo presa chapeu esporo fio placaferro bolsa espinho veu amuletoxama coracao'.split(),
     'peixes': 'lambari tilapia tucunare bagre traira dourado pacu pintado truta pirarucu peixelua peixecristal peixeambar enguia carpa peixefantasma camarao caranguejinho bota garrafa'.split(),
     'objetos': 'rede vara redeseda varadourada boia minhoca isca pote poteborboleta potevagalume poteabelha potegrilo buque carta cesta molde escudo mapa insignia frasco'.split(),
     'novos': 'rastro_molhado rastro_petalas rastro_gotas rastro_garra caneca flor_setecores borboleta_rara borboleta_dourada flores_secas avental pocao_zaira pagina receita espada_treino caldeirao peitoral_brena bilhete lista cesto_peixes carimbo_ambar'.split()}   # 1.2.6: missões 13 a 20 e Zaira
MACIO = {'flor_setecores', 'borboleta_rara', 'borboleta_dourada', 'pocao_zaira', 'caldeirao', 'esporo', 'fio', 'veu', 'peixefantasma', 'lasca', 'potevagalume', 'redeseda', 'varadourada', 'isca', 'brasa'}
V = []
for f, nomes in N.items():
    if not os.path.exists(A + f + '.jpg'):             # folhas antigas já recortadas não ficam guardadas
        continue
    im = cv2.imread(A + f + '.jpg').astype(np.float32); hh, ww = im.shape[0] / 4, im.shape[1] / 5
    F = cv2.GaussianBlur(cv2.resize(cv2.medianBlur(cv2.resize(im, (64, 51), interpolation=cv2.INTER_AREA).astype(np.uint8), 5), (im.shape[1], im.shape[0])).astype(np.float32), (0, 0), 3); F[:] = np.median(np.concatenate([im[:20].reshape(-1, 3), im[-14:].reshape(-1, 3)]), 0)
    for i, n in enumerate(nomes):
        y0, x0 = int((i // 5) * hh), int((i % 5) * ww); q = im[y0:int(y0 + hh), x0:int(x0 + ww)]; b = F[y0:int(y0 + hh), x0:int(x0 + ww)]; d = np.abs(q - b).max(2)
        duro = (d > 26).astype(np.uint8); fora = np.ones((q.shape[0] + 2, q.shape[1] + 2), np.uint8); t = cv2.morphologyEx(duro, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)); ff = t.copy(); m = np.zeros((q.shape[0] + 2, q.shape[1] + 2), np.uint8); borda = cv2.copyMakeBorder(ff, 1, 1, 1, 1, cv2.BORDER_CONSTANT, value=0); m = np.zeros((borda.shape[0] + 2, borda.shape[1] + 2), np.uint8); cv2.floodFill(borda, m, (0, 0), 2); dentro = (borda[1:-1, 1:-1] != 2)
        nn, L, st, _ = cv2.connectedComponentsWithStats(dentro.astype(np.uint8)); g = 1 + np.argmax(st[1:, 4]); keep = np.isin(L, [k for k in range(1, nn) if k == g or st[k, 4] > 12]); dentro &= keep
        if n in ('rede', 'redeseda', 'vara', 'varadourada'):                         # malha e linha: o cinza entre os fios some
            al = np.clip((d - 10) / 34, 0, 1); al[cv2.erode(dentro.astype(np.uint8), np.ones((3, 3), np.uint8)) & (d > 40) > 0] = 1; al *= cv2.dilate(dentro.astype(np.uint8), np.ones((3, 3), np.uint8))
        elif n in MACIO: al = np.maximum(np.clip((d - 5) / 45, 0, 1), cv2.GaussianBlur(cv2.erode(dentro.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(np.float32), (0, 0), .8) * (1 if n not in ('esporo', 'veu', 'peixefantasma') else .86))
        else: al = cv2.GaussianBlur(cv2.erode(dentro.astype(np.uint8), np.ones((2, 2), np.uint8)).astype(np.float32), (0, 0), .7)
        if n in ('cesta', 'frasco', 'fio', 'caneca', 'avental', 'cesto_peixes'):                 # fundo que ficou preso dentro de uma alça
            v = cv2.morphologyEx((np.abs(q - b).max(2) < (24 if n == 'fio' else 13)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); kn, KL, ks, _ = cv2.connectedComponentsWithStats(v); v = np.isin(KL, [k for k in range(1, kn) if ks[k, 4] > 40]).astype(np.uint8); v[:, :int(v.shape[1] * (.70 if n == 'frasco' else 0))] = 0; al = al * (1 - cv2.GaussianBlur(cv2.dilate(v, np.ones((3, 3), np.uint8)).astype(np.float32), (0, 0), .7))
        a = al[..., None]; c = np.clip((q - b * (1 - a)) / np.maximum(a, .12), 0, 255); ys, xs = np.where(al > .12); y1, y2, x1, x2 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; o = np.dstack([c * a, al * 255])[y1:y2, x1:x2]; e = (S - 8) / max(o.shape[:2]); o = cv2.resize(o, None, fx=e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC); z = np.zeros((S, S, 4), np.float32); h, w = o.shape[:2]; z[(S - h) // 2:(S - h) // 2 + h, (S - w) // 2:(S - w) // 2 + w] = o; al2 = np.clip(z[..., 3:], 0, 255); r = np.dstack([np.clip(z[..., :3] * 255 / np.maximum(al2, 6), 0, 255), al2]).round().astype(np.uint8); cv2.imwrite(f'assets/missoes/{n}.png', r); V.append(r)
o = []
for k in range((len(V) + 9) // 10):
    l = [];
    for r in V[k * 10:k * 10 + 10]:
        a = r[..., 3:] / 255; l.append((r[..., :3] * a + np.array([44, 62, 40]) * (1 - a)).astype(np.uint8))
    o.append(np.hstack(l))
cv2.imwrite('/tmp/mz/ic.png', np.vstack(o))
