# Anda e corre com os bonecos do povo: a mesma conta que o jogo vai usar. pose() devolve as peças na ordem de desenhar, cada uma com o ponto da junta, o giro e o esticado.
# Uso: reino_povo_anda.py <pasta>: faz os quadros de prévia com o desenho do molde (povo_%03d.png e criancas_%03d.png).
import math, sys, os
sys.path.insert(0, 'tools'); _a = sys.argv; import reino_povo_molde as R; from reino_povo_molde import cairo, B, D, POVO, AGE, K
def pose(q, d8, fase, modo='anda'):                  # d8: 0 S, 1 SE, 2 L, 3 NE, 4 N, 5 NO, 6 O, 7 SO. fase: 0 a 2 pi por passada
    d = d8 if d8 <= 4 else 8 - d8; b = B(q, d); A = b.A; ido = q['a'] == 'v'; c1, c2 = A['hip'] - A['kn'], A['kn'] - A['an']; saia = q['r'] in ('vestido', 'manto'); o = {}
    amp, base, k0, k1 = dict(anda=(.40 if not saia else .30, .0, .10, .80), corre=(.78 if not saia else .55, .16, .30, 1.45), parado=(0, 0, .0, 0))[modo]; amp *= .62 if ido else 1
    V = lambda th: (math.sin(th) * b.s, -math.cos(th) - K * math.sin(th) * b.k)                       # membro que balança para a frente, visto da câmera
    per = {}; alt = []
    for e in (-1, 1):
        f = fase + (0 if e < 0 else math.pi); th = base * (.5 if modo == 'corre' else 0) + amp * math.sin(f); fl = k0 + k1 * max(0, math.cos(f + (.35 if modo == 'corre' else .1))) ** 1.4; per[e] = (th, th - fl); alt.append(c1 * math.cos(th) + c2 * math.cos(th - fl))
    sobe = max(alt) - (c1 + c2) + (.050 * max(0, abs(math.sin(fase + .5)) - .25) if modo == 'corre' else 0)     # o pé de apoio fica sempre no chão
    resp = .003 * math.sin(fase) if modo == 'parado' else 0; ginga = .010 * math.sin(fase) * b.k * (modo != 'parado'); inc = (dict(anda=.035, corre=.20, parado=0)[modo] + (.09 if ido else 0)) * b.s
    P = []
    def tron(p):                                     # ponto do tronco depois da inclinação e do balanço
        x, y = p; x += ginga; dy = y - A['hip']; return x + dy * math.sin(inc), A['hip'] + dy * math.cos(inc) + sobe + (resp if y > A['hip'] + .1 else 0)
    def memb(nomes, L, p, T, flip, ab=0, dentro=0):
        x, y = p; r = []
        for nm, l, th in zip(nomes, L, T): vx, vy = V(th); vx += ab * abs(vy) + (dentro if nm == 'ante' else 0); n = math.hypot(vx, vy); r.append((nm, (x, y), math.atan2(vx, -vy), max(.55, min(1.25, n)), flip)); x += l * vx; y += l * vy
        return r, (x, y), r[-1][2]
    lg = d in (0, 4); per_, bra, per_a = {}, {}, {}
    for e in (-1, 1):
        x, y, z = b.quadril(e); flip = lg and e * b.k > 0; per_[e] = memb(('coxa', 'perna'), (c1, c2), (x + ginga, y + sobe), per[e], flip)[0]
        x, y, z = b.ombro(e); f = fase + (math.pi if e < 0 else 0); a = dict(anda=.38, corre=.80, parado=0)[modo] * math.sin(f) * (.7 if ido else 1); cot = dict(anda=.22 + .14 * math.sin(f), corre=1.28, parado=.08)[modo]
        if modo == 'corre': a = -.24 + .58 * math.sin(f)                                              # corrida: cotovelo sempre dobrado; o braço vai mais para trás do que para a frente
        if q['obj'] and e < 0 and modo != 'corre' and q['obj'] not in ('cesta', 'leite', 'graveto', 'estilingue'): a *= .35; cot += .55 if q['obj'] not in ('enxada', 'bengala', 'cavalinho') else .30
        bra[e] = memb(('braco', 'ante'), (A['l1'], A['l2']), tron((x, y)), (a + inc * 0, a + cot), flip, ((.30 if q.get('larga') else .20 if saia else .14) if lg else .06) * e * b.k, (-.30 * e * b.k * max(0, math.sin(a + cot)) if modo == 'corre' else 0)); per_a[e] = a + cot
    fr = sorted((-1, 1), key=lambda e: b.ombro(e)[2]) if not lg else sorted((-1, 1), key=lambda e: math.sin(per[e][0]) * b.k)
    mao = lambda e: (bra[e][1][0] + A['mao'] * .8 * math.sin(bra[e][2]), bra[e][1][1] - A['mao'] * .8 * math.cos(bra[e][2]))
    obj = ('objeto', mao(-1), (bra[-1][2] * .35 + (.5 if q['obj'] in ('florete',) else 0)) if q['obj'] not in ('enxada', 'vara', 'bengala', 'bastao', 'cavalinho', 'cesta', 'leite', 'roupa') else .04 * math.sin(fase), 1, False)
    bal = .05 * math.sin(fase * 1 - .6) * (saia or bool(q.get('capa'))) * (modo != 'parado'); T = ('tronco', (ginga, A['hip'] + sobe), inc, 1 + resp * 2, False, bal); C = ('cabeca', tron((0, A['sh'])), inc * .45 + .02 * math.sin(fase * 2) * (modo != 'parado') * b.s, 1, False)
    if lg and modo == 'corre':                       # antebraço que vai para a frente: de costas passa por trás do tronco, de frente passa por cima de tudo
        fre = [bra[e][0][1] for e in (-1, 1) if per_a[e] > .75]; tras = [bra[e][0][1] for e in (-1, 1) if per_a[e] <= .75]; cima = [bra[e][0][0] for e in (-1, 1)]
        P = per_[fr[0]] + per_[fr[1]] + (fre if d == 4 else []) + (tras if d == 0 else []) + [T] + (tras if d == 4 else []) + cima + [C] + (fre if d == 0 else [])
    elif lg: P = per_[fr[0]] + per_[fr[1]] + [T] + ([obj] if d == 4 else []) + bra[-1][0] + bra[1][0] + [C] + ([obj] if d == 0 else [])
    else: P = (([obj] if fr[0] < 0 else []) + bra[fr[0]][0]) + per_[fr[0]] + per_[fr[1]] + [T, C] + ([obj] if fr[1] < 0 else []) + bra[fr[1]][0]
    return d, d8 > 4, P
def desenha(c, x, y, e, q, d8, fase, modo, cara='', tem_obj=True):
    d, esp, P = pose(q, d8, fase, modo); b = B(q, d); A = b.A; c.save(); c.translate(x, y); esp and c.scale(-1, 1)
    c.save(); c.scale(1, .32); c.set_source_rgba(0, 0, 0, .22); c.arc(0, 0, .17 * e * q['g'] ** .5, 0, 6.2832); c.fill(); c.restore()
    for p in P:
        nm, (px, py), g, l, fl = p[:5]
        if nm == 'objeto' and (not tem_obj or modo == 'corre'): continue
        c.save(); c.translate(px * e, -py * e); c.rotate(-g if nm not in ('tronco', 'cabeca') else g); fl and c.scale(-1, 1); c.scale(1, l); D2 = D(c, 0, 0, e); D2.lw = max(1.1, e / 150)
        if nm == 'tronco': c.transform(cairo.Matrix(1, 0, p[5], 1, 0, 0)); D2.o = (0, A['hip'] * e); b.tronco(D2)
        elif nm == 'cabeca': D2.o = (0, A['sh'] * e); b.cabeca(D2, cara)
        elif nm == 'objeto': R.objeto(D2, q['obj'], q)
        else: getattr(b, nm)(D2)
        c.restore()
    c.restore()
if __name__ == '__main__':
    S = _a[1]; N = 18; os.makedirs(S, exist_ok=True); ids = list(POVO)
    def quadro(nome, lista, cols, cw, ch, e0, modo):
        rows = -(-len(lista) // cols)
        for f in range(8 * N):
            sf = cairo.ImageSurface(cairo.FORMAT_RGB24, cols * cw, rows * ch); c = cairo.Context(sf); c.set_source_rgb(.80, .84, .74); c.paint(); d8 = f // N
            for i, n in enumerate(lista): q = POVO[n]; desenha(c, (i % cols + .5) * cw, (i // cols + 1) * ch - 16, e0 * q['h'] / 100, q, d8, 6.2832 * (f / N + i * .13), modo, 'pisca' if (f + i * 7) % 60 < 3 else '')
            sf.write_to_png('%s/%s_%03d.png' % (S, nome, f))
    quadro('povo', ids, 7, 130, 172, 112, 'anda'); quadro('criancas', [n for n in ids if POVO[n]['grupo'] == 'c'], 6, 150, 190, 150, 'corre')
