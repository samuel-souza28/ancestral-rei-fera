#!/usr/bin/env python3
"""Hera da muralha e faixa de terra do pé dos muros, no traço das nossas peças (contorno escuro, folha em três tons). 2 px por px de mundo.
saída assets/reino/hera_*.webp e pe_*.webp + data/reino_pecas.json.  uso: reino_hera.py  (antes de reino_mapa.py)"""
import cairocffi as C, cv2, json, math, numpy as np
O = 'assets/reino/'; J = 'data/reino_pecas.json'; T = json.load(open(J))
TOM = [((52, 88, 30), (82, 126, 40), (132, 172, 62)), ((44, 78, 30), (68, 112, 38), (108, 152, 52)), ((66, 98, 32), (102, 140, 44), (156, 186, 74)), ((38, 70, 30), (56, 98, 36), (90, 134, 48))]
def folha(c, x, y, s, a, tom, r):
    """folha de hera: cinco pontas arredondadas, metade clara e metade escura"""
    c.save(); c.translate(x, y); c.rotate(a); c.scale(s, s); P = [(0, .55), (-.42, .42), (-.62, -.02), (-.30, -.10), (-.26, -.42), (0, -.72), (.26, -.42), (.30, -.10), (.62, -.02), (.42, .42)]
    def forma():
        c.move_to(0, .55)
        for i in range(1, len(P) + 1): p, q = P[i % len(P)], P[(i + 1) % len(P)]; c.curve_to(*p, *p, (p[0] + q[0]) / 2, (p[1] + q[1]) / 2) if i < len(P) else c.line_to(0, .55)
        c.close_path()
    e, m, l = [tuple(v / 255 for v in t) for t in tom]; forma(); c.set_source_rgb(*m); c.fill_preserve(); c.save(); c.clip(); c.rectangle(-1, -1, 1, 2); c.set_source_rgb(*(l if r.random() < .55 else m)); c.fill(); c.rectangle(0, -1, 1, 2); c.set_source_rgb(*(m if r.random() < .6 else e)); c.fill(); c.restore()
    forma(); c.set_source_rgba(.09, .12, .06, .92); c.set_line_width(.17); c.stroke(); c.move_to(0, .5); c.line_to(0, -.45); c.set_line_width(.07); c.set_source_rgba(.12, .17, .07, .6); c.stroke(); c.restore()
def ramo(r, x, y, a, n, passo, torce, puxa):
    p = [(x, y)]
    for _ in range(n): a += r.normal(0, torce); a += (puxa - a) * .10; x += math.cos(a) * passo; y += math.sin(a) * passo; p.append((x, y))
    return p
def hera(nome, w, h, sem, cai=False, pes=3, denso=1.):
    r = np.random.default_rng(sem); W, H = w * 2, h * 2; f = C.ImageSurface(C.FORMAT_ARGB32, W, H); c = C.Context(f); R = []; dir_ = math.pi / 2 if cai else -math.pi / 2; y0 = 12 if cai else H - 4
    for k in range(pes):
        x = W * (.5 + (k - (pes - 1) / 2) / max(pes, 1) * (.72 if cai else .5)) + r.normal(0, 8); al = H * (r.uniform(.55, .92) if k != pes // 2 else .95); n = int(al / 9); t = ramo(r, x, y0, dir_ + r.normal(0, .25), n, 9, .20, dir_ + r.normal(0, .12)); R.append((t, 1.))
        for i in range(3, n - 3, 4 if not cai else 6):
            if r.random() < .75: s = r.choice((-1, 1)); m = int(n * r.uniform(.14, .36) * (1 - .5 * i / n)) + 2; R.append((ramo(r, *t[i], dir_ + s * r.uniform(.6, 1.25), m, 8, .24, dir_ + s * .5), .7))
    for p, g in R:
        c.move_to(*p[0]); [c.line_to(*q) for q in p[1:]]; c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_join(C.LINE_JOIN_ROUND); c.set_source_rgb(.13, .11, .06); c.set_line_width(5.2 * g); c.stroke_preserve(); c.set_source_rgb(.36, .29, .17); c.set_line_width(2.8 * g); c.stroke()
    L = []
    for p, g in R:
        for i, (x, y) in enumerate(p):
            t = i / len(p); q = denso * (1.75 if g == 1 else 1.35) * (1.25 - .75 * t)
            for _ in range(r.poisson(q)): d = 15 * (1.15 - .7 * t) * (1 if g == 1 else .75); L.append((x + r.normal(0, d * .62), y + r.normal(0, d * .5), r.uniform(12, 18) * (1 - .34 * t), t))
        x, y = p[-1]; L.append((x, y, 10, 1.))
    if not cai:                                                # moita no pé
        for _ in range(int(52 * denso)): x = W * .5 + r.normal(0, W * .20); L.append((x, H - 8 - abs(r.normal(0, 16)), r.uniform(12, 19), 0.))
    L = [l for l in L if 13 < l[0] < W - 13 and 13 < l[1] < H - 10]; L.sort(key=lambda l: l[1] + r.normal(0, 9))
    for x, y, s, t in L: folha(c, x, y, s, r.normal(math.pi if r.random() < .75 else 0, .7), TOM[r.integers(4)], r)
    a = np.ndarray((H, W, 4), np.uint8, f.get_data()).astype(np.float32).copy(); al = a[..., 3]; s = cv2.GaussianBlur(al, (0, 0), 5); s = cv2.warpAffine(s, np.float32([[1, 0, 4], [0, 1, 7]]), (W, H)) * .46; o = np.zeros_like(a); o[..., 3] = s; o = a + o * (1 - al[..., None] / 255)   # sombra na parede
    grava(nome, o); 
def grava(n, q):
    A = q[..., 3:]; c = np.where(A > 1, q[..., :3] * 255 / np.maximum(A, 1), (30, 34, 22)); cv2.imwrite(O + n + '.webp', np.clip(np.rint(np.dstack([c, A])), 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90]); T[n] = [q.shape[1], q.shape[0]]; print(n, T[n])
def ruido(w, h, e, r):
    m = max(2, int(math.ceil(w / e))); g = r.random((int(h / e) + 4, m)).astype(np.float32); g = np.hstack([g, g[:, :3]]); z = cv2.resize(g, None, fx=w / m, fy=e, interpolation=cv2.INTER_CUBIC); return z[:h, :w] - .5
def pe(nome, sem, w=320, h=104, so_sombra=False, some=''):
    """terra batida e sombra do pé do muro; a beirada é quebrada por ruído e se repete de lado. A linha do muro fica a 26 px (13 de mundo) do topo"""
    r = np.random.default_rng(sem); W, H = w * 1, h; t = cv2.imread('assets/reino/terra.webp', -1); t = cv2.resize(t[..., :3], (512, 512 * t.shape[0] // t.shape[1])); t = np.vstack([t] * 2)[sem * 40:sem * 40 + H, sem % 4 * 60:sem % 4 * 60 + W].astype(np.float32) * .84
    y = np.mgrid[0:H, 0:W][0].astype(np.float32); d = 50 + ruido(W, H, 128, r) * 74 + ruido(W, H, 46, r) * 44 + ruido(W, H, 14, r) * 15; jan = np.sin(np.clip(np.arange(W) / 60, 0, 1) * np.pi / 2) * np.sin(np.clip((W - 1 - np.arange(W)) / 60, 0, 1) * np.pi / 2); d = 38 + (d - 42) * jan - (y - 26); a = np.clip(d / 9, 0, 1) * np.clip((y + 1) / 8, 0, 1); esc = np.exp(-np.maximum(y - 24, 0) / 13); lon = np.exp(-np.maximum(y - 24, 0) / 30)
    for c_, g_ in (('e', np.arange(W)), ('d', W - 1 - np.arange(W))):      # a terra acaba em ponta, nunca em corte reto
        if c_ in some: m_ = np.clip(1.25 - g_ / 110, 0, 1.25); d = d - 105 * m_ ** 1.6; a = np.clip(d / 9, 0, 1) * np.clip((y + 1) / 8, 0, 1)
    if so_sombra: d = d * 0 - 99; a = a * 0; lon = lon * .9
    for _ in range(9):                                         # pedrinhas soltas
        x, yy, s = r.uniform(8, W - 8), r.uniform(28, 62), r.uniform(1.6, 3.2)
        if d[int(yy), int(x)] > 6: cv2.ellipse(t, (int(x), int(yy) + 1), (int(s) + 1, int(s * .7) + 1), 0, 0, 360, (58, 74, 90), -1, cv2.LINE_AA); g = r.uniform(.85, 1.05); cv2.ellipse(t, (int(x), int(yy)), (int(s), max(1, int(s * .6))), 0, 0, 360, (104 * g, 126 * g, 142 * g), -1, cv2.LINE_AA)
    t *= (1 - .62 * esc)[..., None]; som = .46 * lon * np.clip((y + 1) / 8, 0, 1); al = a + som * (1 - a); c = t * a[..., None] / np.maximum(al, .01)[..., None]; grava(nome, np.dstack([c * al[..., None], al * 255]))
if __name__ == '__main__':
    for k, (w, h, p, d) in enumerate(((190, 270, 4, 1.), (150, 200, 3, 1.), (240, 170, 5, 1.05), (120, 285, 2, 1.))): hera('hera_s%d' % k, w, h, 11 + k, False, p, d)
    for k, (w, h) in enumerate(((70, 230), (84, 170))): hera('hera_t%d' % k, w, h, 31 + k, False, 2, .9)
    for k, (w, h, p) in enumerate(((200, 120, 7), (130, 90, 5), (260, 80, 9))): hera('hera_c%d' % k, w, h, 51 + k, True, p, 1.05)
    for k in range(3): pe('pe_%d' % k, k + 1)
    pe('pe_s', 5, so_sombra=True); pe('pe_e', 2, some='e'); pe('pe_d', 3, some='d'); pe('pe_ed', 4, some='ed')
    # em volta do pé das torres redondas: a mesma terra, em anel
    r = np.random.default_rng(77); W, H = 300, 170; t = cv2.imread('assets/reino/terra.webp', -1)[:H, :W, :3].astype(np.float32) * .84; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); q = np.hypot((xx - 150) / 92, (yy - 72) / 41); d = (q - 1) * 92; lim = 22 + ruido(W, H, 64, r) * 26 + ruido(W, H, 22, r) * 14
    a = np.clip((lim - d) / 8, 0, 1); t *= (1 - .6 * np.exp(-np.maximum(d, 0) / 10))[..., None]; som = .42 * np.exp(-np.maximum(d, 0) / 24); al = a + som * (1 - a); e = np.clip(np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / 14, 0, 1); al *= e; a *= e; grava('pe_t', np.dstack([t * a[..., None], al * 255])); so = som * e; grava('pe_ts', np.dstack([t * 0 + np.float32([22, 34, 18]) * so[..., None], so * 255]))
    json.dump(T, open(J, 'w'), indent=0, sort_keys=True)
