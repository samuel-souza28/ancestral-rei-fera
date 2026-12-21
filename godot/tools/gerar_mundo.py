#!/usr/bin/env python3
# Mundo de Gaia em dois níveis, como nos mapas procedurais:
#   - CÉLULAS: hexágonos pequenos de terreno, cada um com bioma, altitude, umidade, temperatura, rio e estrada;
#   - REGIÕES: grupos de 19 células (uma no centro e duas voltas em volta), que são as casas do mapa-múndi,
#     com nome, reino, conhecimento, semente e o tamanho do mapa jogável.
# O esboço (data/gaia_esboco.json, feito a partir do mapa conceitual) diz o bioma de cada área; o código gera o
# resto com a semente: variação de terreno, lagos, rios descendo morro abaixo e estradas entre as cidades.
# Uso: python3 tools/gerar_mundo.py [--saida data/gaia.json]
import argparse, heapq, json, math, os, sys
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import gerar_gaia as G

RAIO_CEL = 11.0          # raio da célula, nas coordenadas do mapa conceitual (1536 × 1024)
K = 2                    # raio da região em células: 3K² + 3K + 1 = 19 células
V1, V2 = (2 * K + 1, -K), (K, K + 1)       # vetores da rede de regiões (coordenadas axiais)
DIRS = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]
ALVO = {"mar": -0.6, "litoral": 0.05, "campos": 0.14, "planicies": 0.20, "floresta_temperada": 0.26,
        "bosque_ambar": 0.32, "montanhas": 0.80, "corrompida": 0.12, "lago": 0.10}
BIOMAS = dict(G.BIOMAS, lago="Lago")
MAPA_PX = [3000, 2300]


def ruido(semente):
    r = G.Ruido(semente) if hasattr(G, "Ruido") else None
    return r


class Ruido:
    def __init__(self, s):
        self.s = s & 0xFFFFFFFF

    def _h(self, x, y):
        n = (x * 374761393 + y * 668265263 + self.s * 2246822519) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0

    def v(self, x, y):
        xi, yi = math.floor(x), math.floor(y)
        fx, fy = x - xi, y - yi
        sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b, c, d = self._h(xi, yi), self._h(xi + 1, yi), self._h(xi, yi + 1), self._h(xi + 1, yi + 1)
        return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy

    def f(self, x, y, oit=4):
        t, amp, fr, nm = 0.0, 1.0, 1.0, 0.0
        for _ in range(oit):
            t += self.v(x * fr, y * fr) * amp
            nm += amp
            amp *= 0.5
            fr *= 2
        return t / nm


def centro_cel(q, r):
    return RAIO_CEL * math.sqrt(3) * (q + r / 2.0), RAIO_CEL * 1.5 * r


def dist_hex(a, b):
    return (abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[0] + a[1] - b[0] - b[1])) // 2


def regiao_da_celula(q, r):
    det = V1[0] * V2[1] - V1[1] * V2[0]
    a = (q * V2[1] - r * V2[0]) / det
    b = (r * V1[0] - q * V1[1]) / det
    for da in (-1, 0, 1, 2):
        for db in (-1, 0, 1, 2):
            ia, ib = math.floor(a) + da, math.floor(b) + db
            cq, cr = ia * V1[0] + ib * V2[0], ia * V1[1] + ib * V2[1]
            if dist_hex((q, r), (cq, cr)) <= K:
                return (ia, ib), (cq, cr)
    raise RuntimeError("célula sem região")


def gerar(semente=71931):
    esboco = json.load(open(os.path.join(AQUI, "..", "data", "gaia_esboco.json"), encoding="utf-8"))
    W, H = esboco["referencia"]["largura"], esboco["referencia"]["altura"]
    centros_esb = np.array([r["ref_px"] for r in esboco["regioes"]], float)
    bio_esb = [r["bioma"] for r in esboco["regioes"]]
    n_alt, n_um, n_borda, n_var = Ruido(semente + 1), Ruido(semente + 2), Ruido(semente + 3), Ruido(semente + 4)

    # 1) células que cobrem o mapa
    celulas = {}
    q_min = -int(H / (RAIO_CEL * 1.5)) - 2
    for r in range(-1, int(H / (RAIO_CEL * 1.5)) + 2):
        for q in range(q_min, int(W / (RAIO_CEL * math.sqrt(3))) + 2):
            x, y = centro_cel(q, r)
            if -RAIO_CEL <= x <= W + RAIO_CEL and -RAIO_CEL <= y <= H + RAIO_CEL:
                celulas[(q, r)] = {"x": x, "y": y}

    def vizinhas(k):
        for dq, dr in DIRS:
            n = (k[0] + dq, k[1] + dr)
            if n in celulas:
                yield n

    # 2) bioma do esboço, com a borda entortada por ruído (fica orgânica nas células pequenas)
    for k, c in celulas.items():
        wx = (n_borda.f(c["x"] / 60, c["y"] / 60) - 0.5) * 46
        wy = (n_borda.f(c["x"] / 60 + 9, c["y"] / 60 + 4) - 0.5) * 40
        px, py = c["x"] + wx, c["y"] + wy
        i = int(np.argmin(((centros_esb - (px, py)) ** 2).sum(1)))
        c["bioma"] = bio_esb[i]
        if G.lado_muralha(c["x"], c["y"]) and c["bioma"] not in ("montanhas", "mar"):
            c["bioma"] = "corrompida"
        if not G.lado_muralha(c["x"], c["y"]) and c["bioma"] == "corrompida":
            c["bioma"] = "planicies"

    # litoral só encostado no mar (até 2 células); para dentro vira planície
    perto_mar = {k for k, c in celulas.items() if c["bioma"] == "mar"}
    for _ in range(2):
        perto_mar |= {n for k in list(perto_mar) for n in vizinhas(k)}
    for k, c in celulas.items():
        if c["bioma"] == "litoral" and k not in perto_mar:
            c["bioma"] = "planicies"

    # 3) altitude e umidade: esboço suavizado + relevo do ruído
    for k, c in celulas.items():
        c["alt0"] = ALVO[c["bioma"]]
    for _ in range(3):
        for k, c in celulas.items():
            vs = [celulas[n]["alt0"] for n in vizinhas(k)]
            c["alt1"] = (c["alt0"] * 2 + sum(vs)) / (2 + len(vs))
        for c in celulas.values():
            c["alt0"] = c["alt1"]
    for k, c in celulas.items():
        rel = n_alt.f(c["x"] / 140, c["y"] / 140, 5) - 0.5
        c["alt"] = c["alt0"] + rel * 0.28 + (0.25 if c["bioma"] == "montanhas" else 0) * n_alt.f(c["x"] / 45, c["y"] / 45)
        c["umid"] = n_um.f(c["x"] / 160, c["y"] / 160, 4)
    for L in G.LUGARES:
        if L["id"] == "torre_ancestral":
            for c in celulas.values():
                d = math.hypot(c["x"] - L["xy"][0], c["y"] - L["xy"][1])
                c["alt"] += 0.45 * math.exp(-(d / 40) ** 2)

    # 4) variação: bosquetes nas planícies úmidas, clareiras nas florestas, lagos nos pontos baixos e úmidos
    for k, c in celulas.items():
        v = n_var.f(c["x"] / 38, c["y"] / 38, 3)
        if c["bioma"] == "planicies" and c["umid"] > 0.58 and v > 0.62:
            c["bioma"] = "floresta_temperada"
        elif c["bioma"] == "floresta_temperada" and v < 0.30:
            c["bioma"] = "planicies"
    lagos = 0
    for k in sorted(celulas, key=lambda k: celulas[k]["alt"] - celulas[k]["umid"] * 0.3):
        c = celulas[k]
        if lagos >= 3:
            break
        if c["bioma"] == "planicies" and all(celulas[n]["bioma"] in ("planicies", "floresta_temperada") for n in vizinhas(k)):
            if all(math.hypot(c["x"] - L["xy"][0], c["y"] - L["xy"][1]) > 90 for L in G.LUGARES):
                c["bioma"] = "lago"
                lagos += 1
                for n in list(vizinhas(k))[:2]:
                    celulas[n]["bioma"] = "lago"

    # 5) rios: a água desce para a vizinha mais baixa; nasce mais nas montanhas, termina no mar, lago ou terra roxa
    saida = {k for k, c in celulas.items() if c["bioma"] in ("mar", "lago") or (G.lado_muralha(c["x"], c["y"]))}
    alt_cheia = {k: c["alt"] for k, c in celulas.items()}
    fila = [(alt_cheia[k], k) for k in saida]
    heapq.heapify(fila)
    visto = set(saida)
    borda_mapa = [k for k in celulas if len(list(vizinhas(k))) < 6]
    for k in borda_mapa:
        if k not in visto:
            visto.add(k)
            heapq.heappush(fila, (alt_cheia[k], k))
    desce = {}
    while fila:
        a, k = heapq.heappop(fila)
        for n in vizinhas(k):
            if n not in visto:
                visto.add(n)
                alt_cheia[n] = max(alt_cheia[n], a + 1e-4)
                desce[n] = k
                heapq.heappush(fila, (alt_cheia[n], n))
    chuva = {k: (0.3 + c["umid"] + max(0, c["alt"] - 0.4) * 2.5) for k, c in celulas.items()}
    for L in G.LUGARES:
        if L["id"] in ("catarata_de_cristal", "torre_ancestral", "bosque_de_ambar"):
            alvo = min(celulas, key=lambda k: (celulas[k]["x"] - L["xy"][0]) ** 2 + (celulas[k]["y"] - L["xy"][1]) ** 2)
            chuva[alvo] += 40.0
    vazao = dict(chuva)
    for k in sorted(celulas, key=lambda k: -alt_cheia[k]):
        if k in desce:
            vazao[desce[k]] += vazao[k]
    terra = [vazao[k] for k in celulas if k not in saida]
    limiar = float(np.percentile(terra, 96.5))

    # 6) regiões
    regioes = {}
    for k, c in celulas.items():
        idx, ctr = regiao_da_celula(*k)
        c["regiao"] = idx
        regioes.setdefault(idx, {"centro_cel": ctr, "celulas": []})["celulas"].append(k)
    ordem = sorted(regioes, key=lambda i: (round(centro_cel(*regioes[i]["centro_cel"])[1] / 30), centro_cel(*regioes[i]["centro_cel"])[0]))
    numero = {idx: n + 1 for n, idx in enumerate(ordem)}

    def regiao_no_ponto(x, y):
        k = min(celulas, key=lambda k: (celulas[k]["x"] - x) ** 2 + (celulas[k]["y"] - y) ** 2)
        return celulas[k]["regiao"], k

    # lugares, ruínas, pedras rúnicas e moinho
    lugares_reg = {}
    for L in G.LUGARES:
        idx, k = regiao_no_ponto(*L["xy"])
        lugares_reg[L["id"]] = (idx, k)
        if L["id"] != "reino_desconhecido":
            celulas[k]["bioma"] = L["bioma"] if L["bioma"] != "montanhas" or celulas[k]["bioma"] == "montanhas" else celulas[k]["bioma"]
    pois = {}
    for (x, y) in G.RUINAS:
        idx, k = regiao_no_ponto(x, y)
        pois.setdefault(idx, []).append({"tipo": "ruinas", "nome": "Ruínas", "celula": list(k)})
    for i, (x, y) in enumerate(G.PEDRAS_RUNICAS):
        idx, k = regiao_no_ponto(x, y)
        pois.setdefault(idx, []).append({"tipo": "pedra_runica", "nome": "Pedra rúnica", "celula": list(k),
                                         "forma": "em_pe" if i % 2 == 0 else "redonda"})
    idx, k = regiao_no_ponto(*G.MOINHO)
    pois.setdefault(idx, []).append({"tipo": "moinho", "nome": "Moinho", "celula": list(k)})

    # 7) estradas: caminho mais barato entre as cidades (mata e montanha custam mais, mar e terra roxa não passam)
    custo_bioma = {"planicies": 1.0, "campos": 1.0, "litoral": 1.6, "floresta_temperada": 2.6, "bosque_ambar": 2.6,
                   "montanhas": 9.0, "mar": None, "lago": None, "corrompida": None}

    def estrada(a, b):
        dist, prev, fila = {a: 0.0}, {}, [(0.0, a)]
        while fila:
            d, u = heapq.heappop(fila)
            if u == b:
                break
            if d > dist[u]:
                continue
            for v in vizinhas(u):
                cb = custo_bioma.get(celulas[v]["bioma"])
                if cb is None and v != b:
                    continue
                cb = cb or 1.0
                if vazao[v] > limiar:
                    cb += 2.0                                   # cruzar rio custa (ponte)
                nd = d + cb
                if nd < dist.get(v, 1e18):
                    dist[v], prev[v] = nd, u
                    heapq.heappush(fila, (nd, v))
        p, u = [b], b
        while u != a:
            u = prev[u]
            p.append(u)
        return p[::-1]

    ligacoes = [("reino_nobre", "thorium", "Rota para o norte"), ("reino_nobre", "uz", "Estrada de Uz"),
                ("uz", "portao_da_muralha", "Estrada do Portão"), ("reino_nobre", "reino_inferior", "Estrada do Sul"),
                ("reino_nobre", "bosque_de_ambar", "Trilha do Bosque")]
    estradas = []
    em_estrada = set()
    for a, b, nome in ligacoes:
        cam = estrada(lugares_reg[a][1], lugares_reg[b][1])
        estradas.append({"nome": nome, "celulas": [list(k) for k in cam]})
        em_estrada.update(cam)

    # rios como trechos de célula em célula
    rios = []
    usados = set()
    nascentes = [k for k in celulas if k not in saida and vazao[k] > limiar and
                 not any(desce.get(n) == k and vazao[n] > limiar for n in vizinhas(k))]
    for k in sorted(nascentes, key=lambda k: -vazao[k]):
        cam = [k]
        while cam[-1] in desce and cam[-1] not in saida:
            nx = desce[cam[-1]]
            cam.append(nx)
            if nx in usados:
                break
        if len(cam) >= 5:
            usados.update(cam)
            rios.append({"celulas": [list(c) for c in cam],
                         "largura": [round(min(3.0, 0.8 + math.log(vazao[c] / limiar + 1)), 2) for c in cam]})

    # 8) monta a saída
    sedes = {nome: (regiao_no_ponto(*xy)[0], alc) for nome, (xy, alc) in G.TERRITORIO.items()}
    centro_reg = {}
    for idx, R in regioes.items():
        xs = [celulas[k]["x"] for k in R["celulas"]]
        ys = [celulas[k]["y"] for k in R["celulas"]]
        centro_reg[idx] = (sum(xs) / len(xs), sum(ys) / len(ys))

    def dist_reg(a, b):
        ca, cb = regioes[a]["centro_cel"], regioes[b]["centro_cel"]
        return dist_hex(ca, cb) / (2 * K + 1)

    viz_reg = {}
    for k, c in celulas.items():
        for n in vizinhas(k):
            ra, rb = c["regiao"], celulas[n]["regiao"]
            if ra != rb:
                viz_reg.setdefault(ra, set()).add(rb)
    bosque_idx = lugares_reg["bosque_de_ambar"][0]
    # distância em regiões a partir do Bosque
    dist_inicio = {bosque_idx: 0}
    fila = [bosque_idx]
    while fila:
        u = fila.pop(0)
        for v in viz_reg.get(u, ()):
            if v not in dist_inicio:
                dist_inicio[v] = dist_inicio[u] + 1
                fila.append(v)

    nome_lugar = {L["id"]: L for L in G.LUGARES}
    saida_regs = []
    for idx in ordem:
        R = regioes[idx]
        cels = R["celulas"]
        conta = {}
        for k in cels:
            conta[celulas[k]["bioma"]] = conta.get(celulas[k]["bioma"], 0) + 1
        dominante = max(conta, key=conta.get)
        cx, cy = centro_reg[idx]
        alem = sum(G.lado_muralha(celulas[k]["x"], celulas[k]["y"]) for k in cels) > len(cels) / 2
        terra_cels = [k for k in cels if celulas[k]["bioma"] not in ("mar", "lago")]
        reg = {
            "id": "R%03d" % numero[idx],
            "numero": numero[idx],
            "nome": None,
            "centro": [round(cx, 1), round(cy, 1)],
            "bioma": dominante,
            "biomas": conta,
            "latitude": round(G.LAT_N + (G.LAT_S - G.LAT_N) * cy / H, 1),
            "longitude": round(G.LON_O + (G.LON_L - G.LON_O) * cx / W, 1),
            "altitude_m": int(max(0, sum(celulas[k]["alt"] for k in terra_cels) / max(1, len(terra_cels))) * 3200) if terra_cels else 0,
            "umidade_pct": int(round(100 * sum(celulas[k]["umid"] for k in cels) / len(cels))),
            "rio": any(vazao[k] > limiar and k not in saida for k in cels),
            "estrada": any(k in em_estrada for k in cels),
            "reino": "Reino Desconhecido" if alem else None,
            "conhecimento": "UNKNOWN",
            "assentamentos": [],
            "pontos_de_interesse": pois.get(idx, []),
            "fixa": None,
            "visitavel": False,
            "mapa_px": MAPA_PX,
            "semente": (semente * 1000003 + numero[idx] * 7919) & 0x7FFFFFFF,
            "distancia_inicio": dist_inicio.get(idx),
            "vizinhas": sorted("R%03d" % numero[v] for v in viz_reg.get(idx, ())),
        }
        fontes = [L["xy"] for L in G.LUGARES if L["id"] in ("bosque_de_ambar", "torre_ancestral", "catarata_de_cristal")]
        fontes += list(G.PEDRAS_RUNICAS)
        perto = min(math.hypot(cx - fx, cy - fy) for fx, fy in fontes)
        conc = max(0.08, min(1.0, 1.15 - perto / 260)) + (n_var.f(cx / 90, cy / 90) - 0.5) * 0.2
        reg["mana"] = {"tipo": "corrompida" if alem else "natural", "concentracao": round(max(0.05, min(1.0, conc)), 2)}
        lat = reg["latitude"]
        reg["temperatura_media_c"] = round(30 - (lat - 30) * 0.9 - reg["altitude_m"] / 160, 1)
        if not alem:
            for nome, (sede, alc) in sedes.items():
                if dominante not in ("mar", "montanhas") and dist_reg(idx, sede) <= alc - 0.5:
                    reg["reino"] = nome
                    break
        for lid, (li, lk) in lugares_reg.items():
            if li != idx:
                continue
            L = nome_lugar[lid]
            reg["nome"] = L["nome"]
            if "assentamento" in L:
                reg["assentamentos"].append(dict(L["assentamento"], celula=list(lk)))
            if L.get("fixa"):
                reg["fixa"] = lid
            for p in L.get("poi", []):
                reg["pontos_de_interesse"].append(dict(p, celula=list(lk)))
            reg.setdefault("marcos", []).append({"id": lid, "celula": list(lk)})
        if reg["nome"] == "Portão da Muralha":
            reg["reino"] = None                          # o portão fica do lado de cá da muralha
        if reg["fixa"] == "bosque_de_ambar":
            reg.update(visitavel=True, conhecimento="EXPLORED")
        if dominante == "mar":
            reg["reino"] = None
        saida_regs.append(reg)

    por_id = {r["id"]: r for r in saida_regs}
    bosque = next(r for r in saida_regs if r["fixa"] == "bosque_de_ambar")
    for vid in bosque["vizinhas"]:
        if por_id[vid]["conhecimento"] == "UNKNOWN":
            por_id[vid]["conhecimento"] = "SUSPECTED"
    for r in saida_regs:
        if r["nome"] and r["conhecimento"] == "UNKNOWN" and r["reino"] != "Reino Desconhecido":
            r["conhecimento"] = "SUSPECTED"

    # células em listas compactas (uma entrada por célula)
    lista = sorted(celulas, key=lambda k: (k[1], k[0]))
    cel_saida = {
        "campos": ["q", "r", "regiao", "bioma", "altitude", "umidade", "rio", "estrada", "alem_da_muralha"],
        "dados": [],
    }
    for k in lista:
        c = celulas[k]
        cel_saida["dados"].append([k[0], k[1], "R%03d" % numero[c["regiao"]], c["bioma"], round(c["alt"], 3),
                                   round(c["umid"], 3), round(min(3.0, math.log(vazao[k] / limiar + 1) * 1.6), 2) if vazao[k] > limiar and k not in saida else 0,
                                   1 if k in em_estrada else 0, 1 if G.lado_muralha(c["x"], c["y"]) else 0])
    return {
        "formato": "ancestral-gaia",
        "versao": 3,
        "semente": semente,
        "nome": "Gaia",
        "largura": W, "altura": H,
        "celula": {"raio": RAIO_CEL, "tipo": "hex_ponta_para_cima_axial",
                   "centro": "x = raio·√3·(q + r/2), y = raio·1,5·r"},
        "regiao": {"celulas": 3 * K * K + 3 * K + 1, "raio_em_celulas": K, "v1": list(V1), "v2": list(V2)},
        "biomas": BIOMAS,
        "estados_de_conhecimento": ["UNKNOWN", "SUSPECTED", "DISCOVERED", "MAPPED", "EXPLORED", "DOCUMENTED"],
        "regiao_inicial": bosque["id"],
        "regioes": saida_regs,
        "celulas": cel_saida,
        "rios": [dict(r, celulas=r["celulas"]) for r in rios],
        "estradas": estradas,
    }


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--saida", default=os.path.join(AQUI, "..", "data", "gaia.json"))
    ap.add_argument("--semente", type=int, default=71931)
    a = ap.parse_args()
    m = gerar(a.semente)
    with open(a.saida, "w", encoding="utf-8") as f:
        json.dump(m, f, ensure_ascii=False, separators=(",", ":"))
    from collections import Counter
    print(len(m["celulas"]["dados"]), "células,", len(m["regioes"]), "regiões,", len(m["rios"]), "rios,",
          len(m["estradas"]), "estradas")
    print(Counter(c[3] for c in m["celulas"]["dados"]))
    print([(r["id"], r["nome"], r["reino"], r["conhecimento"]) for r in m["regioes"] if r["nome"]])
