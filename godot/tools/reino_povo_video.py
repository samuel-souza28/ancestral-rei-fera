# Imagem de partida do vídeo de um cidadão: as cinco vistas lado a lado, paradas, em fundo magenta liso (16:9). Uso: reino_povo_video.py <nome> <saida.png>. Amplia 4x com o RealESRGAN de /home/claude/sr.
import sys; _a = sys.argv[:]; sys.argv = ['x', _a[1], '/tmp']; sys.path[:0] = ['tools', '/home/claude/sr']
import cv2, numpy as np, math, reino_povo_monta as M
from reino_povo_molde import cairo, POVO, AGE
from sr import *
n = _a[1]; q = POVO[n]; S = M.sup(M.pecas(n)); W, H = 1540, 866; sf = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(sf); c.set_source_rgb(1, 0, 1); c.paint(); alto = 1.0 + (.16 if q.get('orelha', [''])[0] == 'coelho' else .06); e = min(470, 700 / alto) * (.88 if q.get('larga') else 1)
M.SOMBRA = False
for d in range(5): M.desenha(c, W / 10 + d * W / 5, H / 2 + e * alto / 2, e, q, S, d, .8, 'parado')
sf.write_to_png('/tmp/mz/vid.png'); i = cv2.imread('/tmp/mz/vid.png'); o = x4(sessao('/home/claude/sr/RealESRGAN_x4plus_anime_6B.pth'), i).clip(0, 255).round().astype(np.uint8); o = cv2.resize(o, (2560, 1440), interpolation=cv2.INTER_AREA); m = cv2.resize((np.abs(i.astype(int) - [255, 0, 255]).sum(2) < 12).astype(np.uint8), (2560, 1440), interpolation=0); o[cv2.erode(m, np.ones((5, 5))) > 0] = (255, 0, 255); cv2.imwrite(_a[2], o)
