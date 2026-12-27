# Botão de conversa da cidade: o mesmo aro e o mesmo vidro do botão de magia, com um balão de três pontinhos. Gera assets/hud/btn_talk.png e btn_talk_press.png.
import cv2, numpy as np
try: import cairo
except ImportError: import cairocffi as cairo
def balao(n=160, e=4):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n * e, n * e); c = cairo.Context(s); c.scale(e, e); c.set_line_join(cairo.LINE_JOIN_ROUND)
    def forma(dx=0, dy=0):
        x0, y0, x1, y1, r = 43 + dx, 50 + dy, 117 + dx, 97 + dy, 19; c.new_path(); c.arc(x1 - r, y0 + r, r, -1.5708, 0); c.arc(x1 - r, y1 - r, r, 0, 1.5708); c.line_to(80 + dx, y1); c.curve_to(74 + dx, y1 + 6, 66 + dx, y1 + 12, 56 + dx, y1 + 14); c.curve_to(61 + dx, y1 + 8, 62 + dx, y1 + 4, 61 + dx, y1); c.arc(x0 + r, y1 - r, r, 1.5708, 3.1416); c.arc(x0 + r, y0 + r, r, 3.1416, 4.7124); c.close_path()
    forma(1.5, 3); c.set_source_rgba(0, 0, 0, .38); c.fill()
    g = cairo.LinearGradient(0, 50, 0, 108); g.add_color_stop_rgb(0, 1, .965, .86); g.add_color_stop_rgb(.6, .955, .86, .68); g.add_color_stop_rgb(1, .80, .64, .43); forma(); c.set_source(g); c.fill_preserve(); c.set_source_rgb(.17, .10, .06); c.set_line_width(3.4); c.stroke()
    c.set_line_width(2.2); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_source_rgba(1, 1, 1, .85); c.arc(63.5, 70.5, 15.5, 3.4, 4.6); c.stroke(); c.move_to(70, 54.6); c.line_to(92, 54.6); c.stroke()
    for x in (62, 80, 98):
        c.arc(x, 74.6, 5.6, 0, 6.2832); c.set_source_rgb(.17, .10, .06); c.fill(); c.arc(x - 1.4, 73, 1.7, 0, 6.2832); c.set_source_rgba(1, .85, .6, .55); c.fill()
    a = np.ndarray((n * e, n * e, 4), np.uint8, bytes(s.get_data())).astype(np.float32); return cv2.resize(a, (n, n), interpolation=cv2.INTER_AREA)
B = balao(); yy, xx = np.mgrid[0:160, 0:160]
for suf in ('', '_press'):
    m = cv2.imread('assets/hud/btn_magic%s.png' % suf, -1); r = cv2.imread('assets/hud/btn_run%s.png' % suf, -1)
    d = np.hypot(xx - 80, yy - 80); L = lambda i: i[..., :3].max(2).astype(int); v = np.where((L(r) < L(m))[..., None], r, m); z = ((d < 47) & ~((xx < 72) & (yy < 58))).astype(np.uint8)      # some a mão e a bota: vidro limpo
    o = np.where((d < 50)[..., None], v, m).astype(np.uint8); o[..., :3] = cv2.inpaint(o[..., :3].copy(), z, 5, cv2.INPAINT_TELEA); k = cv2.GaussianBlur(z.astype(np.float32), (0, 0), 1.5)[..., None]; o = cv2.GaussianBlur(o, (0, 0), 5) * k + o * (1 - k); o[..., :3] = B[..., :3] + o[..., :3] * (1 - B[..., 3:] / 255); cv2.imwrite('assets/hud/btn_talk%s.png' % suf, o.clip(0, 255).round().astype(np.uint8))
# botões da rede e da vara: o vidro limpo com o ícone da missão
def icone(k):
    a = cv2.imread(f'assets/missoes/{k}.png', -1).astype(np.float32); l = 94; a[..., :3] *= a[..., 3:] / 255; a = cv2.resize(a, (l, l), interpolation=cv2.INTER_AREA); z = np.zeros((160, 160, 4), np.float32); z[33:33 + l, 33:33 + l] = a; return z
for suf in ('', '_press'):
    t = cv2.imread('assets/hud/btn_talk%s.png' % suf, -1); m = cv2.imread('assets/hud/btn_magic%s.png' % suf, -1); r = cv2.imread('assets/hud/btn_run%s.png' % suf, -1)
    d = np.hypot(xx - 80, yy - 80); L = lambda i: i[..., :3].max(2).astype(int); v = np.where((L(r) < L(m))[..., None], r, m); z = ((d < 47) & ~((xx < 72) & (yy < 58))).astype(np.uint8); o = np.where((d < 50)[..., None], v, m).astype(np.uint8); o[..., :3] = cv2.inpaint(o[..., :3].copy(), z, 5, cv2.INPAINT_TELEA); k = cv2.GaussianBlur(z.astype(np.float32), (0, 0), 1.5)[..., None]; o = cv2.GaussianBlur(o, (0, 0), 5) * k + o * (1 - k)
    o2 = cv2.GaussianBlur(o, (0, 0), 15); k2 = cv2.GaussianBlur((d < 42).astype(np.float32), (0, 0), 3)[..., None]; o[..., :3] = (o2 * k2 + o * (1 - k2))[..., :3] if suf else o[..., :3]
    for q in ('rede', 'vara'):
        c = icone(q); sh = cv2.GaussianBlur(np.roll(c[..., 3], (3, 2), (0, 1)), (0, 0), 2.0)[..., None] / 255 * .55; p = o.copy(); p[..., :3] = p[..., :3] * (1 - sh); p[..., :3] = c[..., :3] + p[..., :3] * (1 - c[..., 3:] / 255); cv2.imwrite(f'assets/hud/btn_{q}{suf}.png', p.clip(0, 255).round().astype(np.uint8))
