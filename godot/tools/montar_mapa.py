#!/usr/bin/env python3
# Prévia do mapa-múndi montado com as peças hexagonais (assets/mapa/terreno) a partir de data/gaia.json.
# É o mesmo encaixe que a tela do mapa vai fazer no Godot (fase 2).
# Uso: python3 tools/montar_mapa.py saida.png [--selecionar id_da_regiao] [--escala 1.0]
import argparse, json, math, os
import sys
import cairocffi as cairo
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..")
TW = 128.0                      # largura da peça
TH = 137.0                      # altura da peça (as peças do Gemini são um pouco achatadas)
SOBRA = 1.02                    # peças 2% maiores para não abrir fresta entre elas


def centro(c, r):
    return TW * (c + 0.5 + 0.5 * (r & 1)), TH / 2 + 0.75 * TH * r


def carregar_pecas():
    pecas = {}
    pasta = os.path.join(RAIZ, "assets", "mapa", "terreno")
    for f in os.listdir(pasta):
        if f.endswith(".png"):
            pecas[f[:-4]] = cairo.ImageSurface.create_from_png(os.path.join(pasta, f))
    return pecas


def hexa(g, x, y, w, h):
    g.move_to(x, y - h / 2)
    g.line_to(x + w / 2, y - h / 4)
    g.line_to(x + w / 2, y + h / 4)
    g.line_to(x, y + h / 2)
    g.line_to(x - w / 2, y + h / 4)
    g.line_to(x - w / 2, y - h / 4)
    g.close_path()


def curva(g, pts):
    ext = [pts[0]] + pts + [pts[-1]]
    g.move_to(*pts[0])
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        g.curve_to(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
                   p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])


def montar(saida, selecionar=None, misturar=True, grade=0.08, guia=False):
    mundo = json.load(open(os.path.join(RAIZ, "data", "gaia_esboco.json"), encoding="utf-8"))
    cols, lins = mundo["grade"]["colunas"], mundo["grade"]["linhas"]
    W = int(TW * (cols + 0.5)) + 2
    H = int(TH * (0.75 * (lins - 1) + 1)) + 2
    dy = 0.0
    if guia:                                  # guia para o Gemini: proporção 3:2, sem nomes nem grade
        H2 = int(round(W * 2 / 3))
        dy = (H2 - H) / 2
        H = H2
        grade = 0.0
    sup = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    g = cairo.Context(sup)
    g.set_source_rgb(0.10, 0.08, 0.06)
    g.paint()
    pecas = carregar_pecas()
    por_id = {r["id"]: r for r in mundo["regioes"]}
    pos = {r["id"]: (centro(r["grade"]["col"], r["grade"]["lin"])[0], centro(r["grade"]["col"], r["grade"]["lin"])[1] + dy)
           for r in mundo["regioes"]}

    # 1) terreno: misturado (bordas orgânicas, litoral e lavouras contínuos) ou peça por peça
    if misturar:
        import mistura
        arr = mistura.terreno(mundo, pecas, pos, W, H, TW, TH, SOBRA)
        img = cairo.ImageSurface.create_for_data(arr, cairo.FORMAT_ARGB32, W, H)
        g.set_source_surface(img, 0, 0)
        g.paint()
    for reg in ([] if misturar else sorted(mundo["regioes"], key=lambda r: (r["grade"]["lin"], r["grade"]["col"]))):
        x, y = pos[reg["id"]]
        var = 1 + reg["semente"] % 2
        espelhar = False
        if reg["bioma"] == "litoral":
            # litoral_1 tem o mar à direita e litoral_2 à esquerda: vira a peça para o lado do mar
            lados_mar = [d for d, v in reg["vizinhas"].items() if por_id[v]["bioma"] == "mar"]
            mar_oeste = sum(1 for d in lados_mar if "oeste" in d) >= sum(1 for d in lados_mar if "leste" in d)
            espelhar = (var == 1) == mar_oeste
        p = pecas["%s_%d" % (reg["bioma"], var)]
        g.save()
        g.translate(x, y)
        g.scale((-1 if espelhar else 1) * TW * SOBRA / p.get_width(), TH * SOBRA / p.get_height())
        g.set_source_surface(p, -p.get_width() / 2, -p.get_height() / 2)
        g.paint()
        g.restore()

    # 2) linhas das regiões, bem leves
    g.set_line_width(1.2)
    for reg in mundo["regioes"]:
        x, y = pos[reg["id"]]
        hexa(g, x, y, TW, TH)
        g.set_source_rgba(0.12, 0.08, 0.04, grade if misturar else 0.28)
        g.stroke()

    # 3) rota, rios e muralha
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    g.set_line_join(cairo.LINE_JOIN_ROUND)
    for rota in mundo["rotas"]:
        pts = [pos[i] for i in rota["regioes"]]
        g.set_dash([10, 8])
        g.set_source_rgba(0.95, 0.85, 0.60, 0.95)
        g.set_line_width(5)
        curva(g, pts)
        g.stroke()
        g.set_dash([])
    for rio in mundo["rios"]:
        pts = [pos[i] for i in rio["regioes"]]
        for larg, cor in ((13, (0.10, 0.20, 0.30, 0.55)), (9, (0.22, 0.52, 0.85, 1.0)), (3, (0.65, 0.85, 1.0, 0.8))):
            g.set_source_rgba(*cor)
            g.set_line_width(larg)
            curva(g, pts)
            g.stroke()
    import mistura
    linha = mistura.linha_muralha(mundo, pos, TW, TH)
    if linha:
        for larg, cor in ((17, (0.12, 0.10, 0.12)), (12, (0.60, 0.58, 0.60)), (4, (0.74, 0.72, 0.74))):
            g.set_source_rgb(*cor)
            g.set_line_width(larg)
            g.move_to(*linha[0])
            for p_ in linha[1:]:
                g.line_to(*p_)
            g.stroke()
        # ameias e cristais ao longo da muralha
        acum, prox = 0.0, 0.0
        for (x0, y0), (x1, y1) in zip(linha[:-1], linha[1:]):
            seg = math.hypot(x1 - x0, y1 - y0)
            while prox <= acum + seg:
                t = (prox - acum) / seg if seg else 0
                mx, my = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                g.set_source_rgb(0.45, 0.80, 1.0)
                g.move_to(mx, my - 8)
                g.line_to(mx + 4, my)
                g.line_to(mx, my + 8)
                g.line_to(mx - 4, my)
                g.close_path()
                g.fill()
                prox += 46
            acum += seg

    # 4) seleção
    if selecionar:
        x, y = pos[selecionar]
        g.set_source_rgba(0, 0, 0, 0.42)
        g.rectangle(0, 0, W, H)
        hexa(g, x, y, TW, TH)
        g.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        g.fill()
        g.set_fill_rule(cairo.FILL_RULE_WINDING)
        for k, a in ((1.20, 0.16), (1.12, 0.28), (1.06, 0.45)):
            hexa(g, x, y, TW * k, TH * k)
            hexa(g, x, y, TW, TH)
            g.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
            g.set_source_rgba(1.0, 0.80, 0.30, a)
            g.fill()
            g.set_fill_rule(cairo.FILL_RULE_WINDING)
        hexa(g, x, y, TW, TH)
        g.set_source_rgba(1.0, 0.85, 0.45, 0.18)
        g.fill_preserve()
        g.set_source_rgb(1.0, 0.90, 0.55)
        g.set_line_width(5)
        g.stroke()

    # 5) nomes (na guia, só marcadores coloridos nos lugares)
    if guia:
        cores = {"reino_nobre": (0.85, 0.10, 0.10), "thorium": (1.0, 0.55, 0.05), "torre_ancestral": (0.45, 0.80, 1.0),
                 "catarata_de_cristal": (0.0, 0.85, 0.85), "uz": (1.0, 0.90, 0.10), "reino_inferior": (0.45, 0.25, 0.08),
                 "portao_da_muralha": (1.0, 1.0, 1.0), "moinho": (0.55, 1.0, 0.10), "ruinas": (0.05, 0.05, 0.05)}
        ids_lugar = {"Reino Nobre": "reino_nobre", "Thorium": "thorium", "Torre Ancestral": "torre_ancestral",
                     "Catarata de Cristal": "catarata_de_cristal", "Uz": "uz", "Reino Inferior": "reino_inferior",
                     "Portão da Muralha": "portao_da_muralha"}
        for reg in mundo["regioes"]:
            x, y = pos[reg["id"]]
            chaves = []
            if reg["nome"] in ids_lugar:
                chaves.append(ids_lugar[reg["nome"]])
            for p_ in reg["pontos_de_interesse"]:
                if p_["tipo"] in ("moinho", "ruinas"):
                    chaves.append(p_["tipo"])
            for i, ch in enumerate(chaves):
                g.arc(x + i * 34, y, 15, 0, 2 * math.pi)
                g.set_source_rgb(*cores[ch])
                g.fill_preserve()
                g.set_source_rgb(1, 1, 1) if ch != "portao_da_muralha" else g.set_source_rgb(0, 0, 0)
                g.set_line_width(4)
                g.stroke()
        sup.write_to_png(saida)
        return W, H
    g.select_font_face("DejaVu Serif", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    for reg in mundo["regioes"]:
        if not reg["nome"]:
            continue
        x, y = pos[reg["id"]]
        futuro = any(a.get("futuro") for a in reg["assentamentos"])
        txt = reg["nome"] + (" (futuro)" if futuro else "")
        g.set_font_size(20)
        xb, _yb, ew, eh, _xa, _ya = g.text_extents(txt)
        bx, by = x - ew / 2 - 10, y + TH * 0.22
        g.set_source_rgba(0.95, 0.88, 0.70, 0.96)
        g.rectangle(bx, by, ew + 20, eh + 14)
        g.fill_preserve()
        g.set_source_rgb(0.40, 0.25, 0.10)
        g.set_line_width(2)
        g.stroke()
        g.move_to(x - ew / 2 - xb, by + eh + 6)
        g.show_text(txt)
    sup.write_to_png(saida)
    return W, H


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("saida")
    ap.add_argument("--selecionar", default=None)
    ap.add_argument("--pecas", action="store_true", help="sem mistura: uma peça por hexágono")
    ap.add_argument("--guia", action="store_true", help="imagem-guia para o Gemini (3:2, sem nomes)")
    a = ap.parse_args()
    print(montar(a.saida, a.selecionar, misturar=not a.pecas, guia=a.guia))
