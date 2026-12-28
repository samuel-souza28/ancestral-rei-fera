"""Caminhada do gato da Major a partir do vídeo do Gemini (1280x720, fundo verde, 5 vistas em colunas de 256:
frente, frente-direita, direita, costas-direita, costas). As outras três vistas são espelho.
Uso: python3 tools/anda_gato_video.py PASTA_QUADROS (001.png...). Saída: assets/missoes/gato/anda.webp e data/gato.json.
Folha: 5 linhas (vistas) x 13 colunas (0 = parado, 1..12 = um ciclo do passo). Célula CW x CH, pé em data.pe."""
import cv2, json, numpy as np, sys
O = sys.argv[1]; NQ = 12; K = 0.6; Y0, Y1 = 290, 500
CW, CH = int(256 * K), int((Y1 - Y0) * K)
def le(i, c): return cv2.imread(f'{O}/{i + 1:03d}.png')[Y0:Y1, c * 256:(c + 1) * 256]
def masc(im):
    f = im.astype(np.float32); return cv2.GaussianBlur(((f[..., 1] - np.maximum(f[..., 0], f[..., 2])) < 60).astype(np.float32), (0, 0), 1.5)
def alfa(im):
    f = im.astype(np.float32); F = np.median(f[:20].reshape(-1, 3), 0); s = f[..., 1] - np.maximum(f[..., 0], f[..., 2]); S = F[1] - max(F[0], F[2])
    al = 1 - np.clip((s - 6) / (S * .80 - 6), 0, 1); al = np.clip((al - .06) / .90, 0, 1)
    c = (f - F * (1 - al[..., None])) / np.maximum(al[..., None], .15); c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) * 1.02)
    n, L, st, _ = cv2.connectedComponentsWithStats((al > .2).astype(np.uint8))
    if n > 1: g = 1 + np.argmax(st[1:, 4]); al = al * cv2.dilate((L == g).astype(np.uint8), np.ones((9, 9), np.uint8))
    return np.dstack([np.clip(c, 0, 255), al * 255])
def pequeno(im):
    b = alfa(im); b[..., :3] *= b[..., 3:] / 255
    s = cv2.resize(b, (CW, CH), interpolation=cv2.INTER_AREA); al = s[..., 3:]
    o = np.dstack([np.clip(s[..., :3] * 255 / np.maximum(al, 8), 0, 255), al])
    sh = cv2.GaussianBlur(o[..., :3], (0, 0), 1.); o[..., :3] = np.clip(o[..., :3] * 1.25 - sh * .25, 0, 255)
    return o
T = np.zeros((CH * 5, CW * (NQ + 1), 4), np.float32); info = []
pe = int(np.mean([np.where((masc(le(0, c)) > .5).sum(1) > 3)[0][-1] for c in range(5)]))
for c in range(5):
    M = [masc(le(i, c)) for i in range(240)]
    melhor = None
    for P in range(26, 38):
        for i0 in range(36, 100):
            e = np.abs(M[i0] - M[i0 + P]).sum() + 0.3 * np.abs(M[i0] - M[0]).sum()
            if melhor is None or e < melhor[0]: melhor = (e, P, i0)
    _, P, i0 = melhor; ts = [0] + [i0 + round(P * n / NQ) for n in range(NQ)]
    info.append(dict(vista=c, ciclo=P, ini=i0)); print('vista', c, 'ciclo', P, 'início', i0)
    for k, t in enumerate(ts):
        T[c * CH:(c + 1) * CH, k * CW:(k + 1) * CW] = pequeno(le(t, c))
k0 = T[..., 3] < 8; cz = cv2.blur(T[..., :3] * (~k0[..., None]), (5, 5)); pz = cv2.blur((~k0).astype(np.float32), (5, 5))[..., None]
T[..., :3] = np.where(k0[..., None] & (pz > 0), cz / np.maximum(pz, 1e-3), T[..., :3])
cv2.imwrite('assets/missoes/gato/anda.webp', np.round(T).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 100])
json.dump(dict(n=NQ, cw=CW, ch=CH, pe=[128 * K, pe * K], fps=24 / (np.mean([i['ciclo'] for i in info]) / NQ), vistas=info), open('data/gato.json', 'w'), indent=1)
print('folha', T.shape, 'pé', pe)
