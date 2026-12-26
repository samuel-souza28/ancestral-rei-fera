#!/usr/bin/env python3
"""Luz da noite dos prédios, janela por janela: o vidro aceso entre os chumbos, cortina, vela, e a parede, o parapeito e as flores em volta clareados com a própria arte.
Cada janela é um recorte em assets/reino/luz/<prédio>.webp (1 px por px de mundo) e uma linha em data/reino_predios.json, para acender na sua hora.
linha: [x, y, w, h no recorte, x e y do canto a partir do meio e do pé, tipo, x do meio, largura do vidro, altura do pé do vidro].  tipo 0 janela, 1 sempre acesa (loja, bar), 2 fogo
uso: reino_luz.py   (depois de reino_predios_arte.py: usa /tmp/vidro)"""
import cv2, glob, json, os, numpy as np
O = 'assets/reino/'; D = {}; MG = 40; rng = np.random.default_rng(5); FAT = {'casas_dupla_frente': .84, 'casas_palha_lado': .84, 'casas_telha_lado': .84, 'casas_madeira_lado': .84}
CHAM = {'casas_palha_frente': [120], 'casas_telha_frente': [125], 'casas_madeira_frente': [95], 'casas_dupla_frente': [200], 'casas_palha_lado': [95], 'casas_telha_lado': [100], 'casas_madeira_lado': [110], 'ricos_azul_frente': [165], 'ricos_tijolo_frente': [165], 'ricos_azul_lado': [120], 'ricos_tijolo_lado': [100], 'lojas_geral_frente': [120], 'lojas_alquimia_frente': [130], 'lojas_padaria_frente': [160], 'equip_armas_frente': [130], 'equip_alfaiate_frente': [160], 'equip_joias_frente': [130], 'oficinas_ferreiro_frente': [130], 'oficinas_carpinteiro_frente': [140], 'guilda_guilda_frente': [190], 'guilda_bar_frente': [-40], 'mansoes_dourada_frente': [-330, 330], 'mansoes_azul_frente': [-300, 300]}
for k in CHAM: FAT.setdefault(k, .95 if k.startswith(('lojas', 'oficinas')) else .88 if k.startswith('equip') else .82 if 'dourada' in k else .86 if k.startswith('mansoes') else 1.)
G = lambda a, s: cv2.GaussianBlur(a.astype(np.float32), (0, 0), s)
def vidro(A, quente):
    b, g, r, a = cv2.split(A); v = A[..., :3].max(2)
    if quente: return ((r > 170) & (r - b > 80) & (a > 200)).astype(np.uint8)
    return ((r - b < 30) & (g - np.maximum(r, b) < 12) & (v < 178) & (a > 200)).astype(np.uint8)
def acha(S, x, y, w, h):
    """procura a janela da arte perto da do modelo: mais vidro dentro, menos em volta"""
    I = cv2.integral(S); H, W = S.shape; q = lambda x0, y0, x1, y1: I[min(max(y1, 0), H), min(max(x1, 0), W)] - I[min(max(y0, 0), H), min(max(x1, 0), W)] - I[min(max(y1, 0), H), min(max(x0, 0), W)] + I[min(max(y0, 0), H), min(max(x0, 0), W)]; m = (-1e9, 0, 0)
    for dy in range(-22, 23):
        for dx in range(-12, 13):
            d = q(x + dx, y + dy, x + dx + w, y + dy + h); f = q(x + dx - 6, y + dy - 6, x + dx + w + 6, y + dy + h + 6) - d; m = max(m, (d / (w * h) - .8 * f / (12 * (w + h) + 144) - .0008 * (abs(dx) + abs(dy)), dx, dy))
    return m
MURO = ['muro_portao', 'castelo_portao', 'muro_torre_lisa', 'muro_t16', 'muro_t34', 'muro_t59']      # torres da muralha: aberturas achadas na própria arte
for f in sorted(glob.glob('/tmp/vidro/*.png')) + ['/tmp/vidro/%s.png' % n for n in MURO]:
    n = os.path.basename(f)[:-4]; q = cv2.imread(O + n + '.webp', -1); vi = np.zeros(q.shape[:2], np.uint8) if n in MURO else cv2.imread(f, 0); z = 1.3 if n.startswith('castelo') else 2.; h, w = int(round(q.shape[0] / z)), int(round(q.shape[1] / z)); al = q[..., 3:].astype(np.float32) / 255
    A = cv2.resize(np.dstack([q[..., :3] * al, q[..., 3]]).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA); V = cv2.resize(vi, (w, h), interpolation=cv2.INTER_NEAREST); L = []; som = []
    if n in MURO:
        v_ = A[..., :3].max(2); e_ = cv2.morphologyEx(((v_ < 62) & (A[..., 3] > 230)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 4), np.uint8)); c, lab, st, _ = cv2.connectedComponentsWithStats(e_)
        for i in range(1, c):
            x, y, l, a_, s_ = st[i]
            if 'portao' in n and abs(x + l / 2 - w / 2) < (84 if n.startswith('muro') else 66): continue      # a grade do portão
            if 60 < s_ < 2700 and 1.25 < a_ / l < 6.5 and s_ > .6 * l * a_ and y > h * .25: V[lab == i] = 6
    def comps(cod, fecha=11, minimo=90):
        m = cv2.morphologyEx((np.isin(V, cod)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, fecha), np.uint8)); c, lab, st, _ = cv2.connectedComponentsWithStats(m); return [(lab == i, *map(int, st[i])) for i in range(1, c) if st[i, 4] > minimo]
    def junta(mask, out, tipo, mg=MG):
        """recorta com margem, sem borda dura"""
        y, x = np.where(mask); x0, x1, y0, y1 = max(0, x.min() - mg), min(w, x.max() + mg), max(0, y.min() - mg), min(h, y.max() + mg); yy, xx = np.mgrid[y0:y1, x0:x1]; t = np.minimum(np.minimum(xx - x0 if x0 else xx * 0 + 99, x1 - 1 - xx if x1 < w else xx * 0 + 99), np.minimum(yy - y0 if y0 else yy * 0 + 99, y1 - 1 - yy if y1 < h else yy * 0 + 99)); L.append((np.clip(out[y0:y1, x0:x1] * np.clip(t / 12, 0, 1)[..., None], 0, 255), x0 - w / 2, y0 - h, tipo, (x.min() + x.max()) / 2 - w / 2, x.max() - x.min(), h - y.max()))
    def parede(m, cor, f1=.95, f2=.55, s1=7, s2=17, desce=5):
        H = G(m, s1) * f1 + G(m, s2) * f2; H = cv2.warpAffine(H, np.float32([[1, 0, 0], [0, 1, desce]]), (w, h)); return A[..., :3] / 200 * np.float32(cor) * (H * (1 - np.clip(m, 0, 1)))[..., None]
    SV, SQ = vidro(A, 0), vidro(A, 1); bar = n == 'guilda_bar_frente'; ferro = 'ferreiro' in n; quartel = 'quartel' in n; LAMP = np.float32([98, 176, 255])
    for cod in ((1, 2) if bar else (1,)):
        S = SQ if cod == 2 else SV
        for m, x, y, l, a_, s_ in comps([cod]):
            if l > 110: continue                               # vitrine da joalheria
            nota, dx, dy = acha(S, x, y, l, a_); X0, X1, Y0, Y1 = x + dx - 7, x + dx + l + 7, y + dy - 8, y + dy + a_ + 8; R = np.zeros((h, w), np.uint8); R[max(Y0, 0):Y1, max(X0, 0):X1] = 1
            g = cv2.morphologyEx(S * R, cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)); g = cv2.morphologyEx(g, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); c, lab, st, _ = cv2.connectedComponentsWithStats(g); mi = np.zeros((h, w), np.uint8)
            for i in range(1, c):
                if st[i, 4] > 45: mi[lab == i] = 1
            if mi.sum() < .3 * s_: som.append((round(nota, 2), x, y)); continue
            yy, xx = np.where(mi); x0, x1, y0, y1 = xx.min(), xx.max(), yy.min(), yy.max(); gx, gy = np.meshgrid((np.arange(w) - x0) / max(1, x1 - x0), (np.arange(h) - y0) / max(1, y1 - y0)); v = A[..., :3].max(2); grade = np.clip((v / np.maximum(cv2.dilate(v, np.ones((7, 7))), 1) - .50) / .32, 0, 1) * .86 + .14
            forca = rng.uniform(.78, 1.); quente = rng.uniform(0, 1); cor = np.float32([64, 148, 252]) * (1 - quente) + np.float32([104, 184, 255]) * quente; vx = rng.uniform(.3, .7); vela = np.exp(-(((gx - vx) / .30) ** 2 + ((gy - .72) / .34) ** 2)); I = .56 + .20 * np.clip(gy, 0, 1) + .42 * vela
            if rng.random() < .6 and not bar: beira = np.minimum(gx, 1 - gx); cort = np.clip((beira - .13 - .07 * np.clip(gy, 0, 1)) / .05, 0, 1); I *= cort + (1 - cort) * (.52 + .10 * np.sin(gx * 58))          # cortina com pregas
            mf = G(mi, .7); out = cor * (mf * grade * I * forca)[..., None] + np.float32([44, 44, 14]) * (mf * grade * vela * forca)[..., None]; out = out + parede(mi, LAMP * (.62 if a_ > 34 else .5) * forca); junta(mi > 0, out, 1 if bar else 0)
    # vitrines e vitrais: a própria arte acesa por dentro
    big = []
    if n in ('lojas_geral_frente', 'equip_armas_frente'): big = [c for c in comps([4], 7, 2500)]
    if n in ('lojas_padaria_frente', 'lojas_alquimia_frente'): big = comps([2], 9, 2500)
    if 'joias' in n: big = [c for c in comps([1], 7, 6000)]
    if 'templo' in n: big = [c for c in comps([5], 9, 6000)]
    for m, x, y, l, a_, s_ in big:
        mi = m.astype(np.float32)
        if 'joias' in n or 'alquimia' in n: x, y, l, a_ = x + 3, y + 8, l - 6, a_ - 12; mi[:] = 0; cv2.rectangle(mi, (x, y), (x + l, y + a_), 1, -1); mi *= 1 - G((A[..., :3].min(2) > 165) & (np.ptp(A[..., :3], 2) < 60), 1.2) if 'joias' in n else 1
        mf = G(mi, 2.2); c = A[..., :3]; me = c.mean(2, keepdims=True); viva = np.clip(me + (c - me) * 1.35, 0, 255); yy, xx = np.mgrid[0:h, 0:w]; foco = .72 + .5 * np.exp(-((xx - x - l / 2) / (l * .42)) ** 2 - ((yy - y - a_ * .35) / (a_ * .6)) ** 2)
        tom = np.float32([.95, .98, 1.05]) if 'templo' in n or 'joias' in n else np.float32([.70, .90, 1.15]); out = viva * tom * (mf * foco * 1.12)[..., None] + LAMP * (.10 * mf * foco)[..., None]; junta(mi > .5, out + parede(mi, LAMP * (.34 if 'joias' in n else .55), .8, .7, 9, 20, 10), 1, 56)
    if ferro:                                                  # a fornalha clareia a oficina inteira
        b, g, r, a = cv2.split(A); br = ((r > 200) & (r - b > 110) & (np.mgrid[0:h, 0:w][0] > h * .6)).astype(np.uint8); yy, xx = np.where(br); cx, cy = np.median(xx), np.median(yy); Y, X = np.mgrid[0:h, 0:w]; d = np.hypot(X - cx, (Y - cy) * 1.15); dentro = np.clip((Y - h * .645) / 10, 0, 1) * np.clip((w * .86 - X) / 14, 0, 1) * np.clip((X - w * .19) / 14, 0, 1)
        out = A[..., :3] / 175 * np.float32([70, 150, 255]) * (np.exp(-(d / 105) ** 1.6) * dentro)[..., None] + np.float32([40, 150, 255]) * (G(br, 1.2) * .8)[..., None] + np.float32([40, 120, 255]) * (G(br, 14) * .5)[..., None]; junta((dentro > .5) & (d < 175), out, 2, 20)
    if quartel or 'castelo' in n:
        b, g, r, a = cv2.split(A); fogo = cv2.morphologyEx(((r > 215) & (r - b > 100) & (g > 90) & (np.mgrid[0:h, 0:w][0] > h * .5)).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) if quartel else np.zeros((h, w), np.uint8); c, lab, st, _ = cv2.connectedComponentsWithStats(fogo)
        for i in range(1, c):
            if st[i, 4] > 60 and st[i, 2] < 40: mi = (lab == i).astype(np.float32); junta(mi > 0, A[..., :3] * G(mi, 1.)[..., None] * 1.1 + parede(mi, np.float32([70, 150, 255]), 1.3, 3.2, 9, 24, 0) + np.float32([50, 130, 255]) * (G(mi, 9) * .6)[..., None], 2, 74)
    if 'castelo' in n or n in MURO:                            # tocha acesa lá dentro das aberturas das torres
        for m, x, y, l, a_, s_ in comps([6], 3, 60 if n in MURO else 380):
            v = A[..., :3].max(2); mi = (cv2.dilate(m.astype(np.uint8), np.ones((5, 5))) > 0) & (v < 84) & (A[..., 3] > 200); mi = cv2.morphologyEx(mi.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 5), np.uint8)) > 0; gy = np.clip((np.arange(h) - y) / a_, 0, 1)[:, None]
            if mi.sum() > (50 if n in MURO else 200): mf = G(mi, 1.); junta(mi, np.float32([22, 92, 205]) * (mf * (.35 + .75 * gy))[..., None] + parede(mi, np.float32([60, 140, 255]) * .42), 2)
    # folha de recortes
    L.sort(key=lambda v: -v[0].shape[0]); W = max(max((v[0].shape[1] for v in L), default=8) + 4, 420); x = y = al_ = 0; J = []; pos = []
    for o, *r in L:
        if x + o.shape[1] + 2 > W: x = 0; y += al_ + 2; al_ = 0
        pos.append((x, y)); x += o.shape[1] + 2; al_ = max(al_, o.shape[0])
    F = np.zeros((max(8, y + al_), W, 3), np.float32)
    for (o, *r), (x, y) in zip(L, pos): F[y:y + o.shape[0], x:x + o.shape[1]] = o; J.append([x, y, o.shape[1], o.shape[0]] + [round(float(v), 1) for v in r])
    a = F.max(2); c = np.where(a[..., None] > 1, F * 255 / np.maximum(a, 1)[..., None], (98, 176, 255)); cv2.imwrite(O + 'luz/%s.webp' % n, np.clip(np.rint(np.dstack([c, a])), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])
    fu = []
    for cx in CHAM.get(n, []): X = int(w / 2 + cx * FAT[n]); col = np.where(A[:, X - 3:X + 4, 3].min(1) > 150)[0]; fu.append([round(X - w / 2, 1), int(h - col[0] - 6)])
    po = [[round(x + l / 2 - w / 2, 1), l] for _, x, y, l, a_, s_ in comps([3], 9, 2500) if y + a_ > h - 95 * (1.6 if 'mans' in n or 'cast' in n else 1)]
    al_ = A[..., 3] > 150; base = np.where(al_.any(0), np.argmax(al_[::-1], 0), -1); cheias = base[(base >= 0) & (al_.mean(0) > .30)]; par = int(np.percentile(cheias, 62)) if len(cheias) else 0; par = max(0, min(par, 90))      # altura do pé da parede acima do pé do desenho (escadas, caixotes)
    D[n] = {'pe': par, 'luz': J, 'fumo': fu, 'portas': po}; print(n, 'luzes', len(J), 'folha', F.shape[1::-1], 'fumo', fu, 'portas', po, 'parede', par, 'SEM VIDRO' if som else '', som)
# lampião: os três vidros, o metal clareado por dentro (2 px por px de mundo, só a parte de cima)
q = cv2.imread(O + 'praca_poste.webp', -1).astype(np.float32); A = q[:270, :, :3] * q[:270, :, 3:] / 255; h, w = A.shape[:2]; m = np.zeros((h, w), np.uint8)
for p in ([(47, 69), (58, 69), (63, 116), (57, 116)], [(63, 69), (91, 69), (87, 117), (71, 117)], [(96, 69), (107, 69), (98, 116), (91, 116)]): cv2.fillPoly(m, [np.int32(p)], 1)
Y, X = np.mgrid[0:h, 0:w]; mf = G(m, .8); v = A.max(2) / 230; vela = np.exp(-((X - 77) / 15.) ** 2 - ((Y - 95) / 19.) ** 2); out = (np.float32([84, 168, 250]) * (.62 + .25 * v)[..., None] + np.float32([90, 74, 40]) * vela[..., None]) * mf[..., None]
H = G(m, 7) * 1.1 + G(m, 22) * 1.0; out = np.clip(out + A / 120 * np.float32([90, 172, 255]) * (H * (1 - mf) * .9)[..., None], 0, 255); a = out.max(2); cv2.imwrite(O + 'luz/praca_poste.webp', np.clip(np.rint(np.dstack([np.where(a[..., None] > 1, out * 255 / np.maximum(a, 1)[..., None], (98, 176, 255)), a])), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 92])
json.dump(D, open('data/reino_predios.json', 'w'), separators=(',', ':'))
