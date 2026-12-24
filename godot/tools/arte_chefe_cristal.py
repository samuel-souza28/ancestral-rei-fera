#!/usr/bin/env python3
"""Peças do chefe da caverna (Gemini, tools/chefe/*.jpg, magenta) para o boneco articulado de scripts/chefe_cristal.gd:
corpo, núcleo, olho, braço, palma, dedo, garra da frente (da segunda imagem) e pernas em duas partes. O lado direito é o esquerdo espelhado."""
import os, json, cv2, numpy as np
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/"; O = R + "assets/boss/cristal/"; os.makedirs(O, exist_ok=True)
E = .74; EIXO = 571; CHAO = 742                      # escala guardada; meio do corpo e linha dos pés na imagem
A, B = [cv2.imread(R + f"tools/chefe/{n}.jpg").astype(np.float32) for n in ("inteiro", "pinca")]
G = lambda a, s: cv2.GaussianBlur(np.float32(a), (0, 0), s)
def limpa(i):
    k = np.minimum(i[..., 0], i[..., 2]) - i[..., 1]; a = 1 - np.clip((k - 45) / 165, 0, 1); a = np.where(a < .12, 0, a)
    c = (i - (1 - a[..., None]) * np.float32([255, 0, 255])) / np.maximum(a[..., None], .3)
    c = np.clip(c, 0, 255); c[..., 0] = np.where(a < .97, np.minimum(c[..., 0], c[..., 1] * 1.6 + 60), c[..., 0]); c[..., 2] = np.where(a < .97, np.minimum(c[..., 2], c[..., 1] * 1.1 + 14), c[..., 2]); return c, a
(ca, aa), (cb, ab) = limpa(A), limpa(B); H, W = aa.shape
def pol(p):
    m = np.zeros((H * 4, W * 4), np.uint8); cv2.fillPoly(m, [np.int32(np.float32(p) * 4)], 255); return cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
BRACO = [(236, 399), (249, 380), (280, 375), (310, 363), (323, 361), (336, 374), (342, 400), (338, 421), (327, 431), (301, 440), (283, 452), (270, 451), (266, 456), (253, 438), (245, 413), (238, 402)]
DEDO = [(178, 530), (195, 518), (212, 513), (226, 521), (234, 540), (231, 562), (218, 594), (188, 614), (160, 624), (152, 618), (163, 595), (165, 582), (171, 572), (167, 560), (173, 550), (175, 540)]
PALMA = [(60, 380), (236, 394), (245, 412), (253, 437), (270, 455), (271, 472), (258, 516), (247, 534), (233, 543), (226, 521), (212, 513), (195, 518), (178, 530), (176, 553), (158, 553), (150, 562), (150, 660), (60, 660)]
COXA1 = [(333, 648), (334, 634), (372, 614), (393, 615), (417, 631), (422, 650), (413, 665), (383, 682), (374, 680), (371, 675), (360, 661), (344, 653)]
PERNA1 = [(329, 651), (344, 652), (360, 660), (372, 674), (381, 688), (373, 726), (368, 740), (364, 792), (344, 797), (310, 745), (306, 715), (316, 665)]
COXA2 = [(256, 606), (257, 595), (277, 588), (311, 587), (331, 604), (340, 620), (329, 634), (298, 643), (285, 640), (284, 632), (275, 619)]
PERNA2 = [(246, 606), (257, 606), (275, 618), (286, 632), (288, 648), (269, 679), (261, 685), (259, 699), (250, 735), (238, 736), (226, 724), (217, 682), (220, 664)]
OLHO = [(418, 285), (422, 262), (438, 250), (455, 252), (468, 268), (469, 290), (474, 306), (490, 326), (487, 336), (466, 349), (456, 346), (450, 322), (440, 308), (424, 298)]
SAIA = [(200, 60), (960, 60), (960, 560), (944, 545), (934, 560), (916, 570), (902, 574), (880, 592), (863, 604), (847, 604), (827, 616), (811, 631), (791, 635), (772, 632), (752, 638), (736, 650), (713, 670), (697, 679), (680, 686), (660, 696), (500, 696), (484, 687), (461, 679), (441, 666), (423, 643), (405, 629), (389, 620), (373, 620), (359, 627), (336, 620), (320, 602), (314, 592), (300, 587), (278, 587), (262, 585), (245, 577), (237, 566), (234, 545), (240, 528), (256, 511), (275, 496), (289, 472), (296, 450), (301, 420), (306, 390), (311, 355), (314, 336), (200, 320)]
info = {}
def grava(n, c, a, piv, cola=None):
    """recorta com folga; piv = junta na imagem"""
    ys, xs = np.nonzero(a > .02); x0, x1, y0, y1 = max(0, xs.min() - 6), min(W, xs.max() + 7), max(0, ys.min() - 6), min(H, ys.max() + 7)
    q = np.dstack([c, a[..., None] * 255])[y0:y1, x0:x1]; q[..., :3] *= q[..., 3:] / 255
    q = cv2.resize(q, None, fx=E, fy=E, interpolation=cv2.INTER_AREA); q[..., :3] /= np.maximum(q[..., 3:] / 255, 1e-3)
    cv2.imwrite(O + n + ".png", np.uint8(np.clip(q, 0, 255))); info[n] = {"p": [round(float((piv[0] - x0) * E), 1), round(float((piv[1] - y0) * E), 1)], "em": [round((piv[0] - EIXO) * E, 1), round((piv[1] - CHAO) * E, 1)]}
def sem(c, falta, r=5): return cv2.inpaint(np.uint8(np.clip(c, 0, 255)), np.uint8(falta > .02) * 255, r, cv2.INPAINT_TELEA).astype(np.float32)
xx = np.mgrid[0:H, 0:W][1].astype(np.float32); yy = np.mgrid[0:H, 0:W][0].astype(np.float32)
br, de, pa = pol(BRACO), pol(DEDO), pol(PALMA)
grava("braco", ca, np.minimum(aa, br), (326, 398))
# palma: o que fica por trás do dedo é completado para ele poder abrir
tras = G(((xx - 205) / 27) ** 2 + ((yy - 531) / 21) ** 2 < 1, .8)
pc = sem(ca, np.maximum(de, 1 - np.maximum(pa, 0)) * (cv2.dilate(np.float32(pa > .5), np.ones((61, 61))) > 0)); pb = np.maximum(np.minimum(aa, pa), tras * de)
grava("palma", pc * .86 * (tras * de)[..., None] + (ca * (1 - (tras * de)[..., None])), pb, (252, 421))
grava("dedo", ca, np.minimum(aa, de), (206, 532))
def perna(n, coxa, baixo, quadril, joelho):
    x = pol(coxa); y = pol(baixo); e = G(((xx - quadril[0]) / 24) ** 2 + ((yy - quadril[1] + 6) / 24) ** 2 < 1, .8) * (1 - x)   # a coxa continua por baixo do corpo
    grava(n + "_coxa", ca * (1 - e[..., None]) + np.float32([150, 66, 44]) * e[..., None], np.maximum(np.minimum(aa, x), e), quadril); grava(n + "_baixo", ca, np.minimum(aa, y), joelho)
perna("perna1", COXA1, PERNA1, (404, 636), (354, 664)); perna("perna2", COXA2, PERNA2, (322, 608), (266, 616))
# garra na frente do corpo (o fecho da pinça): da segunda imagem, já virada para o lado esquerdo
G2 = [(767, 440), (772, 420), (790, 403), (812, 402), (826, 416), (836, 442), (858, 474), (859, 492), (864, 512), (859, 530), (852, 540), (858, 560), (857, 572), (842, 606), (816, 654), (800, 664), (760, 688), (712, 714), (694, 717), (640, 713), (614, 700), (609, 693), (616, 687), (642, 678), (652, 664), (670, 662), (676, 648), (686, 641), (690, 636), (682, 622), (692, 618), (668, 626), (660, 633), (640, 634), (636, 646), (620, 650), (602, 669), (596, 664), (594, 640), (606, 610), (618, 580), (660, 556), (664, 541), (716, 508), (760, 498), (782, 491), (780, 460)]
f = np.minimum(ab, pol(G2)); grava("pinca", cb[:, ::-1], f[:, ::-1], (W - 1 - 796, 426)); info["pinca"]["em"] = info["braco"]["em"]
# corpo: o canto direito da saia (atrás da garra) vem da segunda imagem; braços e olhos saem e o lugar é completado com o gel em volta
d = np.clip((xx - 838 - np.clip((yy - 440) * .30, 0, 26)) / 10, 0, 1)
c = ca * (1 - d[..., None]) + cb * d[..., None]; a = (aa * (1 - d) + ab * d) * pol(SAIA)
dil = lambda m, k: cv2.dilate(np.float32(m), cv2.getStructuringElement(2, (k, k)))
gl = pol([(p[0], p[1]) for p in G2[:12] + G2[-10:]]); od = pol([(794, 340), (842, 340), (852, 380), (864, 440), (840, 455), (806, 446), (792, 400)])
ex = [(446, 318), (446, 366), (490, 366), (505, 345), (502, 308), (470, 300)]
falta = np.maximum.reduce([dil(pol(OLHO), 13), dil(pol(ex), 5), dil(pol([(1130 - x, y) for x, y in OLHO]), 13), dil(pol([(1130 - x, y) for x, y in ex]), 5), od, dil(gl, 9) * (d > 0) * (xx < 872),
    dil(pol(BRACO), 9), pol([(300, 340), (330, 340), (364, 352), (370, 400), (364, 440), (340, 452), (290, 452)]), pol([(230, 500), (256, 505), (262, 530), (246, 548), (230, 548)])])
ok = (falta < .02) * (a > .95) * (c @ np.float32([.114, .587, .299]) > 62); ench = sum(G(c * ok[..., None], q) / np.maximum(G(ok, q), 1e-4)[..., None] * w for q, w in ((14, .35), (45, .65)))
m = G(dil(falta, 3), 1.5)[..., None]; c = c * (1 - m) + ench * m
def traco(p, cor, g, f, bl=.6):
    global c
    l = np.zeros((H, W), np.uint8); cv2.polylines(l, [np.int32(np.float32(p) * 16)], False, 255, g, cv2.LINE_AA, 4); l = G(l / 255., bl)[..., None] * f; c = c * (1 - l) + np.float32(cor) * l
esq = [(315, 334), (312, 356), (307, 390), (302, 420), (297, 450)]; can = [(258, 510), (242, 527), (236, 546)]
traco([(x + 11, y) for x, y in esq], (250, 176, 120), 7, .8, 2); traco([(x + 9, y + 4) for x, y in can], (250, 176, 120), 7, .8, 2); traco(esq, (92, 36, 26), 6, 1); traco(can, (92, 36, 26), 6, 1)
grava("corpo", c, a, (EIXO, 690))
grava("olho", ca, np.minimum(aa, pol(OLHO)) * np.clip((346 - yy - (xx - 470) * .35) / 16, 0, 1), (472, 336))
# núcleo: a luz dele, para somar por cima e pulsar
q = np.exp(-(((xx - 576) / 62) ** 2 + ((yy - 424) / 92) ** 2) ** 1.4); lu = np.clip((ca @ np.float32([.114, .587, .299]) - 70) / 150, 0, 1); grava("nucleo", ca, q * lu, (576, 424))
json.dump(info, open(R + "data/chefe_cristal.json", "w"), separators=(",", ":")); print(info)
