# Moldes dos donos das oficinas (Gilma, Umber e Lana): 8 poses cada, 4 x 2, em 3840 x 2160, para o Gemini pintar por cima. Uso: reino_npc_molde.py <pasta>
import sys, math
try: import cairo
except ImportError: import cairocffi as cairo
SAI = sys.argv[1]; CW, CH = 960, 1080; CHAO = 1010
def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
class M:
    def __init__(s): s.sf = cairo.ImageSurface(cairo.FORMAT_RGB24, CW * 4, CH * 2); s.c = cairo.Context(s.sf); s.c.set_source_rgb(1, 0, 1); s.c.paint(); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.set_line_cap(cairo.LINE_CAP_ROUND)
    def fim(s, cor, l=5): s.c.set_source_rgb(*rgb(cor)); s.c.fill_preserve(); s.c.set_source_rgb(.07, .08, .10); s.c.set_line_width(l); s.c.stroke()
    def pol(s, P, cor, l=5, fecha=True):
        s.c.move_to(*P[0]); [s.c.line_to(*p) for p in P[1:]]; s.c.close_path(); s.fim(cor, l)
    def curva(s, P, cor, l=5):                     # contorno macio passando perto dos pontos
        n = len(P); m = [((P[i][0] + P[(i + 1) % n][0]) / 2, (P[i][1] + P[(i + 1) % n][1]) / 2) for i in range(n)]; s.c.move_to(*m[-1])
        for i in range(n):
            a = m[i - 1]; p = P[i]; b = m[i]; s.c.curve_to(a[0] + (p[0] - a[0]) * .66, a[1] + (p[1] - a[1]) * .66, b[0] + (p[0] - b[0]) * .66, b[1] + (p[1] - b[1]) * .66, *b)
        s.c.close_path(); s.fim(cor, l)
    def eli(s, x, y, rx, ry, cor, l=5, ang=0): s.c.save(); s.c.translate(x, y); s.c.rotate(ang); s.c.scale(rx, ry); s.c.new_sub_path(); s.c.arc(0, 0, 1, 0, 6.2832); s.c.restore(); s.fim(cor, l)
    def memb(s, a, b, la, lb, cor):                # braço ou perna: cápsula que afina
        d = math.atan2(b[1] - a[1], b[0] - a[0]); s.c.new_sub_path(); s.c.arc(a[0], a[1], la, d + 1.5708, d - 1.5708); s.c.arc(b[0], b[1], lb, d - 1.5708, d + 1.5708); s.c.close_path(); s.fim(cor)
    def ret(s, x, y, w, h, cor, ang=0, l=5): s.c.save(); s.c.translate(x, y); s.c.rotate(ang); s.c.rectangle(-w / 2, -h / 2, w, h); s.c.restore(); s.fim(cor, l)
PELE = 'f0c39a'
Q = dict(
  gilma=dict(H=800, ombro=.185, bar=.235, quad=.17, br=.062, calca='4d4a52', bota='3a2d28', roupa='b9ae9a', ave='7a4a2c', cab='5a3b28', luva='5a4030'),
  umber=dict(H=850, ombro=.170, bar=.150, quad=.135, br=.058, calca='54613f', bota='4a3324', roupa='a8552f', ave='6b4a2e', cab='4a2f1f', luva='4a2f1f'),
  lana=dict(H=780, ombro=.105, bar=.085, quad=.100, br=.036, calca='6f5238', bota='5f3d26', roupa='4f8a86', ave='c79a5b', cab='f0cf62', luva='f0c39a'))
def ferr(m, tipo, p, ang, U):                      # ferramentas presas na mão; ang 0 = cabo para cima
    c = m.c; c.save(); c.translate(*p); c.rotate(ang)
    if tipo == 'martelo': m.ret(0, -.10 * U, .030 * U, .30 * U, '9a6b3c'); m.ret(0, -.255 * U, .17 * U, .085 * U, '6d747d')
    if tipo == 'marreta': m.ret(0, -.09 * U, .030 * U, .27 * U, '9a6b3c'); m.ret(0, -.225 * U, .16 * U, .10 * U, 'c08a50')
    if tipo == 'tenaz': m.ret(-.012 * U, -.06 * U, .018 * U, .26 * U, '565c64', -.06); m.ret(.012 * U, -.06 * U, .018 * U, .26 * U, '565c64', .06); m.ret(0, -.225 * U, .040 * U, .14 * U, 'ff9a30')
    c.restore()
def boneco(m, nome, k, pose):
    q = Q[nome]; U = q['H']; ox = (k % 4) * CW + CW / 2 + pose.get('dx', 0) * U; oy = (k // 4) * CH + CHAO; inc = pose.get('inc', 0); ab = pose.get('ab', 0)      # inc: tronco para o lado; ab: abaixa
    def P(x, y): t = max(0, min(1, (y - .30) / .35)); return (ox + (x + inc * t) * U, oy - (y - ab * t) * U)
    c = m.c; o, b, d = q['ombro'], q['bar'], q['quad']
    if nome == 'umber': m.eli(*P(.20, .30), .05 * U, .042 * U, q['cab'])
    if nome == 'lana': m.curva([P(-.15, .88), P(-.185, .62), P(-.17, .40), P(-.10, .36), P(0, .42), P(.10, .36), P(.17, .40), P(.185, .62), P(.15, .88), P(0, .98)], q['cab'])
    for s in (-1, 1):                              # pernas e botas
        m.memb(P(s * d * .62, .33), P(s * d * .72, .13), .088 * U * (d / .12) ** .7, .066 * U * (d / .12) ** .6, q['calca']); x, y = P(s * d * .74, .055); m.curva([(x - .072 * U, y - .085 * U), (x + .072 * U, y - .085 * U), (x + .085 * U, y + .055 * U), (x - .085 * U, y + .055 * U)], q['bota'])
    T = [P(-o, .625), P(-o * 1.12, .54), P(-b * 1.08, .43), P(-b * 1.02, .32), P(-b * .75, .265), P(b * .75, .265), P(b * 1.02, .32), P(b * 1.08, .43), P(o * 1.12, .54), P(o, .625), P(0, .66)]; m.curva(T, q['roupa'])
    m.curva([P(-o * .62, .585), P(-b * .80, .42), P(-b * .72, .20), P(b * .72, .20), P(b * .80, .42), P(o * .62, .585)], q['ave'])
    a, e = P(-b * .97, .375), P(b * .97, .375); m.pol([a, e, (e[0], e[1] + .035 * U), (a[0], a[1] + .035 * U)], '4b3020'); m.ret((a[0] + e[0]) / 2, a[1] + .017 * U, .05 * U, .045 * U, 'c9a24a')
    # cabeça
    olha = pose.get('olha', 0); hx, hy = P(pose.get('hx', 0), .765 - .012 * olha); R = .108 * U
    if nome == 'umber':
        m.curva([(hx + x * U, hy - y * U) for x, y in [(-.16, .04), (-.15, .16), (-.05, .23), (.05, .23), (.15, .16), (.16, .04), (.15, -.09), (.06, -.15), (-.06, -.15), (-.15, -.09)]], q['cab'])
    if nome == 'umber':
        for s in (-1, 1): m.eli(hx + s * .105 * U, hy - .165 * U, .050 * U, .050 * U, q['cab']); m.eli(hx + s * .105 * U, hy - .160 * U, .026 * U, .026 * U, 'b98a63', 3)
    if nome == 'lana': m.curva([(hx + x * U, hy - y * U) for x, y in [(-.15, 0), (-.145, .15), (-.05, .225), (.05, .225), (.145, .15), (.15, 0), (.12, -.10), (-.12, -.10)]], q['cab'])
    m.eli(hx, hy, R * (1.12 if nome == 'gilma' else 1), R * 1.02, PELE)
    if nome == 'gilma':
        for s in (-1, 1): m.eli(hx + s * R * 1.16, hy, .022 * U, .03 * U, PELE)
        m.curva([(hx + x * U, hy - y * U) for x, y in [(-.128, .02), (-.13, .10), (-.07, .165), (.07, .165), (.13, .10), (.128, .02), (.09, .075), (-.09, .075)]], q['cab'])
        m.curva([(hx + x * U, hy - (y - .01 * olha) * U) for x, y in [(-.128, .01), (-.13, -.08), (-.06, -.16), (.06, -.16), (.13, -.08), (.128, .01), (.06, -.045), (-.06, -.045)]], q['cab'])
    if nome == 'umber':
        m.curva([(hx + x * U, hy - y * U) for x, y in [(-.115, .06), (-.10, .15), (0, .185), (.10, .15), (.115, .06), (.05, .085), (0, .06), (-.05, .085)]], q['cab']); m.curva([(hx + x * U, hy - y * U) for x, y in [(-.115, .0), (-.10, -.09), (0, -.15), (.10, -.09), (.115, 0), (.05, -.045), (-.05, -.045)]], q['cab'])
    if nome == 'lana': m.curva([(hx + x * U, hy - y * U) for x, y in [(-.12, -.02), (-.13, .12), (0, .195), (.13, .12), (.12, -.02), (.085, .06), (-.02, .085), (-.085, .05)]], q['cab'])
    for s in (-1, 1):                              # olhos
        x, y = hx + s * .043 * U, hy + (.002 + .022 * olha) * U
        if pose.get('fecha') or olha: c.set_source_rgb(.07, .08, .1); c.set_line_width(7); c.arc(x, y - .012 * U, .022 * U, .5, 2.64); c.stroke()
        else: m.eli(x, y, .014 * U, .021 * U, '20242c', 2)
    if pose.get('ri'): c.set_source_rgb(.07, .08, .1); c.set_line_width(6); c.arc(hx, hy + .035 * U, .03 * U, .4, 2.74); c.stroke()
    # braços por cima do tronco: cada mão é (x, y); o cotovelo sai sozinho
    for s, mao, tool in ((-1, pose['e'], pose.get('fe')), (1, pose['d'], pose.get('fd'))):
        A = P(s * (o + .005), .585); Z = P(*mao); L = .165 * U; dx, dy = Z[0] - A[0], Z[1] - A[1]; D = max(1, math.hypot(dx, dy)); h = math.sqrt(max(0, L * L - (min(D, 2 * L) / 2) ** 2)); lado = pose.get('cot', {}).get(s, s); E = ((A[0] + Z[0]) / 2 - lado * -abs(dy) / D * h, (A[1] + Z[1]) / 2 + abs(dx) / D * h)
        if tool: ferr(m, tool[0], Z, tool[1], U)
        m.memb(A, E, q['br'] * U, q['br'] * .86 * U, q['roupa']); m.memb(E, Z, q['br'] * .84 * U, q['br'] * .74 * U, PELE if nome != 'umber' else 'a9764f'); m.eli(Z[0], Z[1], q['br'] * .92 * U, q['br'] * .92 * U, q['luva'])
    if pose.get('roda'):                           # a roda pequena que o Umber conserta, de pé na frente dele, segura pela mão esquerda
        x, y = P(0, .285); R1 = .098 * U; m.eli(x, y, R1, R1, 'a8713c')
        for i in range(4): m.ret(x, y, R1 * 1.7, .016 * U, 'c08a50', i * .785, 3)
        c.set_source_rgb(.07, .08, .1); c.set_line_width(.030 * U + 10); c.arc(x, y, R1 * .9, 0, 6.2832); c.stroke(); c.set_source_rgb(*rgb('a8713c')); c.set_line_width(.030 * U); c.arc(x, y, R1 * .9, 0, 6.2832); c.stroke(); m.eli(x, y, .026 * U, .026 * U, '7a4a2c'); X, Y = P(*pose['e']); m.eli(X, Y, q['br'] * .92 * U, q['br'] * .92 * U, q['luva'])
    if pose.get('plaina'):
        x = (P(*pose['e'])[0] + P(*pose['d'])[0]) / 2; y = P(*pose['d'])[1] + .035 * U; m.ret(x, y + .012 * U, .27 * U, .055 * U, 'b07a44'); m.pol([(x - .02 * U, y - .012 * U), (x + .025 * U, y - .07 * U), (x + .05 * U, y - .06 * U), (x + .02 * U, y - .012 * U)], '8a9098')
        for s, mao in ((-1, pose['e']), (1, pose['d'])): X, Y = P(*mao); m.eli(X, Y, q['br'] * U, q['br'] * U, q['luva'])
        for i in range(pose.get('lasca', 0)): c.set_source_rgb(*rgb('f0d49a')); c.set_line_width(9); c.arc(x + (.04 + i * .05) * U, y - (.10 + i * .035) * U, .020 * U, .3 + i, 4.8 + i); c.stroke()
MT, MR, TZ = 'martelo', 'marreta', 'tenaz'
POSES = dict(
  gilma=[dict(e=(-.27, .30), d=(.27, .31), fd=(MT, 2.9)), dict(e=(-.27, .30), d=(.27, .31), fd=(MT, 2.9), fecha=1), dict(e=(-.29, .80), d=(.27, .31), fd=(MT, 2.9), ri=1),
         dict(e=(-.13, .40), d=(.24, .86), fe=(TZ, 1.35), fd=(MT, .35), olha=1, inc=-.01), dict(e=(-.13, .40), d=(.27, .68), fe=(TZ, 1.35), fd=(MT, -.35), olha=1), dict(e=(-.13, .39), d=(.24, .44), fe=(TZ, 1.35), fd=(MT, -1.45), olha=1, inc=.012, ab=.02),
         dict(e=(-.13, .395), d=(.265, .52), fe=(TZ, 1.35), fd=(MT, -1.2), olha=1, ab=.01), dict(e=(-.13, .40), d=(.275, .72), fe=(TZ, 1.35), fd=(MT, -.1), olha=1)],
  umber=[dict(e=(-.22, .31), d=(.22, .31), fd=(MR, 2.9)), dict(e=(-.22, .31), d=(.22, .31), fd=(MR, 2.9), fecha=1), dict(e=(-.26, .82), d=(.22, .31), fd=(MR, 2.9), ri=1),
         dict(roda=1, e=(-.115, .315), d=(.24, .74), fd=(MR, .15), olha=1), dict(roda=1, e=(-.115, .315), d=(.24, .60), fd=(MR, -.55), olha=1), dict(roda=1, e=(-.115, .315), d=(.21, .425), fd=(MR, -1.35), olha=1, ab=.015),
         dict(roda=1, e=(-.115, .315), d=(.235, .50), fd=(MR, -1.15), olha=1, ab=.008), dict(roda=1, e=(-.115, .315), d=(.245, .67), fd=(MR, -.2), olha=1)],
  lana=[dict(e=(-.155, .30), d=(.155, .30)), dict(e=(-.155, .30), d=(.155, .30), fecha=1), dict(e=(-.22, .80), d=(.155, .30), ri=1),
        dict(e=(-.20, .40), d=(-.06, .40), plaina=1, olha=1, inc=-.03), dict(e=(-.13, .385), d=(.01, .385), plaina=1, olha=1, inc=-.012, ab=.01, lasca=1), dict(e=(-.055, .38), d=(.085, .38), plaina=1, olha=1, inc=.008, ab=.015, lasca=2),
        dict(e=(.02, .385), d=(.16, .385), plaina=1, olha=1, inc=.03, ab=.015, lasca=3), dict(e=(-.09, .43), d=(.05, .43), plaina=1, olha=1, inc=0)])
for nome in POSES:
    m = M()
    for k, p in enumerate(POSES[nome]): boneco(m, nome, k, p)
    m.sf.write_to_png('%s/molde-%s.png' % (SAI, nome))
