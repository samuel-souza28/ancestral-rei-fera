"""Sombra de contato feita da própria silhueta: o escuro segue o contorno de baixo da peça (quina do caixote, pé da cerca), em vez de uma elipse solta.
Cidade: assets/reino/<nome>.webp -> assets/reino/sombra/pe_<nome>.png. Bosque: assets/shadow/pe_<nome>.png. Metade do tamanho, com FOLGA px da arte em volta."""
import cv2, json, os, numpy as np
FOLGA = 40; K = 2
def contato(a, lim, larga=1.0, trilho=False):
    a = np.pad(a, FOLGA); h, w = a.shape; m = a > 110; tem = m.any(0); b = np.where(tem, h - 1 - np.argmax(m[::-1], axis=0), -1); yb = b.max(); f = np.zeros((h, w), np.float32); l = f.copy()
    for x in np.nonzero(tem)[0]:
        if yb - b[x] > lim: continue
        f[max(0, b[x] - 14):b[x] + 5, x] = 1; l[max(0, b[x] - 30):b[x] + 13, x] = 1
    s = np.maximum(cv2.GaussianBlur(f, (0, 0), 4.0) * 1.15, cv2.GaussianBlur(l, (0, 0), 13) * .85 * larga)
    if trilho:                                  # cerca: faixa macia no capim por baixo das ripas
        x0, x1 = np.nonzero(tem)[0][[0, -1]]; t = np.zeros((h, w), np.float32); t[yb - 13:yb + 3, x0:x1 + 1] = 1; s = np.maximum(s, cv2.GaussianBlur(t, (0, 0), 5) * .62)
    s = cv2.warpAffine(s, np.float32([[1, 0, 4], [0, 1, 1]]), (w, h))      # o sol vem da esquerda
    return (cv2.resize(s, (w // K, h // K), interpolation=cv2.INTER_AREA).clip(0, 1) * 255).astype(np.uint8)
if __name__ == '__main__':
    d = json.load(open('data/reino_cidade.json')); LIM = {'rua_feno': .42, 'rua_caixas': .34, 'rua_sacos': .34, 'rua_lenha': .30, 'rua_barril': .16, 'rua_vaso': .14, 'praca_carroca': .20, 'praca_poco': .20, 'praca_fonte': .30}
    for n in sorted({p[0] for p in d['pecas'] if p[4] == 'o'}):
        a = cv2.imread(f'assets/reino/{n}.webp', -1)[..., 3]; cv2.imwrite(f'assets/reino/sombra/pe_{n}.png', contato(a, max(9, a.shape[0] * LIM.get(n, .07)), trilho=n == 'rua_cerca')); print(n, a.shape)
    for n, f, lim in (('hiveBox', 'nests/hiveBox.png', .2), ('hiveSkep', 'nests/hiveSkep.png', .2), ('hiveStump', 'nests/hiveStump.png', .2), ('sign', 'giant/sign.png', .08)):
        a = cv2.imread('assets/' + f, -1)[..., 3]; cv2.imwrite(f'assets/shadow/pe_{n}.png', contato(a, a.shape[0] * lim)); print(n, a.shape)
