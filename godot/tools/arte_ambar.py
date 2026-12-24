#!/usr/bin/env python3
"""Luvas e Ombreira de Âmbar (drops do Besouro): ícones da mochila e a roupa do Jin em todas as animações.
Para cada quadro das folhas do Jin monta só o que muda (por cima do desenho) e guarda num atlas:
assets/jin/ambar_luvas.webp, ambar_ombreira.webp e data/ambar.json {folha: {quadro: [x, y, l, a, ox, oy]}}."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A, ambar_pinta as T_
R = A.R
def limpa(f):
    i = cv2.imread(R + "tools/ambar/" + f)[..., ::-1].astype(np.float32); k = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; a = 1 - np.clip((k - 40) / 150, 0, 1); a[a < .1] = 0
    c = (i - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .3); c = np.clip(c, 0, 255)
    m = np.minimum(c[..., 1] * 1.25 + 22, 255); c[..., 2] = np.where(a < .98, np.minimum(c[..., 2], m), c[..., 2]); c[..., 0] = np.where(a < .8, np.minimum(c[..., 0], c[..., 1] * 1.5 + 30), c[..., 0]); return np.dstack([c, a * 255])
LU, LI, OM, OI = limpa("luvas.jpg"), limpa("luvas_icone.jpg"), limpa("ombreira.jpg"), limpa("ombreira_icone.jpg")
def corta(i, x0, y0, x1, y1): return i[y0:y1, x0:x1]
# arte da luva: recorte, meio do antebraço, ponta (define o eixo), comprimento usado como régua
ARTE = {"solta": (corta(LU, 70, 15, 265, 375), (90, 95), (103, 330)), "lado": (corta(LU, 755, 15, 925, 375), (83, 95), (72, 330)), "soco": (corta(LU, 335, 470, 675, 680), (100, 92), (312, 110)),
        "palma": (corta(LU, 745, 415, 940, 725), (92, 235), (92, 25)), "punho": (corta(LU, 1070, 415, 1280, 735), (110, 235), (112, 25)), "frente": (corta(LU, 60, 440, 275, 690), (108, 60), (108, 200)),
        "aberta": (corta(LI, 505, 120, 915, 910), (240, 590), (190, 60))}
REGUA = {"solta": .195, "lado": .195, "soco": .205, "palma": .205, "punho": .205, "frente": .20, "aberta": .088}
OMBRO = {0: (corta(OM, 1660, 60, 1970, 450), 0), 1: (corta(OM, 1660, 60, 1970, 450), 0), 2: (corta(OM, 80, 60, 390, 450), 0), 3: (corta(OM, 80, 60, 390, 450), 0), 4: (corta(OM, 80, 60, 390, 450), 0),
         5: (corta(OM, 1240, 60, 1630, 450), 0), 6: (corta(OM, 855, 60, 1190, 460), 0), 7: (corta(OM, 425, 60, 810, 450), 0)}
def pre(i): q = i.astype(np.float32).copy(); q[..., :3] *= q[..., 3:] / 255; return q
def poe(alvo, arte, anc, u, esc, longo=1., esp=False, larg=1.):
    """desenha a arte com 'anc' em 'alvo' e o eixo dela na direção u; devolve RGBA pré-multiplicado do tamanho da célula"""
    (img, c, p), (H, W) = arte, anc[1]; k = esc; e = np.float32(p) - np.float32(c); e /= np.linalg.norm(e); n = np.float32([-e[1], e[0]]); un = np.float32([-u[1], u[0]]) * (-1 if esp else 1)
    M = np.outer(u, e) * k * longo + np.outer(un, n) * k * larg; t = np.float32(anc[0]) - M @ np.float32(c)
    red = max(1, int(1 / (k * 1.6))); img = pre(img)
    if red > 1: h, w = img.shape[:2]; img = cv2.resize(img, (w // red, h // red), interpolation=cv2.INTER_AREA); M = M @ np.diag([w / (w // red), h / (h // red)])
    o = cv2.warpAffine(img, np.float32(np.column_stack([M, t])), (W, H), flags=cv2.INTER_LINEAR)
    # no tamanho do Jin a pedra perde contraste: realça, escurece um pouco e acende os veios
    al = o[..., 3:] / 255; c = o[..., :3] / np.maximum(al, .05); b = cv2.GaussianBlur(o, (0, 0), 1.3); bc = b[..., :3] / np.maximum(b[..., 3:] / 255, .05); c = c + (c - bc) * .45
    q = np.clip((c[..., 0] - c[..., 2] - 104) / 70, 0, 1)[..., None]; c = (c - 118) * 1.05 + 112; c = c * (1 - q) + np.float32([255, 160, 50]) * q * .7 + c * q * .35
    al = np.clip((al - .12) * 1.25, 0, 1); return np.dstack([np.clip(c, 0, 255) * al, al * 255])
PED = np.float32([[22, 15, 12], [68, 52, 41], [118, 97, 77], [166, 143, 116], [212, 192, 162]])
def pedra(q):
    """a mesma forma com as cores da pedra do Besouro"""
    l = (q[..., :3].astype(np.float32) @ np.float32([.3, .59, .11])) / 255; t = np.clip(l * 1.05, 0, .999) * 4; i = t.astype(int); f = (t - i)[..., None]; return PED[i] * (1 - f) + PED[np.minimum(i + 1, 4)] * f
dil = lambda m, k: cv2.dilate(np.uint8(m), A.EL(k)) > 0
def liga(q, m, camada):   # junta a cor de pedra (m) por baixo da arte
    o = np.zeros(q.shape[:2] + (4,), np.float32); a = (m * (q[..., 3] / 255.))[..., None]; o[..., :3] = pedra(q) * a; o[..., 3:] = a * 255; al = camada[..., 3:] / 255; return camada + o * (1 - al)
def ruido(n): return np.random.RandomState(n)
VEIO = {k: np.cumsum(np.concatenate([[0], ruido(k).uniform(-.34, .34, 9)])) for k in range(4)}
def esculpe(q, M, c, u, G, larg, longo, pulso, maoM, costas, frente=False):
    """a luva é o próprio braço do Jin (M) engrossado em volta do eixo e refeito em pedra: a pose, a perspectiva e a luz são as dele.
    c: meio do bracelete, u: direção da mão, pulso: distância de c até onde a mão começa"""
    H, W = M.shape; K = 4; n = np.float32([-u[1], u[0]]); ys, xs = np.nonzero(M); x0, x1, y0, y1 = max(xs.min() - 9, 0), min(xs.max() + 10, W), max(ys.min() - 9, 0), min(ys.max() + 10, H)
    w, h = x1 - x0, y1 - y0; gy, gx = np.mgrid[0:h * K, 0:w * K].astype(np.float32); c = np.float32(c); u = np.float32(u); G = float(G); px = (gx + .5) / K + x0 - .5 - c[0]; py = (gy + .5) / K + y0 - .5 - c[1]
    s = px * u[0] + py * u[1]; t = px * n[0] + py * n[1]
    # engrossa: amostra o braço original mais perto do eixo; o punho da luva abre como na arte
    abre = 1 + .16 * np.clip((-s) / (13 * G), 0, 1); s0 = s / longo; t0 = t / (larg * abre)
    if frente: s0, t0 = s / 1.12, t / 1.12
    mx = c[0] + s0 * u[0] + t0 * n[0]; my = c[1] + s0 * u[1] + t0 * n[1]
    mx, my = mx.astype(np.float32), my.astype(np.float32); img = q[..., :3].astype(np.float32); m = M.astype(np.float32); mm = m[..., None]
    pre_ = cv2.remap(np.dstack([img * mm, m]), mx, my, cv2.INTER_LINEAR); al = np.clip((pre_[..., 3] - .35) / .3, 0, 1); cor = pre_[..., :3] / np.maximum(pre_[..., 3:], .05)
    mao = cv2.remap((maoM & M).astype(np.float32), mx, my, cv2.INTER_LINEAR) > .5; l = cor @ np.float32([.3, .59, .11]) / 255; r_b = cor[..., 0] - cor[..., 2]
    pele = mao & (cor[..., 0] > 150) & (r_b > 35); couro = mao & ~pele
    # a luz do Jin: bracelete claro, couro escuro e pele passam para a mesma faixa de pedra
    lz = np.where(pele, (l - .30) * .92 + .12, np.where(couro, l * 1.55 + .06, l * .80)); contorno = l < .13; lz = np.where(contorno, l * .7, lz); lz = np.clip(lz, 0, .93)
    k = lz * 4; ki = np.minimum(k.astype(int), 3); kf = (k - ki)[..., None]; o = PED[ki] * (1 - kf) + PED[ki + 1] * kf
    dentro = cv2.erode(np.uint8(al > .5), np.ones((3, 3), np.uint8), iterations=K // 2) > 0; meia = np.zeros_like(s)
    # meia largura do braço em cada altura, para as placas darem a volta no antebraço
    si = np.clip(((s + 40 * G) * 2).astype(int), 0, int(160 * G)); hi = np.zeros(int(160 * G) + 1, np.float32); lo = hi.copy(); np.maximum.at(hi, si[al > .5], t[al > .5]); np.minimum.at(lo, si[al > .5], t[al > .5]); f3 = lambda v: cv2.GaussianBlur(v[None], (0, 0), 2)[0]; hi, lo = f3(hi), f3(lo)
    T = np.clip((t - (hi[si] + lo[si]) / 2) / np.maximum((hi[si] - lo[si]) / 2, 2), -1, 1)
    ante = (s < pulso - 1) & ~mao if not frente else np.zeros_like(mao); g = G
    def risco(d, esp): return np.clip(1 - np.abs(d) / esp, 0, 1)
    passo = 7.2 * g; v = s - 3.4 * g * (1 - np.abs(T)) * (1 if not frente else 0)                          # placas em V, apontando para a mão
    fase = (v + 60 * g) % passo; borda = np.where(ante, risco(fase - .5 * g, .85 * g), 0); brilho = np.where(ante, risco(fase - 2.0 * g, 1.1 * g), 0); fundo = np.where(ante, np.clip((fase / passo - .55) / .45, 0, 1) * .20, 0)
    o = o * (1 - fundo[..., None]); o = o * (1 - borda[..., None] * .80) + PED[0] * borda[..., None] * .80; o = o + brilho[..., None] * 26
    # dobra do pulso
    if not frente: d = risco(s - pulso + .5 * g, 1.0 * g) * (al > .5); o = o * (1 - d[..., None] * .75) + PED[0] * d[..., None] * .75
    # veios de âmbar: um no meio e um do lado, correndo do punho até as costas da mão
    fogo = np.zeros_like(s); fim = pulso + (7 * g if costas else 0)
    for a, (sem, t00, amp) in enumerate(((0, .10, .62), (2, -.62, .30))):
        xs_ = np.linspace(-15 * g, 14 * g, 10); cam = np.interp(s, xs_, t00 + VEIO[sem] * amp - VEIO[sem].mean() * amp); d = np.abs(T - cam) * np.maximum((hi[si] - lo[si]) / 2, 2); ligado = (s < fim) & (np.sin(s / g * .62 + a * 2.2) > (-.75 if a == 0 else -.1))
        if frente: ligado &= False
        fogo = np.maximum(fogo, np.where(ligado, np.clip(1.25 - d / (.95 * g), 0, 1), 0))
    # espinhos nos nós dos dedos: onde o couro encontra a pele
    if costas and pele.sum() > 40:
        sp = float(np.median(s[pele])); st = float(np.quantile(s[pele], .12)); tt = t[pele]; a, b = np.quantile(tt, .08), np.quantile(tt, .92); nq = 3 if b - a > 9 * g else 2
        for z in range(nq):
            tc = a + (b - a) * (z + .5) / nq; ds = s - (st - 4.4 * g); dt = np.abs(t - tc); esp = np.clip(1 - ds / (6.4 * g), 0, 1) * 2.5 * g; e = (ds > 0) & (ds < 6.4 * g) & (dt < esp) & (al > .3); e2 = (ds > -.8 * g) & (ds < 7.3 * g) & (dt < esp + .9 * g) & (al > .3)
            o[e2 & ~e] = PED[0]; o[e] = np.where(((t - tc) < 0)[e][:, None], PED[4], PED[3] * .82); fogo[e2] = 0
    fogo = fogo * dentro * ~contorno; hal = cv2.GaussianBlur(fogo, (0, 0), 1.5 * K); o = o * (1 - .45 * np.clip(hal * 1.6, 0, 1)[..., None]) + np.float32([255, 128, 24]) * np.clip(hal * 1.1, 0, .6)[..., None] * (al > .3)[..., None]
    o = o * (1 - fogo[..., None]) + np.float32([255, 186, 72]) * fogo[..., None]
    # contorno escuro por fora, como no desenho do Jin
    ex = cv2.dilate(np.float32(al), A.EL(2 * K + 1)); o = np.where((al > .5)[..., None], o, PED[0]); a2 = np.maximum(al, np.clip(ex, 0, 1) * .92); q4 = np.dstack([np.clip(o, 0, 255) * a2[..., None], a2 * 255])
    q1 = cv2.resize(q4, (w, h), interpolation=cv2.INTER_AREA); z = np.zeros((H, W, 4), np.float32); z[y0:y1, x0:x1] = q1; return z
DBG = False
def sombra(cam, corpo, G):
    """a peça escurece a roupa logo abaixo dela: é o que faz parecer vestida, e não colada"""
    a = cam[..., 3] / 255; H, W = a.shape; s = cv2.warpAffine(a, np.float32([[1, 0, 1.2 * G], [0, 1, 3.4 * G]]), (W, H)); s = cv2.GaussianBlur(s, (0, 0), 1.7 * G) * .55 * corpo; o = cam.copy(); so = np.clip(s, 0, .5) * (1 - a)
    o[..., :3] += np.float32([10, 8, 16]) * so[..., None]; o[..., 3] = (a + so) * 255; return o
def quadro(n, q, d, pos, ant):
    H, W = q.shape[:2]; o = A.acha(q, d, "corre" if n.startswith("run") else n.startswith(("idle", "walk", "r")), n == "feral" and not (d == 0 and pos % 8 != 3) and {11: (122, 298), 59: (241, 291)}.get(pos, True)); z = np.zeros((H, W, 4), np.float32)
    if o is None: return z, z, ant
    G = 1.15 if W == 384 and n != "feral" else 1.; cx, cy, w, h = o["cab"]; deitado = n == "feral" and pos % 8 >= 2; fora = q[..., 3] < 60; agora = []; pesc = np.float32([cx, cy + h * 1.15]); tudo = z.copy(); U = np.zeros((H, W), bool)
    hs = cv2.cvtColor(q[..., :3], cv2.COLOR_RGB2HSV); escuro = o["a"] & (hs[..., 2] < 62); cinza = o["a"] & (hs[..., 1] < 62) & (hs[..., 2] > 44); azul = o["a"] & (q[..., 2].astype(int) > q[..., 0].astype(int) + 14) & (hs[..., 2] > 58)
    for t in A.comps(o["cabelo"], 1):                                                     # pele alaranjada dos dedos confundida com cabelo
        if t["a"] < 130 * G * G and t["c"][1] > cy + h * .72: o["cabelo"] = o["cabelo"] & ~t["m"]
    pano = o["a"] & (hs[..., 1] > 128) & (hs[..., 2] > 62) & ~o["pele"]                  # calça, cinto, bolsa, cabelo
    def mao_de(t):
        c = np.float32(t["c"]); gy, gx = np.mgrid[0:H, 0:W]; return ((np.hypot(gx - c[0], gy - c[1]) < 15 * G) & dil(t["m"], 19) & (o["pele"] | o["couro"] | escuro) | t["m"]) & ~azul & ~pano
    gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)
    R_, G_, B_ = [q[..., k].astype(int) for k in range(3)]; S_, V_ = hs[..., 1].astype(int), hs[..., 2].astype(int)
    h_ = hs[..., 0].astype(int); quente = (h_ < 19) | (h_ > 170)
    dedo = o["a"] & quente & (V_ >= 160) & (S_ > 48) & (S_ < np.where(V_ > 200, 172, 152)) & ~azul & (~o["cabelo"] | o["pele"] | (V_ > 222) & (gy > cy + h * .8)) | (o["pele"] & (V_ > 150)); couro_ = o["a"] & (V_ >= 42) & (V_ < 118) & (S_ < 108) & (R_ >= B_ - 1) & ~azul
    rosto = A.cores(q)[2] & ~o["pele"]
    if n in ("jump", "cast_idle", "cast_walk"):                                             # polegar perto do cabelo não é rosto
        for t in A.comps(rosto, 1):
            if t["a"] < 170 and t["c"][1] > cy + h * .72: rosto &= ~t["m"]
    rosto = dil(rosto, 5); 
    if n == "r1_punhos" and 5 <= pos <= 11: rosto &= ~((gx < cx + 4) & (gy > cy + 82))          # o dedo do soco, colado no queixo
    dedo &= ~rosto
    calca = o["a"] & quente & (S_ > 119) & (V_ > 64) & (V_ < 160) & ~dedo; corpo = cv2.morphologyEx(np.uint8(calca), cv2.MORPH_OPEN, A.EL(5)) > 0; corpo |= cv2.erode(np.uint8(azul), np.ones((2, 2), np.uint8)) > 0; corpo |= o["cabelo"] & (cv2.morphologyEx(np.uint8(o["cabelo"]), cv2.MORPH_OPEN, A.EL(7)) > 0) & ~dedo
    corpo |= rosto; corpo |= o["a"] & (S_ < 60) & (V_ > 96) & (B_ > R_ + 3)                                 # barra cinza da túnica
    aco = o["a"] & (S_ < 84) & (V_ > 30) & (V_ < 215) & (R_ <= B_ + 5) & (B_ - R_ < 30) & ~dedo
    def aco_todo(b):
        """o bracelete com a parte de baixo, que no desenho fica na sombra"""
        c = np.float32(b["c"]); ys, xs = np.nonzero(b["m"]); pp = np.float32([xs, ys]).T - c; ev = np.linalg.eigh(pp.T @ pp)[1]; m = b["m"].copy(); perto = (np.hypot(gx - c[0], gy - c[1]) < 24 * G) & aco & ~(dil(o["omb"]["m"], 5) if o["omb"] is not None else np.zeros((H, W), bool))
        for x in o["br"]:
            if x is not b: perto &= ~dil(x["m"], 3)
        barra = A.comps(o["a"] & (B_ > R_ + 5) & (V_ > 96) & (S_ < 76), 60); 
        for x in barra:
            if x["b"][2] > 24 * G and not (x["m"] & b["m"]).any(): perto &= ~dil(x["m"], 5)
        for _ in range(int(9 * G)): m |= cv2.dilate(np.uint8(m), np.ones((3, 3), np.uint8)).astype(bool) & (perto | (o["a"] & (V_ < 34) & dil(m & aco, 3) & ~azul & (np.hypot(gx - c[0], gy - c[1]) < 20 * G)))
        m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_OPEN, A.EL(3)) > 0; m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, A.EL(5)) > 0
        return (m & o["a"] & ~azul) | b["m"]
    img2 = cv2.resize(cv2.cvtColor(np.where(o["a"][..., None], q[..., :3], 0).astype(np.uint8), cv2.COLOR_RGB2BGR), (W * 2, H * 2), interpolation=cv2.INTER_CUBIC)
    def ouro(t):                                                                          # fivela do cinto: dourada, vazada, perto do meio
        hm = float(np.median(h_[t["m"]])); en = t["a"] / max(t["b"][2] * t["b"][3], 1); return t["a"] < 75 and abs(t["c"][0] - cx) < .36 * w and ((hm >= 13.5 and en <= .48) or (hm >= 12.5 and en <= .40))
    def mao_toda(hc, frente_, perto, fora_m, raio=18.5, perto_=7.5):
        """a mão inteira (couro, dedos e contorno). Bacias: de um lado a mão, do outro calça, cinto, túnica, cabelo e fundo;
        a divisa cai no traço escuro entre os dois"""
        r = np.hypot(gx - hc[0], gy - hc[1]); area = frente_ & ~fora_m & o["a"]; sim = (couro_ | dedo) & area & (r < perto_ * G) & ~sum([t["m"] for t in A.comps(dedo, 12) if t["a"] < 220 and ouro(t)], np.zeros((H, W), bool)).astype(bool); lim = raio * G
        for t in A.comps(dedo & area, 12):
            if t["a"] < (800 if W == 256 else 2000) and (r[t["m"]] < max(14, perto_ + 6) * G).mean() > .40 and not (t["a"] < 220 and ouro(t)): sim |= t["m"]; lim = max(lim, float(r[t["m"]].max()) + 3)
        sim = sim & ~corpo; c_ = A.comps(cv2.morphologyEx(np.uint8(sim & couro_), cv2.MORPH_OPEN, A.EL(3)), 6); nucleo = sim & dedo
        for t in c_: nucleo |= t["m"]
        if nucleo.sum() < 18: return np.zeros((H, W), bool)
        mk = np.zeros((H, W), np.int32); mk[(r > lim) | ~o["a"] | fora_m | ~frente_ | (corpo & ~nucleo)] = 1; mk[nucleo & (r <= lim)] = 2; z_ = cv2.watershed(img2, cv2.resize(np.uint8(mk), (W * 2, H * 2), interpolation=cv2.INTER_NEAREST).astype(np.int32))
        m = cv2.resize(np.float32(z_ == 2), (W, H), interpolation=cv2.INTER_AREA) > .45; m = cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, A.EL(3)) > 0; m &= area & ~corpo
        k_, _ = cv2.findContours(np.uint8(m), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); f = np.zeros((H, W), np.uint8); cv2.drawContours(f, [c for c in k_ if cv2.contourArea(c) > (90 if raio > 40 else 12)], -1, 1, -1); m = (f > 0) & area
        for t in A.comps((calca | (o["a"] & quente & (V_ > 96) & (V_ < (175 if n != 'jump' else 256)) & (S_ > 60) & (S_ < 175))) & area & ~m & ~rosto & ~o["cabelo"], 3):       # dedos na sombra, avermelhados
            if t["a"] < 75 * G * G and (dil(t["m"], 5) & m).sum() > .45 * min(t["a"], 30) and r[t["m"]].max() < lim + 9: m |= t["m"]
        return m | (area & (V_ < 78) & dil(m, 3) & ~corpo)
    def tapa(m):                                                                          # fecha os buracos da mão
        k, _ = cv2.findContours(cv2.morphologyEx(np.uint8(m), cv2.MORPH_CLOSE, A.EL(3)), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); f = np.zeros((H, W), np.uint8); cv2.drawContours(f, k, -1, 1, -1); return (f > 0) & o["a"] & ~azul
    rosado = o['a'] & (q[..., 0] > 138) & (q[..., 0].astype(int) - q[..., 2] > 34) & (q[..., 1] > 74) & (hs[..., 1] < 168) & ~azul & ~o['cabelo'] | o['pele']
    itens = []; carne = (o["pele"] | o["couro"]) & ~azul & ~pano; peso = cv2.GaussianBlur(.8 * np.float32(carne) + 2.2 * np.float32(o["pele"] & ~pano) - 1.3 * np.float32(azul) - .5 * np.float32(pano) - .25 * np.float32(fora), (0, 0), 4.2 * G)
    usadas = np.zeros((H, W), bool)
    for b in o["br"]:
        c = np.float32(b["c"]); Bt = aco_todo(b); B = Bt | (dil(b["m"], 5) & (cinza | escuro) & ~azul); ys, xs = np.nonzero(b["m"]); pp = np.float32([xs, ys]).T - c; eixo = np.linalg.eigh(pp.T @ pp)[1][:, 1]; alonga = np.sqrt(np.ptp(pp @ eixo) / max(np.ptp(pp @ np.float32([-eixo[1], eixo[0]])), 1))
        # a mão fica na ponta do bracelete que tem luva e pele; na outra ponta está a manga azul
        melhor = None
        for k in range(32):
            a = k * np.pi / 16; u = np.float32([np.cos(a), np.sin(a)]); r = float(np.quantile(pp @ u, .97)); x, y = c + u * (r + 8 * G); xo, yo = c - u * (r + 5 * G)
            le_ = lambda X, Y: float(peso[int(np.clip(Y, 0, H - 1)), int(np.clip(X, 0, W - 1))]); nota = le_(x, y) - .55 * le_(xo, yo) + .28 * abs(float(u @ eixo)) * min(alonga, 1.5)
            if b["mao"] is not None and b["mao"]["a"] < 900: v = np.float32(b["mao"]["c"]) - c; nota += .35 * float(u @ v) / max(float(np.hypot(*v)), 1)
            for e in ant:
                if np.hypot(*(e[0] - c)) < 15: nota += .30 * float(u @ e[1]); break
            if melhor is None or nota > melhor[0]: melhor = (nota, u, r)
        _, u, ponta = melhor; v = u.copy()
        for e in ant:
            if np.hypot(*(e[0] - c)) < 15 and float(u @ e[1]) > .5: v = u * .6 + e[1] * .4; break
        u = v / np.hypot(*v); agora.append((c, u)); ponta = float(np.quantile(pp @ u, .98)); hc = c + u * (ponta + 8.5 * G)
        sx = (gx - c[0]) * u[0] + (gy - c[1]) * u[1]; s0_, s1_ = np.quantile(pp @ u, (.02, .98)); corte = (sx > s0_ - 1.6 * G) & (sx < s1_ + 2.2 * G); Bt = (Bt & corte) | b["m"]; Bt = cv2.morphologyEx(np.uint8(Bt), cv2.MORPH_OPEN, A.EL(5)).astype(bool) | b["m"]; B = Bt | (dil(Bt, 3) & (cinza | escuro) & ~azul & (sx > s0_ - 2.6 * G)); outro = np.zeros((H, W), bool)
        for y_ in o["br"]:
            if y_ is not b: outro |= dil(y_["m"], 3)
        soco = n == "r1_punhos" and 5 <= pos <= 11 and hc[1] < cy + 150 and hc[0] < cx                # o soco vem na direção da tela: a mão fica enorme
        if soco:
            g_ = [t for t in A.comps(cv2.morphologyEx(np.uint8(dedo), cv2.MORPH_CLOSE, A.EL(7)), 60) if np.hypot(*(t["c"] - np.float32(b["c"]))) < 62 and t["c"][1] > b["c"][1] - 6]
            if g_: hc = np.float32(np.average([t["c"] for t in g_], axis=0, weights=[t["a"] for t in g_]))
        mao = mao_toda(hc, np.ones((H, W), bool), dil(b["m"], 9), b["m"] | outro, 42, 32) if soco else mao_toda(hc, (sx > ponta - 3 * G), dil(b["m"], 9), Bt | outro, *((27, 11) if W == 384 and n != "feral" else (18.5, 7.5)))
        if DBG: print(n, pos, 'c', c, 'u', u, 'ponta', ponta, 'hc', hc, 'mao', int(mao.sum()), 'nota', melhor[0])
        usadas |= dil(mao | b["m"], 7); junto = (cv2.morphologyEx(np.uint8(B | mao), cv2.MORPH_CLOSE, A.EL(11)) > 0) & o["a"] & (V_ < 72) & ~azul & ~pano & ~outro; mao = mao & ~Bt; itens.append((b["a"], B | mao | junto, mao | (junto & ~B), c, u, ponta, {"a": int((mao & o["pele"]).sum())}))
    for t in A.comps(cv2.morphologyEx(np.uint8(o["pele"] & ~pano), cv2.MORPH_CLOSE, A.EL(5)), 20):          # mão sem bracelete à vista
        x, y = t["c"]; coberta = np.zeros((H, W), bool); lado = abs(x - cx) > w * .40
        for i_ in itens: coberta |= i_[1]
        r_ = dil(t["m"], 9) & ~t["m"] & o["a"]; pelo = float(o["cabelo"][r_].mean()) if r_.any() else 0
        if DBG: print(n, pos, "solta", t["c"], t["a"], coberta[t["m"]].mean(), "pelo", pelo, "lado", abs(x - cx) / w, "y", y - cy, A.fivela(t, q))
        atras = d in (2, 6) and n != "feral" and (x - cx) * (1 if d == 2 else -1) > 6 * G and cy + 95 * G < y < cy + 172 * G and not ouro(t)
        if t["a"] < 45 and not atras and not (lado and y > cy + 60 * G and n.startswith(("run", "jump"))): continue
        if coberta[t["m"]].mean() > .72 or ouro(t) or (y < cy + 76 * G and t["a"] > 190 and pelo > .12 and n != "feral" and t["b"][1] < cy + 58 * G) or (pelo > .25 and not lado and not atras) or y < cy + (26 if lado else 60) * G or y > o["topo"] + .74 * o["alt"] or t["a"] > 1000 or (abs(x - cx) < 15 * G and y < cy + 108 * G and not atras) or (not atras and not (lado or (n == "run_2" and t["c"][0] > cx + 9)) and not (W == 384 and t['a'] > 150) and not (n in ("idle_2", "walk_2") and x > cx + 6) and A.fivela(t, q)): continue
        M = mao_toda(np.float32(t["c"]), np.ones((H, W), bool), None, coberta, *((34, 20) if W == 384 and t["a"] > 200 else (18.5, 7.5))); metal_ = o["a"] & (S_ < 56) & (V_ > 58) & ~azul & (B_ < R_ + 12) & ~coberta & ~(dil(o["omb"]["m"], 7) if o["omb"] is not None else np.zeros((H, W), bool)); B0 = None
        for e in A.comps(cv2.morphologyEx(np.uint8(metal_), cv2.MORPH_OPEN, A.EL(3)), 30):                       # o bracelete curto, quase escondido, junto dela
            if e["a"] < 330 * G * G and e["b"][2] < 26 * G and M.any() and (dil(e["m"], 9) & M).sum() > 6 and np.hypot(*(e["c"] - t["c"])) < 27 * G and (B0 is None or e["a"] > B0["a"]): B0 = e
        if B0 is not None and n != "feral":
            v_ = np.float32(t["c"]) - np.float32(B0["c"]); v_ /= max(float(np.hypot(*v_)), 1); yy, xx = np.nonzero(B0["m"]); Bm = B0["m"] | (dil(B0["m"], 5) & (cinza | escuro) & ~azul); itens.append((B0["a"], Bm | M, M & ~Bm, np.float32(B0["c"]), v_, float(np.quantile((np.float32([xx, yy]).T - np.float32(B0["c"])) @ v_, .98)), None)); continue
        itens.append((t["a"] * .5, M, M, np.float32(t["c"]), np.float32([0, 1]), -30, None))
    for area, M, mao, c, u, ponta, t in sorted(itens, key=lambda i: i[0]):          # o braço de trás primeiro
        M = cv2.morphologyEx(np.uint8(M), cv2.MORPH_CLOSE, A.EL(3)) > 0; U |= M
        if M.sum() < 30: continue
        so_mao = ponta < -20; frente = so_mao or (t is not None and t["a"] > 330 and d == 4)
        costas = not frente and not (d in (3, 4, 5) and u[1] < -.35)
        cam = T_.luva(q, M, c, u, G, ponta, mao, costas, so_mao, area > 330 * G * G); inteiro = min(1., area / (210. * G * G)); pode = fora | dil(M, 9 if inteiro > .8 else 4)
        if inteiro < .8: pode &= dil(M, 9)
        pode &= ~(o["cabelo"] & ~dil(M, 3)); p = pode[..., None]; tudo = cam * p + tudo * (1 - cam[..., 3:] / 255 * p)
    luva = sombra(tudo, o["a"], G); om = z
    if d == 2 and W == 256:                                                                 # de lado só aparece uma lasca dela, atrás da gola
        M = o["a"] & (S_ < 58) & (V_ > 84) & (np.hypot(gx - cx - 21, gy - cy - 88) < 17) & (gx > cx + 7) & ~U
        if M.sum() > 14: om = T_.ombreira(q, M | (dil(M, 3) & escuro), G, np.float32([0, 1]), 1., False, False)
    elif o["omb"] is not None and not deitado:
        P = o["omb"]; m = P["m"]; c = np.float32(P["c"]); M = ((dil(m, 5) & (cinza | escuro) & ~azul) | m) & ~U; M = cv2.morphologyEx(np.uint8(M), cv2.MORPH_OPEN, A.EL(3)) > 0
        if M.sum() < 30: M = m & ~U
        # o braço esquerdo dele: as placas de baixo descem na direção do cotovelo
        desce = np.float32([0, 1]); fora_ = -1. if d in (0, 1, 7) else 1.; meu = None
        for _, _, _, cb, ub, pb, tt in itens:
            if pb < -20: continue
            if meu is None or np.hypot(*(cb - c)) < np.hypot(*(meu[0] - c)): meu = (cb, ub)
        if meu is not None and np.hypot(*(meu[0] - c)) < 75 * G:
            cot = meu[0] - meu[1] * 14 * G - c; L = float(np.hypot(*cot))
            if L > 9: ang = float(np.arctan2(-cot[0], cot[1])); ang = np.clip(ang * .55, -.62, .62); desce = np.float32([-np.sin(ang), np.cos(ang)])
        if M.sum() > 25:
            cam = T_.ombreira(q, M, G, desce, fora_, d not in (2, 3) and m.sum() > 150 * G); pode = fora | dil(m, 25); pode &= ~(o["cabelo"] & ~dil(m, 3)); pode &= ~U
            om = sombra(cam * (cv2.GaussianBlur(np.float32(pode), (0, 0), .6) * pode)[..., None], o["a"] & ~U & ~o["cabelo"], G)
    elif o["omb"] is not None:
        m = o["omb"]["m"]; M = ((dil(m, 5) & (cinza | escuro) & ~azul) | m) & ~U
        if M.sum() > 25: om = T_.ombreira(q, M, G, np.float32([0, 1]), 1., False)
    if W == 384 and n != "feral":                                                          # retalhos de aço que sobram atrás do braço e ao lado da ombreira
        jeito = (luva[..., 3] > 90) | (om[..., 3] > 90); g_ = o["a"] & (S_ < 62) & (V_ > 52) & (V_ < 225) & ~azul & ~jeito & ~rosto
        for t in A.comps(cv2.morphologyEx(np.uint8(g_), cv2.MORPH_OPEN, A.EL(3)), 26):
            dx, dy = t["c"][0] - cx, t["c"][1] - cy; frente_om = {0: dx < -14, 1: dx > 14}.get(int(n[1]), False)
            if t["a"] > 420 or not (112 < dy < 154 and abs(dx) > 18 or frente_om and 84 < dy < 126): continue
            M = t["m"] | (dil(t["m"], 5) & (cinza | escuro) & ~azul & ~jeito); z_ = T_.ombreira(q, M, G, np.float32([0, 1]), 1., False, False); z_ = z_ * dil(M, 3)[..., None]
            if dy > 122: luva = z_ + luva * (1 - z_[..., 3:] / 255)
            else: om = z_ + om * (1 - z_[..., 3:] / 255)
    if n.startswith(("run_", "walk_")) and d != 4:                                          # o braço de trás, escuro, na passada
        jeito = (luva[..., 3] > 90) | (om[..., 3] > 90); g_ = o["a"] & (S_ < 54) & (V_ > 50) & (V_ < 215) & (B_ - R_ < 7) & (R_ - B_ < 8) & ~azul & ~jeito & ~rosto; feito = []
        for t in A.comps(cv2.morphologyEx(np.uint8(g_), cv2.MORPH_OPEN, A.EL(3)), 45):
            dx, dy = t["c"][0] - cx, t["c"][1] - cy
            if t["a"] > 420 or not (92 < dy < 136 and abs(dx) > 13) or t["b"][2] > 2.1 * t["b"][3]: continue
            M = t["m"] | (dil(t["m"], 5) & (cinza | escuro) & ~azul & ~jeito); z_ = T_.ombreira(q, M, G, np.float32([0, 1]), 1., False, False) * dil(M, 3)[..., None]; luva = z_ + luva * (1 - z_[..., 3:] / 255); feito.append(M)
        perto = np.zeros((H, W), bool)
        for M in feito: perto |= M
        for t in A.comps((dedo | (quente & o["a"] & (V_ > 100) & (S_ > 60) & (S_ < 160))) & ~jeito & ~rosto & ~o["cabelo"], 10) if feito else []:          # e a mão dele
            if t["a"] < 160 and (dil(t["m"], 13) & perto).sum() > 8 and 100 < t["c"][1] - cy < 156 and abs(t["c"][0] - cx) > 13 and not ouro(t):
                M = t["m"] | (dil(t["m"], 7) & couro_ & ~jeito); z_ = T_.ombreira(q, M, G, np.float32([0, 1]), 1., False, False) * dil(M, 3)[..., None]; luva = z_ + luva * (1 - z_[..., 3:] / 255)
    return luva, om, agora
def junta(q, *cs):
    a = q[..., 3:] / 255.; f = q[..., :3] * a; al = a
    for c in cs: k = c[..., 3:] / 255; f = c[..., :3] + f * (1 - k); al = k + al * (1 - k)
    return f, al
def todos():
    for n, (f, c, co, S) in A.folhas().items():
        g = A.le(f, c, co)
        for d, Q in S:
            ant = []
            if len(Q) > 6: _, _, ant = quadro(n, g(Q[-1]), d, Q[-1], [])
            for t in Q: l, o, ant = quadro(n, g(t), d, t, ant); yield n, t, d, g(t), l, o
def previa(quais, out, cols, k=.62, passo=1):
    T = []
    for n, t, d, q, l, o in todos_de(quais):
        if t % passo: continue
        f, a = junta(q, l, o); i = np.uint8(np.clip(f + np.float32([70, 120, 80]) * (1 - a), 0, 255)); i = i[60:368, 30:350] if q.shape[0] == 384 else i[:, 20:236]; i = np.ascontiguousarray(cv2.resize(i, (int(i.shape[1] * 220 / i.shape[0]), 220), interpolation=cv2.INTER_AREA)); cv2.putText(i, f"{n} {t}", (2, 215), 0, .35, (255, 255, 255), 1); T.append(i)
    m = max(i.shape[1] for i in T); T = [cv2.copyMakeBorder(i, 0, 0, 0, m - i.shape[1], cv2.BORDER_CONSTANT) for i in T]
    while len(T) % cols: T.append(T[0] * 0)
    cv2.imwrite(out, cv2.resize(np.vstack([np.hstack(T[j:j + cols]) for j in range(0, len(T), cols)]), None, fx=k, fy=k, interpolation=cv2.INTER_AREA)[..., ::-1])
def todos_de(quais):
    F = A.folhas(); guarda = A.folhas; A.folhas = lambda: {k: F[k] for k in quais}
    try: yield from todos()
    finally: A.folhas = guarda

def recorte(i, q=2):
    a = i[..., 3] > 6; ys = np.nonzero(a.any(1))[0]
    if not len(ys): return None
    xs = np.nonzero(a.any(0))[0]; return xs[0], ys[0], xs[-1] + 1, ys[-1] + 1
def monta():
    """guarda só os recortes; quadros quase iguais (o Jin respirando) reaproveitam o mesmo desenho"""
    P = {"luvas": [], "ombreira": []}; J = {"luvas": {}, "ombreira": {}}; ult = {}
    for n, t, d, q, l, o in todos():
        for k, im in (("luvas", l), ("ombreira", o)):
            r = recorte(im)
            if r is None: continue
            x0, y0, x1, y1 = [int(v) for v in r]; c = im[y0:y1, x0:x1]; ref = None
            for p in ult.get((k, n, d), [])[-6:]:
                pc = P[k][p]
                if abs(pc.shape[0] - c.shape[0]) <= 1 and abs(pc.shape[1] - c.shape[1]) <= 1:
                    h, w = min(pc.shape[0], c.shape[0]), min(pc.shape[1], c.shape[1])
                    if np.abs(pc[:h, :w] - c[:h, :w]).mean() < 5.5: ref = p; break
            if ref is None: ref = len(P[k]); P[k].append(c); ult.setdefault((k, n, d), []).append(ref)
            J[k].setdefault(n, {})[str(t)] = [ref, x0, y0]
    saida = {}
    for k in P:
        ordem = sorted(range(len(P[k])), key=lambda i: -P[k][i].shape[0]); L = 4096 if k == "luvas" else 2048; x = y = alt = 0; pos = {}
        for i in ordem:
            h, w = P[k][i].shape[:2]
            if x + w + 2 > L: x = 0; y += alt + 2; alt = 0
            pos[i] = (x, y, w, h); x += w + 2; alt = max(alt, h)
        A_ = np.zeros((y + alt, L, 4), np.float32)
        for i, (x, y, w, h) in pos.items(): A_[y:y + h, x:x + w] = P[k][i]
        a = A_[..., 3:] / 255; A_[..., :3] = np.where(a > .01, A_[..., :3] / np.maximum(a, .01), 0); Image.fromarray(np.uint8(np.clip(A_, 0, 255))).save(R + f"assets/jin/ambar_{k}.webp", lossless=True); print(k, A_.shape, len(P[k]))
        saida[k] = {n: {t: [*pos[r], ox, oy] for t, (r, ox, oy) in f.items()} for n, f in J[k].items()}
    json.dump(saida, open(R + "data/ambar.json", "w"), separators=(",", ":"))
    for n, i in (("luvaambar", LI), ("ombreiraambar", OI)):
        ys, xs = np.nonzero(i[..., 3] > 20); c = i[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; m = max(c.shape[:2]) + 24; z = np.zeros((m, m, 4), np.float32); y, x = (m - c.shape[0]) // 2, (m - c.shape[1]) // 2; z[y:y + c.shape[0], x:x + c.shape[1]] = pre(c)
        z = cv2.resize(z, (128, 128), interpolation=cv2.INTER_AREA); z[..., :3] /= np.maximum(z[..., 3:] / 255, .01); Image.fromarray(np.uint8(np.clip(z, 0, 255))).save(R + f"assets/ui/inv/it_{n}.png")
def pontos():
    """meio de cada mão (ou do ombro) em cada recorte: de onde saem a luz e as fagulhas das peças épicas e lendárias"""
    D = json.load(open(R + "data/ambar.json"))
    for k, F in D.items():
        A_ = np.array(Image.open(R + f"assets/jin/ambar_{k}.webp"))[..., 3]; feito = {}
        for f in F.values():
            for t, q in f.items():
                c = tuple(q[:4])
                if c not in feito:
                    m = cv2.morphologyEx(np.uint8(A_[c[1]:c[1] + c[3], c[0]:c[0] + c[2]] > 180), cv2.MORPH_CLOSE, A.EL(5)); z = sorted(A.comps(m, 60), key=lambda e: -e["a"])[:2 if k == "luvas" else 1]; feito[c] = [int(v) for e in z for v in e["c"]]
                f[t] = q[:6] + feito[c]
    json.dump(D, open(R + "data/ambar.json", "w"), separators=(",", ":"))
if __name__ == "__main__":
    if "pontos" not in sys.argv: monta()
    pontos()
