# Moldes dos cidadãos do Reino Nobre: bonecos articulados, 3840 x 2160. Cinco colunas = cinco direções (S, SE, L, NE, N; as outras três são espelhadas).
# Em cada coluna: em cima o boneco montado; embaixo as peças soltas (cabeça, cabeça piscando ou falando, tronco, braço, antebraço, coxa, perna) e, na última faixa, o objeto dele.
# O corpo é um volume de verdade (seções elípticas giradas), então as cinco vistas combinam. Uso: reino_povo_molde.py <pasta> [nome ...]; escreve molde-<nome>.png e povo.json (juntas e lugar das peças).
import json, math, sys, os
try: import cairo
except ImportError: import cairocffi as cairo
FW, FH = 3840, 2160; COL = 768; DIR = ['S', 'SE', 'L', 'NE', 'N']; K = .42
def rgb(h, k=1.): return tuple(max(0, min(1, int(h[i:i + 2], 16) / 255 * k)) for i in (0, 2, 4))
# medidas tiradas da Zaira (3 cabeças de altura, queixo pequeno, pernas e botas grossas)
AGE = dict(a=dict(rx=0.134, ry=0.146, cy=0.811, sh=.638, hip=.345, kn=.190, an=.056, sw=.132, br=.040, lr=.064, l1=.142, l2=.122, mao=.037, pe=.094),
           v=dict(rx=0.134, ry=0.146, cy=0.808, sh=.634, hip=.340, kn=.188, an=.056, sw=.126, br=.038, lr=.060, l1=.140, l2=.120, mao=.037, pe=.092),
           t=dict(rx=0.147, ry=0.158, cy=0.794, sh=.608, hip=.325, kn=.182, an=.056, sw=.120, br=.038, lr=.060, l1=.134, l2=.114, mao=.037, pe=.094),
           k=dict(rx=0.164, ry=0.172, cy=0.777, sh=.575, hip=.300, kn=.170, an=.056, sw=.116, br=.040, lr=.062, l1=.124, l2=.106, mao=.040, pe=.098),
           b=dict(rx=0.19, ry=0.192, cy=0.75, sh=.528, hip=.262, kn=.152, an=.056, sw=.120, br=.045, lr=.066, l1=.110, l2=.094, mao=.044, pe=.102))
P = 'f1c8a2'; M1 = '8a5535'; M2 = 'c68a5c'; CL = 'f6d6b8'; RO = 'e9b48c'
# h: altura no jogo (Jin = 115). a: idade. g: largura do corpo. r: roupa (calca, tunica, vestido, manto). c1 blusa, c2 baixo, c3 detalhe, c4 calçado. m: manga (curta, longa, bufante, sino)
POVO = {
 'nico': dict(nome='Nico', en='a mischievous 8 year old boy, messy brown hair, green shirt with short sleeves, brown suspenders and short trousers, bare knees, a small bandage on the cheek', grupo='c', h=84, a='k', g=1., pele=P, cab=('curto', '6b4226'), r='calca', curta=1, c1='6f9a4e', c2='7a5a3a', c3='4a3020', c4='5a3b26', m='curta', x=['susp', 'curativo'], obj='estilingue'),
 'bia': dict(nome='Bia', en='a cheerful 7 year old girl, ginger hair in two braids with yellow bows, freckles, yellow dress with a white apron', grupo='c', h=80, a='k', g=.95, pele=CL, cab=('trancas', 'c8622e'), r='vestido', c1='e2b23e', c2='e2b23e', c3='f4efe2', c4='7a3b2a', m='bufante', x=['avental', 'sardas'], obj='boneca'),
 'teo': dict(nome='Téo', en='a chubby 4 year old little boy, curly blond hair, blue tunic, big curious eyes', grupo='c', h=66, a='b', g=1.12, pele=CL, cab=('cachos', 'e8c25a'), r='tunica', c1='5b86c4', c2='c9b48a', c3='f0d890', c4='6b4a2e', m='longa', x=[], obj='cavalinho'),
 'mila': dict(nome='Mila', en='a 9 year old beast girl of the wolf race, grey wolf ears and a fluffy grey tail, messy silver hair, red vest over a cream shirt, short trousers', grupo='c', h=88, a='k', g=1., pele=M2, cab=('chanel', '9aa0aa'), r='calca', curta=1, c1='efe3c8', c2='4d5a78', c3='a83c38', c4='4a3324', m='curta', orelha=('lobo', '9aa0aa'), rabo='9aa0aa', x=['colete'], obj='graveto'),
 'caio': dict(nome='Caio', en='an 11 year old newspaper boy, dark brown skin, short curly black hair, flat cap, brown vest, white shirt with rolled sleeves, long trousers, cloth bag across the chest', grupo='c', h=94, a='t', g=.95, pele=M1, cab=('crespo', '2a1d18'), r='calca', c1='f0ead8', c2='5a5648', c3='7a4e30', c4='3f2c20', m='curta', chapeu=('boina', '7a6a4e'), x=['colete', 'bolsa'], obj='jornal'),
 'livia': dict(nome='Lívia', en='an 8 year old noble girl, long straight black hair with a big pink bow, elegant rose dress with lace and golden trim', grupo='c', h=82, a='k', g=.95, pele=P, cab=('longo', '2c2430'), r='vestido', c1='d98aa0', c2='d98aa0', c3='f2d27a', c4='f4efe6', m='bufante', x=['laco', 'barrado'], obj='pirulito'),
 'rosa': dict(nome='Rosa', en='a friendly florist woman about 30, brown skin, wavy dark hair tied in a side bun with a red flower, green dress and a beige apron with pockets', grupo='a', h=112, a='a', g=1.02, pele=M2, cab=('coque', '3a2620'), r='vestido', c1='4f8a5a', c2='4f8a5a', c3='e8dcc0', c4='6b4226', m='curta', x=['avental', 'flor'], obj='cesta'),
 'damiao': dict(nome='Damião', en='a strong farmer about 40, tanned skin, short brown beard, straw hat, checked orange shirt with rolled sleeves, blue overalls, muddy boots', grupo='a', h=122, a='a', g=1.18, pele='d9a070', cab=('curto', '5a3a24'), r='calca', c1='c8743a', c2='4a648c', c3='35486a', c4='5a4028', m='curta', barba='5a3a24', chapeu=('palha', 'e2c070'), x=['macacao', 'botas'], obj='enxada'),
 'celeste': dict(nome='Celeste', en='a hard working washerwoman about 35, blond hair under a white headscarf, light blue blouse with rolled sleeves, brown long skirt, white apron', grupo='a', h=110, a='a', g=1.08, pele=CL, cab=('coque', 'd8a850'), r='vestido', c1='8fb8d4', c2='8a6448', c3='f4f0e6', c4='5a3b26', m='curta', chapeu=('lenco', 'f4f0e6'), x=['avental'], obj='roupa'),
 'tomas': dict(nome='Tomás', en='a slim young messenger about 20, red hair, freckles, dark green jacket with brass buttons, feather cap, leather bag across the chest, tall boots', grupo='a', h=117, a='a', g=.92, pele=CL, cab=('curto', 'b8502a'), r='tunica', c1='3f6b52', c2='c9b48a', c3='d9a83c', c4='5a3a24', m='longa', chapeu=('pena', '3f6b52'), x=['bolsa', 'botoes', 'botas', 'sardas'], obj='carta'),
 'marta': dict(nome='Dona Marta', en='a sweet grandmother about 75, white hair in a bun, small round glasses, purple shawl over a long grey dress, slightly bent back', grupo='a', h=98, a='v', g=1.08, pele=P, cab=('coque', 'e6e2dc'), r='vestido', c1='8d8a9c', c2='8d8a9c', c3='7a4b86', c4='4a3a34', m='longa', x=['xale', 'oculos'], obj='bengala'),
 'bento': dict(nome='Seu Bento', en='an old fisherman about 70, dark skin, white beard, blue knitted hat, yellow oilskin vest over a striped shirt, rolled trousers', grupo='a', h=112, a='v', g=1.1, pele=M1, cab=('careca', 'e8e4dc'), r='calca', c1='dfe6ea', c2='5a5f78', c3='d9a83c', c4='4a4038', m='longa', barba='ece8e0', chapeu=('gorro', '34588a'), x=['colete', 'listras', 'botas'], obj='vara'),
 'kael': dict(nome='Kael', en='a young bard about 25 of the wolf race, dark grey wolf ears and tail, long dark hair in a ponytail, burgundy tunic with golden trim, short cape', grupo='a', h=120, a='a', g=1., pele=RO, cab=('rabo', '3d3f4a'), r='tunica', c1='7d2f3e', c2='3a3540', c3='d9b04a', c4='3a2a22', m='sino', orelha=('lobo', '3d3f4a'), rabo='3d3f4a', x=['capa_curta', 'cinto', 'botas'], capa='46506e', obj='alaude'),
 'nina': dict(nome='Nina', en='a milkmaid about 22 of the rabbit race, long white rabbit ears, a small round tail, short cream hair, pink blouse, blue bodice, long white skirt', grupo='a', h=108, a='a', g=1., pele=CL, cab=('chanel', 'f0e2c4'), r='vestido', c1='e8a8ac', c2='f2ede0', c3='4f74a8', c4='7a4e30', m='bufante', orelha=('coelho', 'f6f0e6'), rabo='f6f0e6', x=['corpete'], obj='leite'),
 'valdemar': dict(nome='Barão Valdemar', en='a proud and elegant baron about 50, black hair with grey temples combed back, short pointed beard, long charcoal coat with golden embroidery and a thick brown fur collar, mustard yellow cape, black gloves, no crown', grupo='r', h=127, a='a', g=1.12, pele=RO, cab=('curto', '2e2a2e'), r='manto', c1='3a3d48', c2='3a3d48', c3='d8a83e', c4='1e1a1c', m='longa', luva='2a2628', barba='2e2a2e', bico=1, x=['capa', 'gola', 'faixa'], capa='b8842a', obj='bastao'),
 'otaviano': dict(nome='Duque Otaviano', en='a fat and vain duke about 50, curled grey moustache, rosy cheeks, wine red velvet coat with golden buttons, white ruffled collar, a hat with a big white feather', grupo='r', h=116, a='a', g=1.5, pele=P, cab=('curto', '8a8088'), r='tunica', c1='8a2c3c', c2='e8dcc4', c3='e0b848', c4='2e2430', m='longa', bigode='8a8088', chapeu=('pena', '8a2c3c'), x=['gola', 'botoes', 'cinto'], obj='taca'),
 'helena': dict(nome='Duquesa Helena', en='an elegant duchess about 45, silver blond hair in a tall bun with pearls, emerald green gown with a wide skirt and golden embroidery, long gloves', grupo='r', h=118, a='a', g=1.02, pele=CL, cab=('coque_alto', 'd8cba8'), r='vestido', larga=1, c1='1f6b58', c2='1f6b58', c3='e4bf5a', c4='e8dcc4', m='longa', luva='f4efe6', x=['barrado', 'colar', 'faixa'], obj='leque'),
 'aurora': dict(nome='Lady Aurora', en='a young noble lady about 20, long wavy golden hair, small silver tiara, sky blue gown with white sleeves and star embroidery', grupo='r', h=114, a='a', g=.92, pele=CL, cab=('longo', 'ecc860'), r='vestido', larga=1, c1='6aa2d8', c2='6aa2d8', c3='f4f2ea', c4='e8e4dc', m='sino', chapeu=('tiara', 'd4dce6'), x=['barrado', 'colar'], obj='livro'),
 'cassio': dict(nome='Lorde Cássio', en='a handsome young nobleman about 28, dark skin, short black curly hair, white coat with golden shoulder pads, blue half cape, tall black boots', grupo='r', h=125, a='a', g=1.02, pele=M1, cab=('crespo', '241a18'), r='tunica', c1='efeae0', c2='3c4660', c3='d9b04a', c4='26222a', m='longa', x=['capa', 'botoes', 'cinto', 'dragonas', 'botas'], capa='2f5aa0', obj='florete'),
 'silvano': dict(nome='Conselheiro Silvano', en='a thin and serious royal advisor about 65, bald on top with grey hair on the sides, long grey beard, dark blue long robe with silver runes on the edge, a silver chain', grupo='r', h=121, a='v', g=.94, pele=RO, cab=('careca', 'a8a6ac'), r='manto', c1='2f3c66', c2='2f3c66', c3='c4ccd8', c4='2a2430', m='sino', barba='a8a6ac', x=['barrado', 'colar', 'faixa'], obj='pergaminho')}
FEM = {'bia', 'mila', 'livia', 'rosa', 'celeste', 'marta', 'nina', 'helena', 'aurora'}
OLHO = dict(nico='a8642a', bia='4a9a4a', teo='4a8ad0', mila='d8a030', caio='8a5228', livia='8a5ab8', rosa='8a4a20', damiao='8a5a30', celeste='4a8ac0', tomas='5a9a48', marta='7a7a90', bento='6a4a30', kael='d8a030', nina='c86a80', otaviano='6a7a90', helena='3a9a78', aurora='4a90d8', cassio='a86a28', silvano='6a7a98')
JIN = set()                                   # moldes que já usam a cabeça do Jin
_t = {}
def tinge(d, m, cab, pele):
    ch = (d, m, cab, pele)
    if ch not in _t:
        import cv2, numpy as np
        i = cv2.imread('tools/reino_povo/cabecas_jin.png', -1)[m * 380:m * 380 + 380, d * 460:d * 460 + 460].astype(np.float32); b, g, r = i[..., 0], i[..., 1], i[..., 2]; yy = np.mgrid[:380, :460][0]
        sk = ((r > 185) & (g > 118) & (yy > (185 if d < 3 else 225))).astype(np.uint8); n, l, st, _ = cv2.connectedComponentsWithStats(sk); sk = (l == 1 + st[1:, 4].argmax()).astype(np.float32) if d < 4 else sk * 0.
        hr = ((r > b * 1.25) & (r > 40) & ((yy < 262) | (d > 2)) & (sk == 0)).astype(np.float32); sk = cv2.GaussianBlur(sk, (0, 0), 1.2)[..., None]; hr = cv2.GaussianBlur(hr, (0, 0), 1.2)[..., None] * (1 - sk)
        al = lambda h: np.array([int(h[k:k + 2], 16) for k in (4, 2, 0)], np.float32); Y = i[..., :3].mean(2, keepdims=True); base = i[..., :3]
        cor = base * (1 - sk - hr) + sk * np.clip(base * al(pele) / np.array([150, 193, 246], np.float32), 0, 255) + hr * (np.clip(Y / 92. * al(cab), 0, 255)); a = i[..., 3:] / 255.; o = np.dstack([cor * a, i[..., 3:]]).clip(0, 255).astype(np.uint8).copy()
        _t[ch] = cairo.ImageSurface.create_for_data(bytearray(o.tobytes()), cairo.FORMAT_ARGB32, 460, 380, 1840), o
    return _t[ch][0]
class D:                                             # pincel com o y para cima, em alturas do boneco
    def __init__(s, c, x, y, e): s.c = c; s.o = (x, y); s.e = e; s.im = c.get_matrix(); c.set_line_join(cairo.LINE_JOIN_ROUND); c.set_line_cap(cairo.LINE_CAP_ROUND); s.lw = 5.2 / max(1, (980 / e) ** .5)
    def X(s, p): return s.o[0] + p[0] * s.e, s.o[1] - p[1] * s.e
    def _f(s, cor, k=1., l=1.):
        s.c.set_source_rgb(*rgb(cor, k)); (s.c.fill_preserve if l else s.c.fill)()
        if l: s.c.set_source_rgb(.13, .08, .07); s.c.set_line_width(s.lw * l); s.c.stroke()
    def poli(s, Q, cor, k=1., l=1.): s.c.new_path(); [s.c.line_to(*s.X(q)) for q in Q]; s.c.close_path(); s._f(cor, k, l)
    def cam(s, Q, fecha=True):                       # curva suave (Catmull-Rom)
        n = len(Q); s.c.new_path(); s.c.move_to(*s.X(Q[0])); g = (lambda i: Q[i % n]) if fecha else (lambda i: Q[max(0, min(n - 1, i))])
        for i in range(n if fecha else n - 1): a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); s.c.curve_to(*s.X((b[0] + (c[0] - a[0]) / 6, b[1] + (c[1] - a[1]) / 6)), *s.X((c[0] - (d[0] - b[0]) / 6, c[1] - (d[1] - b[1]) / 6)), *s.X(c))
        if fecha: s.c.close_path()
    def curva(s, Q, cor, k=1., l=1.): s.cam(Q); s._f(cor, k, l)
    def linha(s, Q, cor=None, l=.7, k=1.): s.cam(Q, False); s.c.set_source_rgb(*(rgb(cor, k) if cor else (.13, .08, .07))); s.c.set_line_width(s.lw * l); s.c.stroke()
    def eli(s, x, y, a, b, cor, k=1., l=1., g=0.): s.c.save(); s.c.translate(*s.X((x, y))); s.c.rotate(-g); s.c.scale(max(a, .001) * s.e, max(b, .001) * s.e); s.c.new_path(); s.c.arc(0, 0, 1, 0, 6.2832); s.c.restore(); s._f(cor, k, l)
def mist(a, b, t): return a + (b - a) * t
class B:                                             # um boneco numa direção
    def __init__(s, q, d): s.q = q; s.A = AGE[q['a']]; s.d = d; s.a = d * math.pi / 4; s.s, s.k = math.sin(s.a), math.cos(s.a); s.sw = s.A['sw'] * q['g'] ** .62; s.prof()
    def prof(s):                                     # seções do tronco: v (1 ombro, 0 quadril, -1 tornozelo), meia largura, meia profundidade, barriga para a frente
        q, A = s.q, s.A; g = q['g']; w = s.sw; gordo = max(0, g - 1); cr = q['a'] in 'kbt'; ci = (.80 if q['r'] == 'vestido' and not cr else .90) + gordo * .75; hp = .86 + gordo * .6; bar = .010 + gordo * .10 + (.018 if q['a'] == 'b' else 0)
        L = [(1.10, .40, .44, 0), (1.0, .84, .62, 0), (.84, 1.0, .74, .004), (.60, .96 + gordo * .25, .78 + gordo * .4, .010 + bar * .4), (.30, ci, .72 + gordo * .7, bar), (.0, hp, .74 + gordo * .5, bar * .6)]
        L += dict(calca=[(-.20, hp * 1.04, .76 + gordo * .4, 0)], tunica=[(-.30, hp * 1.16, .90 + gordo * .4, 0), (-.56, hp * 1.26, 1.0 + gordo * .4, 0)], vestido=[(-.30, 1.30, 1.15, 0), (-.62, 1.62, 1.45, 0), (-.93, 1.86, 1.68, 0)] if not q.get('larga') else [(-.22, 1.55, 1.38, 0), (-.55, 2.0, 1.8, 0), (-.95, 2.28, 2.05, 0)], manto=[(-.40, 1.10, 1.0, 0), (-.95, 1.34, 1.2, 0)])[q['r']]; s.L = [(v, a * w, b * w, f) for v, a, b, f in L]; s.hem = L[-1][0]
    def y(s, v): A = s.A; return A['hip'] + v * (A['sh'] - A['hip']) if v >= 0 else A['hip'] + v * (A['hip'] - A['an'])
    def sec(s, v):
        L = s.L
        for (v0, a0, b0, f0), (v1, a1, b1, f1) in zip(L, L[1:]):
            if v1 <= v <= v0: t = (v0 - v) / (v0 - v1); return mist(a0, a1, t), mist(b0, b1, t), mist(f0, f1, t)
        return L[0][1:] if v > L[0][0] else L[-1][1:]
    def su(s, t, v, inf=1.):                          # ponto da superfície do tronco no ângulo t (0 = frente)
        w, d, f = s.sec(v); w *= inf; d *= inf; x = w * math.sin(t); z = d * math.cos(t) + f; return x * s.k + z * s.s, s.y(v) - .16 * (z * s.k - x * s.s), z * s.k - x * s.s
    def vis(s, t): return math.cos(t + s.a)
    def faixa(s, D_, v0, v1, cor, t0=-math.pi, t1=math.pi, inf=1.01, k=1., l=1., n=40):  # pedaço da superfície entre v0 e v1, só o lado que se vê
        T = [t0 + (t1 - t0) * i / n for i in range(n + 1)]; g = [];
        for t in T:
            if s.vis(t) >= -.02: g.append(t)
            elif g: 
                s._fx(D_, g, v0, v1, cor, inf, k, l); g = []
        if g: s._fx(D_, g, v0, v1, cor, inf, k, l)
    def _fx(s, D_, g, v0, v1, cor, inf, k, l):
        if len(g) < 2: return
        g = sorted(g, key=lambda t: math.sin(t + s.a)); f0 = v0 if callable(v0) else lambda t: v0; f1 = v1 if callable(v1) else lambda t: v1; D_.poli([s.su(t, f0(t), inf)[:2] for t in g] + [s.su(t, f1(t), inf)[:2] for t in g[::-1]], cor, k, l)
    # ---- cabeça
    def hp(s, t, u, r=1.): A = s.A; c = math.sqrt(max(0, 1 - u * u)); return A['rx'] * r * c * math.sin(t + s.a), A['cy'] + A['ry'] * u * r - .10 * A['rx'] * c * math.cos(t + s.a) * 0, math.cos(t + s.a)
    def cabeca_jin(s, D_, modo=''):                   # cabeça de verdade do Jin (reino_povo_cabecas.py), na cor do cidadão: ângulo, rosto e volume do cabelo certos
        q, A = s.q, s.A; pe = A['cy'] - A['ry']; alt = dict(k=.385, b=.42, t=.365, a=.345, v=.345)[q['a']]; e_ = alt / 315; ax = (232, 212, 205, 228, 240)[s.d]
        D_.poli([(-.036, A['sh'] - .015), (.036, A['sh'] - .015), (.034, pe + .04), (-.034, pe + .04)], q['pele'], .90); est, cc = q['cab']; c = D_.c
        if est == 'coque' and s.d < 3: x = -s.s * .125; D_.eli(x, pe + alt * (.80 if s.d else .98), .066, .060, cc, .9)
        sf = tinge(s.d, {'': 0, 'pisca': 1, 'fala': 2}[modo], cc, q['pele']); c.save(); X, Y = D_.X((0, pe)); c.translate(X, Y); k = e_ * D_.e; c.scale(k, k); c.set_source_surface(sf, -ax, -342); c.get_source().set_filter(cairo.FILTER_BEST if hasattr(cairo, 'FILTER_BEST') else cairo.Filter.BEST); c.paint(); c.restore()
        if est == 'coque' and s.d >= 3: D_.eli(-s.s * .10, pe + alt * .74, .070, .064, cc, 1.15)
        if 'curativo' in q['x'] and s.d < 2: x, y = ((.052, .042), (.088, .034))[s.d]; y += pe + .012; D_.poli([(x - .020, y - .006), (x + .018, y + .008), (x + .020, y - .004), (x - .018, y - .018)], 'f2dcb8', 1, .6)
        if 'flor' in q['x'] and s.d in (0, 1, 2): x, y = ((-.135, .19), (-.075, .19), (.0, .20))[s.d]; [D_.eli(x + .020 * math.cos(g), pe + y + .020 * math.sin(g), .015, .015, 'd84040', l=.6) for g in (0, 1.26, 2.51, 3.77, 5.03)]; D_.eli(x, pe + y, .010, .010, 'f4d050', l=.5)
    def cabeca(s, D_, modo=''):
        if s.q['id'] in JIN: return s.cabeca_jin(D_, modo)
        q, A = s.q, s.A; rx, ry, cy = A['rx'], A['ry'], A['cy']; est, cc = q['cab']; fr = s.k; pele = q['pele']; costas = s.d >= 3; ch = q.get('chapeu', ('', ''))
        ear = lambda sg: (math.pi / 2 * sg)
        D_.poli([(-.036, A['sh'] - .015), (.036, A['sh'] - .015), (.034, cy - ry * .8), (-.034, cy - ry * .8)], pele, .86)                                                             # pescoço
        def solto(comp, larg, t0=.62, dentro=0):      # cabelo comprido caindo atrás
            Q = []
            for i in range(21): t = math.pi - (math.pi - t0) + (2 * math.pi - 2 * t0) * i / 20; Q.append((t, math.sin(t + s.a) * rx * larg * 1.08 + 0, math.cos(t + s.a)))
            xs = [x for _, x, _ in Q]; a, b = min(xs), max(xs); yb = cy - ry - comp; D_.curva([(a * .96, cy + ry * .3), (a * 1.05, cy - ry * .5), (a * 1.0, yb + .03), (a * .5 + b * .5 - (b - a) * .22, yb - .006), ((a + b) / 2, yb + .012), (a * .5 + b * .5 + (b - a) * .22, yb - .006), (b * 1.0, yb + .03), (b * 1.05, cy - ry * .5), (b * .96, cy + ry * .3), ((a + b) / 2, cy + ry * .7)], cc, .80)
        if est == 'longo' and not costas: solto(.075, 1.08)
        if est == 'chanel' and not costas: solto(-.05, 1.10)
        pr = [e for e in (-1, 1) if s.vis(ear(e)) <= .02]
        def tranca(e):
            x, y0, z = s.hp(ear(e) + .25 * e, -.45, 1.04); [D_.eli(x + e * s.k * .012 * i, y0 - .030 * i, .026 - .002 * i, .022, cc, .95) for i in range(5)]; xx = x + e * s.k * .056; D_.eli(xx - .014, y0 - .148, .016, .010, 'f0c848', g=.4); D_.eli(xx + .014, y0 - .148, .016, .010, 'f0c848', g=-.4)
        def coque(alto=0):
            t, u, r_ = (math.pi, .62, .062) if not alto else (math.pi, 1.10, .066); x = math.sin(t + s.a) * rx * (.80 if not alto else .10); return x, cy + ry * u, r_
        if est == 'trancas': [tranca(e) for e in pr]
        if est.startswith('coque') and not costas: x, y, r_ = coque(est.endswith('alto')); D_.eli(x, y, r_, r_ * .9, cc, .9)
        def rabo_c():
            x0 = -s.s * rx * .92; D_.curva([(x0 - .02, cy + ry * .55), (x0 - .055 * s.s - .02, cy + ry * .2), (x0 - .075 * s.s - .028, cy - ry * .7), (x0 - .05 * s.s, cy - ry * 1.5), (x0 - .02 * s.s + .030, cy - ry * .8), (x0 + .034, cy + ry * .2), (x0 + .02, cy + ry * .55)], cc, .9)
        if est == 'rabo' and 0 < s.d < 3: rabo_c()
        ore = lambda e, k=1.: (lambda p: D_.eli(p[0], p[1], .022 + .012 * max(0, p[2]), .034, pele, k))(s.hp(ear(e), -.30, 1.0))
        def orelha_bicho(e, atras):
            tp, co = q['orelha']; x, y, z = s.hp(ear(e) * .52, .80, 1.0)
            if (z < 0) != atras: return
            lx = max(.35, abs(math.cos(s.a))) if s.d != 2 else .8; o = e * s.k
            if tp == 'lobo': D_.curva([(x - .042 * lx, y - .02), (x + o * .020 - .016, y + .070), (x + o * .030, y + .112), (x + o * .020 + .020, y + .068), (x + .042 * lx, y - .02)], co); z > 0 and not costas and D_.curva([(x - .022 * lx, y), (x + o * .026, y + .082), (x + .024 * lx, y)], 'd8a0a0', 1, .5)
            else: D_.curva([(x - .026 * lx - .006, y - .02), (x - .036 * lx + o * .020, y + .08), (x + o * .045, y + .165), (x + .036 * lx + o * .035, y + .08), (x + .026 * lx + .006, y - .02)], co); z > 0 and not costas and D_.curva([(x - .010 * lx, y + .02), (x - .014 * lx + o * .024, y + .08), (x + o * .040, y + .130), (x + .016 * lx + o * .030, y + .08), (x + .012 * lx, y + .02)], 'eab6b4', 1, .5)
        if 'orelha' in q: [orelha_bicho(e, True) for e in (-1, 1)]
        else: [ore(e, .9) for e in pr]
        # crânio com queixo e um nada de bochecha
        qx = s.s * rx * .22; J_ = [(.985, -.12), (.925, -.40), (.75, -.66), (.48, -.86), (.19, -.98)]      # maxilar cheio e redondo, medido na Dália e na Brena
        D_.curva([(0, cy + ry), (-rx * .74, cy + ry * .72), (-rx, cy + ry * .20)] + [(-rx * a + qx * min(1, -b * 1.1), cy + ry * b) for a, b in J_] + [(rx * a + qx * min(1, -b * 1.1) * (1 if a < .7 else .3), cy + ry * b) for a, b in J_[::-1]] + [(rx, cy + ry * .20), (rx * .74, cy + ry * .72)], pele)
        if not costas:
            cr = q['a'] in 'kbt'; fem = q['id'] in FEM; ey = -.24; te = .50 if s.d < 2 else .78; af = .60 if s.d == 1 else s.a; olho = q.get('olho') or OLHO.get(q['id'], '7a4a24')
            fp = lambda t, u: (rx * math.sqrt(max(0, 1 - u * u * .45)) * math.sin(t + af), cy + ry * u, math.cos(t + af))
            for e in (-1, 1) if s.d < 2 else (-1,):
                x, y, z = fp(te * e, ey); sq = min(1, z * 1.18); w = rx * (.235 if cr else .215 if fem else .185) * sq; h = ry * (.225 if cr else .19 if fem else .15); out = e if s.d < 2 else -1
                if modo == 'pisca':
                    D_.curva([(x - w * 1.1, y + h * .10), (x, y - h * .42), (x + w * 1.1, y + h * .10), (x, y - h * .20)], '20140f', 1, .5); (fem or cr) and [D_.linha([(x + out * w * (.75 + .3 * i), y - h * (.10 - .12 * i)), (x + out * w * (1.0 + .3 * i), y - h * (.34 - .14 * i))], l=.9) for i in (0, 1)]
                else:
                    D_.curva([(x - w, y + h * .10), (x - w * .55, y + h * .80), (x + w * .1, y + h * .95), (x + w * .75, y + h * .72), (x + w, y + h * .05), (x + w * .62, y - h * .86), (x, y - h * 1.02), (x - w * .62, y - h * .86)], 'fdfbf6', l=.35); ix = x + s.s * w * .22
                    D_.eli(ix, y - h * .04, w * .70, h * .94, olho, .62, .45); D_.eli(ix, y - h * .34, w * .54, h * .56, olho, 1.25, 0); D_.eli(ix, y + h * .02, w * .32, h * .44, '140c0c', l=0); D_.eli(ix - w * .26, y + h * .44, w * .22, h * .22, 'ffffff', l=0); D_.eli(ix + w * .24, y - h * .52, w * .12, h * .11, 'ffffff', l=0)
                    D_.curva([(x - w * 1.10, y + h * .20), (x - w * .6, y + h * .98), (x + w * .1, y + h * 1.18), (x + w * .8, y + h * .95), (x + w * 1.10, y + h * .20), (x + w * .72, y + h * .66), (x, y + h * .84), (x - w * .66, y + h * .66)], '20140f', 1, .4)
                    if fem or cr: D_.linha([(x + out * w * .85, y + h * .72), (x + out * w * 1.12, y + h * .60), (x + out * w * 1.38, y + h * .66)], l=1.5)
                    D_.linha([(x - w * .5, y - h * 1.03), (x + w * .5, y - h * 1.03)], l=.55)
                sb = {'valdemar': -.020, 'silvano': -.012, 'nico': -.012, 'otaviano': .010}.get(q['id'], .004); g_ = .62 if fem or cr else 1.; yb_ = y + h * 1.18 + ry * .115; dx = out * w
                D_.curva([(x - dx * 1.0, yb_ + sb - g_ * .006), (x + dx * .1, yb_ + .010), (x + dx * 1.15, yb_ - .004), (x + dx * .1, yb_ + .010 - g_ * .013)], cc, .62, .5)
                if z > .30 and not (s.d == 1 and e == 1): D_.eli(*fp((te + .16) * e, -.52)[:2], rx * .17 * z, ry * .070, 'ee9a86' if pele not in (M1,) else 'a8583c', 1, 0)
                if 'sardas' in q['x'] and z > .3: [D_.eli(*fp((te - .02 + dx_) * e, -.50 + dy)[:2], .0040, .0034, 'b06a40', 1, 0) for dx_, dy in ((0, 0), (.12, .03), (.2, -.03))]
            nx, ny, _ = fp(0, -.50); (D_.linha([(nx + s.s * .008, ny + .004), (nx + s.s * .010 + .002, ny - .004)], l=.9) if fem or cr or s.d == 2 else D_.linha([(nx - .006, ny + .012), (nx + .006 + s.s * .008, ny - .006), (nx - .004, ny - .010)], l=.9)) if s.d < 2 else D_.curva([(rx * .90, cy - ry * .22), (rx * 1.055, cy - ry * .47), (rx * .90, cy - ry * .56), (rx * .80, cy - ry * .4)], pele, 1, 0) or D_.linha([(rx * .985, cy - ry * .20), (rx * 1.055, cy - ry * .47), (rx * .93, cy - ry * .56)], l=1.)
            mx, my, _ = fp(0, -.715); mw = rx * .19 * (1 if s.d == 0 else .85 if s.d == 1 else .55); mx = mx if s.d < 2 else rx * .72
            if q.get('barba'):
                bc = q['barba']; bi = .11 if q.get('bico') else (.085 if q['id'] == 'silvano' else .028); T = [-1.35 + 2.7 * i / 14 for i in range(15)]; T = [t for t in T if s.vis(t) > -.05]; up = [s.hp(t, -.36 - .27 * math.cos(t * 1.15) ** 2, 1.02)[:2] for t in T]; bx = s.s * rx * .45
                D_.curva(up + [s.hp(T[-1], -.62, 1.03)[:2], (bx + rx * .42, cy - ry * 1.02), (bx + .012, cy - ry - bi), (bx - rx * .42 * max(.5, fr), cy - ry * 1.02), s.hp(T[0], -.62, 1.03)[:2]], bc); my -= .004
            if modo == 'fala': D_.eli(mx, my, mw * .72, ry * .085, '5a1e20', l=.8); D_.eli(mx, my - ry * .035, mw * .40, ry * .030, 'd06a68', l=0)
            else: D_.linha([(mx - mw, my + .003), (mx, my - .008), (mx + mw, my + .004)], l=1.)
            if q.get('barba') or q.get('bigode'):
                bc = q.get('barba') or q['bigode']; bw = rx * (.36 if q.get('barba') else .52) * max(.55, fr); by = my + ry * .15; up = .020 if q.get('bigode') else -.012
                D_.curva([(mx, by + .012), (mx - bw * .5, by + .010), (mx - bw, by + up), (mx - bw * .55, by - .014), (mx, by - .006), (mx + bw * .55, by - .014), (mx + bw, by + up), (mx + bw * .5, by + .010)], bc, 1.06, .8)
            if 'oculos' in q['x']:
                L_ = [fp(te * e, ey) for e in (-1, 1)]; [(D_.c.new_path(), D_.c.save(), D_.c.translate(*D_.X((x, y))), D_.c.scale(rx * .34 * max(.4, min(1, z * 1.15)), rx * .34), D_.c.arc(0, 0, D_.e, 0, 6.2832), D_.c.restore(), D_.c.set_source_rgb(*rgb('b88a3a')), D_.c.set_line_width(D_.lw * 1.2), D_.c.stroke()) for x, y, z in L_ if z > .1]
            if 'curativo' in q['x'] and s.vis(.62) > .2: x, y, z = fp(.78, -.56) if s.d < 2 else s.hp(.62, -.5, .98); D_.poli([(x - .022 * z, y - .006), (x + .020 * z, y + .008), (x + .022 * z, y - .004), (x - .020 * z, y - .018)], 'f2dcb8', 1, .6)
        # cabelo: calota do lado que se vê, com a linha da testa
        def linha_c(t):
            f = abs((t + math.pi) % (2 * math.pi) - math.pi)                      # 0 frente, pi nuca
            if est == 'careca': return .30 if f < 1.25 else mist(.10, -.62, min(1, (f - 1.25) / .8))
            franja = dict(curto=.34, cachos=.30, crespo=.46, chanel=.34, longo=.40, trancas=.36, coque=.46, coque_alto=.56, rabo=.38)[est]; lado = dict(curto=-.22, cachos=-.28, crespo=-.10, chanel=-.86, longo=-.80, trancas=-.18, coque=-.10, coque_alto=.05, rabo=-.40)[est]; nuca = dict(curto=-.66, cachos=-.66, crespo=-.55, chanel=-.94, longo=-.95, trancas=-.70, coque=-.55, coque_alto=-.45, rabo=-.50)[est]
            m_ = (t * 1.30 + .30 + .16 * math.sin(t * 2.6 + 1)) % 1; m_ = 1 - (m_ / .68 if m_ < .68 else (1 - m_) / .32); am = dict(curto=.30, chanel=.30, rabo=.30, longo=.22, trancas=.24, cachos=.18, coque=.14, coque_alto=.06, crespo=.0)[est]      # cada mecha desce em ponta
            pt = am * (1 - m_)
            if f < .80: return franja - pt * 1.0
            if f < 1.35: return mist(franja - .06, lado, ((f - .80) / .55) ** .8) - pt * .35
            return mist(lado, nuca, min(1, (f - 1.35) / .8)) - pt * .28
        rv = dict(cachos=1.19, crespo=1.17, curto=1.13, chanel=1.16, longo=1.15, trancas=1.11, rabo=1.12).get(est, 1.09)
        if not (est == 'careca' and False):
            T = [-s.a - math.pi / 2 + math.pi * i / 160 for i in range(161)]
            if est == 'careca': T = [t for t in T if abs((t + math.pi) % (2 * math.pi) - math.pi) > 1.15]
            if len(T) > 2:
                borda = [s.hp(t, max(-.97, min(.97, linha_c(t))), 1.045 + .07 * (est not in ('coque', 'coque_alto', 'crespo', 'careca')) * abs(math.sin(t + s.a)))[:2] for t in T]
                if est == 'careca':
                    G = [[]]                              # os dois lados separados: a testa fica lisa
                    for t, b_ in zip(T, borda):
                        if G[-1] and t - G[-1][-1][0] > .2: G.append([])
                        G[-1].append((t, b_))
                    for g in G:
                        if len(g) > 1: D_.poli([b_ for _, b_ in g] + [(s.hp(t, .22, 1.08)[0], cy + ry * (.22 + .04 * math.sin(t * 7))) for t, _ in g][::-1], cc)
                else:
                    a0, a1 = borda[0], borda[-1]; N = 60; u0 = max(-.97, min(.97, linha_c(T[0]))); u1 = max(-.97, min(.97, linha_c(T[-1]))); an0, an1 = math.asin(u0), math.asin(u1); arco = []
                    for i in range(N + 1):
                        g = math.pi - an0 + (an1 - math.pi + an0) * i / N; on = 1 + (.045 * abs(math.sin(i * .42)) if est in ('cachos', 'crespo') else .075 * ((i * .155) % 1) * (4 < i < 56) if est == 'curto' or q['id'] == 'mila' else 0); arco.append((rx * rv * on * math.cos(g), cy + ry * min(rv, 1.09) * on * math.sin(g)))
                    D_.poli(borda[::-1] + arco, cc)
                    [D_.linha([(math.sin(g) * rx * .30, cy + ry * .98), (math.sin(g) * rx * .72, cy + ry * .74), (math.sin(g) * rx * .92, cy + ry * .46)], cc, .8, .70) for g in ((-.55, .35) if est not in ('crespo', 'cachos') else ())]
        if costas:
            if est == 'longo': solto(.075, 1.06); [D_.linha([(x, cy + ry * .3), (x * 1.05, cy - ry * .6), (x * 1.0, cy - ry - .03)], cc, .8, .62) for x in (-.05, 0, .05)]
            if est == 'rabo': rabo_c()
            if est.startswith('coque'): x, y, r_ = coque(est.endswith('alto')); D_.eli(x, y, r_, r_ * .92, cc, 1.05); D_.linha([(x - r_ * .5, y), (x, y + r_ * .4), (x + r_ * .5, y)], cc, .8, .7)
        elif est.startswith('coque') and est.endswith('alto'): [D_.eli(x, cy + ry * 1.02, .009, .009, 'fbf7ee', l=.5) for x in (-.045, -.022, 0, .022, .045)]
        [ore(e) for e in (-1, 1) if 'orelha' not in q and s.vis(ear(e)) > .02 and est not in ('longo', 'chanel')]
        if est == 'trancas': [tranca(e) for e in (-1, 1) if e not in pr]
        if 'orelha' in q: [orelha_bicho(e, False) for e in (-1, 1)]
        if 'laco' in q['x']: x, y, z = s.hp(math.pi * .92, .62, 1.05); x = x if s.d else .10; y = y if s.d else cy + ry * .92; w = .05 if s.d != 2 else .034; D_.curva([(x, y), (x - w, y + .036), (x - w * 1.3, y), (x - w, y - .032)], 'e87a9a'); D_.curva([(x, y), (x + w, y + .036), (x + w * 1.3, y), (x + w, y - .032)], 'e87a9a'); D_.eli(x, y, .013, .015, 'd05a80')
        if 'flor' in q['x'] and s.vis(-1.35) > -.3: x, y, z = s.hp(-1.25, .38, 1.10); [D_.eli(x + .020 * math.cos(g), y + .020 * math.sin(g), .015, .015, 'd84040', l=.6) for g in (0, 1.26, 2.51, 3.77, 5.03)]; D_.eli(x, y, .010, .010, 'f4d050', l=.5)
        tp, co = ch; yt = cy + ry * .52
        if tp == 'palha': D_.eli(0, yt, rx * 1.60, rx * .44, co); D_.curva([(-rx * .98, yt + .012), (-rx * .84, cy + ry * 1.20), (0, cy + ry * 1.36), (rx * .84, cy + ry * 1.20), (rx * .98, yt + .012), (0, yt - .022)], co, 1.05); D_.linha([(-rx * .97, yt + .030), (0, yt - .002), (rx * .97, yt + .030)], '8a4030', 3.2)
        if tp == 'boina': f = s.s * rx * .18; D_.curva([(-rx * 1.12 + f * .4, yt + .010), (-rx * 1.10, cy + ry * 1.02), (f * .3, cy + ry * 1.24), (rx * 1.10, cy + ry * 1.02), (rx * 1.12 + f * .4, yt + .010), (f, yt - .010)], co); not costas and D_.curva([(f * 2 - rx * .72 * max(.5, fr), yt + .008), (f * 3.4, yt - .032 * max(.4, fr) - .006), (f * 2 + rx * .72, yt + .006), (f * 2, yt + .018)], co, .75); D_.eli(0, cy + ry * 1.23, .012, .008, co, .8)
        if tp == 'gorro': D_.curva([(-rx * 1.10, yt), (-rx * 1.02, cy + ry * .98), (0, cy + ry * 1.30), (rx * 1.02, cy + ry * .98), (rx * 1.10, yt), (0, yt - .014)], co); D_.curva([(-rx * 1.13, yt + .030), (-rx * 1.13, yt - .014), (0, yt - .030), (rx * 1.13, yt - .014), (rx * 1.13, yt + .030), (0, yt + .016)], co, 1.25)
        if tp == 'lenco': D_.curva([(-rx * 1.09, yt - .010), (-rx * .98, cy + ry * .92), (0, cy + ry * 1.16), (rx * .98, cy + ry * .92), (rx * 1.09, yt - .010), (0, yt + (.03 if not costas else -.10))], co); costas and D_.curva([(-.014, cy - ry * .10), (-.05, cy - ry * .48), (0, cy - ry * .30), (.05, cy - ry * .48), (.014, cy - ry * .10)], co, .92)
        if tp == 'pena': f = s.s * rx * .2; D_.curva([(-rx * 1.34 + f, yt + .010), (-rx * .9, yt - .024), (f, yt - .034), (rx * .9, yt - .024), (rx * 1.34 + f * 1.6, yt + .010), (0, yt + .034)], co, .85); D_.curva([(-rx * .98, yt + .008), (-rx * .92, cy + ry * 1.10), (0, cy + ry * 1.26), (rx * .92, cy + ry * 1.10), (rx * .98, yt + .008), (0, yt - .012)], co); x, y = s.hp(-1.4, .72, 1.02)[:2]; sg = -1 if s.d < 2 else 1; sg = -1 if s.d == 2 else sg; D_.curva([(x, y), (x + sg * .050, y + .052), (x + sg * .118, y + .060), (x + sg * .092, y + .022), (x + sg * .030, y - .012)], 'f4efe2' if q['id'] == 'otaviano' else 'd8503a')
        if tp == 'coroa': yb, yc = cy + ry * .60, cy + ry * .92; W = rx * 1.03; n = 5; Q = [(-W, yb + .012), (-W * 1.06, yc + .050)]; [Q.extend([(W * (-1.06 + 2.12 * (i + .5) / (n - 1)), yc + .004), (W * (-1.06 + 2.12 * (i + 1) / (n - 1)), yc + .050 + (.018 if i in (1,) else 0))]) for i in range(n - 1)]; Q += [(W, yb + .012), (0, yb - .014)]; D_.poli(Q, co); D_.linha([(-W, yb + .034), (0, yb + .012), (W, yb + .034)], '2c2436', 3); [D_.eli(x * rx, yb + .036 - .016 * (1 - x * x), .013, .016, '8a4fd0', l=.7) for x in (-.62, 0, .62)]
        if tp == 'tiara' and not costas: yb = cy + ry * .56; f = s.s * rx * .5; w = rx * (.84 if s.d < 2 else .5); D_.poli([(f - w, yb + .004), (f - w * .5, yb + .022), (f - w * .25, yb + .022), (f, yb + .066), (f + w * .25, yb + .022), (f + w * .5, yb + .022), (f + w, yb + .004), (f, yb - .004)], co); D_.eli(f, yb + .026, .009, .012, '6aa2d8', l=.6)
    # ---- tronco
    def tronco(s, D_):
        q, A = s.q, s.A; r = q['r']; X = q['x']; costas = s.d >= 3; c1, c2, c3 = q['c1'], q['c2'], q['c3']; w = s.sw
        def capa(lon):
            hem = -.90 if lon else -.10; T = [1.35 + (2 * math.pi - 2.7) * i / 24 for i in range(25)]; Q = []
            def pt(t, v, inf): x, y, z = s.su(t, max(v, s.hem), inf); return x, s.y(v) - .16 * z
            if costas: G = [t for t in T if s.vis(t) >= -.12]
            else: G = T
            G = sorted(G, key=lambda t: math.sin(t + s.a)); a, b = G[0], G[-1]; lx = [pt(a, v, i)[0] for v, i in ((.98, 1.02), (.4, 1.12), (hem, 1.30))]; rx_ = [pt(b, v, i)[0] for v, i in ((.98, 1.02), (.4, 1.12), (hem, 1.30))]
            D_.curva([(lx[0], s.y(.99)), (lx[1] - .008, s.y(.4)), (lx[2] - .022, s.y(hem) + .01), ((lx[2] + rx_[2]) / 2, s.y(hem) - .016), (rx_[2] + .022, s.y(hem) + .01), (rx_[1] + .008, s.y(.4)), (rx_[0], s.y(.99)), ((lx[0] + rx_[0]) / 2, s.y(1.07))], q['capa'], 1. if costas else .80); costas and [D_.linha([(mist(lx[0], rx_[0], u), s.y(.8)), (mist(lx[2], rx_[2], u), s.y(hem) + .02)], q['capa'], .9, .68) for u in (.25, .5, .75)]
        def rabo():
            co = q['rabo']; x, y, z = s.su(math.pi, -.02, 1.0); lo = q['orelha'][0] == 'lobo'
            if not lo: D_.eli(x - s.s * .012, y, .036, .034, co)
            else: dx = -s.s if abs(s.s) > .1 else -.45; D_.curva([(x + .012, y + .024), (x + dx * .07, y + .010), (x + dx * .145, y + .070), (x + dx * .175, y + .150), (x + dx * .110, y + .115), (x + dx * .060, y - .040), (x + .006, y - .026)], co); D_.curva([(x + dx * .150, y + .092), (x + dx * .175, y + .150), (x + dx * .122, y + .122)], co, 1.3, .6)
        if q.get('capa') and not costas: capa('capa' in X)
        if 'rabo' in q and not costas: rabo()
        if r in ('calca', 'tunica'):                   # quadril da calça por baixo da blusa
            hp = s.sec(0); W = math.hypot(hp[0] * s.k, hp[1] * s.s) * 1.0; D_.curva([(-W, s.y(.12)), (-W * 1.02, s.y(-.12)), (-W * .92, s.y(-.30)), (-W * .25, s.y(-.34)), (0, s.y(-.24)), (W * .25, s.y(-.34)), (W * .92, s.y(-.30)), (W * 1.02, s.y(-.12)), (W, s.y(.12))], c2)
        def corpo(v0, v1, cor, k=1., inf=1., l=1.):
            V = [v0 + (v1 - v0) * i / 14 for i in range(15)]; e = []; d = []
            for v in V: a, b, f = s.sec(v); W = math.hypot(a * s.k, b * s.s) * inf; e.append((f * s.s - W, s.y(v))); d.append((f * s.s + W, s.y(v)))
            a, b, f = s.sec(v1); W = math.hypot(a * s.k, b * s.s) * inf; bar = [(f * s.s + W * math.cos(g), s.y(v1) - .16 * math.hypot(b * s.k, a * s.s) * math.sin(g)) for g in [math.pi * i / 16 for i in range(1, 16)]]; D_.poli(e[::-1] + d + bar, cor, k, l) if False else D_.poli(d + bar + e[::-1], cor, k, l)
        hem = s.hem; cint = .22 if r != 'manto' else .20
        corpo(1.10, max(hem, -.04) if r == 'calca' else hem, c1)
        if r == 'vestido':
            corpo(.20, hem, c2); n = 7; [D_.linha([s.su(t, .10, 1.)[:2], s.su(t, (hem) * .5, 1.)[:2], s.su(t, hem + .06, 1.)[:2]], c2, .9, .72) for t in [2 * math.pi * i / n + .3 for i in range(n)] if s.vis(t) > .25]
        if r == 'manto': [D_.linha([s.su(t, .1, 1.)[:2], s.su(t, -.4, 1.)[:2], s.su(t, hem + .05, 1.)[:2]], c1, .9, .7) for t in (-1.1, 1.1, 2.2, 3.14, 4.1) if s.vis(t) > .2]
        if 'listras' in X: [s.faixa(D_, v + .035, v - .035, '34588a', l=0) for v in (.88, .68, .48, .28, .08)]
        if 'macacao' in X: s.faixa(D_, .22, -.14, c2); s.faixa(D_, .72, .20, c2, -.80, .80); [s.faixa(D_, 1.04, .66, c2, t - .13, t + .13, 1.03) for t in (-.62, .62, math.pi - .5, math.pi + .5)]; s.faixa(D_, .56, .34, c2, -.34, .34, 1.02, .88, .7); costas and s.faixa(D_, .72, .20, c2, math.pi - .6, math.pi + .6)
        if 'susp' in X: [s.faixa(D_, 1.05, .08, c3, t - .10, t + .10, 1.02) for t in (-.62, .62, math.pi - .4, math.pi + .4)]
        if 'colete' in X: s.faixa(D_, lambda t: 1.03, -.06, c3, .34, 2 * math.pi - .34, 1.04); not costas and [D_.eli(*s.su(.44, v, 1.05)[:2], .008, .008, 'e0c070', l=.5) for v in (.62, .42, .22) if s.vis(.44) > .1]
        if 'corpete' in X: s.faixa(D_, lambda t: .66 + .06 * math.cos(2 * t), .04, c3, inf=1.03); [D_.linha([s.su(-.16, v, 1.05)[:2], s.su(.16, v - .08, 1.05)[:2]], 'f4efe2', .9) for v in (.56, .42, .28) if s.vis(0) > .3]
        if 'avental' in X: s.faixa(D_, .16, lambda t: hem * .80, c3, -.95, .95, 1.02); s.faixa(D_, .74, .14, c3, -.55, .55, 1.02); s.faixa(D_, .24, .13, c3, inf=1.03, k=.92); costas and [D_.curva([(x0, y0), (x0 + e * .040, y0 + .022), (x0 + e * .046, y0 - .020)], c3, .95) for x0, y0, z in (s.su(math.pi, .18, 1.05),) for e in (-1, 1)]
        if 'faixa' in X: s.faixa(D_, 1.0, lambda t: hem + .02, c3 if r == 'manto' else c1, -.16, .16, 1.02, 1. if r == 'manto' else .82)
        if 'cinto' in X or r in ('manto', 'vestido', 'tunica') and 'avental' not in X and 'corpete' not in X or 'colete' in X and r == 'calca': cc = '4a3020' if r != 'vestido' else c3; s.faixa(D_, cint, cint - .13, cc, inf=1.05); s.vis(0) > .15 and s.faixa(D_, cint + .02, cint - .15, 'e0b848', -.16, .16, 1.07)
        if 'barrado' in X: s.faixa(D_, hem + .085, hem + .035, c3, inf=1.01, l=.7)
        if 'botoes' in X: s.vis(0) > .05 and ([D_.linha([s.su(0, 1.0, 1.01)[:2], s.su(0, .3, 1.01)[:2], s.su(0, hem, 1.01)[:2]], None, .8)], [D_.eli(*s.su(e * .20, v, 1.03)[:2], .0095, .0095, c3, l=.6) for v in (.84, .64, .44) for e in ((-1, 1) if q['id'] == 'cassio' else (1,)) if s.vis(e * .2) > .1])
        if 'dragonas' in X: [D_.eli(*s.su(e * math.pi / 2, .97, .98)[:2], .045 * max(.6, abs(s.k)), .020, c3) for e in (-1, 1) if s.vis(e * math.pi / 2) > -.75]
        if 'xale' in X: s.faixa(D_, 1.06, lambda t: .40 - .32 * abs(math.cos(t)) ** 1.5 + .02 * math.sin(t * 14), c3, inf=1.10); s.vis(0) > .1 and D_.eli(*s.su(0, .66, 1.12)[:2], .014, .014, 'e0c070', l=.7)
        if r in ('vestido', 'calca', 'tunica') and not costas and not ({'gola', 'xale'} & set(X)): t = [-.42, 0, .42]; g = [s.su(-.55, 1.06, 1.)[:2], s.su(0, .80, 1.01)[:2], s.su(.55, 1.06, 1.)[:2]]; s.vis(0) > .3 and D_.poli(g + [(g[2][0] * .5 + g[0][0] * .5, s.y(1.10))], q['pele'], .94, .8)
        if 'colar' in X and s.vis(0) > -.05: D_.linha([s.su(-.7, 1.0, 1.03)[:2], s.su(-.3, .76, 1.04)[:2], s.su(0, .68, 1.04)[:2], s.su(.3, .76, 1.04)[:2], s.su(.7, 1.0, 1.03)[:2]] if s.d < 2 else [s.su(-.9, 1.0, 1.03)[:2], s.su(-.4, .76, 1.04)[:2], s.su(-.05, .68, 1.04)[:2]], 'd9dfe8' if q['id'] != 'helena' else 'e4bf5a', 1.6); D_.eli(*s.su(0 if s.d < 2 else -.1, .64, 1.05)[:2], .013, .017, '5ac0d8' if q['id'] != 'helena' else 'd84a5a', l=.7)
        if q.get('capa') and costas: capa('capa' in X)
        if 'rabo' in q and costas: rabo()
        if 'gola' in X: s.faixa(D_, 1.16, lambda t: .84 + .05 * math.sin(t * 12), 'f4f0ea' if q['id'] != 'valdemar' else '7a5236', inf=1.10); q['id'] == 'valdemar' and [D_.eli(*s.su(t, .97, 1.10)[:2], .006, .010, '2a2430', l=0) for t in [i * .52 for i in range(12)] if s.vis(t) > .2]
        if 'bolsa' in X:
            T = [(-1.25 + 2.3 * i / 14, 1.0 - .92 * i / 14) for i in range(15)] if not costas else [(math.pi + 1.25 - 2.3 * i / 14, 1.0 - .92 * i / 14) for i in range(15)]; Q = [s.su(t, v, 1.05)[:2] for t, v in T if s.vis(t) > 0]; len(Q) > 2 and D_.linha(Q, '6b4226', 3.4); x, y, z = s.su(math.pi / 2 * .95, -.02, 1.10)
            if z > -.06: ww = .052 * max(.55, abs(math.cos(math.pi / 2 * .95 + s.a))); D_.poli([(x - ww, y + .045), (x + ww, y + .045), (x + ww * 1.05, y - .050), (x - ww * 1.05, y - .050)], '8a5a34'); D_.poli([(x - ww * 1.05, y + .050), (x + ww * 1.05, y + .050), (x + ww * .8, y - .004), (x - ww * .8, y - .004)], '8a5a34', .85)
    # ---- membros: a junta de cima em (0, 0), descendo
    def braco(s, D_):
        q, A = s.q, s.A; b, l = A['br'] * q['g'] ** .5, A['l1']; m = q['m']; c = q['c1']
        cap = lambda r0, r1, y1, cor, k=1.: D_.curva([(-r0 * .8, r0 * .72), (0, r0 * 1.02), (r0 * .8, r0 * .72), (r0 * 1.02, 0), (r1, y1 * .6), (r1 * .92, y1 + r1 * .1), (0, y1 - r1 * .75), (-r1 * .92, y1 + r1 * .1), (-r1, y1 * .6), (-r0 * 1.02, 0)], cor, k)
        cap(b * .95, b * .88, -l, q['pele'] if m in ('curta', 'bufante') else c)
        if m == 'curta': cap(b * 1.14, b * 1.16, -l * .58, c)
        if m == 'bufante': D_.curva([(0, b * 1.3), (-b * 1.35, b * .7), (-b * 1.62, -l * .24), (-b * 1.1, -l * .52), (0, -l * .58), (b * 1.1, -l * .52), (b * 1.62, -l * .24), (b * 1.35, b * .7)], c); D_.linha([(-b * 1.05, -l * .50), (0, -l * .55), (b * 1.05, -l * .50)], q['c3'], 2.2)
        if m in ('longa', 'sino'): D_.linha([(-b * .6, -l * .75), (0, -l * .82), (b * .5, -l * .74)], c, .8, .7)
    def ante(s, D_):
        q, A = s.q, s.A; b, l = A['br'] * q['g'] ** .5, A['l2']; m = q['m']; h = A['mao']; pele = q.get('luva', q['pele']); c = q['c1']; L_ = q.get('luva') and m == 'longa'
        # mão
        D_.eli(0, -l - h * .78, h * .92, h * 1.12, pele); pol = 1; D_.eli(pol * h * .80, -l - h * .42, h * .34, h * .62, pele, g=pol * .5); s.d != 2 and [D_.linha([(x * h, -l - h * 1.35), (x * h, -l - h * 1.72)], l=.6) for x in (-.36, 0, .36)]
        r0, r1 = b * .92, b * (.72 if m in ('curta', 'bufante') else .86); nu = m in ('curta', 'bufante')
        D_.curva([(-r0 * .8, r0 * .7), (0, r0), (r0 * .8, r0 * .7), (r0, 0), (r1 * 1.04, -l * .6), (r1, -l), (0, -l - r1 * .4), (-r1, -l), (-r1 * 1.04, -l * .6), (-r0, 0)], q['pele'] if nu else (q['luva'] if L_ else c))
        if m == 'longa' and not L_: D_.curva([(-r1 * 1.22, -l * .74), (r1 * 1.22, -l * .74), (r1 * 1.26, -l * 1.0), (0, -l * 1.07), (-r1 * 1.26, -l * 1.0)], q['c3'], .96)
        if L_: D_.linha([(-r0, -l * .10), (0, -l * .16), (r0, -l * .10)], q['c3'], 2)
        if m == 'sino': D_.curva([(-r0 * .9, 0), (r0 * .9, 0), (r1 * 1.5, -l * .55), (r1 * 2.15, -l * 1.02), (0, -l * 1.20), (-r1 * 2.15, -l * 1.02), (-r1 * 1.5, -l * .55)], c if q['id'] != 'aurora' else 'f4f2ea'); D_.linha([(-r1 * 2.1, -l * .98), (0, -l * 1.15), (r1 * 2.1, -l * .98)], q['c3'], 2.2)
    def coxa(s, D_):
        q, A = s.q, s.A; r, l = A['lr'] * q['g'] ** .4, A['hip'] - A['kn']; nu = q['r'] == 'vestido'; c = q['c2'] if not nu else q['pele']; c = 'f2ede2' if nu and q['grupo'] != 'a' else c; c = q['c1'] if q['r'] == 'manto' else c
        D_.curva([(-r * .85, r * .55), (0, r * .9), (r * .85, r * .55), (r * 1.05, -l * .25), (r * .86, -l * .85), (r * .78, -l - r * .1), (0, -l - r * .7), (-r * .78, -l - r * .1), (-r * .86, -l * .85), (-r * 1.05, -l * .25)], c)
        if q.get('curta'): D_.curva([(-r * 1.14, -l * .62), (r * 1.14, -l * .62), (r * 1.18, -l * .92), (0, -l * 1.0), (-r * 1.18, -l * .92)], c, .92)
    def perna(s, D_):
        q, A = s.q, s.A; r, l = A['lr'] * q['g'] ** .4 * .80, A['kn'] - A['an']; bot = 'botas' in q['x']; nu = q['r'] == 'vestido' or q.get('curta'); c = q['c2'] if not nu else (q['pele'] if q['grupo'] != 'r' and q['id'] != 'livia' else 'f2ede2'); c = q['c1'] if q['r'] == 'manto' else c; pe = A['pe']; ff, fk = s.s, s.k
        # sapato: do calcanhar à ponta, na direção em que olha
        hx, hy = -ff * pe * .30, -l + fk * .010; tx, ty = ff * pe * .82, -l - fk * pe * .46 - .010; R = r * 1.04; so = q['c4']; h0 = -A['an'] + .012
        Q = []; ang = math.atan2(ty - hy, tx - hx) if s.d != 4 else math.pi / 2
        if s.d == 2: D_.curva([(-R * .95, -l + .018), (R * .7, -l + .020), (pe * .62, -l - .010), (pe * .96, -l - .030), (pe * .92, -l - .055), (-R * 1.0, -l - .055)], so)
        elif s.d in (0, 1, 3, 4): D_.curva([(-R * .92 + hx, -l + .020), (R * .92 + hx, -l + .020), (R * 1.10 + tx, (-l - .026) if fk >= 0 else -l - .012), (R * .95 + tx, min(ty, -l - .020) - .016), (tx, min(ty, -l - .020) - .026), (-R * .95 + tx * (1 if s.d in (0, 4) else .1), min(ty, -l - .020) - .016 + (0 if s.d in (0, 4) else .006)), (-R * 1.10 + hx, -l - .026)], so)
        D_.curva([(-r * .92, r * .6), (0, r * .95), (r * .92, r * .6), (r * 1.06, -l * .30), (r * .80, -l * .85), (r * .78, -l - .004), (0, -l - .014), (-r * .78, -l - .004), (-r * .80, -l * .85), (-r * 1.06, -l * .30)], c)
        if bot: D_.curva([(-r * 1.16, -l * .18), (r * 1.16, -l * .18), (r * 1.10, -l * .80), (r * 1.14, -l - .006), (0, -l - .018), (-r * 1.14, -l - .006), (-r * 1.10, -l * .80)], so); D_.curva([(-r * 1.30, -l * .06), (r * 1.30, -l * .06), (r * 1.36, -l * .34), (0, -l * .42), (-r * 1.36, -l * .34)], so, 1.25)
        elif nu: D_.curva([(-r * .86, -l * .72), (r * .86, -l * .72), (r * .84, -l - .004), (0, -l - .014), (-r * .84, -l - .004)], 'f2ede2' if q['grupo'] == 'c' else so, .98)
    # juntas no corpo parado: x, y, profundidade (perto > 0). lado -1 = braço direito dele
    def ombro(s, e): x, y, z = e * s.sw * .94, s.A['sh'] - .022, 0; return x * s.k, y + .10 * x * s.s, -x * s.s
    def quadril(s, e): x = e * s.sw * .56; return x * s.k, s.A['hip'] - .010 + .10 * x * s.s, -x * s.s
def objeto(D_, o, q):                                 # o objeto, com o ponto de pegar em (0, 0)
    mad, fer, ou = '8a5a34', 'b4bcc6', 'e0b848'
    if o == 'estilingue': D_.linha([(0, -.06), (0, .04)], mad, 5); D_.linha([(-.05, .12), (-.03, .07), (0, .04), (.03, .07), (.05, .12)], mad, 5); D_.linha([(-.05, .115), (0, .07), (.05, .115)], '4a3a34', 1.4)
    if o == 'boneca': D_.curva([(-.05, -.11), (-.03, .0), (.03, .0), (.05, -.11)], 'd87a8a'); D_.eli(0, .035, .038, .036, 'f1d0ae'); D_.curva([(-.042, .03), (-.03, .075), (.03, .075), (.042, .03), (0, .055)], '8a4a2a'); [D_.eli(x, .03, .004, .005, '1a1210', l=0) for x in (-.014, .014)]
    if o == 'cavalinho': D_.linha([(0, -.26), (0, .06)], mad, 4); D_.curva([(-.03, .04), (-.035, .13), (0, .17), (.05, .15), (.09, .09), (.07, .065), (.03, .09), (.03, .04)], 'b07a48'); D_.curva([(-.03, .05), (-.055, .11), (-.02, .175), (-.012, .12)], '5a3320'); D_.eli(.028, .125, .007, .008, '1a1210', l=0)
    if o == 'graveto': D_.linha([(-.02, -.10), (0, 0), (.015, .20)], mad, 5); D_.linha([(.006, .09), (.05, .14)], mad, 3.4); D_.eli(.056, .148, .016, .010, '6f9a4e', g=.7)
    if o == 'jornal': D_.poli([(-.07, -.04), (.07, -.04), (.07, .05), (-.07, .05)], 'f0e8d4'); [D_.linha([(-.055, y), (.055, y)], '8a8072', .8) for y in (.03, .012, -.006, -.024)]
    if o == 'pirulito': D_.linha([(0, -.08), (0, .06)], 'f4efe2', 3); D_.eli(0, .10, .045, .045, 'e85a7a'); D_.linha([(.02, .10), (0, .12), (-.02, .10), (0, .075), (.03, .085), (.035, .12)], 'fbeef0', 1.8)
    if o == 'cesta': D_.linha([(-.09, -.09), (-.05, -.01), (0, .005), (.05, -.01), (.09, -.09)], mad, 3.4); [D_.eli(x, -.085 + dy, .026, .024, c) for x, dy, c in ((-.07, 0, 'd84a5a'), (-.03, .022, 'f0c848'), (.012, .012, 'e88ab0'), (.05, .02, 'f4f0ea'), (.078, -.002, '8a6ad0'))]; D_.curva([(-.10, -.10), (.10, -.10), (.075, -.19), (-.075, -.19)], 'c08a4a'); [D_.linha([(-.09, y), (.09, y)], mad, .8) for y in (-.125, -.15)]
    if o == 'enxada': D_.linha([(0, -.40), (0, .30)], mad, 4.6); D_.curva([(-.01, .28), (.02, .315), (.12, .27), (.135, .215), (.10, .24), (.02, .27)], fer)
    if o == 'roupa': [D_.curva([(x - .05, .0), (x - .03, .05), (x + .03, .055), (x + .055, .0)], c) for x, c in ((-.06, '8fb8d4'), (.05, 'e8a8ac'), (0, 'f4f0e6'))]; D_.curva([(-.13, .012), (.13, .012), (.10, -.10), (-.10, -.10)], 'c08a4a'); [D_.linha([(-.12, y), (.12, y)], mad, .8) for y in (-.02, -.055)]
    if o == 'carta': D_.poli([(-.05, -.035), (.05, -.035), (.05, .035), (-.05, .035)], 'f4ecd8'); D_.linha([(-.05, .035), (0, -.004), (.05, .035)], l=.8); D_.eli(0, -.002, .012, .012, 'b83a3a', l=.6)
    if o == 'bengala': D_.linha([(0, -.33), (0, .02), (.012, .05), (.04, .055), (.055, .03)], mad, 4.4)
    if o == 'vara': D_.linha([(-.02, -.12), (.0, .0), (.05, .42)], mad, 3.6); D_.linha([(.05, .42), (.13, .22), (.14, .02)], 'd8d4cc', .8); D_.eli(.14, .01, .013, .018, 'd84040', l=.7); D_.eli(-.002, -.03, .020, .020, '5a5f68')
    if o == 'alaude': D_.curva([(-.075, -.02), (-.06, -.11), (0, -.15), (.06, -.11), (.075, -.02), (.03, .06), (-.03, .06)], 'c08040'); D_.eli(0, -.045, .024, .024, '3a2418'); D_.poli([(-.013, .05), (.013, .05), (.011, .24), (-.011, .24)], '5a3522'); D_.poli([(-.02, .24), (.02, .24), (.026, .29), (-.026, .29)], '5a3522'); [D_.linha([(x, -.10), (x, .24)], 'f0e8d4', .5) for x in (-.006, 0, .006)]
    if o == 'leite': D_.linha([(-.045, -.045), (-.03, .0), (.03, .0), (.045, -.045)], fer, 2.6); D_.curva([(-.05, -.07), (-.035, -.045), (.035, -.045), (.05, -.07), (.066, -.12), (.066, -.21), (0, -.22), (-.066, -.21), (-.066, -.12)], 'c8d0d8'); D_.linha([(-.066, -.13), (0, -.14), (.066, -.13)], '7a848e', 1.4)
    if o == 'bastao': D_.linha([(0, -.34), (0, .03)], '2a2226', 4.6); D_.linha([(0, -.345), (0, -.325)], 'c8ced8', 5); D_.linha([(0, .0), (0, .02)], ou, 6); D_.eli(0, .052, .030, .034, 'c8ced8'); D_.eli(.022, .046, .014, .012, 'c8ced8', .95, .8)
    if o == 'taca': D_.curva([(-.042, .08), (-.034, .02), (-.010, -.002), (-.008, -.05), (-.032, -.066), (.032, -.066), (.008, -.05), (.010, -.002), (.034, .02), (.042, .08)], ou); D_.eli(0, .08, .042, .013, '7a1e34')
    if o == 'leque': n = 7; [D_.poli([(0, -.01), (.13 * math.sin(-1.1 + 2.2 * i / n), .13 * math.cos(-1.1 + 2.2 * i / n)), (.13 * math.sin(-1.1 + 2.2 * (i + 1) / n), .13 * math.cos(-1.1 + 2.2 * (i + 1) / n))], 'e4bf5a' if i % 2 else 'f4ead0', 1, .7) for i in range(n)]; D_.eli(0, -.012, .010, .010, ou)
    if o == 'livro': D_.poli([(-.05, -.065), (.05, -.065), (.05, .065), (-.05, .065)], '8a2c4a'); D_.poli([(-.034, -.05), (.036, -.05), (.036, .05), (-.034, .05)], '8a2c4a', 1.25, .7); D_.eli(0, 0, .014, .018, ou, l=.6)
    if o == 'florete': D_.linha([(0, -.03), (0, .03)], '26222a', 6); D_.linha([(-.045, .034), (.045, .034)], ou, 4); D_.poli([(-.008, .04), (.008, .04), (0, .42)], 'd8dee6')
    if o == 'pergaminho': D_.poli([(-.035, -.10), (.035, -.10), (.035, .10), (-.035, .10)], 'efe2c0'); [D_.eli(0, y, .046, .014, 'e2d0a4') for y in (-.10, .10)]; [D_.linha([(-.022, y), (.022, y)], '9a8a6a', .8) for y in (.05, .025, 0, -.025, -.05)]
# lugares na folha (px): por coluna
SL = dict(montado=(384, 640), cabeca=(200, 0), extra=(568, 0), tronco=(235, 0), braco=(545, 0), ante=(680, 0), coxa=(545, 0), perna=(680, 0))
EXTRA = {0: ('S', 'pisca'), 1: ('SE', 'pisca'), 2: ('L', 'pisca'), 3: ('S', 'fala'), 4: ('SE', 'fala')}
def monta(D_, q, d):                                  # boneco parado, braços um pouco abertos
    b = B(q, d); A = b.A; c = D_.c
    def memb(e, tipo):
        x, y, z = (b.ombro if tipo == 'a' else b.quadril)(e); ab = (.16 if d in (0, 4) else .10) * e * (b.k if d != 2 else 0) + (.10 if d == 2 and tipo == 'a' else 0) * 1 if tipo == 'a' else 0
        flip = tipo == 'a' and e * b.k > 0 and d in (0, 4) or tipo == 'p' and e * b.k > 0 and d in (0, 4); seg = (('braco', A['l1']), ('ante', A['l2'])) if tipo == 'a' else (('coxa', A['hip'] - A['kn']), ('perna', A['kn'] - A['an']))
        for i, (nm, l) in enumerate(seg): c.save(); X, Y = D_.X((x, y)); c.translate(X, Y); c.rotate(-ab); flip and c.scale(-1, 1); D2 = D(c, 0, 0, D_.e); D2.lw = D_.lw; getattr(b, nm)(D2); c.restore(); x += l * math.sin(ab); y -= l * math.cos(ab)
    ordem = sorted((-1, 1), key=lambda e: b.ombro(e)[2]); lg = d in (0, 4)
    if not lg: memb(ordem[0], 'a')
    [memb(e, 'p') for e in ordem]; b.tronco(D_)
    if lg: [memb(e, 'a') for e in ordem]
    b.cabeca(D_)
    if not lg: memb(ordem[1], 'a')
def folha(q):
    sf = cairo.ImageSurface(cairo.FORMAT_RGB24, FW, FH); c = cairo.Context(sf); c.set_source_rgb(1, 0, 1); c.paint(); esc = dict(a=960, v=960, t=900, k=820, b=760)[q['a']] * (.80 if q.get('larga') else .86 if q['r'] == 'manto' or 'capa' in q['x'] else .84 if q['id'] == 'kael' else .90 if q['id'] == 'mila' else .88 if q['g'] > 1.3 else .88 if q.get('orelha', [''])[0] == 'coelho' else .87 if q.get('chapeu', [''])[0] == 'palha' else .90 if q.get('chapeu', [''])[0] == 'pena' else .93 if q['r'] == 'vestido' else 1); em = 560 if q.get('orelha', [''])[0] != 'coelho' else 520; J = dict(esc=esc, h=q['h'], pecas={}, juntas={}); A = AGE[q['a']]
    for d in range(5):
        x0 = d * COL; monta(D(c, x0 + 384, 655, em), q, d); b = B(q, d)
        yq = 690 + 460 - (0 if A['cy'] > .8 else 6)                      # base do pescoço
        def p(nome, x, y, f, *a): f(D(c, x, y, esc), *a); J['pecas'][nome] = [x, y]
        by = 1112 + A['sh'] * esc                                       # a cabeça fica com o pé do pescoço em 1112
        p('cabeca_' + DIR[d], x0 + 196, by, b.cabeca); vd, vm = EXTRA[d]; p('cabeca_%s_%s' % (vd, vm), x0 + 572, by, B(q, DIR.index(vd)).cabeca, vm)
        p('tronco_' + DIR[d], x0 + 262, 1232 + (A['sh'] + .045) * esc, b.tronco)
        p('braco_' + DIR[d], x0 + 572, 1290, b.braco); p('ante_' + DIR[d], x0 + 692, 1290, b.ante); p('coxa_' + DIR[d], x0 + 606, 1580, b.coxa); p('perna_' + DIR[d], x0 + 606, 1862, b.perna)
        J['juntas'][DIR[d]] = dict(ombro=[b.ombro(-1), b.ombro(1)], quadril=[b.quadril(-1), b.quadril(1)])
    oe = min(esc, 760); D_ = D(c, FW - 560, 1985, oe * .92); c.save(); dei = q['obj'] in ('enxada', 'vara', 'bengala', 'bastao', 'florete', 'cavalinho', 'alaude'); ox_ = FW - (575 if dei else 640); oy = 1950 if q['obj'] in ('leite', 'cesta', 'roupa') else 2055 if q['obj'] in ('enxada', 'vara') else 2100 if dei and q['obj'] != 'alaude' and q['obj'] != 'cavalinho' else 2035; oe *= .74 if q['obj'] in ('enxada', 'vara', 'florete') else 1; c.translate(ox_, oy); c.rotate(math.pi / 2 if q['obj'] in ('enxada', 'vara', 'bengala', 'bastao', 'florete', 'cavalinho', 'alaude') else 0); objeto(D(c, 0, 0, oe), q['obj'], q); c.restore(); J['obj'] = [ox_, oy, oe]; J.update(l1=A['l1'], l2=A['l2'], c1=A['hip'] - A['kn'], c2=A['kn'] - A['an'], sh=A['sh'], hip=A['hip'], an=A['an']); return sf, J
for k_, q_ in POVO.items(): q_['id'] = k_
if __name__ == '__main__':
    S = sys.argv[1]; f = S + '/povo.json'; J = json.load(open(f)) if os.path.exists(f) else {}
    for n in sys.argv[2:] or POVO: sf, J[n] = folha(POVO[n]); sf.write_to_png('%s/molde-%s.png' % (S, n)); print(n, end=' ', flush=True)
    json.dump(J, open(f, 'w'))
