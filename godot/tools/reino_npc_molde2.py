# Moldes dos donos dos comércios (segunda leva): 8 poses cada, 4 x 2, 3840 x 2160. Mesmas juntas do primeiro molde (reino_npc_molde.py), para reino_npc.py animar.
# Ficam atrás do balcão: o trabalho acontece na altura do tampo (0.40 da altura). Uso: reino_npc_molde2.py <pasta>
import sys, math
src = open('tools/reino_npc_molde.py').read(); exec(src[src.index("import sys"):src.index("Q = dict(")])
W3, D3 = 'c08a50', '14161a'
# H altura (Jin = 760), ombro, bar(riga), quad(ril), br(aço); saia: 0 calça, 1 saia ou túnica até o pé
Q = dict(
  dalia=dict(H=740, ombro=.135, bar=.150, quad=.125, br=.046, saia=1, calca='7a4b6b', bota='4a3324', roupa='c9793f', ave='efe6d2', cab='8d8a88', luva=PELE, pele=PELE),
  otto=dict(H=700, ombro=.160, bar=.195, quad=.150, br=.052, saia=0, calca='6a6f7a', bota='4a3a30', roupa='f2ede2', ave='fbf8f0', cab='e9e6df', luva=PELE, pele='f2b996'),
  brena=dict(H=850, ombro=.150, bar=.105, quad=.115, br=.050, saia=0, calca='4b4440', bota='3a2d28', roupa='7d2f2f', ave='5a4030', cab='b5482a', luva='5a4030', pele='e8b48c'),
  zaira=dict(H=770, ombro=.110, bar=.090, quad=.105, br=.038, saia=1, calca='2f5d52', bota='3a2d28', roupa='3f7a68', ave='6b4a8a', cab='d9762c', luva=PELE, pele=PELE),
  serena=dict(H=800, ombro=.108, bar=.088, quad=.108, br=.036, saia=1, calca='27457d', bota='2b2f45', roupa='2f55a0', ave='d9b25a', cab='1f1a1c', luva='8a5a3c', pele='8a5a3c'),
  fausto=dict(H=860, ombro=.112, bar=.078, quad=.085, br=.034, saia=0, calca='3b3f58', bota='2b2424', roupa='f1ece0', ave='5b2f55', cab='2e2622', luva='f1cda8', pele='f1cda8'),
  aurelio=dict(H=730, ombro=.130, bar=.140, quad=.115, br=.042, saia=0, calca='3a3f4a', bota='26211f', roupa='2f3b52', ave='8c3b32', cab='cfcac2', luva='efc3a0', pele='efc3a0'),
  magno=dict(H=880, ombro=.190, bar=.170, quad=.150, br=.062, saia=0, calca='4d4238', bota='33271f', roupa='5f7348', ave='cbb894', cab='6f6a66', luva='b98260', pele='b98260'),
  iris=dict(H=760, ombro=.105, bar=.082, quad=.100, br=.036, saia=0, calca='4a3b52', bota='3a2d28', roupa='efe7d6', ave='2f55a0', cab='4a4550', luva=PELE, pele=PELE))
def boneco(m, nome, k, pose):
    q = Q[nome]; U = q['H']; ox = (k % 4) * CW + CW / 2; oy = (k // 4) * CH + CHAO; inc = pose.get('inc', 0); ab = pose.get('ab', 0); c = m.c; o, b, d = q['ombro'], q['bar'], q['quad']; pele = q['pele']; cab = q['cab']
    def P(x, y): t = max(0, min(1, (y - .30) / .35)); return (ox + (x + inc * t) * U, oy - (y - ab * t) * U)
    olha = pose.get('olha', 0); hx, hy = P(0, .765 - .012 * max(0, olha)); R = .108 * U
    def hp(L): return [(hx + x * U, hy - y * U) for x, y in L]
    def trac(L, cor, l): c.set_source_rgb(*rgb(cor)); c.set_line_width(l); c.move_to(*L[0]); [c.line_to(*v) for v in L[1:]]; c.stroke()
    # atrás da cabeça e do corpo
    if nome == 'zaira': m.curva([P(.10, .34), P(.22, .40), P(.30, .30), P(.27, .16), P(.18, .10), P(.13, .20)], cab); m.curva([P(.27, .17), P(.29, .13), P(.18, .07), P(.17, .12)], 'f3e6d2'); m.curva(hp([(-.15, .10), (-.17, -.12), (-.13, -.24), (0, -.20), (.13, -.24), (.17, -.12), (.15, .10), (0, .2)]), cab)
    if nome == 'iris': m.curva([P(.09, .32), P(.20, .30), P(.27, .40), P(.25, .52), P(.21, .51), P(.21, .40), P(.17, .35), P(.09, .36)], cab)
    if nome == 'brena': m.curva([P(.10, .70), P(.17, .62), P(.17, .46), P(.13, .38), P(.10, .46), P(.10, .60)], cab)
    if nome == 'serena': m.eli(hx, hy - .20 * U, .075 * U, .065 * U, cab)
    if nome == 'dalia': m.eli(hx, hy - .185 * U, .060 * U, .050 * U, cab)
    for s in (-1, 1):
        if not q['saia']: m.memb(P(s * d * .62, .33), P(s * d * .72, .13), .088 * U * (d / .12) ** .7, .066 * U * (d / .12) ** .6, q['calca'])
        x, y = P(s * d * (.74 if not q['saia'] else .5), .055 if not q['saia'] else .035); w = .072 if d > .09 else .056; m.curva([(x - w * U, y - .085 * U), (x + w * U, y - .085 * U), (x + (w + .013) * U, y + .055 * U), (x - (w + .013) * U, y + .055 * U)], q['bota'])
    if q['saia']: m.curva([P(-b, .40), P(-d * 1.15, .22), P(-d * 1.45, .045), P(0, .03), P(d * 1.45, .045), P(d * 1.15, .22), P(b, .40), P(0, .44)], q['calca'])
    m.curva([P(-o, .625), P(-o * 1.12, .54), P(-b * 1.08, .43), P(-b * 1.02, .32), P(-b * .75, .265), P(b * .75, .265), P(b * 1.02, .32), P(b * 1.08, .43), P(o * 1.12, .54), P(o, .625), P(0, .66)], q['roupa'])
    av = q['ave']
    if nome in ('dalia', 'otto', 'magno', 'brena'): m.curva([P(-o * .62, .585), P(-b * .80, .42), P(-b * .72, .18), P(b * .72, .18), P(b * .80, .42), P(o * .62, .585)], av)
    if nome in ('fausto', 'aurelio', 'iris'):                                                     # colete aberto no peito
        for s in (-1, 1): m.pol([P(s * .012, .50), P(s * o * .75, .64), P(s * o * 1.0, .60), P(s * b * 1.02, .42), P(s * b * .95, .29), P(s * .012, .27)], av)
        for y in (.46, .40, .34): m.eli(*P(-.022, y), .008 * U, .008 * U, 'd9b25a', 2)
    if nome == 'fausto': m.c.set_line_join(cairo.LINE_JOIN_ROUND); trac([P(-.075, .30), P(-.070, .58), P(-.03, .655), P(.03, .655), P(.070, .58), P(.078, .34)], D3, 26); trac([P(-.075, .30), P(-.070, .58), P(-.03, .655), P(.03, .655), P(.070, .58), P(.078, .34)], 'f0cf62', 16)
    if nome == 'zaira': m.curva([P(-.10, .62), P(-.13, .40), P(-.12, .20), P(-.055, .19), P(-.05, .40), P(-.03, .63)], av); m.curva([P(.10, .62), P(.13, .40), P(.12, .20), P(.055, .19), P(.05, .40), P(.03, .63)], av)
    if nome == 'serena': m.curva([P(-.06, .65), P(0, .56), P(.06, .65), P(.05, .625), P(0, .535), P(-.05, .625)], av); m.eli(*P(0, .55), .018 * U, .022 * U, 'd23c4a', 3)
    if nome != 'zaira': a, e = P(-b * .97, .375), P(b * .97, .375); m.pol([a, e, (e[0], e[1] + .032 * U), (a[0], a[1] + .032 * U)], 'd9b25a' if nome == 'serena' else '4b3020'); m.ret((a[0] + e[0]) / 2, a[1] + .016 * U, .045 * U, .040 * U, 'c9a24a')
    # cabeça
    if nome in ('zaira', 'iris'):
        for s in (-1, 1): m.pol(hp([(s * .045, .165), (s * .115, .30 if nome == 'zaira' else .275), (s * .148, .125)]), cab); m.pol(hp([(s * .070, .165), (s * .112, .255 if nome == 'zaira' else .235), (s * .128, .135)]), 'f3d8c0', 3)
    if nome in ('zaira', 'iris', 'brena'): m.curva(hp([(-.135, -.02), (-.14, .14), (-.05, .205), (.05, .205), (.14, .14), (.135, -.02), (.12, -.08), (-.12, -.08)]), cab)
    if nome in ('serena', 'dalia'): m.curva(hp([(-.125, .01), (-.13, .13), (-.05, .185), (.05, .185), (.13, .13), (.125, .01), (.09, -.02), (-.09, -.02)]), cab)
    m.eli(hx, hy, R * (1.10 if nome in ('otto', 'magno', 'dalia') else 1), R * 1.02, pele)
    if nome not in ('zaira', 'iris'):
        for s in (-1, 1): m.eli(hx + s * R * (1.13 if nome in ('otto', 'magno', 'dalia') else 1.03), hy, .020 * U, .028 * U, pele)
    if nome == 'otto':
        m.curva(hp([(-.115, .06), (-.125, .12), (.125, .12), (.115, .06)]), cab); m.curva(hp([(-.12, .10), (-.19, .20), (-.10, .29), (0, .27), (.10, .29), (.19, .20), (.12, .10), (0, .085)]), 'ffffff'); m.pol(hp([(-.122, .075), (.122, .075), (.118, .125), (-.118, .125)]), 'ffffff')
        m.curva(hp([(-.085, -.03), (-.06, -.075), (0, -.045), (.06, -.075), (.085, -.03), (.03, -.012), (-.03, -.012)]), cab)
    if nome == 'brena': m.curva(hp([(-.12, .01), (-.12, .13), (0, .19), (.12, .13), (.12, .01), (.08, .075), (.01, .10), (-.07, .06)]), cab)
    if nome == 'zaira': m.curva(hp([(-.12, -.01), (-.12, .13), (0, .19), (.12, .13), (.12, -.01), (.08, .055), (.03, .10), (-.03, .055)]), cab)
    if nome == 'iris': m.curva(hp([(-.125, -.03), (-.125, .13), (0, .19), (.125, .13), (.125, -.03), (.09, .045), (-.09, .045)]), cab)
    if nome in ('serena', 'dalia'): m.curva(hp([(-.115, .03), (-.12, .13), (0, .175), (.12, .13), (.115, .03), (.05, .105), (-.05, .105)]), cab)
    if nome == 'serena': [m.eli(hx + s * R * 1.05, hy + .045 * U, .012 * U, .020 * U, 'd9b25a', 3) for s in (-1, 1)]
    if nome == 'fausto': m.curva(hp([(-.11, .02), (-.125, .13), (-.02, .20), (.12, .15), (.11, .02), (.09, .085), (-.07, .10)]), cab); [m.curva(hp([(s * .005, -.032), (s * .05, -.050), (s * .10, -.020), (s * .108, .012), (s * .085, -.012), (s * .045, -.024)]), cab, 3) for s in (-1, 1)]
    if nome == 'aurelio': [m.curva(hp([(s * .095, .05), (s * .135, .06), (s * .15, -.03), (s * .115, -.095), (s * .075, -.085), (s * .10, -.03)]), cab) for s in (-1, 1)]; m.curva(hp([(-.055, -.028), (0, -.018), (.055, -.028), (.04, -.055), (-.04, -.055)]), cab, 3)
    if nome == 'magno': m.curva(hp([(-.12, .03), (-.125, .10), (-.07, .15), (.07, .15), (.125, .10), (.12, .03), (.10, .09), (-.10, .09)]), cab); m.curva(hp([(-.10, -.02), (-.115, -.09), (-.05, -.135), (.05, -.135), (.115, -.09), (.10, -.02), (.045, -.05), (-.045, -.05)]), cab)
    for s in (-1, 1):
        x, y = hx + s * .043 * U, hy + (.002 + .022 * max(0, olha)) * U
        if pose.get('fecha') or olha > 0: c.set_source_rgb(.07, .08, .1); c.set_line_width(7); c.arc(x, y - .012 * U, .022 * U, .5, 2.64); c.stroke()
        else: m.eli(x, y, .014 * U, .021 * U, '20242c', 2)
        if nome == 'zaira': c.set_source_rgb(*rgb('d9b25a')); c.set_line_width(6); c.new_sub_path(); c.arc(x, y, .034 * U, 0, 6.2832); c.stroke()
        if nome == 'aurelio' and s == 1: c.set_source_rgb(*rgb('d9b25a')); c.set_line_width(6); c.new_sub_path(); c.arc(x, y, .034 * U, 0, 6.2832); c.stroke(); trac([(x + .034 * U, y), (x + .055 * U, y + .10 * U)], 'd9b25a', 4)
    if pose.get('ri'): c.set_source_rgb(.07, .08, .1); c.set_line_width(6); c.arc(hx, hy + .040 * U, .028 * U, .4, 2.74); c.stroke()
    # o que está em cima do balcão, na frente do corpo
    for t in pose.get('mesa', []):
        x, y = P(t[1], t[2])
        if t[0] == 'massa': m.curva([(x - t[3] * U, y), (x - t[3] * .8 * U, y - t[4] * U), (x + t[3] * .8 * U, y - t[4] * U), (x + t[3] * U, y), (x, y + .012 * U)], 'e9c27c')
        if t[0] == 'livro': m.pol([(x - .150 * U, y + .012 * U), (x - .125 * U, y - .062 * U), (x + .125 * U, y - .062 * U), (x + .150 * U, y + .012 * U), (x, y + .034 * U)], '8c3b32'); m.pol([(x - .13 * U, y), (x - .11 * U, y - .055 * U), (x, y - .040 * U), (x + .11 * U, y - .055 * U), (x + .13 * U, y), (x, y + .018 * U)], 'f6efdc'); trac([(x, y - .040 * U), (x, y + .018 * U)], D3, 4)
        if t[0] == 'tinteiro': m.ret(x, y - .02 * U, .045 * U, .040 * U, '2b2f45'); m.ret(x, y - .044 * U, .026 * U, .014 * U, '2b2f45', 0, 3)
        if t[0] == 'papel': m.pol([(x - .10 * U, y + .01 * U), (x - .085 * U, y - .045 * U), (x + .085 * U, y - .045 * U), (x + .10 * U, y + .01 * U)], 'f6efdc')
        if t[0] == 'moedas': [m.eli(x, y - i * .013 * U, .034 * U, .013 * U, 'e8b93c', 3) for i in range(t[3])]
        if t[0] == 'pano': m.curva([(x - .13 * U, y + .01 * U), (x - .10 * U, y - .07 * U), (x - .02 * U, y - .055 * U), (x + .04 * U, y - .075 * U), (x + .09 * U, y - .03 * U), (x + .12 * U, y + .01 * U)], '8c3b32')
    if 'linha' in pose: trac([P(*pose['linha']), P(pose['d'][0] - .02, pose['d'][1])], 'f0cf62', 4)
    def item(t, Z):                                # presos na mão; o ângulo 0 aponta para cima
        c.save(); c.translate(*Z); c.rotate(t[1]); n = t[0]
        if n == 'espada': m.ret(0, -.29 * U, .036 * U, .44 * U, 'cfd6de'); m.pol([(-.018 * U, -.51 * U), (.018 * U, -.51 * U), (0, -.545 * U)], 'cfd6de'); m.ret(0, -.062 * U, .13 * U, .022 * U, 'd9b25a'); m.ret(0, -.005 * U, .022 * U, .11 * U, '5a4030')
        if n == 'pena': m.curva([(-.004 * U, .02 * U), (.018 * U, -.07 * U), (.030 * U, -.15 * U), (.0, -.13 * U), (-.012 * U, -.05 * U)], 'f4f4f0', 3)
        if n == 'frasco': m.ret(0, -.075 * U, .030 * U, .06 * U, 'cfe6ea'); m.eli(0, -.025 * U, .050 * U, .048 * U, 'cfe6ea'); m.eli(0, -.012 * U, .040 * U, .028 * U, t[2], 3)
        if n == 'tubo': m.ret(0, -.045 * U, .030 * U, .10 * U, 'cfe6ea'); m.ret(0, -.025 * U, .022 * U, .050 * U, t[2], 0, 3)
        if n == 'joia': m.pol([(-.032 * U, -.040 * U), (0, -.075 * U), (.032 * U, -.040 * U), (0, .0)], '35b6e8')
        if n == 'lupa': m.ret(0, -.030 * U, .014 * U, .05 * U, '8a5a34'); m.eli(0, -.078 * U, .032 * U, .032 * U, 'd9eef5'); c.set_source_rgb(*rgb('d9b25a')); c.set_line_width(8); c.new_sub_path(); c.arc(0, -.078 * U, .032 * U, 0, 6.2832); c.stroke()
        if n == 'agulha': m.ret(0, -.03 * U, .008 * U, .06 * U, 'cfd6de', 0, 3)
        if n == 'caneca': m.ret(0, -.045 * U, .085 * U, .10 * U, 'b98249'); m.ret(0, -.075 * U, .089 * U, .014 * U, '6d747d', 0, 3); m.ret(0, -.02 * U, .089 * U, .014 * U, '6d747d', 0, 3)
        if n == 'pano': m.curva([(-.055 * U, .03 * U), (-.05 * U, -.035 * U), (.0, -.045 * U), (.055 * U, -.03 * U), (.05 * U, .04 * U), (0, .055 * U)], 'f2ede2')
        if n == 'carimbo': m.eli(0, -.040 * U, .022 * U, .022 * U, '8a5a34'); m.ret(0, .0, .018 * U, .06 * U, '8a5a34'); m.ret(0, .038 * U, .060 * U, .030 * U, '5c3a22')
        if n == 'moeda': m.eli(0, .025 * U, .032 * U, .013 * U, 'e8b93c', 3)
        c.restore()
    for s, mao, tool in ((-1, pose['e'], pose.get('fe')), (1, pose['d'], pose.get('fd'))):
        A = P(s * (o + .005), .585); Z = P(*mao); L = .165 * U; dx, dy = Z[0] - A[0], Z[1] - A[1]; D = max(1, math.hypot(dx, dy)); h = math.sqrt(max(0, L * L - (min(D, 2 * L) / 2) ** 2)); E = ((A[0] + Z[0]) / 2 + s * abs(dy) / D * h, (A[1] + Z[1]) / 2 + abs(dx) / D * h)
        if tool and tool[0] not in ('pano', 'moeda', 'lupa'): item(tool, Z)
        man = q['roupa']; m.memb(A, E, q['br'] * U, q['br'] * .86 * U, man); m.memb(E, Z, q['br'] * .84 * U, q['br'] * .74 * U, pele if nome in ('dalia', 'otto', 'magno', 'brena', 'zaira') else man); m.eli(Z[0], Z[1], max(.034, q['br'] * .92) * U, max(.034, q['br'] * .92) * U, q['luva'])
        if tool and tool[0] in ('pano', 'moeda', 'lupa'): item(tool, Z)
def tres(q, y=.33): x = q['ombro'] + .06; return [dict(e=(-x, y), d=(x, y)), dict(e=(-x, y), d=(x, y), fecha=1), dict(e=(-x - .08, .80), d=(x, y), ri=1)]
V, A_ = '57c26b', '7a5be0'
POSES = dict(
  dalia=[dict(e=(-.12, .425), d=x, fd=('pena', a), olha=1, inc=.004, mesa=[('livro', -.01, .372), ('tinteiro', .21, .40)]) for x, a in (((.00, .435), .5), ((.045, .445), .62), ((.085, .435), .5), ((.17, .50), .25), ((.03, .47), .45))],
  otto=[dict(e=(-x, y), d=(x, y), olha=1, ab=a, mesa=[('massa', 0, .372, w, h)]) for x, y, a, w, h in ((.075, .52, 0, .095, .085), (.070, .455, .015, .115, .060), (.085, .435, .028, .150, .040), (.110, .440, .020, .155, .045), (.060, .490, .005, .105, .075))],
  brena=[dict(e=(-.21, .43), d=(-.21 + .50 * t * math.sin(1.18), .43 + .50 * t * math.cos(1.18)), fe=('espada', 1.18), fd=('pano', 0), olha=1, inc=.012 * t) for t in (.36, .54, .72, .90, .62)],
  zaira=[dict(e=(-.11, .47), d=(.09, .66), fe=('frasco', 0, V), fd=('tubo', 0, A_), olha=1), dict(e=(-.11, .47), d=(.03, .63), fe=('frasco', .05, V), fd=('tubo', -1.25, A_), olha=1), dict(e=(-.11, .47), d=(.025, .635), fe=('frasco', .05, A_), fd=('tubo', -1.75, A_), olha=1), dict(e=(-.13, .50), d=(.12, .50), fe=('frasco', -.30, A_), fd=('tubo', 0, 'cfe6ea'), olha=1), dict(e=(-.16, .66), d=(.12, .46), fe=('frasco', .18, A_), fd=('tubo', 0, 'cfe6ea'))],
  serena=[dict(e=(-.06, .50), d=(.12, .56), fe=('joia', 0), fd=('lupa', -.3), olha=1), dict(e=(-.045, .57), d=(.075, .66), fe=('joia', .2), fd=('lupa', -.3), olha=1), dict(e=(-.035, .60), d=(.060, .685), fe=('joia', .5), fd=('lupa', -.25), olha=1, ab=.006), dict(e=(-.045, .605), d=(.060, .685), fe=('joia', -.4), fd=('lupa', -.25), olha=1, ab=.006), dict(e=(-.08, .55), d=(.10, .60), fe=('joia', 0), fd=('lupa', -.3), olha=1)],
  fausto=[dict(e=(-.11, .435), d=x, fd=('agulha', a), olha=1, inc=i, linha=(.0, .43), mesa=[('pano', -.02, .395)]) for x, a, i in (((.015, .445), -2.4, 0), ((.10, .50), .9, .002), ((.19, .60), .7, .008), ((.14, .54), .2, .004), ((.05, .47), -1.8, 0))],
  aurelio=[dict(e=(-.15, .425), d=x, fd=('moeda', 0) if g else None, olha=1, mesa=[('moedas', -.02, .39, n), ('moedas', .17, .385, 3)]) for x, g, n in (((.17, .455), 1, 4), ((.10, .56), 1, 4), ((.00, .53), 1, 4), ((-.015, .485), 1, 4), ((.09, .50), 0, 5))],
  magno=[dict(e=(-.10, .50), d=(.015 + .045 * math.cos(a), .505 + .045 * math.sin(a)), fe=('caneca', .12 * math.sin(a)), fd=('pano', a * .3), olha=1) for a in (0, 1.256, 2.513, 3.770, 5.027)],
  iris=[dict(e=(-.12, .42), d=x, fd=('carimbo', a), olha=1, ab=b, mesa=[('papel', -.01, .39)]) for x, a, b in (((.10, .63), .25, 0), ((.06, .54), .12, .004), ((.015, .445), 0, .014), ((.03, .485), .04, .008), ((.09, .57), .2, .002))])
for n in POSES: POSES[n] = tres(Q[n]) + POSES[n]
if __name__ == '__main__':
    for nome in POSES:
        m = M()
        for k, p in enumerate(POSES[nome]): boneco(m, nome, k, p)
        m.sf.write_to_png('%s/molde-%s.png' % (sys.argv[1], nome))
