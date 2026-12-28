"""Botão da jukebox (1.2.7): o vidro limpo do botão de conversa (como btn_rede/btn_vara em tools/btn_conversa.py) com a
notinha dourada de assets/reino/jukebox/notas.png. Gera assets/hud/btn_musica.png e btn_musica_press.png."""
import cv2, numpy as np
yy, xx = np.mgrid[0:160, 0:160]; d = np.hypot(xx - 80, yy - 80)
n = cv2.imread('assets/reino/jukebox/notas.png', -1).astype(np.float32)[:, :160]
n[..., :3] *= n[..., 3:] / 255; l = 98; n = cv2.resize(n, (l, l), interpolation=cv2.INTER_AREA); c = np.zeros((160, 160, 4), np.float32); c[31:31 + l, 33:33 + l] = n
for suf in ('', '_press'):
    m = cv2.imread('assets/hud/btn_magic%s.png' % suf, -1); r = cv2.imread('assets/hud/btn_run%s.png' % suf, -1)
    L = lambda i: i[..., :3].max(2).astype(int); v = np.where((L(r) < L(m))[..., None], r, m); z = ((d < 47) & ~((xx < 72) & (yy < 58))).astype(np.uint8)
    o = np.where((d < 50)[..., None], v, m).astype(np.uint8); o[..., :3] = cv2.inpaint(o[..., :3].copy(), z, 5, cv2.INPAINT_TELEA); k = cv2.GaussianBlur(z.astype(np.float32), (0, 0), 1.5)[..., None]; o = cv2.GaussianBlur(o, (0, 0), 5) * k + o * (1 - k)
    o2 = cv2.GaussianBlur(o, (0, 0), 15); k2 = cv2.GaussianBlur((d < 42).astype(np.float32), (0, 0), 3)[..., None]; o[..., :3] = (o2 * k2 + o * (1 - k2))[..., :3] if suf else o[..., :3]
    sh = cv2.GaussianBlur(np.roll(c[..., 3], (3, 2), (0, 1)), (0, 0), 2.0)[..., None] / 255 * .55; p = o.copy(); p[..., :3] = p[..., :3] * (1 - sh); p[..., :3] = c[..., :3] + p[..., :3] * (1 - c[..., 3:] / 255)
    cv2.imwrite(f'assets/hud/btn_musica{suf}.png', p.clip(0, 255).round().astype(np.uint8))
