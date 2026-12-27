# Animações dos soldados (Free Knight, SovDigital; fora do git): caminhada (6 passos de verdade; os outros 6 do pacote são borrões), golpe, dano e queda, nas 8 direções.
# A cor vem do cavaleiro sem tinta: a máscara do pacote só vale onde o pano é creme, então o elmo nunca mancha de azul. Quadros recortados e empilhados num atlas.
# -> assets/reino/sold_<anim>.webp, sold_<anim>_m.png e data/reino_soldados_anim.json {anim: {n, q: [[x, y, w, h, ox, oy, topo_x, topo_y] por direção e quadro]}} em px do atlas; o pé fica em (0,0)
import sys, json, cv2, numpy as np; sys.path[:0] = ['tools/soldados', '/home/claude/sr']; from sr import *
from folhas_base import espalha
K = '/home/claude/soldados_zip/'; W, H = 232, 246; ESC = float(sys.argv[1]) if len(sys.argv) > 1 else 1.7
QUAL = dict(anda=('walk', [0, 2, 4, 6, 8, 10]), golpe=('attack_smooth', [0, 1, 3, 4, 5, 6, 8, 10]), dano=('hurt', [1, 2, 4]), cai=('death', [1, 2, 3, 4, 5]))
S = sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth'); J = {}
def pinta(base, azul, m):                            # azul só onde a máscara manda E o pano é claro e quente; aço é cinza
    b = base[..., :3].astype(np.float32); mx, mn = b.max(2), b.min(2); sat = (mx - mn) / np.maximum(mx, 1); quente = b[..., 2] - b[..., 0]
    q = np.clip((quente - 8) / 14, 0, 1) * np.clip((mx - 40) / 40, 0, 1); q = cv2.GaussianBlur(q, (0, 0), 1.); k = np.clip(m[..., 2].astype(np.float32) / 255 * np.clip(q * 1.6, 0, 1), 0, 1)
    return b * (1 - k[..., None]) + azul[..., :3].astype(np.float32) * k[..., None], k
for nome, (arq, quais) in QUAL.items():
    b = cv2.imread(K + f'characters/knight/sheets/{arq}.png', -1); az = cv2.imread(K + f'ColourVariations/blue/knight/sheets/{arq}.png', -1); mk = cv2.imread(K + f'ColourVariations/recolour_masks/knight/{arq}.png', -1); L = []
    for d in range(8):
        for t in quais:
            c = (slice(d * H, d * H + H), slice(t * W, t * W + W)); B, A_, M_ = b[c], az[c], mk[c]; al = B[..., 3]; ys, xs = np.where(al > 24); y0, y1, x0, x1 = max(0, ys.min() - 3), min(H, ys.max() + 4), max(0, xs.min() - 3), min(W, xs.max() + 4); g = (slice(y0, y1), slice(x0, x1)); cor, k = pinta(B[g], A_[g], M_[g]); al = al[g]
            up = x4(S, espalha(cor, al).clip(0, 255).astype(np.uint8)).clip(0, 255); ua = cv2.resize(al.astype(np.float32), None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC); ua = np.clip((cv2.GaussianBlur(ua, (0, 0), 1.6) - 88) * 1.9, 0, 255); w, h = 2 * round((x1 - x0) * ESC / 2), 2 * round((y1 - y0) * ESC / 2)
            p = cv2.resize(up, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32); a = cv2.resize(ua, (w, h), interpolation=cv2.INTER_AREA); r = np.clip(cv2.resize(k, (w, h), interpolation=cv2.INTER_CUBIC), 0, 1); mx, mn = p.max(2), p.min(2); sat = (mx - mn) / np.maximum(mx, 1); aco = np.clip((.34 - sat) / .16, 0, 1) * np.clip((mx - 34) / 40, 0, 1) * (1 - np.clip(r * 1.5, 0, 1)); aco = cv2.GaussianBlur(aco, (0, 0), 1.)
            dt = cv2.distanceTransform((np.pad(a, 1) > 110).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]; p *= 1 - .35 * np.clip((2.4 - dt) / 1.2, 0, 1)[..., None]; yy, xx = np.where(a > 150)
            L.append((d, t, p, a, r, aco, x0, y0, w, h))
    # empilha em fileiras
    LARG = 2040; x = y = alt = 0; Q = []; ordem = sorted(range(len(L)), key=lambda i: -L[i][9]); pos = {}
    for i in ordem:
        w, h = L[i][8:10]
        if x + w + 2 > LARG: x = 0; y += alt + 2; alt = 0
        pos[i] = (x, y); x += w + 2; alt = max(alt, h)
    HT = 2 * ((y + alt + 3) // 2); C = np.zeros((HT, LARG, 4), np.float32); KK = np.zeros((HT, LARG, 3), np.float32)
    for i, (d, t, p, a, r, aco, x0, y0, w, h) in enumerate(L):
        X, Y = pos[i]; C[Y:Y + h, X:X + w] = np.dstack([p, a]); KK[Y:Y + h, X:X + w] = np.dstack([0 * a, aco * 255 * (a > 20), r * 255]); Q.append([X, Y, w, h, round((x0 - 116) * ESC, 1), round((y0 - 206) * ESC, 1)])
    C[..., :3] = espalha(C[..., :3], C[..., 3], 8); cv2.imwrite(f'assets/reino/sold_{nome}.webp', C.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100]); cv2.imwrite(f'assets/reino/sold_{nome}_m.png', cv2.resize(KK, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).round().astype(np.uint8))
    J[nome] = dict(n=len(quais), q=Q); print(nome, C.shape, flush=True)
json.dump(dict(esc=ESC, **J), open('data/reino_soldados_anim.json', 'w'), separators=(',', ':'))
