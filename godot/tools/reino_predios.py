#!/usr/bin/env python3
"""Prédios do Reino Nobre em desenho, todos na mesma câmera da muralha e virados para a grade da cidade (de frente ou de lado, nunca de quina).
uso: reino_predios.py <pasta das folhas>   -> folhas para o Gemini, tools/reino_nobre/predios.json (encaixe) e /tmp/predios/*.webp (2 px por px de mundo, para a planta)"""
from reino_3d import *
import reino_3d as R3
for k, v in dict(reboco='#efe3c8', viga='#6b4428', telha='#b9552f', palha='#d8b056', tabua='#927050', ardosia='#4c6fa6', grafite='#5d6670', dourado='#dda335', tijolo='#ab5c42', pedra='#a9a18f', cal='#e0d6bf', vidro='#6d9ab4', flor='#5f9a46', verde='#4f9a5c', roxo='#7b56a8', vermelho='#c8453a', escuro='#2a2622', fogo='#f08a2c', azul='#2f5fb0', ouro='#e9bd4c', placa='#a97a48').items(): RGB[k] = np.float32([int(v[i:i + 2], 16) for i in (5, 3, 1)])
def q(s, P, cor, l=1.): s.face(P, cor, s.novo(), l)
def fr(s, x0, x1, z0, z1, y, cor, l=1.): q(s, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], cor, l)
def bloco(s, x0, x1, y0, y1, z0, z1, cor, topo=None, l=1.): fr(s, x0, x1, z0, z1, y1, cor, l); q(s, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], topo or cor, 1.1)
def tEW(s, x0, x1, y0, y1, z, r, cor, o=22, hip=0, esp=13):
    """cumeeira de lado a lado: a água da frente aparece inteira"""
    ym = (y0 + y1) / 2; ze = z - 8; zr = z + r; a, b = x0 - o, x1 + o; q(s, [(a, y1 + o, ze), (b, y1 + o, ze), (b - hip, ym, zr), (a + hip, ym, zr)], cor); q(s, [(a, y0 - o, ze), (b, y0 - o, ze), (b - hip, ym, zr), (a + hip, ym, zr)], cor, .72)
    if hip: q(s, [(a, y0 - o, ze), (a, y1 + o, ze), (a + hip, ym, zr)], cor, 1.12); q(s, [(b, y0 - o, ze), (b, y1 + o, ze), (b - hip, ym, zr)], cor, .8)
    fr(s, a, b, ze - esp, ze, y1 + o, 'viga'); bloco(s, a + hip, b - hip, ym - 6, ym + 6, zr - 4, zr + 7, cor, None, .85)
def tNS(s, x0, x1, y0, y1, z, r, cor, parede=None, o=22, esp=13, ate=None):
    """cumeeira indo para o fundo: a empena fica na frente e as duas águas aparecem por cima"""
    y0 = y0 if ate is None else ate; xm = (x0 + x1) / 2; ze = z - 8; zr = z + r; a, b = x0 - o, x1 + o; q(s, [(a, y0, ze), (a, y1 + o, ze), (xm, y1 + o, zr), (xm, y0, zr)], cor, 1.1); q(s, [(b, y0, ze), (b, y1 + o, ze), (xm, y1 + o, zr), (xm, y0, zr)], cor, .82)
    if parede: q(s, [(x0, y1, z - 2), (x1, y1, z - 2), (xm, y1, zr - 10)], parede)
    for c in (a, b): q(s, [(c, y1 + o + 1, ze - esp), (c, y1 + o + 1, ze + 3), (xm, y1 + o + 1, zr + 3), (xm, y1 + o + 1, zr - esp - 4)], 'viga', 1.15)
def cone(s, c, r, z, h, cor):
    i = s.novo(); A = np.linspace(0, 2 * np.pi, 49)
    for a, b in zip(A[:-1], A[1:]): m = (a + b) / 2; f = lambda t: (c[0] + np.sin(t) * r, c[1] + np.cos(t) * r, z); s.face([f(a), f(b), (c[0], c[1], z + h)], cor, i, .95 + .12 * np.cos(m) - .16 * np.sin(m))
    cilindro(s, c, 4, 1, z + h - 6, z + h + 26, 'ouro')
def torrinha(s, c, r, z0, z1, h, cor, tel, jan_=()):
    cilindro(s, c, r, r, z0, z1, cor); cilindro(s, c, r + 5, r + 5, z1 - 12, z1, 'cal'); cone(s, c, r + 14, z1, h, tel); pt = lambda u, z, f: (c[0] + np.sin(u / r) * (r + f), c[1] + np.cos(u / r) * (r + f), z)
    for z in jan_: abertura(s, pt, 24, 56, 'vidro', 6, z)
def pl(y): return lambda u, z, f, x=0: (x + u, y + f, z)
def arcoj(s, x, z, y, w=40, h=78, cor='vidro', m=7): abertura(s, lambda u, zz, f: (x + u, y + f, zz), w, h, cor, m, z)
def jan(s, x, z, y, w=44, h=58, folha=True, flor=False, m='viga'):
    fr(s, x - w / 2 - 6, x + w / 2 + 6, z - 6, z + h + 6, y + 1.5, m); fr(s, x - w / 2, x + w / 2, z, z + h, y + 2.5, 'vidro'); fr(s, x - 2, x + 2, z, z + h, y + 3.5, m)
    if folha:
        for g in (-1, 1): a = x + g * (w / 2 + 6); fr(s, min(a, a + g * 22), max(a, a + g * 22), z - 4, z + h + 4, y + 3, 'viga', 1.35)
    if flor: bloco(s, x - w / 2 - 8, x + w / 2 + 8, y, y + 14, z - 22, z - 8, 'viga'); bloco(s, x - w / 2 - 8, x + w / 2 + 8, y, y + 15, z - 9, z + 6, 'flor')
def porta(s, x, y, w=62, h=122, arco=False, m='viga', cor='porta', dupla=False):
    bloco(s, x - w / 2 - 14, x + w / 2 + 14, y, y + 34, 0, 9, 'cal')
    if arco: arcoj(s, x, 9, y, w, h, cor, 11)
    else: fr(s, x - w / 2 - 9, x + w / 2 + 9, 9, h + 20, y + 1.5, m); fr(s, x - w / 2, x + w / 2, 9, h + 9, y + 2.5, cor)
    if dupla: fr(s, x - 1.5, x + 1.5, 9, h, y + 4, 'escuro')
def parede(s, x0, x1, y0, y1, z0, z1, cor, viga=0, base=0):
    """corpo do prédio num andar; viga: vão entre os esteios do enxaimel"""
    fr(s, x0, x1, z0, z1, y1, cor)
    if base: bloco(s, x0 - 5, x1 + 5, y0, y1 + 5, 0, base, 'base')
    if viga:
        for z in (z0 + 7, z1 - 7): fr(s, x0, x1, z - 7, z + 7, y1 + 1, 'viga')
        n = max(1, round((x1 - x0) / viga))
        for k in range(n + 1): x = x0 + 6 + (x1 - x0 - 12) * k / n; fr(s, x - 6, x + 6, z0, z1, y1 + 1.2, 'viga')
        for g, x in ((1, x0 + 10), (-1, x1 - 10)): q(s, [(x, y1 + 1.1, z0 + 8), (x + g * 13, y1 + 1.1, z0 + 8), (x + g * 46, y1 + 1.1, z1 - 14), (x + g * 33, y1 + 1.1, z1 - 14)], 'viga')
def chamine(s, x, y, z0, z1, cor='pedra', w=46, potes=1):
    bloco(s, x - w / 2, x + w / 2, y - 20, y + 20, z0, z1, cor); bloco(s, x - w / 2 - 5, x + w / 2 + 5, y - 25, y + 25, z1, z1 + 12, 'cal')
    if potes > 1:
        for g in (-1, 1): cilindro(s, (x + g * 11, y), 8, 8, z1 + 12, z1 + 34, 'telha', 'escuro')
    else: q(s, [(x - 13, y - 13, z1 + 13), (x + 13, y - 13, z1 + 13), (x + 13, y + 13, z1 + 13), (x - 13, y + 13, z1 + 13)], 'escuro')
def agua(s, x, y0, y1, z, r, cor, parede_, w=66, alt=70, arco=False, em=.42):
    """janela no telhado; em: a que fração da água da frente ela nasce"""
    ym = (y0 + y1) / 2; y = y1 + 22 - em * (y1 + 22 - ym); zb = z - 8 + em * (r + 8); fr(s, x - w / 2, x + w / 2, zb - 6, zb + alt, y, parede_)
    arcoj(s, x, zb + 10, y, 28, 50, 'vidro', 5) if arco else jan(s, x, zb + 14, y, 30, 40, False)
    tNS(s, x - w / 2, x + w / 2, ym, y, zb + alt, 44, cor, parede_, 9, 8)
def toldo(s, x0, x1, y, z, cor, sai=70):
    n = max(4, round((x1 - x0) / 26)); w = (x1 - x0) / n
    for k in range(n): c = cor if k % 2 == 0 else 'faixa'; a, b = x0 + k * w, x0 + (k + 1) * w; q(s, [(a, y + 2, z), (b, y + 2, z), (b, y + sai, z - 34), (a, y + sai, z - 34)], c); fr(s, a, b, z - 50, z - 34, y + sai, c, .85)
def vitrine(s, x0, x1, y, z0=52, z1=138, cor='escuro'): fr(s, x0 - 8, x1 + 8, z0 - 8, z1 + 8, y + 1.5, 'viga'); fr(s, x0, x1, z0, z1, y + 2.5, cor); bloco(s, x0 - 10, x1 + 10, y, y + 30, z0 - 16, z0 - 4, 'tabua')
def placa(s, x, y, z, g=-1): bloco(s, min(x, x + g * 78), max(x, x + g * 78), y - 4, y + 2, z + 66, z + 73, 'ferro'); fr(s, x + g * 40 - 27, x + g * 40 + 27, z, z + 60, y + 2, 'viga'); fr(s, x + g * 40 - 21, x + g * 40 + 21, z + 6, z + 54, y + 3, 'placa')
def barril(s, x, y, r=21, h=50): cilindro(s, (x, y), r, r, 0, h, 'tabua', 'placa')
def caixa_(s, x, y, w=46, h=38): bloco(s, x - w / 2, x + w / 2, y - 18, y + 18, 0, h, 'placa', 'tabua')
def ameias(s, x0, x1, y0, y1, z, cor='torre'):
    """parapeito com ameias em volta de um terraço"""
    q(s, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], 'piso')
    for y in (y0, y1 - 16): bloco(s, x0, x1, y, y + 16, z, z + 22, cor, 'topo'); n = round((x1 - x0) / 64); w = (x1 - x0 - 34) / n; [bloco(s, x0 + k * w, x0 + k * w + 34, y, y + 16, z + 22, z + 46, cor, 'topo') for k in range(n + 1)]
    for x in (x0, x1 - 16):
        bloco(s, x, x + 16, y0, y1, z, z + 22, cor, 'topo'); n = max(2, round((y1 - y0) / 80))
        for k in range(1, n): y = y0 + (y1 - y0) * k / n; bloco(s, x, x + 16, y - 20, y + 20, z + 22, z + 46, cor, 'topo')
# ------------------------------------------------------------------ casas simples (frente do prédio em Y = 0, fundo para trás)
def casas_palha_frente(s):
    parede(s, -215, 215, -330, 0, 0, 165, 'pedra', 0, 22); porta(s, -70, 0); jan(s, 95, 68, 0, flor=True); tEW(s, -215, 215, -330, 0, 165, 165, 'palha', 34, 40, 26); chamine(s, 120, -190, 200, 375)
def casas_palha_lado(s):
    parede(s, -165, 165, -430, 0, 0, 165, 'pedra', 0, 22); porta(s, -65, 0); jan(s, 75, 68, 0, flor=True); tNS(s, -165, 165, -430, 0, 165, 175, 'palha', 'pedra', 34, 26); jan(s, 0, 205, 0, 30, 36, False); chamine(s, 95, -260, 190, 385)
def casas_telha_frente(s):
    parede(s, -200, 200, -340, 0, 0, 160, 'reboco', 132, 24); parede(s, -206, 206, -340, 5, 160, 310, 'reboco', 136); porta(s, -85, 0); jan(s, 85, 66, 0); jan(s, -75, 212, 5); jan(s, 85, 212, 5, flor=True); tEW(s, -206, 206, -340, 5, 310, 150, 'telha'); chamine(s, 125, -200, 330, 500, 'cal')
def casas_telha_lado(s):
    parede(s, -170, 170, -420, 0, 0, 160, 'reboco', 112, 24); parede(s, -176, 176, -420, 5, 160, 305, 'reboco', 117); porta(s, -72, 0); jan(s, 75, 66, 0); jan(s, 0, 208, 5, flor=True); tNS(s, -176, 176, -420, 5, 305, 160, 'telha', 'reboco'); jan(s, 0, 338, 5, 32, 42, False); chamine(s, 100, -270, 320, 510, 'cal')
def casas_madeira_frente(s):
    parede(s, -150, 175, -380, 0, 0, 215, 'tabua', 160, 18); porta(s, -65, 0); jan(s, 85, 66, 0, flor=True); tNS(s, -150, 175, -380, 0, 215, 175, 'grafite', 'tabua'); jan(s, 12, 262, 0, 36, 42, False); chamine(s, 95, -250, 250, 430, 'ferro', 24)
    fr(s, -255, -150, 0, 112, -40, 'tabua', .9); q(s, [(-272, -18, 108), (-150, -18, 180), (-150, -330, 180), (-272, -330, 108)], 'grafite', 1.08); q(s, [(-272, -17, 98), (-272, -17, 110), (-150, -17, 182), (-150, -17, 170)], 'viga')
def casas_madeira_lado(s):
    parede(s, -200, 200, -320, 0, 0, 190, 'tabua', 134, 18); porta(s, -100, 0); jan(s, 70, 72, 0, flor=True); tEW(s, -200, 200, -320, 0, 190, 170, 'grafite'); chamine(s, 110, -200, 230, 410, 'ferro', 24)
def casas_dupla_frente(s):
    parede(s, -20, 270, -330, 0, 0, 150, 'pedra', 0, 22); parede(s, -20, 275, -330, 5, 150, 285, 'reboco', 98); parede(s, -265, -20, -330, 45, 0, 150, 'pedra', 0, 22); parede(s, -270, -15, -330, 50, 150, 300, 'reboco', 85)
    porta(s, 70, 0); jan(s, 190, 62, 0, 38, 50); porta(s, -95, 45); jan(s, -205, 62, 45, 36, 48, False); jan(s, 130, 196, 5); jan(s, -142, 200, 50, flor=True); tEW(s, -20, 275, -330, 5, 285, 150, 'telha'); tNS(s, -270, -15, -330, 50, 300, 165, 'telha', 'reboco'); chamine(s, 200, -190, 320, 480, 'cal')
# ------------------------------------------------------------------ casas de ricos
def ricos_azul_frente(s):
    parede(s, -10, 290, -360, 0, 0, 175, 'cal', 0, 28); parede(s, -10, 290, -360, 0, 175, 325, 'reboco', 100); parede(s, -10, 295, -360, 5, 325, 460, 'reboco', 100); parede(s, -285, -10, -360, 60, 0, 175, 'cal', 0, 28); parede(s, -290, -5, -360, 65, 175, 480, 'reboco', 95); fr(s, -290, -5, 322, 336, 67, 'viga')
    porta(s, -148, 60, 66, 128, True, 'cal'); jan(s, 80, 68, 0, 46, 66, False, m='cal'); jan(s, 200, 68, 0, 46, 66, False, m='cal'); bloco(s, 0, 285, 0, 48, 165, 178, 'viga'); [fr(s, x, x + 6, 178, 220, 46, 'ferro') for x in range(4, 285, 20)]; fr(s, 0, 285, 216, 224, 47, 'ferro')
    porta_ = lambda x, y, z: fr(s, x - 28, x + 28, z, z + 112, y + 2, 'porta'); porta_(70, 0, 180); jan(s, 200, 225, 0, flor=True); jan(s, 75, 372, 5, flor=True); jan(s, 205, 372, 5, flor=True); jan(s, -148, 232, 65, 56, 62, flor=True); jan(s, -148, 380, 65, 56, 62, flor=True)
    tEW(s, -10, 295, -360, 5, 460, 170, 'ardosia'); tNS(s, -290, -5, -360, 65, 480, 185, 'ardosia', 'reboco'); jan(s, -148, 515, 65, 36, 46, False); agua(s, 85, -360, 5, 460, 170, 'ardosia', 'reboco'); agua(s, 210, -360, 5, 460, 170, 'ardosia', 'reboco'); chamine(s, 165, -215, 520, 690, 'pedra', 50, 2)
def ricos_azul_lado(s):
    parede(s, -205, 205, -500, 0, 0, 175, 'cal', 0, 28); parede(s, -205, 205, -500, 0, 175, 325, 'reboco', 102); parede(s, -210, 210, -500, 5, 325, 460, 'reboco', 104)
    porta(s, 0, 0, 74, 132, True, 'faixa')
    for x in (-125, 125): jan(s, x, 68, 0, 46, 66, False, m='cal')
    for x in (-105, 105): jan(s, x, 225, 0, flor=True); jan(s, x, 372, 5, flor=True)
    tNS(s, -210, 210, -500, 5, 460, 195, 'ardosia', 'reboco'); jan(s, 0, 505, 5, 44, 54, False); chamine(s, 120, -320, 480, 700, 'pedra', 50, 2)
def ricos_dourada_frente(s):
    parede(s, -270, 230, -380, 0, 0, 470, 'cal', 0, 30); [fr(s, -274, 234, z, z + 11, 3, 'faixa') for z in (182, 330, 455)]; porta(s, 40, 0, 74, 132, True, 'faixa', dupla=True)
    arcoj(s, -140, 55, 0, 62, 98); [arcoj(s, x, 212, 0, 58, 96) for x in (-140, 40)]; [arcoj(s, x, 356, 0, 46, 78) for x in (-190, -90, 40)]
    tEW(s, -270, 230, -380, 0, 470, 175, 'dourado', 20); agua(s, -150, -380, 0, 470, 175, 'dourado', 'cal', 72, 78, True); agua(s, 30, -380, 0, 470, 175, 'dourado', 'cal', 72, 78, True); chamine(s, -215, -230, 560, 720, 'cal', 46, 2); torrinha(s, (232, -30), 62, 150, 560, 190, 'cal', 'dourado', (225, 360, 470)); cilindro(s, (232, -30), 14, 62, 96, 150, 'faixa')
def ricos_dourada_lado(s):
    parede(s, -200, 200, -520, 0, 0, 470, 'cal', 0, 30); [fr(s, -204, 204, z, z + 11, 3, 'faixa') for z in (182, 330, 455)]
    porta(s, 0, 0, 74, 132, True, 'faixa', dupla=True)
    for x in (-120, 100): arcoj(s, x, 58, 0, 50, 88)
    for x in (-95, 95): arcoj(s, x, 212, 0, 56, 94); arcoj(s, x, 356, 0, 44, 76)
    tNS(s, -200, 200, -520, 0, 470, 190, 'dourado', 'cal', 20); arcoj(s, 0, 505, 0, 40, 70); chamine(s, -110, -330, 520, 720, 'cal', 46, 2); torrinha(s, (205, -40), 62, 0, 560, 190, 'cal', 'dourado', (90, 225, 470))
def ricos_tijolo_frente(s):
    parede(s, -270, 270, -380, 0, 0, 440, 'tijolo', 0, 34); [bloco(s, x - 20, x + 20, -380, 6, 0, 440, 'cal') for x in (-262, 262)]; fr(s, -274, 274, 205, 219, 4, 'cal'); fr(s, -274, 274, 428, 442, 4, 'cal'); porta(s, 0, 0, 92, 136, True, 'cal', dupla=True)
    for x in (-160, 160): jan(s, x, 72, 0, 54, 78, False, True, 'cal'); jan(s, x, 272, 0, 54, 78, True, True)
    bloco(s, -62, 62, 0, 44, 215, 238, 'cal'); bloco(s, -56, 56, 0, 40, 238, 372, 'cal'); [fr(s, x - 14, x + 14, 258, 352, 42, 'vidro') for x in (-36, 0, 36)]; q(s, [(-68, 50, 370), (68, 50, 370), (44, 0, 412), (-44, 0, 412)], 'telha')
    tEW(s, -250, 250, -380, 0, 440, 175, 'telha', 14); agua(s, -145, -380, 0, 440, 175, 'telha', 'tijolo', 74, 72); agua(s, 145, -380, 0, 440, 175, 'telha', 'tijolo', 74, 72)
    for g in (-1, 1): x = g * 268; q(s, [(x - 12, -190, 640), (x + 12, -190, 640), (x + 12, 20, 440), (x - 12, 20, 440)], 'cal', 1.1); bloco(s, x - 13, x + 13, 4, 22, 425, 462, 'cal'); bloco(s, x - 13, x + 13, -205, -180, 610, 648, 'cal')
    chamine(s, 165, -215, 560, 715, 'tijolo', 54, 2)
def ricos_tijolo_lado(s):
    parede(s, -200, 200, -520, 0, 0, 440, 'tijolo', 0, 34); [bloco(s, x - 18, x + 18, -520, 6, 0, 440, 'cal') for x in (-192, 192)]; fr(s, -204, 204, 205, 219, 4, 'cal'); fr(s, -204, 204, 428, 442, 4, 'cal')
    porta(s, 0, 0, 84, 134, True, 'cal', dupla=True)
    for x in (-118, 118): jan(s, x, 76, 0, 46, 74, False, True, 'cal')
    for x in (-85, 85): jan(s, x, 272, 0, 52, 78, True, True)
    tNS(s, -186, 186, -520, -14, 440, 185, 'telha', None, 0)
    for k in range(5): w = 206 - 42 * k; bloco(s, -w, w, -16, 6, 440 + 42 * k, 482 + 42 * k, 'tijolo', 'cal'); fr(s, -w, w, 474 + 42 * k, 483 + 42 * k, 7, 'cal')
    jan(s, 0, 488, 6, 44, 62, False, m='cal'); chamine(s, 100, -330, 500, 710, 'tijolo', 54, 2)
# ------------------------------------------------------------------ lojas, equipamento e oficinas
def corpo(s, w, baixo, cima, tel, r=140, d=330, viga=100, z=165, h=150): parede(s, -w, w, -d, 0, 0, z, baixo, 0, 22); parede(s, -w - 6, w + 6, -d, 6, z, z + h, cima, viga); tEW(s, -w - 6, w + 6, -d, 6, z + h, r, tel); return z + h
def ala(s, x0, x1, tel, zb, zt, cor='reboco', r=122, y=52): zt += 13; parede(s, x0, x1, -330, y, zb, zt, cor, 80); tNS(s, x0, x1, -330, y, zt, r, tel, cor, ate=-162)
def lojas_geral_frente(s):
    corpo(s, 195, 'pedra', 'reboco', 'telha'); porta(s, -105, 0); vitrine(s, 0, 160, 0); toldo(s, -14, 176, 0, 176, 'verde'); jan(s, -95, 212, 6, folha=False); jan(s, 85, 212, 6, folha=False); chamine(s, 120, -190, 340, 480); placa(s, -200, 6, 165); barril(s, -190, 40); barril(s, -160, 58); caixa_(s, 185, 50); caixa_(s, 60, 62)
def lojas_alquimia_frente(s):
    corpo(s, 195, 'pedra', 'reboco', 'grafite'); ala(s, -200, -20, 'grafite', 165, 320); porta(s, -110, 0); cilindro(s, (95, 0), 78, 78, 40, 142, 'viga', 'tabua', -62, 62); cilindro(s, (95, 2), 78, 78, 56, 128, 'fogo', None, -54, 54); toldo(s, 5, 185, 0, 186, 'roxo', 92); jan(s, -110, 215, 52, folha=False); jan(s, 90, 212, 6, folha=False); jan(s, -110, 345, 52, 28, 38, False); chamine(s, 130, -190, 340, 490); placa(s, -200, 52, 165)
def lojas_padaria_frente(s):
    corpo(s, 195, 'tijolo', 'reboco', 'telha'); porta(s, -110, 0, 62, 124, True, 'cal'); vitrine(s, -20, 150, 0, cor='fogo'); toldo(s, -36, 166, 0, 176, 'vermelho'); jan(s, -100, 212, 6, folha=False); jan(s, 40, 212, 6, folha=False); bloco(s, 120, 200, -60, 40, 165, 300, 'tijolo'); bloco(s, 132, 188, -60, 30, 300, 520, 'tijolo'); bloco(s, 126, 194, -66, 36, 520, 534, 'cal'); cilindro(s, (160, -14), 11, 11, 534, 560, 'telha', 'escuro'); placa(s, -200, 6, 165); caixa_(s, 30, 62, 60, 26); barril(s, -30, 58, 18, 30)
def equip_armas_frente(s):
    corpo(s, 195, 'pedra', 'pedra', 'grafite', viga=200); porta(s, -105, 0, 62, 124, True, 'cal'); vitrine(s, 0, 160, 0); jan(s, -95, 212, 6, folha=False); jan(s, 85, 212, 6, folha=False); agua(s, 0, -330, 6, 315, 140, 'grafite', 'reboco'); chamine(s, 130, -190, 340, 480); placa(s, -200, 6, 165); caixa_(s, 175, 48); cilindro(s, (25, 55), 17, 17, 0, 24, 'tabua', 'placa'); bloco(s, 2, 50, 47, 62, 24, 40, 'ferro'); bloco(s, -205, -165, 36, 44, 0, 62, 'viga')
def equip_alfaiate_frente(s):
    corpo(s, 195, 'pedra', 'reboco', 'telha'); ala(s, -200, -20, 'telha', 165, 320); porta(s, -110, 0); bloco(s, 10, 180, 0, 46, 30, 52, 'viga'); bloco(s, 16, 174, 0, 42, 52, 150, 'viga'); [fr(s, x, x + 44, 58, 144, 43, 'vidro') for x in (24, 73, 122)]; q(s, [(2, 58, 148), (188, 58, 148), (174, 0, 186), (16, 0, 186)], 'telha'); jan(s, -110, 215, 52, flor=True); jan(s, 90, 215, 6, flor=True); jan(s, -110, 345, 52, 28, 38, False); agua(s, 90, -330, 6, 315, 140, 'telha', 'reboco'); chamine(s, 160, -190, 340, 490); placa(s, -200, 52, 165)
def equip_joias_frente(s):
    parede(s, -195, 195, -330, 0, 0, 320, 'cal', 0, 26); [fr(s, -199, 199, z, z + 12, 3, 'faixa') for z in (180, 306)]; porta(s, -105, 0, 64, 128, True, 'faixa'); arcoj(s, 80, 40, 0, 150, 128, 'vidro', 10); [jan(s, x, 212, 0, 44, 66, False, m='faixa') for x in (-115, 0, 115)]; tEW(s, -195, 195, -330, 0, 320, 150, 'ardosia', 14); agua(s, 0, -330, 0, 320, 150, 'ardosia', 'cal', 70, 76, True)
    for g in (-1, 1): bloco(s, g * 203 - 11, g * 203 + 11, -6, 16, 306, 360, 'cal'); cilindro(s, (g * 203, 5), 5, 1, 360, 390, 'ouro')
    chamine(s, 130, -190, 370, 520, 'cal', 40, 2); placa(s, -200, 3, 175); [(cilindro(s, (x, 34), 14, 18, 0, 26, 'telha', 'flor'), cilindro(s, (x, 34), 18, 6, 26, 52, 'flor')) for x in (-165, -45)]
def aberta(s, tel, w=200, topo_=170, cor='tabua'):
    """oficina: térreo aberto para a rua, andar de cima apoiado em esteios"""
    fr(s, -w, w, 0, topo_, -190, cor, .72); q(s, [(-w, -190, 1), (w, -190, 1), (w, 0, 1), (-w, 0, 1)], 'piso', .75); [bloco(s, x - 11, x + 11, -11, 11, 0, topo_, 'viga') for x in (-w + 11, w - 11)]; parede(s, -w - 6, w + 6, -330, 6, topo_, topo_ + 135, 'reboco', 100); tEW(s, -w - 6, w + 6, -330, 6, topo_ + 135, 140, tel); bloco(s, -w, w, -8, 8, topo_ - 14, topo_, 'viga')
def oficinas_ferreiro_frente(s):
    aberta(s, 'grafite', cor='pedra'); [bloco(s, x - 26, x + 26, -190, 10, 0, 170, 'pedra') for x in (-178, 178)]; bloco(s, -100, 20, -185, -110, 0, 78, 'pedra', 'fogo'); fr(s, -70, -10, 14, 56, -108, 'fogo'); q(s, [(-105, -112, 104), (25, -112, 104), (-5, -150, 172), (-75, -150, 172)], 'pedra', .85); cilindro(s, (85, -60), 20, 20, 0, 28, 'tabua', 'placa'); bloco(s, 55, 115, -68, -50, 28, 46, 'ferro'); barril(s, -120, -40, 24, 40); jan(s, -95, 215, 6); jan(s, 95, 215, 6, folha=False); agua(s, 0, -330, 6, 305, 140, 'grafite', 'reboco'); chamine(s, 130, -190, 330, 500); placa(s, -206, 6, 165)
def oficinas_carpinteiro_frente(s):
    aberta(s, 'telha'); ala(s, -206, -25, 'telha', 170, 312); bloco(s, -90, 60, -90, -40, 44, 54, 'placa'); [bloco(s, x, x + 12, -88, -42, 0, 44, 'viga') for x in (-84, 42)]; [bloco(s, 105 + 14 * k, 115 + 14 * k, -186, -176, 0, 110 + 9 * k, 'placa') for k in range(5)]; bloco(s, 90, 170, -80, -30, 0, 26, 'placa', 'tabua'); jan(s, -115, 212, 52, folha=False); jan(s, 95, 215, 6, folha=False); jan(s, -115, 346, 52, 28, 38, False); chamine(s, 140, -190, 330, 480); placa(s, -206, 52, 165)
def oficinas_carroceiro_frente(s):
    aberta(s, 'telha'); [abertura(s, lambda u, z, f, x=x: (x + u, -188 + f, z), 58, 58, 'viga', 0, 96) for x in (-110, -30)]; bloco(s, -20, 110, -110, -50, 40, 72, 'placa', 'tabua'); [cilindro(s, (x, -46), 1, 1, 0, 1, 'viga') for x in (0,)]
    for x in (5, 90): i = s.novo(); A = np.linspace(0, 2 * np.pi, 25)[:-1]; s.face([(x + 32 * np.cos(a), -46, 32 + 32 * np.sin(a)) for a in A], 'viga', i); s.face([(x + 23 * np.cos(a), -45, 32 + 23 * np.sin(a)) for a in A], 'placa', s.novo())
    barril(s, -130, -40, 26, 52); fr(s, -36, 36, 292, 372, 26, 'reboco'); fr(s, -26, 26, 296, 356, 28, 'escuro'); tNS(s, -46, 46, -160, 30, 372, 50, 'telha', 'reboco', 10, 9); jan(s, -120, 215, 6, folha=False); jan(s, 120, 215, 6, folha=False); placa(s, -206, 6, 165)
# ------------------------------------------------------------------ guilda, bar e prédios da cidade
def guilda_guilda_frente(s):
    parede(s, -370, 370, -420, 0, 0, 195, 'pedra', 0, 30); parede(s, -378, 378, -420, 8, 195, 365, 'reboco', 108); parede(s, -135, 135, -420, 62, 195, 440, 'reboco', 90); fr(s, -135, 135, 352, 366, 64, 'viga'); porta(s, 0, 0, 130, 146, True, 'cal', dupla=True); jan(s, -215, 74, 0, 46, 60, False, m='cal'); fr(s, 165, 265, 70, 145, 2, 'viga'); fr(s, 173, 257, 78, 137, 3, 'placa')
    [bloco(s, x - 10, x + 10, 72, 92, 0, 170, 'viga') for x in (-300, -110, 110, 300)]; q(s, [(-330, 104, 168), (330, 104, 168), (300, 4, 226), (-300, 4, 226)], 'ardosia'); fr(s, -330, 330, 156, 168, 104, 'viga')
    for x in (-265, 265): jan(s, x, 256, 8, 72, 66)
    jan(s, 0, 262, 62, 92, 70); tEW(s, -378, 378, -420, 8, 365, 210, 'ardosia', 26); tNS(s, -135, 135, -420, 62, 440, 134, 'ardosia', 'reboco', 26, ate=-206); jan(s, 0, 468, 62, 40, 50, False); [agua(s, x, -420, 8, 365, 210, 'ardosia', 'reboco', 86, 80) for x in (-255, 255)]; chamine(s, 190, -250, 480, 660, 'pedra', 58); fr(s, -34, 34, 176, 250, 106, 'azul'); fr(s, -24, 24, 186, 240, 107, 'ouro')
def guilda_bar_frente(s):
    parede(s, -345, 345, -400, 0, 0, 185, 'pedra', 0, 28); parede(s, -352, 352, -400, 8, 185, 340, 'reboco', 100); parede(s, -352, -115, -400, 58, 185, 372, 'reboco', 79); porta(s, 105, 0, 78, 134); q(s, [(40, 66, 158), (170, 66, 158), (158, 0, 196), (52, 0, 196)], 'tabua'); fr(s, 40, 170, 150, 158, 66, 'viga')
    for x in (-235, -90, 250): i = s.novo(); A = np.linspace(0, 2 * np.pi, 33)[:-1]; s.face([(x + 38 * np.cos(a), 2, 98 + 38 * np.sin(a)) for a in A], 'viga', i); s.face([(x + 29 * np.cos(a), 3, 98 + 29 * np.sin(a)) for a in A], 'fogo', s.novo())
    [arcoj(s, x, 226, 8, 50, 74, 'fogo') for x in (-20, 105, 235)]; arcoj(s, -234, 238, 58, 54, 78, 'fogo'); tEW(s, -352, 352, -400, 8, 340, 215, 'telha', 26); tNS(s, -352, -115, -400, 58, 372, 182, 'telha', 'reboco', 26, ate=-196); jan(s, -234, 405, 58, 34, 46, False); agua(s, 170, -400, 8, 340, 215, 'telha', 'reboco', 96, 84); chamine(s, -40, -230, 450, 640, 'pedra', 62)
    for x in (-160, 262): bloco(s, x - 55, x + 55, 36, 62, 24, 32, 'placa'); [bloco(s, x + k, x + k + 10, 38, 60, 0, 24, 'viga') for k in (-48, 38)]
    barril(s, -330, 44); barril(s, -292, 60); barril(s, 338, 50); placa(s, -352, 58, 150)
def predios_quartel_frente(s):
    parede(s, -275, 275, -430, 0, 0, 370, 'torre', 0, 44); bloco(s, -287, 287, -442, 12, 370, 402, 'torre', 'piso'); fr(s, -289, 289, 364, 376, 14, 'faixa'); [bloco(s, x - 7, x + 7, 0, 12, 346, 366, 'frente') for x in range(-264, 270, 44)]; ameias(s, -287, 287, -442, 12, 402); porta(s, 0, 0, 136, 158, True, 'faixa', dupla=True)
    for x in (-205, 205): arcoj(s, x, 78, 0, 18, 58, 'fresta', 6)
    for x in (-90, 90): arcoj(s, x, 262, 0, 18, 58, 'fresta', 6)
    [(fr(s, x - 27, x + 27, 200, 330, 4, 'azul'), fr(s, x - 34, x + 34, 328, 336, 6, 'viga'), fr(s, x - 12, x + 12, 252, 292, 5, 'ouro')) for x in (-185, 185)]; bloco(s, -130, -120, 8, 20, 100, 128, 'ferro', 'fogo'); bloco(s, 120, 130, 8, 20, 100, 128, 'ferro', 'fogo'); bloco(s, -110, 110, -330, -200, 402, 470, 'torre', 'grafite'); tEW(s, -110, 110, -330, -200, 470, 50, 'grafite', 12)
def predios_banco_frente(s):
    parede(s, -270, 270, -420, 0, 0, 380, 'cal', 0, 34); [fr(s, -275, 275, z, z + 14, 4, 'faixa') for z in (196, 366)]; bloco(s, -130, 130, 0, 78, 0, 16, 'faixa'); bloco(s, -145, 145, 0, 100, 0, 8, 'faixa'); porta(s, 0, 0, 96, 146, True, 'faixa', 'ouro', True)
    for x in (-190, 190): jan(s, x, 78, 0, 50, 72, False, m='faixa'); jan(s, x, 250, 0, 50, 72, False, m='faixa')
    jan(s, 0, 250, 0, 60, 72, False, m='faixa'); [(cilindro(s, (x, 58), 12, 11, 16, 370, 'faixa'), bloco(s, x - 17, x + 17, 42, 75, 356, 372, 'cal')) for x in (-112, -68, 68, 112)]; bloco(s, -140, 140, 0, 80, 370, 392, 'faixa'); tEW(s, -270, 270, -420, 0, 380, 150, 'ardosia', 20, 130); tNS(s, -140, 140, -260, 78, 392, 82, 'ardosia', 'cal', 12, 12); fr(s, -20, 20, 402, 432, 80, 'ouro')
def predios_templo_frente(s):
    parede(s, -260, 260, -400, -30, 0, 230, 'pedra', 0, 30); q(s, [(-280, -10, 222), (-130, -10, 320), (-130, -400, 320), (-280, -400, 222)], 'dourado', 1.1); q(s, [(280, -10, 222), (130, -10, 320), (130, -400, 320), (280, -400, 222)], 'dourado', .82); [q(s, [(g * 280, -9, 210), (g * 280, -9, 224), (g * 130, -9, 322), (g * 130, -9, 308)], 'cal') for g in (-1, 1)]; [arcoj(s, x, 74, -30, 40, 92) for x in (-198, 198)]
    [q(s, [(g * 262, -30, 228), (g * 130, -30, 228), (g * 130, -30, 316)], 'pedra') for g in (-1, 1)]
    parede(s, -135, 135, -520, 20, 0, 420, 'pedra', 0, 34); porta(s, 0, 20, 88, 150, True, 'cal', dupla=True); [bloco(s, x - 16, x + 16, -20, 44, 0, 330, 'cal') for x in (-138, 138)]; tNS(s, -135, 135, -520, 20, 420, 190, 'dourado', 'pedra', 16)
    A = np.linspace(0, 2 * np.pi, 41)[:-1]; [s.face([(r * np.cos(a), 22 + e, 330 + r * np.sin(a)) for a in A], c, s.novo()) for r, e, c in ((78, 0, 'cal'), (66, 1, 'azul'), (44, 2, 'vermelho'), (24, 3, 'ouro'))]; arcoj(s, 0, 470, 20, 26, 60)
    y = -130; bloco(s, -52, 52, y - 52, y + 52, 540, 610, 'cal'); [bloco(s, x - 9, x + 9, y + 34, y + 52, 610, 710, 'cal') for x in (-43, 43)]; [bloco(s, x - 9, x + 9, y - 52, y - 34, 610, 710, 'cal') for x in (-43, 43)]; cilindro(s, (0, y), 26, 14, 634, 680, 'ouro', 'ouro'); bloco(s, -58, 58, y - 58, y + 58, 710, 724, 'faixa'); [q(s, [(g[0], y + g[1], 724), (g[2], y + g[3], 724), (0, y, 880)], 'dourado', l) for g, l in (((-64, 64, 64, 64), 1.), ((-64, -64, -64, 64), 1.1), ((64, -64, 64, 64), .82))]; cilindro(s, (0, y), 4, 1, 876, 906, 'ouro')
# ------------------------------------------------------------------ mansões e castelo
def escadaria(s, y, w=110, n=5):
    for k in range(n): bloco(s, -w, w, y, y + 26 * (n - k), 0, 11 * (k + 1), 'faixa')
    for g in (-1, 1): bloco(s, g * w - 13, g * w + 13, y, y + 26 * n + 8, 0, 66, 'cal')
def mansoes_dourada_frente(s):
    parede(s, -470, 470, -520, 0, 0, 640, 'cal', 0, 44); parede(s, -130, 130, -520, 40, 0, 680, 'cal', 0, 44); [(fr(s, -474, 474, z, z + 13, 4, 'faixa'), fr(s, -134, 134, z, z + 13, 44, 'faixa')) for z in (232, 425, 622)]
    for z in (80, 270, 462): [arcoj(s, x, z, 0, 58, 108) for x in (-355, -225, 225, 355)]
    fr(s, -66, 66, 55, 60, 42, 'cal'); arcoj(s, 0, 55, 40, 96, 150, 'porta', 12); [(arcoj(s, 0, z, 40, 104, 118), bloco(s, -80, 80, 40, 80, z - 22, z - 10, 'faixa'), fr(s, -80, 80, z + 14, z + 20, 78, 'faixa'), [fr(s, x, x + 7, z - 10, z + 16, 78, 'faixa') for x in range(-78, 80, 17)]) for z in (274, 466)]; escadaria(s, 40, 120)
    tEW(s, -470, 470, -520, 0, 640, 215, 'dourado', 16, 120); tNS(s, -130, 130, -520, 40, 680, 165, 'dourado', 'cal', 12, ate=-262); arcoj(s, 0, 700, 40, 46, 84); [agua(s, x, -520, 0, 640, 215, 'dourado', 'cal', 80, 84, True) for x in (-265, 265)]; [chamine(s, x, -280, 760, 930, 'cal', 50, 2) for x in (-330, 330)]
    for g in (-1, 1): torrinha(s, (g * 480, -20), 78, 0, 740, 225, 'cal', 'dourado', (110, 300, 490, 645)); [cilindro(s, (g * 480, -20), 82, 82, z, z + 13, 'faixa', None) for z in (232, 425, 622)]
def mansoes_azul_frente(s):
    parede(s, -490, 490, -500, 0, 0, 220, 'cal', 0, 40); parede(s, -496, 496, -500, 6, 220, 395, 'reboco', 122); parede(s, -496, 496, -500, 6, 395, 560, 'reboco', 122); parede(s, -170, 170, -500, 62, 220, 600, 'reboco', 113); fr(s, -170, 170, 388, 402, 64, 'viga')
    porta(s, 0, 0, 98, 152, True, 'faixa', dupla=True); bloco(s, -165, 165, 0, 122, 0, 14, 'faixa'); bloco(s, -130, 130, 122, 150, 0, 7, 'faixa'); [cilindro(s, (x, 98), 13, 12, 14, 204, 'faixa') for x in (-148, -100, 100, 148)]; bloco(s, -170, 170, 0, 118, 204, 226, 'faixa'); [fr(s, x, x + 6, 226, 268, 116, 'viga') for x in range(-168, 170, 18)]; fr(s, -170, 170, 264, 272, 117, 'viga')
    for x in (-400, -260, 260, 400): jan(s, x, 88, 0, 52, 76, True, m='cal'); jan(s, x, 280, 6, 54, 70, True, True); jan(s, x, 450, 6, 54, 70, True, True)
    fr(s, -28, 28, 226, 350, 64, 'porta'); [jan(s, x, 268, 62, 46, 80, False) for x in (-100, 100)]; [arcoj(s, x, 428, 62, 54, 120, 'vidro', 6) for x in (-68, 0, 68)]; tEW(s, -496, 496, -500, 6, 560, 215, 'ardosia', 28, 60); tNS(s, -170, 170, -500, 62, 600, 174, 'ardosia', 'reboco', 28, ate=-247); jan(s, 0, 640, 62, 50, 62, False)
    [agua(s, x, -500, 6, 560, 215, 'ardosia', 'reboco', 82, 78) for x in (-400, -262, 262, 400)]; chamine(s, -300, -300, 690, 850, 'cal', 56, 2); chamine(s, 300, -300, 690, 850, 'tijolo', 56, 2)
def castelo_rei_frente(s):
    e = .95; w = 960; fundo = -820; T_ = lambda c, z0, z1, r, h, j=(): torrinha(s, c, r, z0, z1, h, 'torre', 'dourado', j)
    for a, b in (((-w, 0), (-w, fundo)), ((w, 0), (w, fundo)), ((-w, fundo), (w, fundo)), ((-w, 0), (-500, 0)), ((-500, 0), (-170, 0)), ((170, 0), (500, 0)), ((500, 0), (w, 0))): muro(s, a, b, e)
    for c in ((-w, fundo), (w, fundo), (-w, 0), (w, 0), (-500, 0), (500, 0)): torre(s, c, e); T_(c, 470, 600, 62, 190, (520,))
    for g in (-1, 1): torre(s, (g * 185, 40), 1.02)
    muro(s, (-185, 20), (185, 20), 1.08); arcoj(s, 0, 40, 90, 170, 230, 'ouro', 20); escadaria(s, 90, 150, 4); q(s, [(-w, fundo, 2), (w, fundo, 2), (w, 0, 2), (-w, 0, 2)], 'piso', .92)
    y1 = -330; parede(s, -520, 520, -700, y1, 0, 520, 'cal', 0, 40); [arcoj(s, x, 330, y1, 54, 120) for x in (-440, -330, 330, 440)]; fr(s, -524, 524, 500, 514, y1 + 4, 'faixa'); tEW(s, -520, 520, -700, y1, 520, 200, 'dourado', 16)
    y2 = -270; parede(s, -190, 190, -680, y2, 0, 900, 'cal', 0, 40); [fr(s, -194, 194, z, z + 14, y2 + 4, 'faixa') for z in (520, 720, 884)]; [arcoj(s, 0, z, y2, 80, 140) for z in (560, 750)]; [arcoj(s, x, z, y2, 32, 80) for x in (-125, 125) for z in (590, 780)]; bloco(s, -70, 70, y2, y2 + 44, 730, 744, 'faixa'); ameias(s, -200, 200, -690, y2 + 10, 900, 'cal')
    yc = -480; [q(s, [(a, yc + b, 922), (c, yc + d, 922), (0, yc, 1330)], 'dourado', l) for a, b, c, d, l in ((-150, 150, 150, 150, 1.), (-150, -150, -150, 150, 1.12), (150, -150, 150, 150, .8))]; cilindro(s, (0, yc), 6, 1, 1326, 1380, 'ouro'); agua(s, 0, yc - 150, yc + 128, 930, 400, 'dourado', 'cal', 74, 90, True, .12)
    for g in (-1, 1): T_((g * 200, y2), 640, 1010, 50, 190, (900,)); cilindro(s, (g * 200, y2), 10, 50, 590, 640, 'faixa'); T_((g * 640, -560), 0, 760, 84, 230, (560, 660)); T_((g * 520, y1 + 10), 0, 640, 60, 190, (420, 550))
# ------------------------------------------------------------------ folhas
FOLHAS = [('07-casas', 'Casas simples', ['casas_palha_frente', 'casas_telha_frente', 'casas_madeira_frente']), ('08-casas-lado', 'Casas simples 2', ['casas_dupla_frente', 'casas_palha_lado', 'casas_telha_lado', 'casas_madeira_lado']), ('09-ricos', 'Casas de ricos', ['ricos_azul_frente', 'ricos_tijolo_frente']), ('10-ricos-lado', 'Casas de ricos 2', ['ricos_azul_lado', 'ricos_tijolo_lado']),
          ('11-lojas', 'Lojas do dia a dia', ['lojas_geral_frente', 'lojas_alquimia_frente', 'lojas_padaria_frente']), ('12-equipamento', 'Lojas de equipamento', ['equip_armas_frente', 'equip_alfaiate_frente', 'equip_joias_frente']), ('13-oficinas', 'Oficinas', ['oficinas_ferreiro_frente', 'oficinas_carpinteiro_frente', 'oficinas_carroceiro_frente']), ('14-guilda-bar', 'Guilda e bar', ['guilda_guilda_frente', 'guilda_bar_frente']),
          ('15-predios', 'Quartel, banco e templo', ['predios_quartel_frente', 'predios_banco_frente', 'predios_templo_frente']), ('16-mansao-dourada', 'Mansão dourada', ['mansoes_dourada_frente']), ('17-mansao-azul', 'Mansão azul', ['mansoes_azul_frente']), ('18-castelo', 'Castelo do rei', ['castelo_rei_frente'])]
class Desloca:
    """desenha o prédio deslocado na folha, com a marca dele"""
    def __init__(s, cena, dx, marca): s.__dict__.update(c=cena, dx=dx, mk=marca, nt=100, nm=200, marca=0)
    def novo(s): return s.c.novo()
    def face(s, P, cor, i, luz=1.): P = np.float64(P); P[:, 0] += s.dx; s.c.marca = s.mk; s.c.face(P, cor, i, luz)
def caixa_de(n):
    s = Cena(.25, 400, 420, 800, 500); globals()[n](Desloca(s, 0, 1)); y, x = np.where(s.t); k = .5; return (x.min() - 800) / k - 6, (x.max() - 800) / k + 6, (y.min() - 840) / k - 6, (y.max() - 840) / k + 6
if __name__ == '__main__':
    os.makedirs('/tmp/predios', exist_ok=True); BX = {}; ENC = {}; so = sys.argv[2:]
    for arq, tit, L in FOLHAS:
        if so and arq[:2] not in so: continue
        for n in L:
            b = BX[n] = caixa_de(n); s = Cena(2, -b[0] * 2 + 4, -b[2] * 2 + 4, int((b[1] - b[0]) * 2) + 8, int((b[3] - b[2]) * 2) + 8); globals()[n](Desloca(s, 0, 1)); im = s.imagem(); a = cv2.resize(cv2.dilate((s.t > 0).astype(np.uint8) * 255, np.ones((5, 5), np.uint8)), im.shape[1::-1], interpolation=cv2.INTER_AREA)
            cv2.imwrite('/tmp/predios/%s.webp' % n, np.dstack([im, a]), [cv2.IMWRITE_WEBP_QUALITY, 95]); BX[n] = (b, -b[0] - (b[1] - b[0]) / 2, b[3])
        gap = 70; lt = sum(BX[n][0][1] - BX[n][0][0] for n in L) + gap * (len(L) - 1); y0 = min(BX[n][0][2] for n in L); y1 = max(BX[n][0][3] for n in L); W, H = (3072, 3072) if (y1 - y0) / lt > .8 else (3840, 2160); k = min(2.05, W * .95 / lt, H * .95 / (y1 - y0)); ox = (W - k * lt) / 2; oy = (H - k * (y1 - y0)) / 2 - k * y0; s = Cena(k, ox, oy, W, H); x = 0.
        for m, n in enumerate(L, 1): b = BX[n][0]; globals()[n](Desloca(s, x - b[0], m)); ENC[n] = dict(folha=arq, k=round(k, 4), x=round(ox + k * (x - b[0]), 2), y=round(oy, 2), marca=m, caixa=[round(v, 1) for v in b], W=W, H=H); x += b[1] - b[0] + gap
        cv2.imwrite('%s/guia-%s.png' % (D, arq), s.imagem()); cv2.imwrite('/tmp/marca_p%s.png' % arq[:2], s.t[::SS, ::SS]); print(arq, '%.2f px por px de mundo' % k, W, H, flush=True)
    if not so: json.dump(ENC, open('tools/reino_nobre/predios.json', 'w'), indent=0); json.dump({n: [round(v, 2) for v in BX[n][0]] for n in BX}, open('/tmp/predios/caixas.json', 'w'))
