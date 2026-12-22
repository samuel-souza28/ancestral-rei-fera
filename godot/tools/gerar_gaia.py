#!/usr/bin/env python3
# Fase 1 do plano do mapa-múndi: Gaia em regiões hexagonais, a partir do mapa conceitual do criador
# (tools/gaia_conceito.png). Cada hexágono lê o terreno pintado embaixo dele; os lugares com nome, os rios,
# a muralha e o Reino Desconhecido são marcados à mão pelas posições na imagem.
# Uso: python3 tools/gerar_gaia.py [--json data/gaia_esboco.json] [--png previa.png] [--sobre sobre_a_imagem.png]
import argparse, json, math, os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
REFERENCIA = os.path.join(AQUI, "gaia_conceito.png")   # 1536 × 1024
SEMENTE = 71931                    # a mesma das árvores do Bosque (createForest da v508)
RAIO = 50.0                        # raio do hexágono em pixels da imagem de referência
MARGEM = 18                        # moldura da imagem
REGIAO_PX = [3000, 2300]           # tamanho inicial de cada área jogável gerada
LAT_N, LAT_S = 46.0, 34.0          # latitudes fictícias do topo e da base da imagem
LON_O, LON_L = -12.0, 8.0

DIRS = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]          # axiais (q, r)
NOME_DIR = ["leste", "nordeste", "noroeste", "oeste", "sudoeste", "sudeste"]

BIOMAS = {
    "mar": "Mar",
    "montanhas": "Montanhas",
    "bosque_ambar": "Floresta de âmbar",
    "floresta_temperada": "Floresta temperada",
    "planicies": "Planícies",
    "campos": "Campos e lavouras",
    "litoral": "Litoral e penhascos",
    "corrompida": "Região corrompida",
}
RECEITA_PRONTA = {"bosque_ambar", "floresta_temperada"}      # biomas com arte pronta no jogo

# Lugares do mapa conceitual (posição na imagem de 1536 × 1024)
LUGARES = [
    {"id": "thorium", "nome": "Thorium", "xy": (700, 120), "bioma": "planicies",
     "assentamento": {"nome": "Thorium", "tipo": "Cidade", "futuro": True}},
    {"id": "reino_nobre", "nome": "Reino Nobre", "xy": (655, 400), "bioma": "planicies",
     "assentamento": {"nome": "Reino Nobre", "tipo": "Capital"}},
    {"id": "bosque_de_ambar", "nome": "Bosque de Âmbar", "xy": (1000, 300), "bioma": "bosque_ambar",
     "fixa": True, "poi": [{"tipo": "teleporte", "nome": "Teleporte da Torre Ancestral",
                            "onde": "recanto entre os paredões do norte", "leva_a": "torre_ancestral"}]},
    {"id": "torre_ancestral", "nome": "Torre Ancestral", "xy": (1262, 110), "bioma": "montanhas",
     "fixa": True, "poi": [{"tipo": "torre", "nome": "Torre Ancestral", "acesso": "teleporte do Bosque de Âmbar"}]},
    {"id": "catarata_de_cristal", "nome": "Catarata de Cristal", "xy": (1150, 480), "bioma": "montanhas",
     "poi": [{"tipo": "cachoeira", "nome": "Catarata de Cristal"}, {"tipo": "cristais", "nome": "Cristais da Catarata"}]},
    {"id": "uz", "nome": "Uz", "xy": (850, 690), "bioma": "planicies",
     "assentamento": {"nome": "Uz", "tipo": "Vila"}},
    {"id": "reino_inferior", "nome": "Reino Inferior", "xy": (420, 760), "bioma": "floresta_temperada",
     "assentamento": {"nome": "Reino Inferior", "tipo": "Vila"}},
    {"id": "portao_da_muralha", "nome": "Portão da Muralha", "xy": (965, 790), "bioma": "planicies",
     "poi": [{"tipo": "portao", "nome": "Portão da Muralha", "leva_a": "Reino Desconhecido"}]},
    {"id": "reino_desconhecido", "nome": "Reino Desconhecido", "xy": (1320, 885), "bioma": "corrompida"},
]
RUINAS = [(330, 655), (580, 815), (1450, 720), (1400, 960), (1230, 960)]
MOINHO = (310, 400)
PEDRAS_RUNICAS = [(560, 175), (760, 640), (1180, 640), (300, 700)]   # pedras com runas de Mana acesas
ROTA_NORTE = [(655, 400), (690, 290), (715, 190), (700, 120)]       # "Rota para o norte"
RIOS = [
    {"nome": None, "pontos": [(960, 455), (870, 515), (745, 555), (640, 615), (660, 690), (745, 745), (850, 800)]},
    {"nome": None, "pontos": [(1240, 175), (1230, 300), (1170, 420), (1150, 480), (1100, 600), (980, 650), (900, 720), (850, 790)]},
]
MURALHA = [(560, 1035), (1530, 548)]   # linha da muralha; o lado de baixo/direita é o Reino Desconhecido
# Zonas desenhadas à mão sobre o mapa conceitual (a cor sozinha não separa mata de prado nessa pintura)
ZONAS = {
    "bosque_ambar": [[(760, 150), (1000, 125), (1270, 240), (1275, 470), (960, 475), (780, 340)]],
    "floresta_temperada": [[(150, 590), (560, 560), (640, 640), (600, 780), (700, 800), (760, 930), (560, 1005), (160, 1005), (120, 800)],
                           [(860, 515), (1095, 515), (1120, 640), (1000, 690), (880, 640)],
                           [(300, 225), (600, 225), (560, 330), (330, 330)]],
    "cidade": [[(465, 295), (860, 295), (860, 545), (465, 545)]],     # castelo e casas do Reino Nobre (pedra, não rocha)
    "campos": [[(170, 330), (480, 330), (470, 470), (330, 565), (160, 565)],
               [(900, 675), (1075, 675), (1060, 765), (900, 765)]],
}
TERRITORIO = {                         # sedes dos reinos e alcance aproximado (em hexágonos)
    "Reino Nobre": ((655, 400), 3),
    "Reino Inferior": ((420, 760), 2),
}


def offset_para_axial(c, r):
    return c - (r - (r & 1)) // 2, r


def axial_para_offset(q, r):
    return q + (r - (r & 1)) // 2, r


def centro(c, r):
    w = math.sqrt(3) * RAIO
    return MARGEM + w * (c + 0.5 + 0.5 * (r & 1)), MARGEM + RAIO + 1.5 * RAIO * r


def hex_mais_proximo(x, y, chaves):
    return min(chaves, key=lambda k: (centro(*k)[0] - x) ** 2 + (centro(*k)[1] - y) ** 2)


def dentro_poligono(x, y, poli):
    dentro = False
    j = len(poli) - 1
    for i in range(len(poli)):
        xi, yi = poli[i]
        xj, yj = poli[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            dentro = not dentro
        j = i
    return dentro


def zona(x, y):
    for b, polis in ZONAS.items():
        if any(dentro_poligono(x, y, p) for p in polis):
            return b
    return None


def lado_muralha(x, y):
    (x0, y0), (x1, y1) = MURALHA
    return (x1 - x0) * (y - y0) - (y1 - y0) * (x - x0) > 0     # > 0: além da muralha


def classes_de_pixel(img):
    hsv = np.asarray(img.convert("HSV")).astype(np.float32)
    h, s, v = hsv[..., 0] * 360 / 255, hsv[..., 1] / 255, hsv[..., 2] / 255
    mar = (h >= 185) & (h <= 226) & (s > 0.70) & (v > 0.25)
    roxo = (h >= 262) & (h <= 335) & (s >= 0.42)
    rocha = (((h >= 214) & (h <= 275) & (s < 0.50)) | (s < 0.14)) & ~mar & ~roxo
    ambar = (h >= 6) & (h <= 52) & (s > 0.60) & (v > 0.45)
    verde_escuro = (h >= 60) & (h <= 165) & (s > 0.30) & (v < 0.42)
    verde_claro = (h >= 55) & (h <= 165) & (s > 0.30) & (v >= 0.42)
    lavoura = (h >= 40) & (h <= 60) & (s > 0.55) & (v > 0.55)
    marrom = (h >= 15) & (h <= 45) & (s > 0.25) & (s <= 0.60) & (v < 0.62)   # penhascos e terra
    return {"mar": mar, "roxo": roxo, "rocha": rocha, "ambar": ambar, "verde_escuro": verde_escuro,
            "verde_claro": verde_claro, "lavoura": lavoura, "marrom": marrom}


def gerar():
    img = Image.open(REFERENCIA).convert("RGB")
    W, H = img.size
    cl = classes_de_pixel(img)
    yy, xx = np.mgrid[0:H, 0:W]

    cols = int((W - 2 * MARGEM) / (math.sqrt(3) * RAIO))
    lins = int((H - 2 * MARGEM - RAIO) / (1.5 * RAIO)) + 1
    celulas = {}
    for r in range(lins):
        for c in range(cols):
            x, y = centro(c, r)
            if x > W - MARGEM or y > H - MARGEM:
                continue
            m = (xx - x) ** 2 + (yy - y) ** 2 < (RAIO * 0.85) ** 2
            n = max(1, int(m.sum()))
            celulas[(c, r)] = {"x": x, "y": y, **{k: float(v[m].sum()) / n for k, v in cl.items()}}

    def vizinhos(k):
        q, r = offset_para_axial(*k)
        for i, (dq, dr) in enumerate(DIRS):
            n = axial_para_offset(q + dq, r + dr)
            if n in celulas:
                yield i, n

    # Bioma: mar, rocha e roxo pela cor; mata, lavoura e âmbar pelas zonas; o resto é planície
    for k, d in celulas.items():
        verde = d["verde_claro"] + d["verde_escuro"]
        z = zona(d["x"], d["y"])
        if lado_muralha(d["x"], d["y"]):
            b = "montanhas" if d["rocha"] > 0.45 else "corrompida"
        elif d["mar"] > 0.38:
            b = "mar"
        elif z == "cidade":
            b = "planicies"
        elif d["rocha"] > 0.38 or (verde < 0.18 and d["ambar"] < 0.2 and d["rocha"] > 0.15):
            b = "montanhas"
        elif z == "bosque_ambar" and d["ambar"] > 0.15:
            b = "bosque_ambar"
        elif z in ("floresta_temperada", "campos"):
            b = z
        else:
            b = "planicies"
        d["bioma"] = b

    # O banner "GAIA" e a rosa dos ventos cobrem o mapa: ali vale o terreno das vizinhas
    for (x0, y0, x1, y1) in [(20, 15, 335, 165), (1385, 25, 1515, 165)]:
        for k, d in celulas.items():
            if x0 <= d["x"] <= x1 and y0 <= d["y"] <= y1:
                d["coberta"] = True
    for _ in range(3):
        for k, d in celulas.items():
            if d.get("coberta"):
                viz = [celulas[n]["bioma"] for _, n in vizinhos(k) if not celulas[n].get("coberta")]
                if viz:
                    d["bioma"] = max(set(viz), key=viz.count)
                    d["coberta"] = False

    # Terra encostada no mar vira litoral (penhascos e praias da costa oeste)
    for k, d in celulas.items():
        if (d["bioma"] in ("planicies", "campos", "floresta_temperada") or (d["bioma"] == "montanhas" and d["x"] < 330)) and any(celulas[n]["bioma"] == "mar" for _, n in vizinhos(k)):
            d["bioma"] = "litoral"

    # Lugares com nome
    chaves = list(celulas)
    lugar_de = {}
    for L in LUGARES:
        k = hex_mais_proximo(*L["xy"], chaves)
        lugar_de[k] = L
        celulas[k]["bioma"] = L["bioma"]

    # Rios: liga os pontos de hexágono em hexágono
    def hexes_da_linha(pts):
        seq = []
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            passos = int(math.hypot(x1 - x0, y1 - y0) / (RAIO * 0.3)) + 1
            for i in range(passos + 1):
                t = i / passos
                k = hex_mais_proximo(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, chaves)
                if not seq or seq[-1] != k:
                    seq.append(k)
        return seq

    rios = [hexes_da_linha(R["pontos"]) for R in RIOS]
    rota = hexes_da_linha(ROTA_NORTE)

    # Muralha: fronteira entre os lados
    def alem(k):
        return lado_muralha(celulas[k]["x"], celulas[k]["y"])

    ids = {k: "gaia-%02d-%02d" % k for k in celulas}
    portao = next(k for k, L in lugar_de.items() if L["id"] == "portao_da_muralha")

    def centro_ref(k):
        return round(celulas[k]["x"], 1), round(celulas[k]["y"], 1)

    def dist_hex(a, b):
        qa, ra = offset_para_axial(*a)
        qb, rb = offset_para_axial(*b)
        return (abs(qa - qb) + abs(ra - rb) + abs(qa + ra - qb - rb)) // 2

    sedes = {nome: (hex_mais_proximo(*xy, chaves), alc) for nome, (xy, alc) in TERRITORIO.items()}

    regioes = []
    for k in sorted(celulas, key=lambda k: (k[1], k[0])):
        d = celulas[k]
        b = d["bioma"]
        x, y = d["x"], d["y"]
        reg = {
            "id": ids[k],
            "nome": None,
            "grade": {"col": k[0], "lin": k[1], "q": offset_para_axial(*k)[0], "r": k[1]},
            "ref_px": list(centro_ref(k)),
            "bioma": b,
            "latitude": round(LAT_N + (LAT_S - LAT_N) * y / H, 1),
            "longitude": round(LON_O + (LON_L - LON_O) * x / W, 1),
            "agua": {"rios": [], "mar": b == "mar"},
            "mana": {"tipo": "corrompida" if b == "corrompida" else "natural", "concentracao": None},
            "conhecimento": "UNKNOWN",
            "reino": None,
            "assentamentos": [],
            "pontos_de_interesse": [],
            "rotas": [],
            "muralha": [],
            "fixa": None,
            "receita_pronta": b in RECEITA_PRONTA,
            "visitavel": False,
            "semente": (SEMENTE * 1000003 + k[0] * 7919 + k[1] * 104729) & 0x7FFFFFFF,
            "vizinhas": {NOME_DIR[i]: ids[n] for i, n in vizinhos(k)},
        }
        if b == "corrompida" or alem(k):
            reg["reino"] = "Reino Desconhecido" if b != "mar" else None
        else:
            for nome, (sede, alc) in sedes.items():
                outro_lugar = k in lugar_de and lugar_de[k]["nome"] != nome
                if b not in ("mar", "montanhas") and dist_hex(k, sede) <= alc and not outro_lugar:
                    reg["reino"] = nome
                    break
        for i, n in vizinhos(k):
            if alem(k) != alem(n):
                reg["muralha"].append(NOME_DIR[i])
        if (MOINHO and hex_mais_proximo(*MOINHO, chaves) == k):
            reg["pontos_de_interesse"].append({"tipo": "moinho", "nome": "Moinho"})
        for n_, (rx, ry) in enumerate(PEDRAS_RUNICAS):
            if hex_mais_proximo(rx, ry, chaves) == k:
                reg["pontos_de_interesse"].append({"tipo": "pedra_runica", "nome": "Pedra rúnica",
                                                   "forma": "em_pe" if n_ % 2 == 0 else "redonda"})
        for rx, ry in RUINAS:
            if hex_mais_proximo(rx, ry, chaves) == k:
                reg["pontos_de_interesse"].append({"tipo": "ruinas", "nome": "Ruínas"})
        for ri, rio in enumerate(rios):
            if k in rio:
                j = rio.index(k)
                ent = sai = None
                for i, n in vizinhos(k):
                    if j > 0 and n == rio[j - 1]:
                        ent = NOME_DIR[i]
                    if j + 1 < len(rio) and n == rio[j + 1]:
                        sai = NOME_DIR[i]
                reg["agua"]["rios"].append({"rio": ri + 1, "entra_por": ent, "sai_por": sai})
        if k in rota:
            reg["rotas"].append("Rota para o norte")
        if k in lugar_de:
            L = lugar_de[k]
            reg["nome"] = L["nome"]
            if L.get("fixa"):
                reg["fixa"] = L["id"]
            if "assentamento" in L:
                reg["assentamentos"].append(L["assentamento"])
            reg["pontos_de_interesse"] += L.get("poi", [])
        if reg["fixa"] == "bosque_de_ambar":
            reg.update(visitavel=True, conhecimento="EXPLORED")
        if reg["fixa"] == "torre_ancestral":
            reg.update(visitavel=True, conhecimento="DISCOVERED", mapa_px=[4096, 4096])
        regioes.append(reg)

    # O que o Jin já conhece no começo: vizinhas do Bosque, a Torre (pelo teleporte) e os lugares com nome
    por_id = {r["id"]: r for r in regioes}
    bosque = next(r for r in regioes if r["fixa"] == "bosque_de_ambar")
    for vid in bosque["vizinhas"].values():
        if por_id[vid]["conhecimento"] == "UNKNOWN":
            por_id[vid]["conhecimento"] = "SUSPECTED"
    for r in regioes:
        if r["nome"] and r["conhecimento"] == "UNKNOWN" and r["nome"] != "Reino Desconhecido":
            r["conhecimento"] = "SUSPECTED"

    return {
        "formato": "ancestral-gaia",
        "versao": 2,
        "semente": SEMENTE,
        "nome": "Gaia",
        "nivel": "continente",
        "referencia": {"imagem": "tools/gaia_conceito.png", "largura": W, "altura": H, "raio_hex_px": RAIO},
        "grade": {"tipo": "hex_ponta_para_cima_odd_r", "colunas": cols, "linhas": lins, "direcoes": NOME_DIR},
        "regiao_px": REGIAO_PX,
        "biomas": BIOMAS,
        "estados_de_conhecimento": ["UNKNOWN", "SUSPECTED", "DISCOVERED", "MAPPED", "EXPLORED", "DOCUMENTED"],
        "regiao_inicial": bosque["id"],
        "rios": [{"nome": R["nome"], "regioes": [ids[k] for k in rio]} for R, rio in zip(RIOS, rios)],
        "rotas": [{"nome": "Rota para o norte", "regioes": [ids[k] for k in rota]}],
        "regioes": regioes,
    }


# ----------------------------------------------------------------------------- prévias
CORES = {
    "mar": (0.20, 0.42, 0.70), "montanhas": (0.56, 0.55, 0.62), "bosque_ambar": (0.88, 0.52, 0.16),
    "floresta_temperada": (0.24, 0.48, 0.24), "planicies": (0.60, 0.74, 0.36), "campos": (0.84, 0.76, 0.36),
    "litoral": (0.62, 0.54, 0.42), "corrompida": (0.52, 0.26, 0.62),
}


def _hexa(g, x, y, s):
    for i in range(6):
        a = math.radians(60 * i - 30)
        (g.move_to if i == 0 else g.line_to)(x + s * math.cos(a), y + s * math.sin(a))
    g.close_path()


def _curva(g, pts):
    ext = [pts[0]] + pts + [pts[-1]]
    g.move_to(*pts[0])
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        g.curve_to(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
                   p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1])


def previa(mundo, caminho, sobre_imagem=False):
    import cairocffi as cairo
    ref = mundo["referencia"]
    W, H = ref["largura"], ref["altura"]
    LW = 0 if sobre_imagem else 470
    sup = cairo.ImageSurface(cairo.FORMAT_RGB24, W + LW, H)
    g = cairo.Context(sup)
    por_id = {r["id"]: r for r in mundo["regioes"]}
    if sobre_imagem:
        tmp = caminho + ".tmp.png"
        Image.open(REFERENCIA).convert("RGB").save(tmp)
        g.set_source_surface(cairo.ImageSurface.create_from_png(tmp))
        g.paint()
        os.remove(tmp)
    else:
        g.set_source_rgb(0.93, 0.89, 0.80)
        g.paint()
    R = ref["raio_hex_px"]
    for reg in mundo["regioes"]:
        x, y = reg["ref_px"]
        _hexa(g, x, y, R - 1.0)
        if sobre_imagem:
            g.set_source_rgba(*CORES[reg["bioma"]], 0.38)
            g.fill_preserve()
            g.set_source_rgba(1, 1, 1, 0.55)
            g.set_line_width(1.4)
            g.stroke()
        else:
            g.set_source_rgb(*CORES[reg["bioma"]])
            g.fill_preserve()
            g.set_source_rgba(0.2, 0.14, 0.08, 0.45)
            g.set_line_width(1.3)
            g.stroke()
            if reg["bioma"] == "montanhas":
                g.set_source_rgba(0.25, 0.22, 0.28, 0.8)
                g.set_line_width(2)
                for dx, s in ((-12, 13), (7, 16)):
                    g.move_to(x + dx - s, y + 9)
                    g.line_to(x + dx, y + 9 - s * 1.3)
                    g.line_to(x + dx + s, y + 9)
                    g.stroke()
    # muralha
    g.set_line_cap(cairo.LINE_CAP_ROUND)
    g.set_line_join(cairo.LINE_JOIN_ROUND)
    g.set_source_rgb(0.30, 0.28, 0.30)
    g.set_line_width(7)
    idx = NOME_DIR
    for reg in mundo["regioes"]:
        x, y = reg["ref_px"]
        for lado in reg["muralha"]:
            i = idx.index(lado)
            ang = [0, -60, -120, 180, 120, 60][i]
            a0, a1 = math.radians(ang - 30), math.radians(ang + 30)
            g.move_to(x + R * math.cos(a0), y + R * math.sin(a0))
            g.line_to(x + R * math.cos(a1), y + R * math.sin(a1))
            g.stroke()
    # rota e rios
    for rota in mundo["rotas"]:
        pts = [tuple(por_id[i]["ref_px"]) for i in rota["regioes"]]
        g.set_source_rgb(0.55, 0.38, 0.20)
        g.set_line_width(3)
        g.set_dash([9, 7])
        _curva(g, pts)
        g.stroke()
        g.set_dash([])
    for rio in mundo["rios"]:
        pts = [tuple(por_id[i]["ref_px"]) for i in rio["regioes"]]
        g.set_source_rgb(0.16, 0.42, 0.80)
        g.set_line_width(6)
        _curva(g, pts)
        g.stroke()

    def rotulo(x, y, txt, tam=19):
        g.set_font_size(tam)
        xb, _yb, ew, eh, _xa, _ya = g.text_extents(txt)
        g.set_source_rgba(0.97, 0.93, 0.82, 0.95)
        g.rectangle(x - ew / 2 - 7, y - eh - 6, ew + 14, eh + 13)
        g.fill()
        g.set_source_rgb(0.30, 0.18, 0.08)
        g.set_line_width(1.2)
        g.rectangle(x - ew / 2 - 7, y - eh - 6, ew + 14, eh + 13)
        g.stroke()
        g.move_to(x - ew / 2 - xb, y)
        g.show_text(txt)

    g.select_font_face("DejaVu Serif", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    for reg in mundo["regioes"]:
        x, y = reg["ref_px"]
        if reg["fixa"] == "bosque_de_ambar":
            g.set_source_rgb(1.0, 0.85, 0.2)
            for i in range(10):
                a = math.radians(-90 + 36 * i)
                rr = 17 if i % 2 == 0 else 7
                (g.move_to if i == 0 else g.line_to)(x + rr * math.cos(a), y + rr * math.sin(a))
            g.close_path()
            g.fill_preserve()
            g.set_source_rgb(0.3, 0.15, 0.05)
            g.set_line_width(1.5)
            g.stroke()
        if reg["nome"]:
            futuro = any(a.get("futuro") for a in reg["assentamentos"])
            rotulo(x, y + 38, reg["nome"] + (" (futuro)" if futuro else ""))
        elif any(p["tipo"] == "ruinas" for p in reg["pontos_de_interesse"]) and not sobre_imagem:
            g.set_source_rgb(0.25, 0.22, 0.2)
            for dx in (-9, 0, 9):
                g.rectangle(x + dx - 2, y - 8, 4, 14)
                g.fill()
    if not sobre_imagem:
        lx, ly = W + 25, 60
        g.set_font_size(30)
        g.set_source_rgb(0.25, 0.17, 0.10)
        g.move_to(lx, ly)
        g.show_text("Gaia: proposta 2")
        g.set_font_size(17)
        g.move_to(lx, ly + 28)
        g.show_text("seguindo o mapa conceitual")
        y = ly + 70
        cont = {}
        for r in mundo["regioes"]:
            cont[r["bioma"]] = cont.get(r["bioma"], 0) + 1
        for b in CORES:
            if b not in cont:
                continue
            _hexa(g, lx + 14, y + 10, 13)
            g.set_source_rgb(*CORES[b])
            g.fill()
            g.set_source_rgb(0.22, 0.14, 0.08)
            g.set_font_size(18)
            g.move_to(lx + 38, y + 16)
            g.show_text("%s: %d%s" % (BIOMAS[b], cont[b], "  *" if b in RECEITA_PRONTA else ""))
            y += 34
        g.set_font_size(15)
        g.move_to(lx, y + 6)
        g.show_text("* arte pronta no jogo")
        y += 46
        for cor, larg, dash, txt in [((0.16, 0.42, 0.80), 6, [], "Rios"), ((0.55, 0.38, 0.20), 3, [9, 7], "Rota para o norte"),
                                     ((0.30, 0.28, 0.30), 7, [], "Muralha")]:
            g.set_source_rgb(*cor)
            g.set_line_width(larg)
            g.set_dash(dash)
            g.move_to(lx + 2, y + 8)
            g.line_to(lx + 30, y + 8)
            g.stroke()
            g.set_dash([])
            g.set_source_rgb(0.22, 0.14, 0.08)
            g.set_font_size(18)
            g.move_to(lx + 40, y + 14)
            g.show_text(txt)
            y += 32
        terra = [r for r in mundo["regioes"] if r["bioma"] != "mar"]
        dentro = [r for r in terra if r["reino"] != "Reino Desconhecido"]
        y += 18
        for linha in ["%d regiões de terra" % len(terra),
                      "%d deste lado da muralha" % len(dentro),
                      "%d no Reino Desconhecido" % (len(terra) - len(dentro)),
                      "1 visitável hoje: o Bosque de Âmbar"]:
            g.move_to(lx, y)
            g.show_text(linha)
            y += 28
        # mini-mapa do começo
        y += 22
        g.set_font_size(19)
        g.move_to(lx, y)
        g.show_text("Como o Jin vê no começo")
        y += 14
        esc = 0.27
        for reg in mundo["regioes"]:
            x2, y2 = lx + reg["ref_px"][0] * esc, y + reg["ref_px"][1] * esc
            _hexa(g, x2, y2, R * esc - 0.5)
            k = reg["conhecimento"]
            if reg["bioma"] == "mar" and k == "UNKNOWN":
                g.set_source_rgb(0.24, 0.30, 0.38)
            elif k == "UNKNOWN":
                g.set_source_rgb(0.30, 0.27, 0.24)
            elif k == "SUSPECTED":
                g.set_source_rgb(0.66, 0.62, 0.54)
            else:
                g.set_source_rgb(*CORES[reg["bioma"]])
            g.fill()
    sup.write_to_png(caminho)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", default=os.path.join(AQUI, "..", "data", "gaia_esboco.json"))
    ap.add_argument("--png", default="")
    ap.add_argument("--sobre", default="")
    a = ap.parse_args()
    m = gerar()
    with open(a.json, "w", encoding="utf-8") as f:
        json.dump(m, f, ensure_ascii=False, indent=1)
    if a.png:
        previa(m, a.png)
    if a.sobre:
        previa(m, a.sobre, sobre_imagem=True)
    from collections import Counter
    print(len(m["regioes"]), "regiões", Counter(r["bioma"] for r in m["regioes"]))
