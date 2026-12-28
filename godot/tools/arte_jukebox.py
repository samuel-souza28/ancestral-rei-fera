"""Jukebox do Bar do Magno (1.2.7): arte do Gemini em PASTA (jukebox.jpg = apagada | tocando, prato.mp4 = as duas tocando,
notas.jpg = 6 notinhas), tudo em fundo magenta.
Saída: assets/reino/jukebox/apagada.png, tocando.png (quadro parado), anda.webp (folha do vídeo em laço), notas.png e data/jukebox.json.
Uso: python3 -I tools/arte_jukebox.py PASTA"""
import cv2, numpy as np, os, sys, json, subprocess, tempfile, glob
P = sys.argv[1]; O = 'assets/reino/jukebox/'; os.makedirs(O, exist_ok=True)
ALT = 300                       # altura do quadro na folha (px); a escala no jogo fica no json
FPS = 12; N = 60                # 5 s em laço, 1 de cada 2 quadros do vídeo (24 fps)
MAG = np.array([255, 0, 255], np.float32)[::-1]   # BGR


def fundo(im):                  # a cor do magenta desta imagem (o vídeo vem mais escuro que a imagem parada)
    c = np.concatenate([im[:24, :24].reshape(-1, 3), im[:24, -24:].reshape(-1, 3), im[-24:, :24].reshape(-1, 3)])
    return np.median(c, 0).astype(np.float32)


def brilho(q, cor=None):        # o brilho em volta (semitransparente) toma a cor da peça, sem resto de magenta
    a = q[..., 3] / 255.0
    if cor is None:
        cor = np.median(q[..., :3][a > 0.97], 0) if (a > 0.97).sum() > 50 else np.array([110, 200, 255.0])
        cor = np.clip(cor * 1.25 + 30, 0, 255)
    k = np.clip((0.97 - a) / 0.5, 0, 1)[..., None]
    q[..., :3] = q[..., :3] * (1 - k) + np.asarray(cor, np.float32) * k
    return q


def nota(im, bg):              # notinhas: o brilho rosa do Gemini sai; fica a nota e um brilho fino na cor dela (o jogo põe o seu)
    f = im.astype(np.float32); d = np.sqrt(((f - bg) ** 2).sum(2))
    core = np.clip((d - 150) / 40, 0, 1)
    core = cv2.GaussianBlur(core, (0, 0), 0.7)
    q = np.dstack([f, core * 255])
    cor = np.median(f[core > 0.95], 0)
    halo = np.clip((d - 95) / 60, 0, 1) * 0.45 * (1 - core)
    a = np.maximum(core, halo)
    c = (f * core[..., None] + cor * halo[..., None]) / np.maximum(a[..., None], 1e-3)
    return np.dstack([np.clip(c, 0, 255), a * 255])


def chave(im, bg=None, tira_rosa=True):   # magenta -> alfa, com o brilho em volta virando transparência
    f = im.astype(np.float32); bg = MAG if bg is None else bg
    # quanto a cor "é" magenta: verde baixo e vermelho/azul altos, medido contra o magenta do fundo
    m = np.clip(np.minimum(f[..., 0], f[..., 2]) - f[..., 1], 0, 255) / max(1.0, min(bg[0], bg[2]) - bg[1])
    a = np.clip((1.0 - m - 0.06) / 0.6, 0, 1)
    a = cv2.GaussianBlur(a, (0, 0), 0.6)
    c = np.clip((f - bg * (1 - a[..., None])) / np.maximum(a[..., None], 0.08), 0, 255)
    if tira_rosa:                                  # resto de magenta na borda e no brilho: azul não passa do verde
        semi = a < 0.97
        c[..., 0] = np.where(semi, np.minimum(c[..., 0], c[..., 1]), c[..., 0])
    return np.dstack([c, a * 255])


def alinha(a, b, tipo='afim'):  # matriz que leva b para a
    o = cv2.ORB_create(4000)
    k1, d1 = o.detectAndCompute(cv2.cvtColor(a, cv2.COLOR_BGR2GRAY), None); k2, d2 = o.detectAndCompute(cv2.cvtColor(b, cv2.COLOR_BGR2GRAY), None)
    m = sorted(cv2.BFMatcher(cv2.NORM_HAMMING, True).match(d1, d2), key=lambda x: x.distance)[:400]
    p1 = np.float32([k1[x.queryIdx].pt for x in m]); p2 = np.float32([k2[x.trainIdx].pt for x in m])
    M, _ = cv2.estimateAffinePartial2D(p2, p1, ransacReprojThreshold=3); return M


s = cv2.imread(P + '/jukebox.jpg'); H, W = s.shape[:2]; meio = W // 2
S = s[:, meio:]                                   # tocando (direita)
Mapag = alinha(S, s[:, :meio])                    # apagada levada para o lugar da acesa
apag = cv2.warpAffine(s[:, :meio], Mapag, (S.shape[1], S.shape[0]), borderValue=(255, 0, 255))
tmp = tempfile.mkdtemp(); subprocess.run(['ffmpeg', '-v', 'error', '-i', P + '/prato.mp4', tmp + '/%04d.png'], check=True)
fs = sorted(glob.glob(tmp + '/*.png')); v0 = cv2.imread(fs[0]); vm = v0.shape[1] // 2
Mv = alinha(S, v0[:, vm:]); bgv = fundo(v0[:, vm:]); bgs = fundo(S)
print('magenta do vídeo', bgv, 'da imagem', bgs)
cortev = int(Mv[1, 1] * (v0.shape[0] - 6) + Mv[1, 2])  # onde o vídeo acaba, na altura da imagem parada
print('corte do vídeo em y =', cortev)
# laço: o trecho de 2N quadros cujo fim mais se parece com o começo
peq = [cv2.resize(cv2.imread(f)[:, vm:], (160, 180)).astype(np.float32) for f in fs]
best = min(range(0, len(fs) - 2 * N), key=lambda i: np.abs(peq[i] - peq[i + 2 * N]).mean())
print('laço a partir do quadro', best, 'diferença', np.abs(peq[best] - peq[best + 2 * N]).mean())
yy = np.arange(S.shape[0])[:, None].astype(np.float32); mistura = np.clip((cortev - 14 - yy) / 18.0, 0, 1)[..., None]
quadros = []
for i in range(N):
    v = cv2.imread(fs[best + 2 * i])[:, vm:]
    w = cv2.warpAffine(v, Mv, (S.shape[1], S.shape[0]), borderValue=tuple(float(x) for x in bgv)).astype(np.float32)
    wq = chave(w.astype(np.uint8), bgv); sq = chave(S, bgs)
    quadros.append(brilho(wq * mistura + sq * (1 - mistura), (110, 205, 255)))
parada = brilho(chave(S, bgs), (110, 205, 255)); apagada = chave(apag, bgs)
# caixa comum (com o brilho) e escala
al = np.maximum.reduce([q[..., 3] for q in quadros] + [parada[..., 3], apagada[..., 3]])
ys, xs = np.where(al > 6); y1, y2, x1, x2 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
# pé: base do armário (linha mais baixa bem opaca da apagada)
ya, xa = np.where(apagada[..., 3] > 200); pe_y = ya.max(); pe_x = (xa[ya > pe_y - 40].min() + xa[ya > pe_y - 40].max()) / 2
e = ALT / (y2 - y1)
def cabe(q):
    q = q[y1:y2, x1:x2]; q = cv2.resize(q, None, fx=e, fy=e, interpolation=cv2.INTER_AREA)
    a = q[..., 3:]; return np.dstack([q[..., :3], a]).clip(0, 255).astype(np.uint8)
fr = [cabe(q) for q in quadros]; ch, cw = fr[0].shape[:2]; cols = 10; rows = (N + cols - 1) // cols
folha = np.zeros((rows * ch, cols * cw, 4), np.uint8)
for i, q in enumerate(fr):
    folha[(i // cols) * ch:(i // cols) * ch + ch, (i % cols) * cw:(i % cols) * cw + cw] = q
cv2.imwrite(O + 'anda.webp', folha, [cv2.IMWRITE_WEBP_QUALITY, 92])
cv2.imwrite(O + 'tocando.png', cabe(parada)); cv2.imwrite(O + 'apagada.png', cabe(apagada))
# notinhas: 6 colunas iguais
n = cv2.imread(P + '/notas.jpg'); nw = n.shape[1] / 6; C = 160; cel = []
for k in range(6):
    q = nota(n[:, int(k * nw):int((k + 1) * nw)], fundo(n)); ys, xs = np.where(q[..., 3] > 10)
    q = q[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; f = (C - 6) / max(q.shape[:2]); q = cv2.resize(q, None, fx=f, fy=f, interpolation=cv2.INTER_AREA)
    z = np.zeros((C, C, 4), np.float32); h, w = q.shape[:2]; z[(C - h) // 2:(C - h) // 2 + h, (C - w) // 2:(C - w) // 2 + w] = q; cel.append(z)
cv2.imwrite(O + 'notas.png', np.hstack(cel).clip(0, 255).astype(np.uint8))
# corneta: onde as notinhas nascem (a boca da corneta, medida na arte de 28/12), em px do quadro
json.dump({'n': N, 'cols': cols, 'cw': cw, 'ch': ch, 'fps': FPS, 'pe': [round((pe_x - x1) * e, 1), round((pe_y - y1) * e, 1)],
           'corneta': [round(cw * 0.31, 1), round(ch * 0.13, 1)], 'notas': 6, 'nota_px': C}, open('data/jukebox.json', 'w'))
print('quadro', cw, ch, 'folha', folha.shape, 'pé', json.load(open('data/jukebox.json'))['pe'])
