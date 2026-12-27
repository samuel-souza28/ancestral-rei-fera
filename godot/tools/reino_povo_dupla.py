# Folhas em dupla: dois cidadãos parados por folha, um em cima e outro embaixo, cada um nas cinco vistas (S, SE, L, NE, N). Molde plano 3840x2160 para o Gemini pintar; depois cada fileira vira a imagem de partida do vídeo.
# Uso: reino_povo_dupla.py <pasta>
import sys; _a = sys.argv[:]; sys.path.insert(0, 'tools'); import math, reino_povo_anda as A, reino_povo_molde as R
from reino_povo_molde import cairo, POVO
DUPLAS = [('nico', 'teo'), ('mila', 'caio'), ('livia', 'rosa'), ('damiao', 'celeste'), ('tomas', 'marta'), ('bento', 'kael'), ('nina', 'valdemar'), ('otaviano', 'helena'), ('aurora', 'cassio'), ('silvano',)]
def linha(c, q, y0, alt):
    top = 1.0 + (.17 if q.get('orelha', [''])[0] == 'coelho' else .10 if 'orelha' in q or q.get('chapeu') or q['cab'][0] == 'coque_alto' else .05); e = min((alt - 130) / (top + .04), 900)
    for d in range(5):
        x, y = 384 + 768 * d, y0 + alt / 2 + e * top / 2; dd, esp, P = A.pose(q, d, .8, 'parado'); b = R.B(q, dd); a = b.A
        for p in P:
            nm, (px, py), g, l, fl = p[:5]; c.save(); c.translate(x + px * e, y - py * e); c.rotate(-g if nm not in ('tronco', 'cabeca') else g); fl and c.scale(-1, 1); c.scale(1, l); D2 = R.D(c, 0, 0, e); D2.lw = 5
            if nm == 'tronco': D2.o = (0, a['hip'] * e); b.tronco(D2)
            elif nm == 'cabeca': D2.o = (0, a['sh'] * e); b.cabeca(D2)
            elif nm == 'objeto': R.objeto(D2, q['obj'], q)
            else: getattr(b, nm)(D2)
            c.restore()
if __name__ == '__main__':
    for k, du in enumerate(DUPLAS, 1):
        H = 2160; sf = cairo.ImageSurface(cairo.FORMAT_RGB24, 3840, H); c = cairo.Context(sf); c.set_source_rgb(1, 0, 1); c.paint()
        for j, n in enumerate(du): linha(c, POVO[n], j * 1080 if len(du) == 2 else 540, 1080)
        sf.write_to_png('%s/folha-%02d-%s.png' % (_a[1], k, '-'.join(du))); print(k, du)
