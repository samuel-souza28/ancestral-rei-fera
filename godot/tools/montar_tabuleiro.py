#!/usr/bin/env python3
# Mapa-múndi de Gaia no estilo tabuleiro: chão misturado (mistura.py) sob luz de âmbar, grade de hexágonos
# à mostra, veios de Mana dourados, corrupção roxa contida pela muralha, ícones dos lugares, enfeites no mar,
# placas de nome e moldura rúnica. É a imagem que a tela do mapa vai mostrar no Godot (fase 2).
# Uso: python3 tools/montar_tabuleiro.py saida.png [--selecionar id] [--sem-moldura]
import argparse, json, math, os, sys
import numpy as np
import cv2
import cairocffi as cairo
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import mistura

RAIZ = os.path.join(AQUI, "..")
PASTA = os.path.join(RAIZ, "assets", "mapa")
TW, TH, SOBRA = 128.0, 137.0, 1.02
MOLD = 58                                         # espessura da moldura
OURO = (1.0, 0.78, 0.30)


def centro(c, r):
    return TW * (c + 0.5 + 0.5 * (r & 1)), TH / 2 + 0.75 * TH * r


def hexa(g, x, y, w=TW, h=TH):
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


def png(caminho):
    """Abre um PNG como superfície cairo (cores pré-multiplicadas)."""
    im = Image.open(caminho).convert("RGBA")
    a = np.asarray(im).astype(np.float32)
    al = a[..., 3:4] / 255.0
    bgra = np.dstack([a[..., 2:3] * al, a[..., 1:2] * al, a[..., 0:1] * al, a[..., 3:4]]).astype(np.uint8)
    bgra = np.ascontiguousarray(bgra)
    sup = cairo.ImageSurface.create_for_data(bytearray(bgra.tobytes()), cairo.FORMAT_ARGB32, im.width, im.height)
    return sup


def carimbo(g, sup, x, y, largura, ancora=(0.5, 0.5), espelhar=False, girar=0.0):
    esc = largura / sup.get_width()
    g.save()
    g.translate(x, y)
    if girar:
        g.rotate(girar)
    g.scale(-esc if espelhar else esc, esc)
    g.set_source_surface(sup, -sup.get_width() * ancora[0], -sup.get_height() * ancora[1])
    g.paint()
    g.restore()


def caminho_hex(pos, por_id, a, b):
    """Sequência de centros de hexágono de a até b (linha reta na grade), para traçar veios de Mana."""
    (x0, y0), (x1, y1) = pos[a], pos[b]
    pts, passos = [], max(2, int(math.hypot(x1 - x0, y1 - y0) / (TW * 0.5)))
    for i in range(passos + 1):
        t = i / passos
        pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
    return pts


def montar(saida, selecionar=None, moldura=True, por_relevo=False):
    mundo = json.load(open(os.path.join(RAIZ, "data", "gaia_esboco.json"), encoding="utf-8"))
    cols, lins = mundo["grade"]["colunas"], mundo["grade"]["linhas"]
    W = int(TW * (cols + 0.5)) + 2
    H = int(TH * (0.75 * (lins - 1) + 1)) + 2
    regs = mundo["regioes"]
    por_id = {r["id"]: r for r in regs}
    pos = {r["id"]: centro(r["grade"]["col"], r["grade"]["lin"]) for r in regs}
    pecas_t = {f[:-4]: cairo.ImageSurface.create_from_png(os.path.join(PASTA, "terreno", f))
               for f in os.listdir(os.path.join(PASTA, "terreno")) if f.endswith(".png")}

    # 1) chão misturado
    if por_relevo:
        import relevo
        bgra = relevo.terreno(mundo, pecas_t, pos, W, H, TW, TH, SOBRA).astype(np.float32)
    else:
        bgra = mistura.terreno(mundo, pecas_t, pos, W, H, TW, TH, SOBRA).astype(np.float32)
    rgb = bgra[..., [2, 1, 0]]

    # 2) luz de âmbar: um pouco menos saturado e mais quente
    cinza = rgb.mean(axis=2, keepdims=True)
    rgb = rgb * 0.86 + cinza * 0.14
    rgb = rgb * np.array([1.07, 1.00, 0.84], np.float32) + np.array([10, 4, -4], np.float32)

    # 3) corrupção encostada na muralha (brilho magenta do lado de lá)
    la = mistura._lado_de_la(mundo, pos, W, H, TW, TH)
    d = cv2.distanceTransform((~la).astype(np.uint8), cv2.DIST_L2, 3)
    dla = cv2.distanceTransform(la.astype(np.uint8), cv2.DIST_L2, 3)
    perto = (la & (dla < 90))
    f = np.where(perto, np.clip(1 - dla / 90.0, 0, 1) ** 1.5, 0)[..., None]
    rgb = rgb * (1 - f * 0.35) + np.array([200, 40, 170], np.float32) * f * 0.35

    # 4) veios de Mana (camada separada com brilho)
    mana = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
    gm = cairo.Context(mana)
    gm.set_line_cap(cairo.LINE_CAP_ROUND)
    gm.set_line_join(cairo.LINE_JOIN_ROUND)
    ach = lambda fixa: next(r["id"] for r in regs if r["fixa"] == fixa or r["nome"] == fixa)
    bosque = ach("bosque_de_ambar")
    destinos = [ach("torre_ancestral"), ach("Catarata de Cristal")]
    destinos += [r["id"] for r in regs if any(p["tipo"] == "pedra_runica" for p in r["pontos_de_interesse"])]
    rng = np.random.default_rng(mundo["semente"])
    for dest in destinos:
        base = caminho_hex(pos, por_id, bosque, dest)
        for ramo in range(2):
            pts = [(x + rng.normal(0, 16), y + rng.normal(0, 14)) if 0 < i < len(base) - 1 else (x, y)
                   for i, (x, y) in enumerate(base)]
            gm.set_source_rgba(1.0, 0.80, 0.35, 1.0 if ramo == 0 else 0.7)
            gm.set_line_width(3.2 if ramo == 0 else 1.8)
            curva(gm, pts)
            gm.stroke()
    m = np.ndarray((H, W, 4), np.uint8, buffer=mana.get_data()).astype(np.float32)[..., [2, 1, 0, 3]]
    al = m[..., 3:4] / 255.0
    glow = cv2.GaussianBlur(al, (0, 0), 7)[..., None] * 1.6
    rgb = rgb + np.array([255, 190, 70], np.float32) * np.clip(glow, 0, 1) * 0.5
    rgb = rgb * (1 - al) + np.array([255, 228, 150], np.float32) * al
    rgb = np.clip(rgb, 0, 255).astype(np.uint8)

    # superfície final (com espaço para a moldura)
    mg = MOLD if moldura else 0
    WF, HF = W + 2 * mg, H + 2 * mg
    sup = cairo.ImageSurface(cairo.FORMAT_ARGB32, WF, HF)
    g = cairo.Context(sup)
    base = np.zeros((H, W, 4), np.uint8)
    base[..., 0], base[..., 1], base[..., 2], base[..., 3] = rgb[..., 2], rgb[..., 1], rgb[..., 0], 255
    base_sup = cairo.ImageSurface.create_for_data(bytearray(base.tobytes()), cairo.FORMAT_ARGB32, W, H)
    g.translate(mg, mg)
    g.set_source_surface(base_sup, 0, 0)
    g.paint()

    # 5) grade de tabuleiro
    g.set_line_width(1.3)
    for reg in regs:
        hexa(g, *pos[reg["id"]])
        g.set_source_rgba(0.16, 0.10, 0.05, 0.30)
        g.stroke()

    # 6) rios e muralha
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    g.set_line_join(cairo.LINE_JOIN_ROUND)
    for rota in mundo["rotas"]:
        g.set_dash([10, 8])
        g.set_source_rgba(0.96, 0.86, 0.62, 0.95)
        g.set_line_width(5)
        curva(g, [pos[i] for i in rota["regioes"]])
        g.stroke()
        g.set_dash([])
    for rio in ([] if por_relevo else mundo["rios"]):        # no relevo, os rios já nascem do terreno
        pts = [pos[i] for i in rio["regioes"]]
        for larg, cor in ((13, (0.12, 0.20, 0.26, 0.55)), (9, (0.24, 0.55, 0.82, 1.0)), (3, (0.70, 0.88, 1.0, 0.8))):
            g.set_source_rgba(*cor)
            g.set_line_width(larg)
            curva(g, pts)
            g.stroke()
    linha = mistura.linha_muralha(mundo, pos, TW, TH)
    if linha:
        for larg, cor in ((20, (0.10, 0.08, 0.10)), (15, (0.55, 0.53, 0.52)), (6, (0.70, 0.68, 0.66))):
            g.set_source_rgb(*cor)
            g.set_line_width(larg)
            g.move_to(*linha[0])
            for p_ in linha[1:]:
                g.line_to(*p_)
            g.stroke()
        acum, prox = 0.0, 0.0
        for (x0, y0), (x1, y1) in zip(linha[:-1], linha[1:]):
            seg = math.hypot(x1 - x0, y1 - y0)
            while seg and prox <= acum + seg:
                t = (prox - acum) / seg
                mx, my = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
                g.arc(mx, my, 9, 0, 2 * math.pi)
                g.set_source_rgba(0.5, 0.85, 1.0, 0.35)
                g.fill()
                g.move_to(mx, my - 7)
                g.line_to(mx + 4, my)
                g.line_to(mx, my + 7)
                g.line_to(mx - 4, my)
                g.close_path()
                g.set_source_rgb(0.62, 0.90, 1.0)
                g.fill()
                prox += 52
            acum += seg

    # 7) ícones
    L = lambda n: png(os.path.join(PASTA, "lugares", n + ".png"))
    A = lambda n: png(os.path.join(PASTA, "agua_muralha", n + ".png"))
    icone_lugar = {"Reino Nobre": "reino_nobre", "Thorium": "thorium", "Torre Ancestral": "torre_ancestral",
                   "Catarata de Cristal": "catarata_de_cristal", "Uz": "uz", "Reino Inferior": "reino_inferior",
                   "Bosque de Âmbar": "bosque_de_ambar"}
    marcas = []                                   # (y, função) para desenhar de cima para baixo
    n_ruina, n_pedra = 0, 0
    for reg in regs:
        x, y = pos[reg["id"]]
        icones = []
        if reg["nome"] in icone_lugar:
            icones.append((icone_lugar[reg["nome"]], 150))
        for p_ in reg["pontos_de_interesse"]:
            if p_["tipo"] == "moinho":
                icones.append(("moinho", 112))
            elif p_["tipo"] == "ruinas":
                n_ruina += 1
                icones.append(("ruinas_%d" % (1 + n_ruina % 2), 104))
            elif p_["tipo"] == "pedra_runica":
                icones.append(("pedra_runica_em_pe" if p_.get("forma") == "em_pe" else "pedra_runica_redonda", 70))
        for i, (nome, larg) in enumerate(icones):
            dx = (i - (len(icones) - 1) / 2) * 62
            base_y = y + TH * (0.48 if reg["grade"]["lin"] == 0 else 0.30)     # na primeira linha, desce para não sair do mapa
            marcas.append((y, lambda x=x, by=base_y, dx=dx, nome=nome, larg=larg: carimbo(g, L(nome), x + dx, by, larg, (0.5, 1.0))))
    # portão e torres nas pontas da muralha
    if linha:
        portao = next(r for r in regs if r["nome"] == "Portão da Muralha")
        px, py = pos[portao["id"]]
        qx, qy = min(linha, key=lambda p: (p[0] - px) ** 2 + (p[1] - py) ** 2)
        marcas.append((qy, lambda: carimbo(g, L("portao_da_muralha"), qx, qy + 26, 150, (0.5, 1.0))))
        for (ex, ey), esp in ((linha[0], False), (linha[-1], True)):
            marcas.append((ey, lambda ex=ex, ey=ey, esp=esp: carimbo(g, A("muralha_torre"), ex, ey + 30, 104, (0.5, 1.0), esp)))
    for _, f in sorted(marcas, key=lambda m: m[0]):
        f()
    # enfeites no mar
    def no_mar(idr, nome, larg):
        if idr in pos and por_id[idr]["bioma"] == "mar":
            x, y = pos[idr]
            carimbo(g, A(nome), x, y, larg)
    no_mar("gaia-00-03", "circulo_runico", 118)
    no_mar("gaia-01-04", "navio", 96)
    no_mar("gaia-00-06", "ilhota", 82)
    no_mar("gaia-00-08", "serpente_marinha", 112)
    no_mar("gaia-00-10", "ilhota", 70)

    # 8) seleção
    if selecionar:
        x, y = pos[selecionar]
        g.set_source_rgba(0, 0, 0, 0.40)
        g.rectangle(0, 0, W, H)
        hexa(g, x, y)
        g.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
        g.fill()
        for k, a in ((1.22, 0.14), (1.13, 0.26), (1.06, 0.42)):
            hexa(g, x, y, TW * k, TH * k)
            hexa(g, x, y)
            g.set_source_rgba(*OURO, a)
            g.fill()
        g.set_fill_rule(cairo.FILL_RULE_WINDING)
        hexa(g, x, y)
        g.set_source_rgba(1.0, 0.88, 0.5, 0.16)
        g.fill_preserve()
        g.set_source_rgb(1.0, 0.92, 0.6)
        g.set_line_width(5)
        g.stroke()

    # 9) placas de nome
    placa = png(os.path.join(PASTA, "moldura", "placa_nome.png"))
    pw_, ph_ = placa.get_width(), placa.get_height()
    g.select_font_face("DejaVu Serif", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    for reg in regs:
        if not reg["nome"]:
            continue
        x, y = pos[reg["id"]]
        if reg["nome"] == "Portão da Muralha" and linha:
            x, y = qx, qy + 26 - TH * 0.30
        futuro = any(a.get("futuro") for a in reg["assentamentos"])
        txt = reg["nome"] + (" (futuro)" if futuro else "")
        g.set_font_size(18)
        xb, _yb, ew, eh, _xa, _ya = g.text_extents(txt)
        alt = 40.0
        esc = alt / ph_
        lado = 48                                  # pedaço das pontas da placa que não estica (px da peça)
        larg = ew + 44
        bx, by = x - larg / 2, y + TH * 0.30 + 2
        meio_dest = max(1.0, larg - 2 * lado * esc)
        for (sx, sw, dx, dw) in ((0, lado, bx, lado * esc), (lado, pw_ - 2 * lado, bx + lado * esc, meio_dest),
                                 (pw_ - lado, lado, bx + lado * esc + meio_dest, lado * esc)):
            g.save()
            g.rectangle(dx, by, dw, alt)
            g.clip()
            g.translate(dx, by)
            g.scale(dw / sw, esc)
            g.set_source_surface(placa, -sx, 0)
            g.paint()
            g.restore()
        tx, ty = x - ew / 2 - xb, by + alt / 2 + eh / 2 - 1
        g.move_to(tx, ty)
        g.text_path(txt)
        g.set_source_rgb(0.18, 0.10, 0.04)
        g.set_line_width(3)
        g.stroke()
        g.move_to(tx, ty)
        g.set_source_rgb(0.99, 0.92, 0.72)
        g.show_text(txt)

    # 10) título e rosa dos ventos
    rolo = png(os.path.join(PASTA, "moldura", "pergaminho_titulo.png"))
    carimbo(g, rolo, 205, 70, 360)
    g.set_font_size(48)
    xb, _yb, ew, eh, _xa, _ya = g.text_extents("GAIA")
    g.move_to(205 - ew / 2 - xb, 70 + eh / 2 - 8)
    g.set_source_rgb(0.32, 0.18, 0.08)
    g.show_text("GAIA")
    rosa = png(os.path.join(PASTA, "moldura", "rosa_dos_ventos.png"))
    rx, ry = 120, H - 120
    carimbo(g, rosa, rx, ry, 190)
    g.set_font_size(26)
    g.move_to(rx - 9, ry - 100)
    g.text_path("N")
    g.set_source_rgb(0.2, 0.1, 0.03)
    g.set_line_width(4)
    g.stroke_preserve()
    g.set_source_rgb(1.0, 0.86, 0.5)
    g.fill()
    g.translate(-mg, -mg)

    # 11) moldura rúnica
    if moldura:
        borda = png(os.path.join(PASTA, "moldura", "moldura_borda.png"))
        canto = png(os.path.join(PASTA, "moldura", "moldura_canto.png"))
        corte = 10                                 # as pontas da faixa têm borda escura: corta para emendar sem linha
        tira = cairo.ImageSurface(cairo.FORMAT_ARGB32, borda.get_width() - 2 * corte, borda.get_height())
        gt = cairo.Context(tira)
        gt.set_source_surface(borda, -corte, 0)
        gt.paint()
        borda = tira
        bw = borda.get_width() * MOLD / borda.get_height()
        for lado in range(4):
            g.save()
            if lado == 0:
                g.translate(0, 0)
                comp = WF
            elif lado == 1:
                g.translate(WF, 0)
                g.rotate(math.pi / 2)
                comp = HF
            elif lado == 2:
                g.translate(WF, HF)
                g.rotate(math.pi)
                comp = WF
            else:
                g.translate(0, HF)
                g.rotate(-math.pi / 2)
                comp = HF
            x = 0.0
            while x < comp:
                carimbo(g, borda, x, 0, bw, (0, 0))
                x += bw - 2
            g.restore()
        braco, folga = 110.0, 10.0                  # espessura do braço do canto e margem vazia da peça (px)
        ec = MOLD / braco
        cw = canto.get_width() * ec
        for (x, y, ang) in ((0, 0, 0), (WF, 0, math.pi / 2), (WF, HF, math.pi), (0, HF, -math.pi / 2)):
            g.save()
            g.translate(x, y)
            g.rotate(ang)
            carimbo(g, canto, -folga * ec, -folga * ec, cw, (0, 0))
            g.restore()
    sup.write_to_png(saida)
    return WF, HF


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("saida")
    ap.add_argument("--selecionar", default=None)
    ap.add_argument("--sem-moldura", action="store_true")
    ap.add_argument("--relevo", action="store_true", help="terreno gerado por código (relevo e rios de verdade)")
    a = ap.parse_args()
    print(montar(a.saida, a.selecionar, not a.sem_moldura, a.relevo))
