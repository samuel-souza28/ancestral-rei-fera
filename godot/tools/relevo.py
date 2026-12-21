# Terreno de Gaia gerado por código, no estilo dos mapas procedurais: o gaia.json vira um "esboço" de altitude
# (mar fundo, planície baixa, montanha alta) e o código cria o relevo de verdade em cima dele: colinas, vales,
# picos, costa, sombra da luz do noroeste e rios que descem pelo caminho mais baixo até o mar ou a terra roxa.
# Mesma interface de mistura.terreno, para montar_tabuleiro.py poder usar um ou outro.
import math
import numpy as np
import cv2
import heapq
import mistura

ALVO = {  # altitude pretendida de cada bioma (0 = nível do mar)
    "mar": -0.55, "litoral": 0.04, "campos": 0.12, "planicies": 0.18, "floresta_temperada": 0.24,
    "bosque_ambar": 0.30, "montanhas": 0.78, "corrompida": 0.10,
}


def _fbm(h, w, celula, semente, oitavas=6, persist=0.5):
    t = np.zeros((h, w), np.float32)
    amp, norm = 1.0, 0.0
    for o in range(oitavas):
        c = max(2, int(celula / (2 ** o)))
        t += mistura._ruido(h, w, c, semente + o * 131) * amp
        norm += amp
        amp *= persist
    return t / norm


def _encher_depressoes(alt, mar):
    """Priority-flood: sobe o fundo dos buracos até a borda, para a água sempre achar saída."""
    h, w = alt.shape
    cheio = alt.copy()
    visto = np.zeros((h, w), bool)
    fila = []
    borda = np.zeros((h, w), bool)
    borda[0, :] = borda[-1, :] = borda[:, 0] = borda[:, -1] = True
    saida = mar | borda
    ys, xs = np.nonzero(saida)
    for y, x in zip(ys, xs):
        heapq.heappush(fila, (float(cheio[y, x]), int(y), int(x)))
        visto[y, x] = True
    viz = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
    while fila:
        a, y, x = heapq.heappop(fila)
        for dy, dx in viz:
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and not visto[ny, nx]:
                visto[ny, nx] = True
                if cheio[ny, nx] <= a:
                    cheio[ny, nx] = a + 1e-5
                heapq.heappush(fila, (float(cheio[ny, nx]), ny, nx))
    return cheio


def _vazao(alt, chuva):
    """Cada ponto manda a água para o vizinho mais baixo; soma a água que passa por cada ponto."""
    h, w = alt.shape
    pad = np.pad(alt, 1, mode="edge")
    melhor = np.full((h, w), np.inf, np.float32)
    dest = np.full((h, w), -1, np.int64)
    idx = np.arange(h * w).reshape(h, w)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dy == 0 and dx == 0:
                continue
            viz = pad[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
            queda = (viz - alt) / (math.sqrt(2) if dy and dx else 1.0)
            m = (queda < 0) & (queda < melhor)
            melhor = np.where(m, queda, melhor)
            yy = np.clip(np.arange(h)[:, None] + dy, 0, h - 1)
            xx = np.clip(np.arange(w)[None, :] + dx, 0, w - 1)
            dest = np.where(m, yy * w + xx, dest)
    ordem = np.argsort(-alt.ravel())
    acum = chuva.ravel().astype(np.float64).copy()
    d = dest.ravel()
    for i in ordem:
        j = d[i]
        if j >= 0:
            acum[j] += acum[i]
    return acum.reshape(h, w), dest


def terreno(mundo, pecas, pos, W, H, TW, TH, SOBRA, devolver_dados=False):
    regs = mundo["regioes"]
    sem = mundo["semente"]
    h, w = H // 2, W // 2                                  # meia resolução: vira pixel art ao ampliar
    pos2 = {k: (x / 2, y / 2) for k, (x, y) in pos.items()}
    pos_lista = [pos2[r["id"]] for r in regs]
    biomas = np.array([r["bioma"] for r in regs])

    # regiões com bordas entortadas (mesmo método do terreno misturado)
    wx = (mistura._ruido_fractal(h, w, 48, sem + 1) - 0.5) * 34
    wy = (mistura._ruido_fractal(h, w, 48, sem + 2) - 0.5) * 30
    idx = mistura._mapa_de_regioes(pos_lista, [True] * len(regs), w, h, TW / 2, TH / 2, wx, wy)
    bio = biomas[idx]
    lado_la = cv2.resize(mistura._lado_de_la(mundo, pos, W, H, TW, TH).astype(np.uint8), (w, h),
                         interpolation=cv2.INTER_NEAREST).astype(bool)

    # 1) esboço de altitude a partir dos biomas, suavizado
    esboco = np.vectorize(ALVO.get)(bio).astype(np.float32)
    esboco = cv2.GaussianBlur(esboco, (0, 0), 14)
    # 2) detalhe: colinas em toda parte e cristas fortes nas montanhas
    n = _fbm(h, w, 160, sem + 10) - 0.5
    crista = 1.0 - np.abs(2 * _fbm(h, w, 90, sem + 20, 5) - 1.0)
    monte = np.clip((esboco - 0.35) / 0.4, 0, 1)
    alt = esboco + n * 0.22 + crista ** 2 * monte * 0.55 + (_fbm(h, w, 24, sem + 30, 3) - 0.5) * 0.05
    # pico da Torre Ancestral
    for r in regs:
        if r["fixa"] == "torre_ancestral":
            x, y = pos2[r["id"]]
            yy, xx = np.mgrid[0:h, 0:w]
            alt += 0.5 * np.exp(-((xx - x) ** 2 + (yy - y) ** 2) / (2 * 22.0 ** 2))
    mar = alt < 0.0
    mar &= (bio == "mar") | (cv2.GaussianBlur((bio == "mar").astype(np.float32), (0, 0), 10) > 0.15)
    alt = np.where(mar, np.minimum(alt, -0.02), np.maximum(alt, 0.01))

    # 3) rios: chuva maior nas montanhas e nas florestas, água desce até o mar ou a terra roxa
    umid = _fbm(h, w, 120, sem + 40, 4)
    chuva = (0.4 + umid + monte * 1.2) * (~mar)
    cheio = _encher_depressoes(alt, mar)
    acum, _ = _vazao(cheio, chuva)
    limiar = np.percentile(acum[~mar], 99.72)
    forte = (acum > limiar) & ~mar
    # só rios compridos: tira pedaços pequenos soltos
    n_, rot, est, _ = cv2.connectedComponentsWithStats(forte.astype(np.uint8), 8)
    grandes = np.zeros(n_, bool)
    grandes[1:] = est[1:, 4] > 60
    rio = grandes[rot]
    larg_rio = np.clip(np.log(acum / limiar + 1) * 1.3, 0, 3)

    # 4) sombra do relevo (luz do noroeste)
    copa = (_fbm(h, w, 4, sem + 61, 2) - 0.5)
    floresta = np.isin(bio, ["floresta_temperada", "bosque_ambar"])
    relevo_luz = np.where(mar, 0, alt) + np.where(floresta, copa * 0.05, 0) + (grao_l := mistura._ruido(h, w, 3, sem + 51) - 0.5) * 0.006
    gy, gx = np.gradient(cv2.GaussianBlur(relevo_luz, (0, 0), 0.8) * 60)
    nz = 1.0 / np.sqrt(gx ** 2 + gy ** 2 + 1)
    luz = np.array([-0.55, -0.55, 0.63])
    sombra = np.clip((-gx * nz * luz[0] - gy * nz * luz[1] + nz * luz[2]) / 0.63, 0.45, 1.18)

    # 5) cores
    grao = mistura._ruido(h, w, 2, sem + 50)
    dossel = np.clip(copa * 2.2 + 0.5, 0, 1)                # copas de árvore vistas de cima
    rgb = np.zeros((h, w, 3), np.float32)

    def pinta(m, c0, c1, t):
        t = np.clip(t, 0, 1)[..., None]
        cor = np.array(c0, np.float32) * (1 - t) + np.array(c1, np.float32) * t
        rgb[m] = cor[m]

    terra = ~mar
    pinta(terra, (150, 150, 64), (106, 132, 52), umid + (grao - 0.5) * 0.25)                 # campos
    moita = terra & (mistura._ruido(h, w, 3, sem + 53) > 0.82)
    rgb[moita] = rgb[moita] * 0.72
    flor = terra & (bio == "floresta_temperada")
    pinta(flor, (38, 74, 30), (88, 120, 46), dossel)
    amb = terra & (bio == "bosque_ambar")
    pinta(amb, (150, 52, 22), (236, 150, 40), dossel)
    corr = terra & (bio == "corrompida")
    pinta(corr, (60, 30, 66), (112, 62, 112), umid + (grao - 0.5) * 0.3)
    fenda = corr & (np.abs(_fbm(h, w, 22, sem + 70, 3) - 0.5) < 0.010)
    rgb[fenda] = (240, 110, 40)
    rocha = terra & (alt > 0.52)
    pinta(rocha, (92, 84, 92), (142, 134, 142), (alt - 0.52) * 2 + (grao - 0.5) * 0.2)
    neve = terra & (alt > 1.12)
    rgb[neve] = rgb[neve] * 0.3 + np.array([240, 240, 248], np.float32) * 0.7
    d_mar_terra = cv2.distanceTransform((~mar).astype(np.uint8), cv2.DIST_L2, 3)
    areia = terra & (d_mar_terra < 3 + mistura._ruido(h, w, 12, sem + 52) * 6) & (alt < 0.2) & ~corr
    pinta(areia, (214, 186, 132), (192, 166, 112), grao)
    # lavouras (mesma colcha de retalhos do terreno misturado)
    camp = terra & (bio == "campos") & (alt < 0.4)
    lav = mistura._lavouras(h, w, sem)
    rgb[camp] = lav[camp]
    rgb = rgb * sombra[..., None]
    # mar: mais escuro no fundo, claro na costa, espuma na beirada
    d_costa = cv2.distanceTransform(mar.astype(np.uint8), cv2.DIST_L2, 3)
    prof = np.clip(d_costa / 40.0, 0, 1)
    agua = np.array([118, 168, 170], np.float32) * (1 - prof[..., None]) + np.array([24, 58, 98], np.float32) * prof[..., None]
    agua = agua * (0.92 + (_fbm(h, w, 8, sem + 80, 2) - 0.5) * 0.3)[..., None]
    rgb[mar] = agua[mar]
    espuma = mar & (d_costa <= 1.5)
    rgb[espuma] = (226, 236, 232)
    onda = mar & (np.abs(d_costa - (6 + _fbm(h, w, 30, sem + 90, 2) * 4)) < 0.5)
    rgb[onda] = rgb[onda] * 0.5 + np.array([200, 222, 226], np.float32) * 0.5
    # rios
    # rios mais largos rio abaixo, com curvas suavizadas (tira o degrau da grade de 8 direções)
    rio_f = rio.astype(np.float32)
    grosso = cv2.dilate(rio_f, np.ones((3, 3), np.uint8)) * (cv2.dilate(larg_rio.astype(np.float32) * rio_f, np.ones((3, 3), np.uint8)) > 1.0)
    rio_f = np.maximum(rio_f, grosso)
    rio_m = (cv2.GaussianBlur(rio_f, (0, 0), 1.1) > 0.28) & ~mar
    margem = cv2.dilate(rio_m.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool) & ~rio_m & ~mar
    rgb[margem] = rgb[margem] * 0.68
    rgb[rio_m] = (64, 138, 204)
    brilho = rio_m & (mistura._ruido(h, w, 3, sem + 54) > 0.75)
    rgb[brilho] = (150, 200, 235)

    rgb = cv2.resize(np.clip(rgb, 0, 255).astype(np.uint8), (W, H), interpolation=cv2.INTER_NEAREST)
    saida = np.zeros((H, W, 4), np.uint8)
    saida[..., 0], saida[..., 1], saida[..., 2], saida[..., 3] = rgb[..., 2], rgb[..., 1], rgb[..., 0], 255
    if devolver_dados:
        return saida, {"altitude": alt, "rio": rio, "mar": mar}
    return saida
