# Mobília e produtos dos comércios: recorta as folhas do Gemini (tools/reino_mobilia/*.jpg, feitas sobre reino_mobilia_molde.py) e diz onde cada peça fica no salão.
# Gera assets/reino/mob_<comércio>.webp e data/reino_mobilia.json. As folhas menores usam a ampliação do restaurador (/tmp/mob4_*.png), se houver.
import cv2, json, os, sys, numpy as np
M = json.load(open('tools/reino_mobilia/mobilia.json')); E = 2.       # px por px do mundo
# prateleiras de cada salão: [x do meio, y da tábua, escala]
MAD = [[x, y, .88] for y in (-129, -90, -52, -12) for x in (387, 513, 685, 808)]
PED = [[x, y, .88] for y in (-128, -90, -51, -14) for x in (97, 220)]
FIN = [[x, y, .72 if y == -158 else .92] for y in (-158, -120, -85) for x in (303, 451, 599)]
SAL = [[x, y, .74] for y in (-144, -100, -56, -14) for x in (111, 210, 310, 410)]
# estante: fileiras na ordem das prateleiras; balcao: [fileira, x, y, escala]; chao: [peça, x, y] com colisão; parede: [peça, x, y]; peça de outra folha: 'bar:0'
L = dict(
 emporio=dict(lugar=MAD, estante=[0, 1, 7, 11, 8, 3, 10, 9, 5, 0, 2, 1, 10, 4, 6, 3], balcao=[[3, 420, 123, .9], ['m4', 745, 124, .8]], parede=[], chao=[[6, 62, 52], [2, 160, 50], [1, 258, 62], [5, 862, 405], [0, 862, 262], [3, 600, 345], [7, 745, 412], [1, 430, 408]]),
 padaria=dict(lugar=MAD, estante=[5, 9, 3, 4, 0, 2, 1, 5, 10, 0, 2, 11, 6, 1, 8, 6], balcao=[[2, 420, 123, .9], [7, 745, 123, .9]], parede=[], chao=[[0, 228, 62], [3, 66, 46], [4, 862, 262], [1, 600, 345], [2, 440, 408], [5, 735, 412], [6, 862, 408]]),
 armas=dict(lugar=PED, estante=[0, 1, 5, 2, 3, 4, 9, 11], balcao=[[3, 155, 125, .9], [1, 455, 125, .9]], parede=[[3, 337, -170], [4, 384, -170], [6, 436, -170], [3, 478, -170], [4, 525, -170], [6, 577, -170], [3, 619, -170], [4, 666, -170], [5, 525, -72], [5, 619, -72]], chao=[[2, 400, 40], [0, 786, 42], [1, 862, 52], [7, 76, 404], [8, 210, 412], [9, 858, 300]]),
 alquimia=dict(lugar=PED, estante=[1, 0, 2, 3, 4, 5, 6, 0], balcao=[[0, 155, 125, .9], ['m7', 455, 125, .8]], parede=[[4, 384, -170], [4, 525, -170], [4, 648, -170], [4, 454, -70], [4, 590, -70]], chao=[[0, 620, 78], [1, 440, 48], [5, 775, 44], [3, 856, 62], [2, 190, 350], [3, 66, 408], [6, 858, 402]]),
 joias=dict(lugar=FIN, estante=[0, 3, 1, 2, 5, 6, 4, 0, 2], balcao=[[1, 300, 104, .9], [3, 600, 104, .9]], vidro=[2, 3, 6, 3], parede=[], chao=[[2, 62, 48], [5, 196, 38], [5, 704, 38], [6, 846, 48], [3, 770, 44], [0, 110, 290], [1, 790, 290], [4, 112, 410], [7, 784, 412]]),
 alfaiate=dict(lugar=FIN, estante=[0, 2, 1, 3, 4, 5, 1, 0, 3], balcao=[[3, 300, 104, .9], [1, 600, 104, .9]], vidro=[5, 4, 3, 5], parede=[], chao=[[4, 64, 42], [7, 142, 46], [5, 775, 42], [0, 84, 296], [1, 164, 310], [2, 812, 292], [6, 104, 412], [3, 778, 412]]),
 bar=dict(lugar=SAL, estante=[3, 1, 11, 3, 1, 0, 8, 10, 2, 4, 7, 2, 5, 0, 2, 6], balcao=[[0, 130, 130, .9], [3, 425, 130, .9]], parede=[[6, 740, -96]], chao=[[4, 604, 52], [5, 706, 46], [3, 880, 254], [2, 880, 312], [3, 880, 356], [0, 160, 400], [1, 74, 402], [1, 246, 402], [0, 330, 530], [1, 244, 532], [1, 416, 532], [0, 760, 510], [1, 674, 512], [1, 846, 512], [0, 1060, 540], [1, 974, 542], [1, 1146, 542], [5, 1270, 560]]),
 guilda=dict(lugar=SAL, estante=[0, 1, 5, 4, 7, 10, 9, 8, 6, 2, 3, 0, 3, 11, 5, 2], balcao=[[1, 130, 130, .9], [5, 425, 130, .9]], parede=[[3, 748, -118], [2, 1072, -150]], chao=[[0, 620, 34], [1, 820, 350], [6, 820, 398], ['bar:0', 210, 440], ['bar:1', 124, 442], ['bar:1', 296, 442], [4, 80, 566], [5, 1010, 566], [4, 1160, 566], [6, 330, 566], [5, 1262, 500]]),
 banco=dict(lugar=[], estante=[], balcao=[], parede=[[7, 575, -138], [7, 990, -600]], chao=[[3, 195, 28], [3, 818, 26], [3, 896, 26], [1, 1070, 66], [0, 1200, 66], [5, 500, 300], [5, 860, 300], [2, 1130, 340], [4, 300, 400], [4, 300, 540], [4, 1000, 540], [6, 56, 578], [6, 1304, 578]]))
L['banco']['parede'].pop()
def abre(n):
    p = '/tmp/mob4_%s.png' % n; i = cv2.imread(p) if os.path.exists(p) else cv2.resize(cv2.imread('tools/reino_mobilia/%s.jpg' % n), (3840, 2160), interpolation=cv2.INTER_CUBIC)
    f = i.astype(np.float32); b, g, r = cv2.split(f); m = np.clip((np.minimum(r, b) - g) / 255, 0, 1); mn = np.minimum(r, b); m = np.maximum(m, np.clip((mn - g) / np.maximum(np.maximum(r, b), 1), 0, 1) * (mn > 80) * (np.abs(r - b) < 70)); a = 1 - np.clip((m - .14) / .66, 0, 1)
    # roxo e rosa de verdade (cristais, tecidos) ficam: só é fundo o magenta ligado ao fundo puro
    puro = (m > .74).astype(np.uint8); perto = cv2.dilate(puro, np.ones((13, 13))); a = np.where(perto > 0, a, 1.); c = (f - np.float32([255, 0, 255]) * (1 - a[..., None])) / np.maximum(a[..., None], .2); c = np.clip(c, 0, 255)
    bei = cv2.dilate(puro, np.ones((9, 9))) > 0; ex = np.clip(np.minimum(c[..., 2], c[..., 0]) - c[..., 1] - 18, 0, 255) * bei; c[..., 0] -= ex; c[..., 2] -= ex
    if n == 'banco': z = cv2.dilate(((np.minimum(c[..., 2], c[..., 0] * 1.25) - c[..., 1] > 48) & (c[..., 1] < 110)).astype(np.uint8), np.ones((3, 3))) * (np.minimum(c[..., 2], c[..., 0] * 1.25) - c[..., 1] > 22); c = np.where(z[..., None] > 0, np.float32([26, 58, 92]), c)      # rosa preso entre as barras de ouro vira sombra
    return np.dstack([c * a[..., None], a * 255])
def peca(p, x, y, w, sobe, e):                       # recorte e âncora no pé, em px da folha final
    x0, x1, y0, y1 = max(0, int(x - w / 2)), min(3840, int(x + w / 2)), max(0, int(y - sobe)), min(2160, int(y + 60)); q = p[y0:y1, x0:x1]
    _, L_, st, ce = cv2.connectedComponentsWithStats((q[..., 3] > 30).astype(np.uint8)); ok = [k for k in range(1, len(st)) if st[k, 4] > 60]; u = np.isin(L_, ok); q = q * u[..., None]
    ys, xs = np.where(u); a, b, c, d = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1; q = q[c:d, a:b]; W, H = max(2, round((b - a) * e)), max(2, round((d - c) * e)); q = cv2.resize(q, (W, H), interpolation=cv2.INTER_AREA); return q, (x - x0 - a) * e, (y - y0 - c) * e
def solta(q): a = q[..., 3:]; return np.dstack([np.clip(np.where(a > 0, q[..., :3] * 255 / np.maximum(a, 1), 0), 0, 255), np.clip(a, 0, 255)]).round().astype(np.uint8)
if __name__ == '__main__':
    AB = {n: abre(n) for n in L}; J = {}
    for n, l in L.items():
        usa = {}
        def quer(k):
            if k not in usa:
                de, i = (k.split(':') if ':' in str(k) else (n, k)); i = str(i)
                if i[0] == 'f': f = M[de]['fileiras'][int(i[1:])]; usa[k] = peca(AB[de], f[1], f[2], 636, 215, E / 5.2)
                else: f = M[de]['moveis'][int(i.lstrip('m'))]; usa[k] = peca(AB[de], f[1], f[2], f[3] * 4 + 72, 860, E / 4)
            return k
        T = [[quer('f%d' % i), *l['lugar'][j]] for j, i in enumerate(l['estante'])]
        BL = [[quer(b[0] if str(b[0])[0] == 'm' else 'f%d' % b[0]), *b[1:]] for b in l['balcao']]
        def nm(k): return k.replace(':', ':m') if ':' in str(k) else 'm%d' % k
        PA = [[quer(nm(p[0])), p[1], p[2], 1.] for p in l['parede']]
        # na parede, y é o topo da peça
        VI = [[quer('f%d' % i), 291 + 105.5 * j, 164, .66] for j, i in enumerate(l.get('vidro', []))]
        CH = [[quer(nm(p[0])), p[1], p[2]] for p in l['chao']]
        ordem = sorted(usa, key=lambda k: -usa[k][0].shape[0]); x = y = h = 0; W = 1024; pos = {}
        for k in ordem:
            q = usa[k][0]
            if x + q.shape[1] + 4 > W: x = 0; y += h + 4; h = 0
            pos[k] = (x, y); x += q.shape[1] + 4; h = max(h, q.shape[0])
        o = np.zeros((y + h, W, 4), np.float32)
        for k in ordem: q = usa[k][0]; o[pos[k][1]:pos[k][1] + q.shape[0], pos[k][0]:pos[k][0] + q.shape[1]] = q
        cv2.imwrite('assets/reino/mob_%s.webp' % n, solta(o), [cv2.IMWRITE_WEBP_QUALITY, 97])
        J[n] = dict(pecas={k: [*pos[k], usa[k][0].shape[1], usa[k][0].shape[0], round(usa[k][1], 1), round(usa[k][2], 1)] for k in ordem}, estante=T, balcao=BL, parede=PA, vidro=VI, chao=CH); print(n, o.shape, len(usa))
    json.dump(J, open('data/reino_mobilia.json', 'w'))
