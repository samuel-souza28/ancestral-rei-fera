"""Blocos da fachada desenhada (Gemini do Samuel) para vestir o aro e os paredões da caverna: cada bloco vira um ladrilho de 9 partes (quinas no tamanho certo, miolo esticado).
1 px da fachada = 0,5 do mundo."""
import cv2, numpy as np
F = cv2.imread('assets/cavernas/a1_fachada.webp', -1).astype(np.float32); C = 256; TR = np.float32([13, 12, 17])
e = lambda p: np.float32([(180 + x / 2, 200 + y / 2) for x, y in p]); d = lambda p: np.float32([(500 + x / 2, 200 + y / 2) for x, y in p])
POL = [e([(35, 725), (75, 672), (210, 700), (222, 720), (222, 865), (205, 882), (60, 880), (38, 850)]), d([(668, 565), (700, 530), (775, 525), (800, 545), (850, 605), (845, 640), (795, 708), (670, 700)]),
       d([(660, 882), (805, 878), (858, 920), (858, 965), (838, 1080), (815, 1098), (662, 1096)]), e([(52, 605), (65, 535), (130, 498), (245, 510), (242, 690), (105, 692), (75, 650)])]
QUA = [[(237, 911), (302, 908), (283, 997), (216, 999)], [(216, 1000), (283, 997), (268, 1087), (194, 1087)], [(832, 1000), (908, 1000), (930, 1090), (855, 1087)], [(190, 1089), (270, 1088), (250, 1168), (172, 1176)]]
DEG = [(495, 1022, 662, 1088), (410, 1090, 524, 1158), (353, 1160, 488, 1229), (487, 1160, 641, 1229), (712, 1092, 862, 1156), (278, 1022, 463, 1088)]          # degraus: de pé, viram colunas
MUSGO = (3, 7); COL = tuple(range(8, 14)); LISO = (0, 1, 2, 4, 5, 6)
def _monta():
    T = []
    for p in POL:
        x0, y0 = np.int32(p.min(0)); x1, y1 = np.int32(p.max(0)) + 1; c = F[y0:y1, x0:x1, 2::-1]; k = np.zeros(c.shape[:2], np.uint8); cv2.fillPoly(k, [np.int32((p - [x0, y0]) * 16)], 255, cv2.LINE_AA, 4); k = cv2.GaussianBlur(k, (0, 0), 1.)[..., None] / 255.; T.append(c * k + TR * (1 - k))
    for q in QUA:
        q = np.float32(q); w, h = int(np.hypot(*(q[1] - q[0]) + np.hypot(*(q[2] - q[3]))) / 2) if 0 else int(np.hypot(*(q[1] - q[0]))), int(np.hypot(*(q[3] - q[0]))); T.append(cv2.warpPerspective(F[..., 2::-1], cv2.getPerspectiveTransform(q, np.float32([(0, 0), (w, 0), (w, h), (0, h)])), (w, h), flags=cv2.INTER_CUBIC))
    for x0, y0, x1, y1 in DEG: T.append(np.rot90(F[y0:y1, x0:x1, 2::-1]).copy())
    A = np.zeros((C, C * len(T), 3), np.float32) + TR; S = []
    for i, t in enumerate(T):
        l = t @ np.float32([.299, .587, .114]); cinza = (t.max(-1) - t.min(-1) < 26) & (l > 45); t = t * 80. / np.median(l[cinza]); h, w = t.shape[:2]; A[:, i * C:(i + 1) * C] = cv2.copyMakeBorder(t, 8, C - 8 - h, 8, C - 8 - w, cv2.BORDER_CONSTANT, value=TR.tolist()); S.append((w, h))
    return A, np.float32(S)
A, S = _monta()
def _nove(a, L, s, m): m = np.minimum(np.minimum(m, L * .45), s * .45); return np.where(a < m, a, np.where(a > L - m, s - (L - a), m + (a - m) * (s - 2 * m) / np.maximum(L - 2 * m, 1)))
def pega(t, u, v, Lu, Lv, m=28., my=None, onde=None):
    """t: ladrilho por px; u, v: posição dentro do bloco (px da fachada); Lu, Lv: tamanho do bloco; onde: só calcula ali (poupa memória)"""
    fo = np.broadcast_shapes(*(np.shape(q) for q in (t, u, v, Lu, Lv))); k = np.ones(fo, bool) if onde is None else onde; t, u, v, Lu, Lv = (np.broadcast_to(q, fo)[k] for q in (t, u, v, Lu, Lv)); O = np.zeros(fo + (3,), np.float32); n = len(t)
    if not n: return O
    u, v, Lu, Lv = (q.astype(np.float32) for q in (u, v, Lu, Lv)); s = S[t]; x = _nove(np.clip(u, 0, Lu), Lu, s[..., 0], m) + 7.5 + t * C; y = _nove(np.clip(v, 0, Lv), Lv, s[..., 1], my or m) + 7.5; h = -(-n // 2048); x, y = (np.resize(q.astype(np.float32), (h, 2048)) for q in (x, y)); O[k] = cv2.remap(A, x, y, cv2.INTER_LINEAR).reshape(-1, 3)[:n]; return O
