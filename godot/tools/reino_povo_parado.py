# Cidadãos parados: das folhas de cinco vistas (tools/reino_povo/vistas) para assets/reino/povo_<nome>.webp + data/reino_povo.json. A figura entra inteira, sem recorte em peças;
# respirar, balançar a roupa e a cabeça é do scripts/povo.gdshader. Cada folha: cinco quadros (S, SE, L, NE, N) e, embaixo, a faixa dos olhos fechada para S, SE e L.
import sys; _a = sys.argv[:]; sys.argv = ['x', 'nada']; sys.path.insert(0, 'tools'); import json, cv2, numpy as np, reino_povo_malha as M
from reino_povo_molde import POVO
# olhos na vista (medidos na conferência ampliada 2,767x): S esq, S dir, SE esq, SE dir, L; meia largura e meia altura; AD = linha do meio da conferência
AD = dict(rosa=155, damiao=155, celeste=156, tomas=157, marta=163, bento=162, kael=163, nina=170, valdemar=155, otaviano=156, helena=163, aurora=163, cassio=156, silvano=155, bia=161)
OLHOS = dict(bia=[(103, 95), (238, 95), (427, 95), (537, 95), (762, 90), 28, 33], nico=[(100, 108), (250, 108), (428, 115), (557, 115), (768, 100), 32, 37], teo=[(97, 105), (253, 105), (425, 115), (555, 113), (760, 92), 33, 38],
    mila=[(95, 105), (252, 105), (427, 115), (562, 112), (762, 90), 32, 38], caio=[(97, 90), (253, 90), (430, 103), (557, 103), (762, 88), 32, 36], livia=[(97, 93), (250, 93), (425, 102), (562, 102), (763, 87), 33, 38],
    rosa=[(108, 112), (242, 112), (427, 110), (540, 110), (758, 108), 28, 33], damiao=[(110, 110), (238, 110), (427, 108), (537, 108), (757, 108), 26, 24], celeste=[(110, 105), (235, 105), (430, 107), (538, 107), (753, 108), 25, 23],
    tomas=[(110, 105), (235, 105), (430, 105), (537, 105), (755, 105), 27, 25], marta=[(107, 108), (235, 108), (433, 110), (543, 110), None, 22, 18], bento=[(113, 110), (233, 110), (433, 110), (542, 110), (757, 108), 24, 18],
    kael=[(113, 115), (228, 115), (432, 115), (537, 115), (758, 115), 27, 22], nina=[(108, 105), (237, 105), (427, 105), (540, 105), (757, 103), 29, 33], valdemar=[(110, 106), (230, 106), (437, 106), (545, 106), (757, 107), 24, 15],
    otaviano=[(137, 118), (252, 117), (480, 118), (580, 118), (768, 117), 24, 16], helena=[(135, 105), (252, 105), (485, 105), (582, 107), (772, 107), 28, 22], aurora=[(135, 108), (252, 108), (485, 108), (585, 108), (770, 108), 28, 24],
    cassio=[(138, 105), (245, 105), (485, 105), (577, 106), (770, 105), 26, 19], silvano=[(140, 105), (243, 105), (487, 105), (575, 105), (770, 105), 22, 15])
def olhos(n, d):                                     # [(x, y, meia largura, meia altura)] na vista
    o = OLHOS[n]; w, h = o[5] / 2.767, o[6] / 2.767; y0 = AD.get(n, 193) - 38; px = lambda p, b, x0: (x0 + (p[0] - b) / 2.767, y0 + p[1] / 2.767)
    if d == 'S': return [px(o[0], 0, 118) + (w, h), px(o[1], 0, 118) + (w, h)]
    if d == 'SE': return [px(o[2], 337.6, 150) + (w, h), px(o[3], 337.6, 150) + (w * .80, h)]
    return [px(o[4], 647.5, 180) + (w * .72, h)] if d == 'L' and o[4] else []
def limpa(n, d, c, a):                               # restinho de magenta preso entre cabelo, brinco e óculos
    b, g, r = c[..., 0], c[..., 1], c[..., 2]; mi = np.minimum(b, r); m = (mi - g) / 255.; s = (m > .13) & (np.abs(r - b) < 90) & (g < .78 * mi) & (a > .02); H, W = a.shape; yy, xx = np.mgrid[:H, :W]
    for x, y, w, h in olhos(n, d): s &= ((xx - x) / (w * 1.4)) ** 2 + ((yy - y) / (h * 1.4)) ** 2 > 1
    if n == 'marta': vid = s & (yy > 140) & (yy < 185); s &= ~vid; c[vid] = c[vid] * .25 + np.array([225, 232, 238]) * .75; a = np.where(vid, .55, a)        # lente dos óculos
    k = np.where(s, np.clip(1 - m * 1.25, 0, 1), 1.); lim = g + 8; c = c.copy(); c[..., 0] = np.where(s, np.minimum(b, lim), b); c[..., 2] = np.where(s, np.minimum(r, lim + 8), r); return c, a * k
def fecha(n, d, c):                                  # pálpebra na cor da pele em volta e a linha dos cílios
    o = c.copy(); H, W = c.shape[:2]; yy, xx = np.mgrid[:H, :W].astype(np.float32); adulto = n in AD and n not in ('bia', 'nina', 'rosa')
    for x, y, w, h in olhos(n, d):
        am = lambda yc: np.median(c[int(yc) - 1:int(yc) + 2, int(x - w * .5):int(x + w * .5) + 1].reshape(-1, 3), 0)
        ba = am(y + h * 1.42 + 2); ci = am(y - h * 1.30 - 2); ci = ci if np.abs(ci - ba).sum() < 90 else ba * .96; t = np.clip((yy - (y - h * 1.2)) / (h * 2.4), 0, 1)[..., None]; pele = ci * (1 - t) + ba * t; q = ((xx - x) / (w * 1.30)) ** 2 + ((yy - y) / (h * 1.22)) ** 2; m = np.clip((1.12 - q) / .24, 0, 1)[..., None]; o = o * (1 - m) + pele * m
        u = np.linspace(-1, 1, 25); P = np.stack([x + u * w * 1.02, y + h * .12 + h * .42 * (1 - u * u)], 1); esc = np.clip(ba * .22, 0, 60); S = 4; L = np.zeros((H, W), np.float32); x0, y0 = int(x - w * 2), int(y - h * 2); z = np.zeros((int(h * 4) * S, int(w * 4) * S), np.uint8)
        for i in range(24): cv2.line(z, tuple(((P[i] - (x0, y0)) * S).astype(int)), tuple(((P[i + 1] - (x0, y0)) * S).astype(int)), 255, max(2, int(S * (3.4 if not adulto else 2.7) * (1 - .55 * abs(u[i]) ** 2))), cv2.LINE_AA)
        z = cv2.resize(z, (z.shape[1] // S, z.shape[0] // S), interpolation=cv2.INTER_AREA) / 255.; L[y0:y0 + z.shape[0], x0:x0 + z.shape[1]] = z; o = o * (1 - L[..., None]) + esc * L[..., None]
    return o
ORELHA = dict(nina=132, mila=128, kael=130)          # topo da cabeça sem as orelhas, na folha
if __name__ == '__main__':
    J = {}; ver = []
    for n in M.BARRA:
        V = []
        for d in M.DIR: c, a, _ = M.vista(n, d); c, a = limpa(n, d, c.astype(np.float32), a); V.append((c, a, fecha(n, d, c) if d in ('S', 'SE', 'L') else c))
        ys = np.where((V[0][1] > .5).any(1))[0]; topo = ORELHA[n] - 40 if n in ORELHA else ys[0]; f = 2 * POVO[n]['h'] * (1.17 if POVO[n]['grupo'] == 'c' else 1.21) / (ys[-1] - topo); Y = [np.where((v[1] > .1).any(1))[0] for v in V]; X = [np.where((v[1] > .1).any(0))[0] for v in V]
        y0, y1 = max(0, min(y[0] for y in Y) - 12), min(640, max(y[-1] for y in Y) + 13); x0, x1 = max(0, min(x[0] for x in X) - 14), min(360, max(x[-1] for x in X) + 15); cw, ch = int(round((x1 - x0) * f)), int(round((y1 - y0) * f))
        def red(c, a):                               # premultiplicado, área, um pouco de nitidez
            p = np.dstack([c * a[..., None], a * 255])[y0:y1, x0:x1].astype(np.float32); q = cv2.resize(p, (cw, ch), interpolation=cv2.INTER_AREA); q = q + (q - cv2.GaussianBlur(q, (0, 0), .8)) * .45; A = np.clip(q[..., 3:], 0, 255); C = np.clip(q[..., :3] / np.maximum(A, 1) * 255, 0, 255)
            dt = cv2.distanceTransform((np.pad(A[..., 0], 1) > 110).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]; k = np.clip((2.5 - dt) / 1.2, 0, 1)[..., None]; C = C * (1 - .42 * k)                  # contorno com o peso do Jin
            g = C.mean(2, keepdims=True); C = np.clip(g + (C - g) * 1.08, 0, 255); C = np.clip((C - 118) * 1.05 + 116, 0, 255); return np.dstack([C, A])
        E = [e for d in ('S', 'SE', 'L') for e in olhos(n, d)]; b0 = int((min(e[1] - e[3] * 1.6 for e in E) - y0) * f) - 2; b1 = int((max(e[1] + e[3] * 1.6 for e in E) - y0) * f) + 3; bh = b1 - b0; o = np.zeros((ch + bh + 2, cw * 5, 4), np.float32)
        for k, (c, a, z) in enumerate(V):
            o[:ch, k * cw:(k + 1) * cw] = red(c, a)
            if k < 3: o[ch + 1:ch + 1 + bh, k * cw:(k + 1) * cw] = red(z, a)[b0:b1]
        q = o.copy(); m = (o[..., 3] < 8).astype(np.uint8); _, l = cv2.distanceTransformWithLabels(m, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL); mp = np.zeros((l.max() + 1, 3), np.float32); mp[l[m == 0]] = o[m == 0][:, :3]; q[..., :3] = mp[l]
        cv2.imwrite(f'assets/reino/povo_{n}.webp', np.clip(q, 0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100]); pe = [float(np.mean(np.where(v[1][y - 26:y + 1] > .5)[1])) for v, y in zip(V, [y[-1] for y in Y])]
        yb, cobre = M.BARRA[n]; J[n] = dict(w=cw, h=ch, f=round(f, 5), x0=int(x0), y0=int(y0), pe=[round((p - x0) * f, 1) for p in pe], py=[round((y[-1] - 6 - y0) * f, 1) for y in Y], b0=b0, bh=bh, barra=yb - 40, pano={'helena': 7, 'aurora': 7, 'silvano': 6, 'valdemar': 6, 'rosa': 6, 'celeste': 6, 'marta': 5, 'nina': 6, 'bia': 5, 'livia': 5, 'cassio': 3, 'otaviano': 2.5, 'kael': 3, 'teo': 2.5}.get(n, 0), alt=round(f * (ys[-1] - topo) / 2, 1), topo=round((topo - y0) * f, 1), c=int(POVO[n]['grupo'] == 'c')); ver.append((n, q))
        print(n, cw, ch, bh, round(f, 3))
    json.dump(J, open('data/reino_povo.json', 'w'), separators=(',', ':'))
    if len(_a) > 1:                                  # conferência: abertos e fechados de perto
        L = []
        for n, q in ver:
            j = J[n]; w, h, b0, bh = j['w'], j['h'], j['b0'], j['bh']; r = []
            for k in range(3):
                for z in (0, 1): t = q[:h, k * w:(k + 1) * w].copy(); (z and t.__setitem__(slice(b0, b0 + bh), q[h + 1:h + 1 + bh, k * w:(k + 1) * w])); A = t[..., 3:] / 255.; t = t[..., :3] * A + np.array([150, 190, 170]) * (1 - A); y = max(0, b0 - 34); u = cv2.resize(t[y:y + 92].astype(np.float32), None, fx=2, fy=2, interpolation=3); r.append(cv2.copyMakeBorder(u, 0, max(0, 184 - u.shape[0]), 0, max(0, 260 - u.shape[1]), cv2.BORDER_CONSTANT, value=(150, 190, 170))[:184, u.shape[1] // 2 - 80 if u.shape[1] > 160 else 0:][:, :160])
            L.append(np.hstack([np.pad(z, ((0, 0), (0, 160 - z.shape[1]), (0, 0))) for z in r]))
        cv2.imwrite(_a[1], np.vstack([np.hstack(L[i:i + 2]) for i in range(0, 20, 2)]))
