#!/usr/bin/env python3
# Recorta as peças hexagonais de uma folha do Gemini (fundo magenta, grade de células iguais) e salva cada
# uma como PNG com transparência, no hexágono exato da folha (ponta para cima).
# Uso: python3 tools/recortar_hex.py folha.jpg colunas linhas saida/ nome1 nome2 ...
import sys, os
import numpy as np
from PIL import Image, ImageDraw

LARGURA_SAIDA = 128          # largura do hexágono recortado, em pixels


def recortar(caminho, cols, lins, pasta, nomes):
    img = Image.open(caminho).convert("RGB")
    a = np.asarray(img).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    fundo = (r > 150) & (b > 150) & (g < 120) & (np.abs(r - b) < 90)
    W, H = img.size
    cw, ch = W / cols, H / lins
    os.makedirs(pasta, exist_ok=True)
    medidas = []
    for i in range(lins):
        for j in range(cols):
            n = i * cols + j
            if n >= len(nomes) or not nomes[n] or nomes[n] == "-":
                continue
            x0, y0 = int(j * cw), int(i * ch)
            x1, y1 = int((j + 1) * cw), int((i + 1) * ch)
            m = ~fundo[y0:y1, x0:x1]
            ys, xs = np.nonzero(m)
            # caixa do hexágono pelas linhas/colunas com bastante conteúdo (ignora ruído do JPEG)
            col_cheia = np.nonzero(m.sum(axis=0) > m.shape[0] * 0.25)[0]
            lin_cheia = np.nonzero(m.sum(axis=1) > 3)[0]
            hx0, hx1 = x0 + col_cheia.min(), x0 + col_cheia.max() + 1
            hy0, hy1 = y0 + lin_cheia.min(), y0 + lin_cheia.max() + 1
            peca = img.crop((hx0, hy0, hx1, hy1))
            pw, ph = peca.size
            esc = LARGURA_SAIDA / pw
            ow, oh = LARGURA_SAIDA, int(round(ph * esc))
            peca = peca.resize((ow, oh), Image.LANCZOS)
            # máscara do hexágono exato, recuada 1,5 px para tirar a franja magenta
            sup = 4
            mk = Image.new("L", (ow * sup, oh * sup), 0)
            d = ImageDraw.Draw(mk)
            ins = 1.5 * sup
            W4, H4 = ow * sup, oh * sup
            d.polygon([(W4 / 2, ins), (W4 - ins, H4 / 4 + ins * 0.5), (W4 - ins, H4 * 3 / 4 - ins * 0.5),
                       (W4 / 2, H4 - ins), (ins, H4 * 3 / 4 - ins * 0.5), (ins, H4 / 4 + ins * 0.5)], fill=255)
            mk = mk.resize((ow, oh), Image.LANCZOS)
            # tira o que ainda for magenta (franja do JPEG) dentro do hexágono
            pa = np.asarray(peca).astype(int)
            mag = (pa[..., 0] > 140) & (pa[..., 2] > 140) & (pa[..., 1] < 130) & (np.abs(pa[..., 0] - pa[..., 2]) < 100)
            mk = Image.fromarray((np.asarray(mk) * ~mag).astype(np.uint8))
            saida = peca.convert("RGBA")
            saida.putalpha(mk)
            saida.save(os.path.join(pasta, nomes[n] + ".png"))
            medidas.append((nomes[n], pw, ph, round(ph / pw, 3)))
    return medidas


if __name__ == "__main__":
    caminho, cols, lins, pasta = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
    for m in recortar(caminho, cols, lins, pasta, sys.argv[5:]):
        print(*m)
