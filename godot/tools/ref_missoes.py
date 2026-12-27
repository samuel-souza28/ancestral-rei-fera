"""Imagens de referência para os pedidos de arte das missões (Gemini): monstros numerados, estilo dos itens e o Jin nas oito vistas no verde (cinco + três). Saída: /home/claude/envio/."""
import json, cv2, numpy as np, os
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont
f = TTFont('assets/menu/gaia.woff2'); f.flavor = None; f.save('/tmp/mz/gaia.ttf'); F = lambda t: ImageFont.truetype('/tmp/mz/gaia.ttf', t); S = json.load(open('data/mon_sheets.json')); E = '/home/claude/envio/'
NOMES = [('slime1', 'Slime verde'), ('slime2', 'Slime Caveira'), ('slime3', 'Slime de Brasa'), ('slimeambar', 'Slime de Âmbar'), ('slimecristal', 'Slime de Cristal'), ('crabred', 'Caranguejo vermelho'), ('crabpurple', 'Caranguejo roxo'), ('crabgold', 'Caranguejo dourado'), ('crabblue', 'Caranguejo azul'), ('crabgreen', 'Caranguejo verde'),
    ('fungomawcap', 'Fungo Bocarra'), ('fungobloodstalker', 'Fungo Sanguinário'), ('fungodeathcap', 'Fungo da Morte'), ('fungolanterncap', 'Fungo Lanterna'), ('fungoironcap', 'Fungo de Ferro'), ('fungoblightbloat', 'Fungo Inchado'), ('fungothorncap', 'Fungo Espinhoso'), ('fungoghostcap', 'Fungo Fantasma'), ('fungosporeshaman', 'Xamã dos Esporos'), ('tronco', 'Tronco de Âmbar')]
def quadro(k):
    c = S[k]['cell']; i = cv2.imread(f'assets/mon/{k}_r0.png', -1); d8 = len(S[k].get('dirRows', {})) == 0 or len(S[k].get('dirRows', {})) > 4; best = None
    for r in range(min(8, i.shape[0] // c)):                       # a vista de frente: a mais larga e simétrica
        q = i[r * c:(r + 1) * c, :c]; a = q[..., 3].astype(float)
        if a.sum() < 500: continue
        xs = np.where(a.max(0) > 40)[0]; m = a[:, xs[0]:xs[-1] + 1]; s = np.abs(m - m[:, ::-1]).mean() / m.mean(); best = min(best, (s, r)) if best else (s, r)
    r = S[k].get('dirRows', {}).get('S', None); r = best[1] if r is None else r; q = i[r * c:(r + 1) * c, :c]; ys, xs = np.where(q[..., 3] > 30); return q[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
im = Image.new('RGB', (2000, 1720), (44, 38, 34)); d = ImageDraw.Draw(im)
for n, (k, nome) in enumerate(NOMES):
    x, y = (n % 5) * 400, (n // 5) * 430; d.rounded_rectangle([x + 8, y + 8, x + 392, y + 422], 18, fill=(70, 62, 54)); q = quadro(k); e = min(320 / q.shape[1], 310 / q.shape[0]); q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC).clip(0, 255).astype(np.uint8); p = Image.fromarray(q[..., [2, 1, 0, 3]]); im.paste(p, (x + 200 - p.width // 2, y + 195 - p.height // 2), p)
    d.text((x + 28, y + 20), str(n + 1), font=F(44), fill=(242, 177, 69)); d.text((x + 200, y + 390), nome, font=F(30), fill=(246, 234, 208), anchor='mm')
im.save(E + 'missoes-monstros.png')
L = ['it_pvida', 'it_pmana', 'it_nucleocristal', 'it_luvaambar', 'it_botacristal', 'it_colarnoite', 'it_grimorio', 'it_anelredemoinho', 'it_elmo', 'it_varinhafogo']; im = Image.new('RGB', (1600, 680), (44, 38, 34))
for n, k in enumerate(L):
    p = Image.open(f'assets/ui/inv/{k}.png').convert('RGBA'); p.thumbnail((280, 280)); e = 280 / max(p.size); p = p.resize((int(p.width * e), int(p.height * e)), Image.LANCZOS); im.paste(p, ((n % 5) * 320 + 160 - p.width // 2, (n // 5) * 330 + 170 - p.height // 2), p)
im.save(E + 'missoes-estilo-itens.png')
j = cv2.imread('assets/jin/idle_first.webp', -1)
for arq, vs in (('jin-cinco-vistas.png', (4, 3, 2, 1, 0)), ('jin-tres-vistas.png', (5, 6, 7))):
    c = np.zeros((1080, 1920, 3), np.float32); c[:] = (64, 177, 0); L = 1920 // len(vs)
    for n, v in enumerate(vs):
        q = j[:256, v * 256:(v + 1) * 256].astype(np.float32); ys, xs = np.where(q[..., 3] > 30); q = q[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; q[..., :3] *= q[..., 3:] / 255; e = 500 / 236; q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC); h, w = q.shape[:2]; a = np.clip(q[..., 3:] / 255, 0, 1); x, y = L // 2 + L * n - w // 2, 850 - h; c[y:y + h, x:x + w] = np.clip(q[..., :3], 0, 255) + c[y:y + h, x:x + w] * (1 - a)
    cv2.imwrite(E + arq, c.clip(0, 255).astype(np.uint8))
