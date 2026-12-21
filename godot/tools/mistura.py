# Terreno misturado do mapa-múndi: as regiões continuam hexagonais nos dados, mas o desenho junta os terrenos
# com bordas orgânicas. O litoral vira uma linha de costa contínua (areia, penhascos, espuma e água rasa) e as
# lavouras viram uma colcha de retalhos contínua (trigo, terra arada e plantação verde, com caminhos e cercas).
# Usado por montar_mapa.py; a tela do mapa no Godot vai assar esta mesma imagem (fase 2).
import math
import numpy as np
import cv2

AREIA = [(222, 186, 132), (206, 170, 116), (236, 204, 152)]
PENHASCO = [(70, 48, 38), (105, 74, 58), (140, 104, 76), (171, 136, 98)]
RASA = (112, 152, 159)
ESPUMA = (226, 238, 236)
TRIGO = [(224, 176, 90), (198, 150, 70), (236, 196, 110)]
ARADA = [(135, 94, 43), (104, 67, 34), (150, 108, 56)]
VERDE = [(153, 153, 68), (120, 135, 55), (170, 170, 82)]
CAMINHO = (172, 140, 92)
CERCA = (92, 60, 34)
CERCA_LUZ = (150, 108, 64)


def _ruido(h, w, celula, semente):
    rng = np.random.default_rng(semente)
    gh, gw = h // celula + 3, w // celula + 3
    base = rng.random((gh, gw)).astype(np.float32)
    big = cv2.resize(base, (gw * celula, gh * celula), interpolation=cv2.INTER_CUBIC)
    return big[celula:celula + h, celula:celula + w]


def _ruido_fractal(h, w, celula, semente, oitavas=3):
    t = np.zeros((h, w), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(oitavas):
        c = max(2, celula >> o)
        t += _ruido(h, w, c, semente + o * 101) * amp
        norm += amp
        amp *= 0.5
    return t / norm


def _mapa_de_regioes(pos_lista, validos, W, H, TW, TH, wx, wy):
    """Índice da região mais próxima de cada pixel, depois de entortar as coordenadas (wx, wy)."""
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    xw, yw = xs + wx, ys + wy
    esc_y = (2 / math.sqrt(3) * TW) / TH          # deixa o hexágono achatado com métrica regular
    cx = np.array([p[0] for p in pos_lista], np.float32)
    cy = np.array([p[1] for p in pos_lista], np.float32)
    # tabela (linha, coluna) -> índice
    oy = float(cy.min() - TH / 2)                    # deslocamento vertical (guia 3:2); a linha 0 sempre existe
    lin = np.round((cy - TH / 2 - oy) / (0.75 * TH)).astype(int)
    col = np.round(cx / TW - 0.5 - 0.5 * (lin & 1)).astype(int)
    L, C = lin.max() + 3, col.max() + 3
    tab = -np.ones((L + 2, C + 2), int)
    for i, (l, c) in enumerate(zip(lin, col)):
        if validos[i]:
            tab[l + 1, c + 1] = i
    melhor = np.full((H, W), 1e12, np.float32)
    idx = np.zeros((H, W), np.int32)
    r0 = np.round((yw - oy - TH / 2) / (0.75 * TH)).astype(int)
    r0 = np.clip(r0, 1, lin.max() - 1)              # fora da grade: procura nas linhas da borda
    for dr in (-1, 0, 1):
        r = r0 + dr
        c0 = np.clip(np.round(xw / TW - 0.5 - 0.5 * (r & 1)).astype(int), 1, col.max() - 1)
        for dc in (-1, 0, 1):
            c = c0 + dc
            rr = np.clip(r + 1, 0, L + 1)
            cc = np.clip(c + 1, 0, C + 1)
            k = tab[rr, cc]
            ok = (k >= 0) & (r + 1 >= 0) & (r + 1 <= L + 1) & (c + 1 >= 0) & (c + 1 <= C + 1)
            kk = np.where(ok, k, 0)
            d = (xw - cx[kk]) ** 2 + ((yw - cy[kk]) * esc_y) ** 2
            d = np.where(ok, d, 1e12)
            m = d < melhor
            melhor = np.where(m, d, melhor)
            idx = np.where(m, kk, idx)
    return idx


def _camada(pecas, regioes, pos, bioma, W, H, TW, TH, SOBRA):
    """Desenha a peça do bioma em todas as posições (vira uma textura contínua daquele terreno)."""
    import cairocffi as cairo
    sup = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    g = cairo.Context(sup)
    r0 = regioes[0]
    oy = pos[r0["id"]][1] - (TH / 2 + 0.75 * TH * r0["grade"]["lin"])   # deslocamento vertical da guia
    cols = max(r["grade"]["col"] for r in regioes) + 1
    lins = max(r["grade"]["lin"] for r in regioes) + 1
    lugares = []
    for l in range(-2, lins + 2):
        for c in range(-1, cols + 1):
            x = TW * (c + 0.5 + 0.5 * (l & 1))
            y = TH / 2 + 0.75 * TH * l + oy
            lugares.append((l, c, x, y, (l * 7919 + c * 104729) & 0xFFFF))
    for l, c, x, y, sem in lugares:
        p = pecas["%s_%d" % (bioma, 1 + (sem >> 3) % 2)]
        g.save()
        g.translate(x, y)
        g.scale(TW * SOBRA * 1.03 / p.get_width(), TH * SOBRA * 1.03 / p.get_height())
        g.set_source_surface(p, -p.get_width() / 2, -p.get_height() / 2)
        g.paint()
        g.restore()
    a = np.ndarray((H, W, 4), np.uint8, buffer=sup.get_data()).copy()
    return a[..., [2, 1, 0]].astype(np.float32)          # BGRA -> RGB


def linha_muralha(mundo, pos, TW, TH):
    """Junta as arestas marcadas como muralha numa linha só e suaviza (sem o zigue-zague do hexágono)."""
    arestas = {"nordeste": (0, 1), "leste": (1, 2), "sudeste": (2, 3), "sudoeste": (3, 4), "oeste": (4, 5), "noroeste": (5, 0)}
    viz = {}
    for reg in mundo["regioes"]:
        if reg["reino"] == "Reino Desconhecido":
            continue                                    # cada aresta entra uma vez, pelo lado de cá
        x, y = pos[reg["id"]]
        v = [(x, y - TH / 2), (x + TW / 2, y - TH / 4), (x + TW / 2, y + TH / 4),
             (x, y + TH / 2), (x - TW / 2, y + TH / 4), (x - TW / 2, y - TH / 4)]
        for lado in reg["muralha"]:
            a, b = (tuple(round(c) for c in v[i]) for i in arestas[lado])
            viz.setdefault(a, []).append(b)
            viz.setdefault(b, []).append(a)
    if not viz:
        return []
    ponta = next((k for k, l in viz.items() if len(l) == 1), next(iter(viz)))
    linha, ant, cur = [ponta], None, ponta
    while True:
        prox = [n for n in viz[cur] if n != ant and n not in linha]
        if not prox:
            break
        ant, cur = cur, prox[0]
        linha.append(cur)
    pts = [(float(x), float(y)) for x, y in linha]
    for _ in range(3):                                  # Chaikin
        novo = [pts[0]]
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            novo += [(0.75 * x0 + 0.25 * x1, 0.75 * y0 + 0.25 * y1), (0.25 * x0 + 0.75 * x1, 0.25 * y0 + 0.75 * y1)]
        novo.append(pts[-1])
        pts = novo
    return pts


def _lado_de_la(mundo, pos, W, H, TW, TH):
    """Máscara do lado do Reino Desconhecido, separado pela linha suavizada da muralha."""
    pts = linha_muralha(mundo, pos, TW, TH)
    barreira = np.zeros((H + 2, W + 2), np.uint8)
    if not pts:
        return np.zeros((H, W), bool)
    # estende as pontas até a borda do mapa para fechar a separação
    def estende(a, b):
        dx, dy = a[0] - b[0], a[1] - b[1]
        n = math.hypot(dx, dy) or 1
        return (a[0] + dx / n * 400, a[1] + dy / n * 400)
    cheio = [estende(pts[0], pts[1])] + pts + [estende(pts[-1], pts[-2])]
    img = np.zeros((H, W), np.uint8)
    cv2.polylines(img, [np.array(cheio, np.int32)], False, 1, 3)
    alvo = next(pos[r["id"]] for r in mundo["regioes"] if r["bioma"] == "corrompida")
    preenche = img.copy()
    mask = np.zeros((H + 2, W + 2), np.uint8)
    cv2.floodFill(preenche, mask, (int(alvo[0]), int(alvo[1])), 2)
    return (preenche == 2) | (img == 1)


def _paleta(idx, cores):
    pal = np.array(cores, np.float32)
    return pal[np.clip(idx, 0, len(cores) - 1)]


def _lavouras(h, w, semente):
    """Colcha de retalhos em meia resolução: cor RGB e máscara de cerca/caminho."""
    rng = np.random.default_rng(semente)
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    ang = math.radians(-28)
    u = xs * math.cos(ang) + ys * math.sin(ang)
    v = -xs * math.sin(ang) + ys * math.cos(ang)
    su, sv = 26.0, 17.0
    linha = np.floor(v / sv).astype(int)
    desloc = (np.sin(linha * 12.9898) * 43758.5453) % 1.0 * su
    coluna = np.floor((u + desloc) / su).astype(int)
    pid = (linha * 7919 + coluna * 104729) & 0xFFFF
    sorteio = (np.sin(pid * 0.618 + semente) * 43758.5453) % 1.0
    tipo = np.where(sorteio < 0.55, 0, np.where(sorteio < 0.78, 1, 2))      # 0 trigo, 1 arada, 2 verde
    fu = ((u + desloc) % su) / su
    fv = (v % sv) / sv
    listra = (np.floor(fu * su / 2.0) % 2).astype(int)                       # sulcos ao longo da parcela
    rgb = np.zeros((h, w, 3), np.float32)
    for t, cores in ((0, TRIGO), (1, ARADA), (2, VERDE)):
        m = tipo == t
        c = _paleta(listra + (((pid * (t + 3)) % 5) == 0).astype(int), cores)
        rgb[m] = c[m]
    borda_u = (fu < 0.06) | (fu > 0.94)
    borda_v = (fv < 0.09) | (fv > 0.91)
    caminho = borda_v & (((pid >> 2) % 3) != 0)
    cerca = borda_u & (((pid >> 4) % 2) == 0)
    rgb[caminho] = CAMINHO
    poste = cerca & ((np.floor(v) % 5) == 0)
    rgb[cerca] = CERCA
    rgb[poste] = CERCA_LUZ
    return rgb


def terreno(mundo, pecas, pos, W, H, TW, TH, SOBRA):
    regs = mundo["regioes"]
    pos_lista = [pos[r["id"]] for r in regs]
    biomas = [r["bioma"] for r in regs]
    semente = mundo["semente"]

    # entortamento das bordas: geral (suave) e do litoral (mais recortado)
    wx = _ruido_fractal(H, W, 96, semente + 1) - 0.5
    wy = _ruido_fractal(H, W, 96, semente + 2) - 0.5
    cx_ = _ruido_fractal(H, W, 40, semente + 3, 4) - 0.5
    cy_ = _ruido_fractal(H, W, 40, semente + 4, 4) - 0.5
    la = [r["reino"] == "Reino Desconhecido" for r in regs]
    lado_la = _lado_de_la(mundo, pos, W, H, TW, TH)
    idx_ca = _mapa_de_regioes(pos_lista, [b != "mar" and not l for b, l in zip(biomas, la)], W, H, TW, TH, wx * 70, wy * 60)
    idx_la = _mapa_de_regioes(pos_lista, la, W, H, TW, TH, wx * 70, wy * 60)
    terra_idx = np.where(lado_la, idx_la, idx_ca)
    costa = _mapa_de_regioes(pos_lista, [True] * len(regs), W, H, TW, TH, wx * 70 + cx_ * 46, wy * 60 + cy_ * 40)
    bio = np.array(biomas)
    mar = bio[costa] == "mar"

    # chão da terra: litoral e lavouras usam a grama das planícies por baixo
    chao = bio[terra_idx].copy()
    chao[np.isin(chao, ["litoral", "campos"])] = "planicies"
    usados = ["montanhas", "bosque_ambar", "floresta_temperada", "planicies", "corrompida"]
    soma = np.zeros((H, W, 3), np.float32)
    peso = np.zeros((H, W), np.float32)
    for b in usados:
        m = (chao == b).astype(np.float32)
        if m.sum() == 0:
            continue
        m = cv2.GaussianBlur(m, (0, 0), 2.2)
        soma += _camada(pecas, regs, pos, b, W, H, TW, TH, SOBRA) * m[..., None]
        peso += m
    terra = soma / np.maximum(peso, 1e-3)[..., None]

    # lavouras (meia resolução, pixel art), com borda irregular e sebe em volta
    h2, w2 = H // 2, W // 2
    campos = (bio[terra_idx] == "campos").astype(np.uint8)
    campos2 = cv2.resize(campos, (w2, h2), interpolation=cv2.INTER_NEAREST)
    rgb_l = _lavouras(h2, w2, semente)
    dist_l = cv2.distanceTransform(campos2, cv2.DIST_L2, 3)
    rugoso = _ruido_fractal(h2, w2, 10, semente + 9, 2)
    dentro_l = dist_l > (1.0 + rugoso * 3.0)
    sebe = (dist_l > 0) & ~dentro_l
    rgb_l[sebe] = (78, 104, 44)
    lav = cv2.resize(rgb_l, (W, H), interpolation=cv2.INTER_NEAREST)
    m_l = cv2.resize((dentro_l | sebe).astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST).astype(bool)
    terra[m_l] = lav[m_l]

    # mar com água rasa, espuma e uma segunda linha de onda
    agua = _camada(pecas, regs, pos, "mar", W, H, TW, TH, SOBRA)
    mar2 = cv2.resize(mar.astype(np.uint8), (w2, h2), interpolation=cv2.INTER_NEAREST)
    d_mar = cv2.distanceTransform(mar2, cv2.DIST_L2, 3)               # distância até a terra, no mar
    d_ter = cv2.distanceTransform(1 - mar2, cv2.DIST_L2, 3)           # distância até o mar, na terra
    n1 = _ruido_fractal(h2, w2, 24, semente + 5, 3)
    n2 = _ruido_fractal(h2, w2, 60, semente + 6, 2)
    rasa = np.clip(1.0 - d_mar / (14.0 + n1 * 10.0), 0, 1) * (mar2 > 0)
    espuma = (mar2 > 0) & (d_mar <= 1.8 + n1 * 1.5)
    onda = (mar2 > 0) & (np.abs(d_mar - (8.0 + n2 * 3.0)) < 0.7) & (n1 > 0.42)
    onda2 = (mar2 > 0) & (np.abs(d_mar - (15.0 + n2 * 4.0)) < 0.6) & (n1 > 0.58)

    # terra junto do mar: areia ou penhasco (o penhasco aparece onde o ruído largo é alto)
    larg_p = 6.0 + n1 * 6.0                                          # largura do penhasco (meia resolução)
    penhasco = (mar2 == 0) & (n2 > 0.50) & (d_ter <= larg_p)
    areia = (mar2 == 0) & ~penhasco & (d_ter <= 4.0 + n1 * 6.0)
    rel = d_ter / larg_p                                             # 0 no mar, 1 no topo
    faixa = (np.floor(_ruido(h2, w2, 3, semente + 8) * 2.2 + rel * 3.2)).astype(int)
    tom_p = np.clip(faixa, 0, 3)
    tom_p = np.where(rel > 0.86, 3, tom_p)                           # borda clara no alto do penhasco
    grao = (_ruido(h2, w2, 2, semente + 7) * 3).astype(int)

    def sobe(a, interp=cv2.INTER_NEAREST):
        return cv2.resize(a, (W, H), interpolation=interp)

    rgb = np.where(mar[..., None], agua, terra)
    rasa_f = sobe(rasa.astype(np.float32), cv2.INTER_LINEAR)[..., None]
    rgb = rgb * (1 - rasa_f * 0.75) + np.array(RASA, np.float32) * rasa_f * 0.75
    for msk, cor in ((areia, _paleta(grao, AREIA)), (penhasco, _paleta(tom_p, PENHASCO))):
        mm = sobe(msk.astype(np.uint8)).astype(bool)
        cc = sobe(cor)
        rgb[mm] = cc[mm]
    for msk, alfa in ((onda2, 0.35), (onda, 0.55), (espuma, 0.9)):
        mm = sobe(msk.astype(np.uint8)).astype(bool)
        rgb[mm] = rgb[mm] * (1 - alfa) + np.array(ESPUMA, np.float32) * alfa

    rgb = np.clip(rgb, 0, 255).astype(np.uint8)
    saida = np.zeros((H, W, 4), np.uint8)
    saida[..., 0], saida[..., 1], saida[..., 2], saida[..., 3] = rgb[..., 2], rgb[..., 1], rgb[..., 0], 255
    return saida
