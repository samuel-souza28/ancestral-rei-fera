# Moldes dos cinco salões padrão do Reino Nobre (interior das lojas), em 3840 x 2160. Mesma câmera do Salão da Torre: parede do fundo de frente, chão visto de cima.
# Medidas em px do mundo (Jin = 115). Uso: reino_sala_molde.py <pasta>. Escreve também salas.json (onde cada coisa fica), para recortar o balcão e montar as colisões.
import json, math, sys
try: import cairo
except ImportError: import cairocffi as cairo
SAI = sys.argv[1]; FW, FH = 3840, 2160; PAR = 236; ESP = 30; MURO = 40
def rgb(h, k=1.): return tuple(min(1, int(h[i:i + 2], 16) / 255 * k) for i in (0, 2, 4))
class D:
    def __init__(s, w, d):
        s.w, s.d = w, d; s.e = min((FW - 160) / (w + 2 * ESP), (FH - 130) / (PAR + 24 + d + MURO)); s.sf = cairo.ImageSurface(cairo.FORMAT_RGB24, FW, FH); s.c = c = cairo.Context(s.sf)
        c.set_source_rgb(*rgb('17130f')); c.paint(); s.ox = (FW - w * s.e) / 2; s.oy = (FH - (PAR + 24 + d + MURO) * s.e) / 2 + (PAR + 24) * s.e; c.translate(s.ox, s.oy); c.scale(s.e, s.e); c.set_line_join(cairo.LINE_JOIN_ROUND); s.L = {}
    def tr(s, cor, l=1.6, k=1.):
        s.c.set_source_rgb(*rgb(cor, k)); s.c.fill_preserve(); s.c.set_source_rgb(.07, .08, .10); s.c.set_line_width(l); s.c.stroke() if l else s.c.new_path()
    def r(s, x, y, w, h, cor, l=1.6, k=1.): s.c.rectangle(x, y, w, h); s.tr(cor, l, k)
    def p(s, P, cor, l=1.6, k=1.): s.c.move_to(*P[0]); [s.c.line_to(*q) for q in P[1:]]; s.c.close_path(); s.tr(cor, l, k)
    def li(s, x0, y0, x1, y1, l=1.2, cor='14161a'): s.c.set_source_rgb(*rgb(cor)); s.c.set_line_width(l); s.c.move_to(x0, y0); s.c.line_to(x1, y1); s.c.stroke()
    def arco(s, x, y, w, h, cor, l=1.6, k=1.): r = w / 2; s.c.move_to(x, y + h); s.c.line_to(x, y + r); s.c.arc(x + r, y + r, r, math.pi, 0); s.c.line_to(x + w, y + h); s.c.close_path(); s.tr(cor, l, k)
    def el(s, x, y, rx, ry, cor, l=1.6, k=1.): s.c.save(); s.c.translate(x, y); s.c.scale(rx, ry); s.c.new_sub_path(); s.c.arc(0, 0, 1, 0, 6.2832); s.c.restore(); s.tr(cor, l, k)
    # caixa: frente (w x h) com o pé em y, tampo de profundidade t
    def cx(s, x, y, w, h, t, frente, tampo): s.r(x, y - h, w, h, frente); s.r(x - 3, y - h - t, w + 6, t, tampo)
    def nota(s, n, *v): s.L.setdefault(n, []).append([round(q, 1) for q in v])
def concha(m, chao, parede, muro, porta):          # chão, parede do fundo, espessura dos muros e o vão da porta (centro e largura)
    w, d = m.w, m.d; m.r(0, 0, w, d, chao); m.r(0, -PAR, w, PAR, parede); m.r(0, -14, w, 14, muro, k=.8)
    m.r(-ESP, -PAR - 24, w + 2 * ESP, 24, muro); m.r(-ESP, -PAR, ESP, PAR + d + 0, muro, k=.9); m.r(w, -PAR, ESP, PAR + d, muro, k=.9)
    m.porta = porta; m.muro = muro; m.nota('porta', *porta); m.nota('sala', w, d)
def entrada(m):                                    # muro baixo da frente e a porta: por último, por cima do piso
    w, d, muro = m.w, m.d, m.muro; x, v = m.porta
    for a, b in ((-ESP, x - v / 2), (x + v / 2, w + ESP)): m.r(a, d - 12, b - a, 20, muro); m.r(a, d + 8, b - a, MURO - 8, muro, k=.72)
    for a in (x - v / 2 - 24, x + v / 2): m.r(a, d - 34, 24, 34, muro, k=1.1); m.r(a, d, 24, MURO, muro, k=.8)
    m.r(x - v / 2, d, v, MURO, 'c9b48a'); m.r(x - v / 2 + 8, d - 40, v - 16, 34, '8c3b32')
def tabuas(m, passo, cor='14161a'):
    y = passo
    while y < m.d: m.li(0, y, m.w, y, 1.); y += passo
    for i in range(int(m.d / passo) + 1):
        for x in range(60 + (i * 137) % 190, m.w, 230): m.li(x, i * passo, x, min(m.d, (i + 1) * passo), 1.)
def lajes(m, a, b, claro=None, escuro=None):
    for j in range(int(m.d / b) + 1):
        for i in range(-1, int(m.w / a) + 1):
            x0, x1 = max(0, i * a + (0 if claro else (j % 2) * a / 2)), min(m.w, (i + 1) * a + (0 if claro else (j % 2) * a / 2)); y0, y1 = j * b, min(m.d, (j + 1) * b)
            if x1 > x0 and y1 > y0: m.r(x0, y0, x1 - x0, y1 - y0, (claro if (i + j) % 2 else escuro) if claro else 'a39b8b', 1., 1 if claro else .94 + .08 * ((i * 7 + j * 5) % 3))
def vigas(m, X, cor='6b4326'):
    m.r(0, -PAR, m.w, 20, cor); m.r(0, -86, m.w, 12, cor)
    for x in X: m.r(x - 9, -PAR + 20, 18, PAR - 34, cor)
def janela(m, x, w=70, h=88, y=-196, arco=False):
    f = m.arco if arco else m.r; f(x - w / 2 - 8, y - 8, w + 16, h + 16, '6b4326'); f(x - w / 2, y, w, h, '8fb6cc'); m.li(x, y, x, y + h, 3); m.li(x - w / 2, y + h * .55, x + w / 2, y + h * .55, 3)
def estante(m, x, w, h, n, cor='8a5a34', t=16):    # prateleira vazia encostada na parede, com o pé no chão
    m.r(x, -h + 12, w, h, cor); a = (h - 22) / n; m.r(x - 4, -h + 12 - t, w + 8, t, cor, k=1.15)
    cols = max(1, round(w / 110)); b = (w - 8 - 8 * (cols - 1)) / cols
    for i in range(n):
        for c in range(cols): X = x + 4 + c * (b + 8); Y = -h + 18 + i * a; m.r(X, Y, b, a - 7, '3a271a'); m.r(X, Y + a - 17, b, 10, cor, 1.2, 1.2)
    m.nota('estante', x, w, h, n)
def balcao(m, x, y, w, frente='7a4a2a', tampo='b98249', h=58, t=34, paineis=0, vidro=False):
    m.cx(x, y, w, h, t, frente, tampo); n = paineis or max(2, round(w / 80)); a = w / n
    for i in range(n): m.r(x + i * a + 7, y - h + 11, a - 14, h - 20, 'a9d3e0' if vidro else frente, 1.2, 1 if vidro else 1.22)
    m.nota('balcao', x, y, w, h, t)
def coluna(m, x, y, r=24, h=232):
    m.r(x - r - 8, y - 16, 2 * r + 16, 20, 'cfc7b4'); m.r(x - r, y - h + 26, 2 * r, h - 42, 'ddd6c4'); m.r(x - r - 10, y - h + 4, 2 * r + 20, 24, 'cfc7b4'); m.r(x - r - 10, y - h - 14, 2 * r + 20, 18, 'e8e2d2'); m.nota('coluna', x, y, r, h)
S = {}
def salva(m, n): entrada(m); m.sf.write_to_png('%s/molde-%s.png' % (SAI, n)); S[n] = dict(e=m.e, ox=m.ox, oy=m.oy, **m.L)
# 1 loja de madeira: empório e padaria
m = D(900, 430); concha(m, 'b98a57', 'ece0c4', '6b4326', (210, 104)); tabuas(m, 36); vigas(m, (9, 300, 600, 891)); janela(m, 155, 84); estante(m, 322, 256, 176, 4); estante(m, 622, 250, 176, 4); balcao(m, 360, 196, 440); salva(m, 'loja-madeira')
# 2 loja de pedra: armas e alquimia
m = D(900, 430); concha(m, 'a39b8b', '8d887e', '6f6a62', (690, 104)); lajes(m, 90, 48)
for j in range(5):
    for i in range(10): x0 = max(0, i * 100 - (j % 2) * 50); m.r(x0, -PAR + j * 44.4, min(900, i * 100 + 100 - (j % 2) * 50) - x0, 44.4, '8d887e', 1., .92 + .07 * ((i * 3 + j * 5) % 3))
m.r(0, -14, 900, 14, '5a564f'); estante(m, 34, 250, 172, 4, '70482b'); janela(m, 806, 72, 92, -200, True)
for y in (-184, -134, -84): m.r(318, y, 400, 13, '70482b'); [m.r(334 + i * 47, y + 3, 7, 20, '3f4248', 1.2) for i in range(9)]
m.nota('ganchos', 318, -184, 400, 113); balcao(m, 96, 200, 420, '8d887e', '8a5a34', 60, 36); salva(m, 'loja-pedra')
# 3 loja fina: joias e alfaiate
m = D(900, 430); concha(m, 'b57f4c', 'f1e6cf', '8a5a34', (450, 116))
m.c.save(); m.c.rectangle(0, 0, 900, 430); m.c.clip()
for j in range(-1, 16):
    for i in range(-1, 16): x, y = i * 62, j * 31; m.p([(x, y), (x + 31, y + 15), (x + 31, y + 31), (x, y + 16)], 'b57f4c', 1., 1.04); m.p([(x + 31, y + 15), (x + 62, y), (x + 62, y + 16), (x + 31, y + 31)], 'b57f4c', 1., .92)
m.c.restore(); m.r(0, -78, 900, 66, '7d5030'); [m.r(8 + i * 74, -68, 60, 44, '7d5030', 1.2, 1.2) for i in range(12)]; m.r(0, -PAR, 900, 16, 'd9b25a'); m.r(0, -84, 900, 8, 'd9b25a')
for x in (120, 780): janela(m, x, 88, 112, -208, True)
for x in (232, 380, 528):
    m.arco(x - 6, -214, 152, 130, 'd9b25a'); m.arco(x + 4, -204, 132, 116, '4a3222'); [m.r(x + 4, -160 + 38 * i, 132, 8, '9c6b3e') for i in (0, 1)]; m.r(x + 4, -92, 132, 8, '9c6b3e'); m.nota('nicho', x + 4, -204, 132, 116)
m.r(250, 214, 400, 156, '2f4f86'); m.r(264, 226, 372, 132, 'd9b25a', 1.2); m.r(270, 231, 360, 122, '2f4f86', 1.2); m.nota('tapete', 250, 214, 400, 156); balcao(m, 236, 176, 428, '7d5030', 'd8c39a', 58, 34, 4, True); salva(m, 'loja-fina')
# 4 salão de madeira: bar e guilda
m = D(1360, 600); concha(m, 'a9774a', 'dccfae', '5c3a22', (520, 132)); tabuas(m, 40); m.r(0, -100, 1360, 88, '8d887e')
for j in range(2): [m.r(max(0, i * 90 - j * 45), -100 + j * 43, min(1360, i * 90 + 90 - j * 45) - max(0, i * 90 - j * 45), 43, '8d887e', 1., .92 + .07 * ((i * 5 + j) % 3)) for i in range(16) if i * 90 - j * 45 < 1360]
m.r(0, -14, 1360, 14, '5a564f'); m.r(0, -PAR, 1360, 20, '5c3a22'); m.r(0, -112, 1360, 12, '5c3a22'); [m.r(x - 10, -PAR + 20, 20, 104, '5c3a22') for x in (10, 500, 760, 1060, 1350)]
estante(m, 60, 400, 196, 4); janela(m, 630, 84, 84, -208); balcao(m, 60, 206, 430, '6b4326', 'a8713f', 60, 38)
m.r(800, -112, 220, 124, '9a948a'); m.r(790, -128, 240, 20, '6b4326'); m.p([(832, -128), (988, -128), (966, -PAR), (854, -PAR)], '9a948a', k=.94); m.arco(850, -88, 120, 98, '1d1512'); m.r(790, 10, 240, 16, '8d887e'); m.nota('lareira', 790, 26, 240, 236)
for i in range(9): m.r(1130, 158 - i * 33, 210, 17, 'b98249'); m.r(1130, 141 - i * 33, 210, 16, '7a4a2a')
m.p([(1112, 178), (1130, 178), (1130, -PAR), (1112, -PAR)], '6b4326'); m.r(1104, 96, 32, 84, '5c3a22'); m.nota('escada', 1112, 178, 230, 414); salva(m, 'salao-madeira')
# 5 salão nobre: banco
m = D(1360, 600); concha(m, 'd8d0be', 'd9d2c0', 'a89f8b', (680, 150)); lajes(m, 85, 50, 'e6dfcf', '8fa0b4')
for j in range(4): [m.r(max(0, i * 136 - (j % 2) * 68), -PAR + 22 + j * 50, min(1360, i * 136 + 136 - (j % 2) * 68) - max(0, i * 136 - (j % 2) * 68), 50, 'd9d2c0', 1., .96 + .04 * ((i + j) % 3)) for i in range(11) if i * 136 - (j % 2) * 68 < 1360]
m.r(0, -PAR, 1360, 22, 'd9b25a'); m.r(0, -22, 1360, 22, 'a89f8b'); [janela(m, x, 80, 126, -206, True) for x in (300, 680)]
m.r(1000, -196, 190, 196, 'a89f8b'); m.el(1095, -98, 82, 82, '6d747d'); m.el(1095, -98, 62, 62, '8a9199'); m.el(1095, -98, 16, 16, 'd9b25a'); [m.li(1095, -98, 1095 + 44 * math.cos(a * .785), -98 + 44 * math.sin(a * .785), 5, '4b5058') for a in range(8)]; m.nota('cofre', 1000, 0, 190, 196)
m.r(560, 230, 240, 362, '2f4f86'); m.r(574, 230, 8, 362, 'd9b25a', 1.); m.r(778, 230, 8, 362, 'd9b25a', 1.); m.nota('tapete', 560, 230, 240, 362)
balcao(m, 250, 200, 860, 'cfc7b4', 'efe9da', 62, 40, 8)
for x in (306, 566, 826): m.r(x, 38, 228, 78, '6b4326', k=1.1); [m.r(x + 12 + i * 21.4, 48, 5, 60, 'd9b25a', 1.) for i in range(10)]; m.r(x + 76, 84, 76, 32, '2b2018'); m.nota('guiche', x, 116, 228, 78)
[coluna(m, x, y) for x, y in ((110, 40), (1286, 40), (110, 470), (1250, 470))]; salva(m, 'salao-nobre')
json.dump(S, open(SAI + '/salas.json', 'w'))
