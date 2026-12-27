# Recorta a folha pintada de um cidadão (tools/reino_povo/<nome>.jpg) pelas posições do povo.json e monta o boneco com a pose() do reino_povo_anda.py.
# Uso: reino_povo_monta.py <nome> <pasta>: quadros de prévia parado, andando e correndo nas oito direções.
import sys, os, json, math
_a = sys.argv[:]; sys.path.insert(0, 'tools'); import cv2, numpy as np, reino_povo_anda as A
from reino_povo_molde import cairo, POVO, AGE, DIR
SOMBRA = True
def solta(i, roxo=False):                                        # magenta -> alfa: só na beirada, para não mexer em roupa rosa ou roxa
    b, g, r = [i[..., k].astype(np.float32) for k in range(3)]; m = (np.minimum(r, b) - g) / 255; bg = ((m > .62) | ((m > .22) & (np.abs(r - b) < 80) & (g < .55 * np.minimum(r, b)) & (not roxo))).astype(np.uint8); perto = cv2.dilate(bg, np.ones((11, 11)))
    a = np.where(perto > 0, 1 - np.clip((m - .03) / .62, 0, 1), 1.)[..., None]; c = (i.astype(np.float32) - (1 - a) * np.array([255, 0, 255], np.float32)) / np.maximum(a, .08); c = np.clip(c, 0, 255)
    lim = c[..., 1] + 6; sobra = (perto > 0) & (np.minimum(c[..., 2], c[..., 0]) > lim)              # nada de brilho rosa na beirada
    for k in (0, 2): c[..., k] = np.where(sobra, np.minimum(c[..., k], lim + (10 if k == 2 else 0)), c[..., k])
    return np.dstack([c, a * 255]).astype(np.uint8)
def junta(c, t):                                     # ponta da pele na junta: o Gemini deixa a beirada clara e sem traço; fica no tom da pele ao lado, para sumir no encontro
    h = c.shape[0]; a = (c[..., 3] > 128).astype(np.uint8); d = cv2.distanceTransform(cv2.copyMakeBorder(a, 1, 1, 1, 1, 0), cv2.DIST_L2, 5)[1:-1, 1:-1]; yy = np.mgrid[:h, :c.shape[1]][0]; z = yy > h * .80 if t in ('braco', 'coxa') else yy < h * .16
    v = c[..., :3].max(2); den = z & (d > 7) & (v > 90)
    if den.sum() > 30: med = np.median(c[den][:, :3], 0); w = (np.clip((7 - d) / 3, 0, 1) * z * (v > 150) * (c[..., 3] > 0))[..., None]; w = cv2.GaussianBlur(w.astype(np.float32), (0, 0), .8)[..., None]; c[..., :3] = (c[..., :3] * (1 - w) + med * .96 * w).astype(np.uint8)
    return c
def pecas(n):
    J = json.load(open('tools/reino_povo/povo.json'))[n]; i = cv2.imread(f'tools/reino_povo/{n}.jpg'); k = i.shape[1] / 3840; o = solta(i, n in ('marta', 'livia', 'otaviano')); m = (o[..., 3] > 110).astype(np.uint8); q, l, st, ce = cv2.connectedComponentsWithStats(m); e = J['esc']; P = {}
    for nm, (x, y) in J['pecas'].items():
        t = nm.split('_')[0]; py = y - (J['hip'] if t == 'tronco' else J['sh'] if t == 'cabeca' else 0) * e        # junta da peça na folha
        ay = dict(cabeca=-.18, tronco=.12, braco=-.06, ante=-.06, coxa=-.07, perna=-.05)[t] * e if t != 'tronco' else -.12 * e; ax, ay = x * k, (py + ay) * k
        cand = [j for j in range(1, q) if st[j, 4] > 500]; j = min(cand, key=lambda j: math.hypot(max(st[j, 0] - ax, 0, ax - st[j, 0] - st[j, 2]), max(st[j, 1] - ay, 0, ay - st[j, 1] - st[j, 3])) * 9 + math.hypot(ce[j][0] - ax, ce[j][1] - ay)); x0, y0, w, h = st[j][:4]; x0 -= 3; y0 -= 3; w += 6; h += 6; x0, y0 = max(0, x0), max(0, y0)
        c = o[y0:y0 + h, x0:x0 + w].copy(); mk = cv2.dilate((l[y0:y0 + h, x0:x0 + w] == j).astype(np.uint8), np.ones((5, 5))); c[mk == 0] = 0; c = junta(c, t) if t in ('braco', 'ante', 'coxa', 'perna') else c; P[nm] = (c, x * k - x0, py * k - y0, e * k)
    c, u, v, w = P['braco_N']; c = c.copy(); g = (c[..., 3] > 128).astype(np.uint8); dd = cv2.distanceTransform(cv2.copyMakeBorder(g, 1, 1, 1, 1, 0), cv2.DIST_L2, 5)[1:-1, 1:-1]; ye = np.mgrid[:c.shape[0], :c.shape[1]][0] / c.shape[0]      # cotovelo à mostra (correndo de costas): com contorno e sombra
    t = np.clip((3.4 - dd) / 1.2, 0, 1) * np.clip((ye - .74) / .06, 0, 1); so = np.clip((ye - .80) / .2, 0, 1) * .16; c[..., :3] = (c[..., :3] * (1 - so[..., None]) * (1 - t[..., None]) + np.array([34, 34, 74]) * t[..., None]).astype(np.uint8); P['braco_N_cot'] = (c, u, v, w)
    P['ante_N'] = P['ante_S']; P['ante_NE'] = P['ante_SE']      # de costas vê-se o dorso da mão, com o polegar para dentro ou para a frente: o molde antigo tinha o polegar trocado e o Gemini pintou a palma
    x, y, oe = J['obj']; ax, ay = x * k, y * k; j = min([j for j in range(1, q) if st[j, 4] > 300], key=lambda j: math.hypot(ce[j][0] - ax, ce[j][1] - ay)); x0, y0, w, h = st[j][:4]; P['objeto'] = (o[y0:y0 + h, x0:x0 + w].copy(), ax - x0, ay - y0, oe * k); return P
def sup(P):
    S = {}
    for nm, (c, px, py, e) in P.items():
        a = c[..., 3:] / 255.; b = np.dstack([c[..., :3] * a, c[..., 3]]).round().astype(np.uint8); h, w = b.shape[:2]; S[nm] = (cairo.ImageSurface.create_for_data(bytearray(b.tobytes()), cairo.FORMAT_ARGB32, w, h, w * 4), px, py, e)
    return S
def desenha(c, x, y, e, q, S, d8, fase, modo, cara='', obj=True):
    d, esp, P = A.pose(q, d8, fase, modo); D = DIR[d]; c.save(); c.translate(x, y); esp and c.scale(-1, 1); c.save(); c.scale(1, .32); c.set_source_rgba(0, 0, 0, .24); c.arc(0, 0, .15 * e, 0, 6.2832); SOMBRA and c.fill(); c.new_path(); c.restore()
    it = [p[0] for p in P].index('tronco'); cot = {p[4] for p in P[:it] if p[0] == 'ante'} if d == 4 and modo == 'corre' else ()
    for p in P:
        nm, (px, py), g, l, fl = p[:5]
        if nm == 'objeto' and (not obj or modo == 'corre'): continue
        k = nm if nm == 'objeto' else f'{nm}_{D}'
        if nm == 'braco' and fl in cot: k += '_cot'
        if nm == 'cabeca' and cara and f'{k}_{cara}' in S: k = f'{k}_{cara}'
        s, ax, ay, es = S[k]; c.save(); c.translate(px * e, -py * e); c.rotate(-g if nm not in ('tronco', 'cabeca') else g); fl and c.scale(-1, 1); c.scale(1, l)
        if nm == 'tronco': c.transform(cairo.Matrix(1, 0, p[5], 1, 0, 0))
        f = e / es; c.scale(f, f); c.set_source_surface(s, -ax, -ay); c.get_source().set_filter(cairo.FILTER_BEST); c.paint(); c.restore()
    c.restore()
if __name__ == '__main__':
    n, pasta = _a[1:3]; os.makedirs(pasta, exist_ok=True); q = POVO[n]; P = pecas(n); S = sup(P); N = 18; print({k: v[0].shape[:2] for k, v in P.items()})
    for f in range(8 * N):
        sf = cairo.ImageSurface(cairo.FORMAT_RGB24, 960, 400); c = cairo.Context(sf); c.set_source_rgb(.80, .84, .74); c.paint(); d = f // N
        for i, m in enumerate(('parado', 'anda', 'corre')): desenha(c, 160 + 320 * i, 368, 326, q, S, d, 6.2832 * f / N * (.5 if m == 'parado' else 1), m, 'pisca' if (f + 9 * i) % 54 < 3 else '')
        sf.write_to_png(f'{pasta}/q_{f:03d}.png')
