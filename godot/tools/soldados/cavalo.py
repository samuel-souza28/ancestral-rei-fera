# Cavaleiro montado (Free Mounted Knight, SovDigital; fora do git): galope em 6 quadros e 1 parado, 8 direções; e os suportes de armas do quartel. Mesmo formato de atlas dos soldados, sem máscara.
import sys, json, cv2, numpy as np; sys.path[:0] = ['tools/soldados', '/home/claude/sr']; from sr import *; from folhas_base import espalha
B = '/home/claude/batalha_zip/medieval-battle-demo/'; P = B + 'free-mounted-knight/characters/mounted-knight/sheets/'; W, H = 409, 330; ESC = 1.35; S = sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth')
def grande(f, w, h):
    al = f[..., 3]; up = x4(S, espalha(f[..., :3].astype(np.float32), al).clip(0, 255).astype(np.uint8)).clip(0, 255); ua = cv2.resize(al.astype(np.float32), None, fx=4, fy=4, interpolation=cv2.INTER_CUBIC); ua = np.clip((cv2.GaussianBlur(ua, (0, 0), 1.6) - 88) * 1.9, 0, 255); p = cv2.resize(up, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32); a = cv2.resize(ua, (w, h), interpolation=cv2.INTER_AREA)
    dt = cv2.distanceTransform((np.pad(a, 1) > 110).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]; p *= 1 - .35 * np.clip((2.4 - dt) / 1.2, 0, 1)[..., None]; return np.dstack([p, a])
for n, f in (('sold_lancas', 'free-castle-courtyard/props/setpieces/weapon-rack.png'), ('sold_machados', 'free-barbarian-camp/props/setpieces/weapon-rack.png')):
    i = cv2.imread(B + f, -1); i = np.pad(i, ((4, 4), (4, 4), (0, 0))); q = grande(i, round(i.shape[1] * 1.75), round(i.shape[0] * 1.75)); q[..., :3] = espalha(q[..., :3], q[..., 3], 8); cv2.imwrite(f'assets/reino/{n}.webp', q.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100]); print(n, q.shape, flush=True)
run = cv2.imread(P + 'run.png', -1); idle = cv2.imread(P + 'idle.png', -1); L = []
pe = [np.where(idle[d * H:d * H + H, :W, 3].max(1) > 128)[0][-1] for d in range(8)]; print('pe', pe)
for d in range(8):
    for s, t in [(run, t) for t in range(0, 12, 2)] + [(idle, 0)]:
        f = s[d * H:d * H + H, t * W:t * W + W]; ys, xs = np.where(f[..., 3] > 24); y0, y1, x0, x1 = max(0, ys.min() - 3), min(H, ys.max() + 4), max(0, xs.min() - 3), min(W, xs.max() + 4); w, h = 2 * round((x1 - x0) * ESC / 2), 2 * round((y1 - y0) * ESC / 2); L.append((grande(f[y0:y1, x0:x1], w, h), x0, y0, w, h))
    print(d, flush=True)
LARG = 3000; x = y = alt = 0; pos = {}
for i in sorted(range(len(L)), key=lambda i: -L[i][4]):
    w, h = L[i][3:]
    if x + w + 2 > LARG: x = 0; y += alt + 2; alt = 0
    pos[i] = (x, y); x += w + 2; alt = max(alt, h)
C = np.zeros((2 * ((y + alt + 3) // 2), LARG, 4), np.float32); Q = []
for i, (q, x0, y0, w, h) in enumerate(L): X, Y = pos[i]; C[Y:Y + h, X:X + w] = q; Q.append([X, Y, w, h, round((x0 - W / 2) * ESC, 1), round((y0 - 302.4) * ESC, 1)])
C[..., :3] = espalha(C[..., :3], C[..., 3], 8); cv2.imwrite('assets/reino/sold_cavalo.webp', C.clip(0, 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100]); json.dump(dict(esc=ESC, n=7, q=Q), open('data/reino_cavalo.json', 'w'), separators=(',', ':')); print(C.shape)
