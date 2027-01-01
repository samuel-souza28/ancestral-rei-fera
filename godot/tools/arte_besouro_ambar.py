#!/usr/bin/env python3
"""Besouro de Âmbar das cavernas (folhas do Samuel, 1/1: parado, caminhada, asas abertas, decolagem, voo, dano e morte; 5 vistas, fundo branco) -> assets/mon/bambar_r0..r4.png e data/mon_sheets.json.
Do tamanho dos coelhos de âmbar (pedido de 1/1, 1h07). Linhas N NE L SE S (o resto é espelho no jogo). Arte preservada: só sai o fundo, os risquinhos de movimento soltos e a emenda clara da borda; as pernas do lado de lá ficam na sombra.
r0 caminhada (4), r1 abre as asas e sobe (4), r2 voo com a asa zumbindo (4, a asa dele repetida em leque), r3 dano (3), r4 morte (6; os quadros 3 e 4 também são ele virado, sacudindo as pernas)."""
import sys, json, cv2, numpy as np
from scipy import ndimage as nd
sys.path.insert(0, '/home/claude/sr'); import sr
D = '/home/claude/bichos_ambar/besouro/'; C = 144; E = .30; CHAO = 106; T = 1.5          # T: pixels de trabalho por pixel da folha (5 por pixel da casa)
S = sr.sessao('/home/claude/sr/realesr-animevideov3.pth')
def tira(f, y0, y1):
    """uma faixa da folha, com o traço limpo (sem os quadradinhos)"""
    i = cv2.imread(D + f + '.jpg')[max(0, y0):y1]; n = cv2.resize(i, (round(i.shape[1] / 1.8), round(i.shape[0] / 1.8)), interpolation=cv2.INTER_AREA); g = sr.x4(S, n); return cv2.resize(g, (round(i.shape[1] * T), round(i.shape[0] * T)), interpolation=cv2.INTER_AREA).astype(np.float32).clip(0, 255)
def solta(c, lascas=False):
    """tira o branco: o de fora e os vãos entre as pernas; devolve BGRA. lascas: guarda as lascas de âmbar que saltam no dano e na morte"""
    d = 255 - c.min(2); cl = d < 40; lb, n = nd.label(cl); z = nd.sum(cl, lb, range(1, n + 1)); fora = np.zeros(n + 1, bool); b = np.r_[lb[0], lb[-1], lb[:, 0], lb[:, -1]]; fora[b] = True; verde = (c[..., 1] - np.maximum(c[..., 0], c[..., 2])) > 25; v2 = nd.binary_dilation(verde, iterations=6); pv = nd.maximum(v2, lb, range(1, n + 1))
    for k in range(n):
        if z[k] > 10 and not pv[k]: fora[k + 1] = True
    fora[0] = False; fg = ~fora[lb]; K = cv2.cvtColor((c / 255).astype(np.float32), cv2.COLOR_BGR2LAB); lb, n = nd.label(fg); z = nd.sum(fg, lb, range(1, n + 1)); big = int(np.argmax(z)) + 1; perto = nd.binary_dilation(lb == big, iterations=12); fica = np.zeros(n + 1, bool); fica[big] = True
    for k in range(1, n + 1):          # perna de trás separada por um fio: fica; risquinho de movimento (claro e fino): sai
        q = lb == k
        if k != big and z[k - 1] > 200 and K[..., 0][q].mean() < 58 and perto[q].any(): fica[k] = True
        elif lascas and k != big and z[k - 1] > 40 and K[..., 2][q].mean() > 30 and np.nonzero(q.any(1))[0][-1] > 24 * T: fica[k] = True          # as do alto da faixa são da fileira de cima
    fg = fica[lb]; fg = nd.binary_erosion(fg, iterations=1); dt = nd.distance_transform_edt(fg); j = nd.distance_transform_edt(dt < 3.2, return_distances=False, return_indices=True); k = np.clip((3.6 - dt) / 1.6, 0, 1)[..., None] * (fg[..., None]); clara = np.clip((c.mean(2) - c[tuple(j)].mean(2)) / 30, 0, 1)[..., None]; c = c * (1 - k * clara) + c[tuple(j)] * k * clara
    K = cv2.cvtColor((c / 255).astype(np.float32), cv2.COLOR_BGR2LAB); r = np.clip((7 - K[..., 2]) / 4, 0, 1) * np.clip((K[..., 1] - 2) / 4, 0, 1) * np.clip((K[..., 0] - 26) / 8, 0, 1) * np.clip((74 - K[..., 0]) / 6, 0, 1); r = cv2.GaussianBlur(nd.median_filter(r, 5).astype(np.float32), (0, 0), 1.)[..., None]          # pernas do lado de lá: na sombra, não transparentes
    K2 = np.dstack([K[..., 0] * .50 + 2, K[..., 1] * .6 + 4, np.full_like(K[..., 0], 7.)]); c = cv2.cvtColor((K * (1 - r) + K2 * r).astype(np.float32), cv2.COLOR_LAB2BGR) * 255; a = cv2.GaussianBlur(fg.astype(np.float32), (0, 0), .7); j = nd.distance_transform_edt(~fg, return_distances=False, return_indices=True); return np.dstack([c[tuple(j)], a * 255])
def casa(p, ax, ay):
    """recorte de trabalho -> casa C x C, com (ax, ay) no chão da casa; redução por área e um fio de nitidez, para o bicho pequeno não embaçar"""
    f = T / E; q = p.copy(); q[..., :3] *= q[..., 3:] / 255; n = round(C * f); t = cv2.warpAffine(q, np.float32([[1, 0, C / 2 * f - ax], [0, 1, CHAO * f - ay]]), (n, n), flags=cv2.INTER_LINEAR); t = cv2.resize(t, (C, C), interpolation=cv2.INTER_AREA)
    t += (t - cv2.GaussianBlur(t, (0, 0), .9)) * .55; a = t[..., 3:].clip(0, 255); return np.dstack([np.clip(t[..., :3] / np.maximum(a / 255, .03), 0, 255), a])
def olho(p):
    """centro dos olhos (verde)"""
    v = (p[..., 1] - np.maximum(p[..., 0], p[..., 2]) > 30) & (p[..., 3] > 200); ys, xs = np.nonzero(v); return (xs.mean(), ys.mean()) if len(xs) > 60 else None
LIN = dict(frente=(4, 40, 325), diag=(3, 322, 600), lado=(2, 600, 872), tras34=(1, 848, 1145), tras=(0, 1130, 1428)); COL3 = [727 + 374.33 * k for k in range(4)]; COLV = {'f6': [406, 842, 1304, 1778], 'f7': [403, 842, 1304, 1777, 2260]}; PE = dict(frente=262, diag=545, lado=813, tras34=1094, tras=1374); COLD = [422, 882, 1343, 1811, 2271]; COLM = [422, 793, 1163, 1537, 1913, 2281]
# asa: articulação e contorno, na folha de voo, quadro 4 (x, y da folha)
ASA = dict(frente=[((1722, 146), [(1570, 90), (1700, 112), (1722, 130), (1722, 160), (1690, 185), (1570, 190)], 1), ((1834, 146), [(1985, 90), (1858, 112), (1834, 130), (1834, 160), (1868, 185), (1985, 190)], -1)],
    diag=[((1776, 438), [(1575, 385), (1660, 385), (1760, 425), (1776, 440), (1740, 468), (1660, 475), (1575, 440)], 1), ((1868, 425), [(1930, 345), (1880, 385), (1862, 425), (1876, 440), (1930, 400)], -1)],
    lado=[((1792, 722), [(1600, 655), (1690, 655), (1792, 712), (1792, 735), (1700, 752), (1600, 720)], 1), ((1792, 700), [(1630, 625), (1700, 640), (1702, 668), (1640, 672)], 1)],
    tras34=[((1752, 984), [(1585, 940), (1700, 955), (1752, 975), (1752, 995), (1690, 1010), (1585, 1000)], 1), ((1800, 992), [(1800, 985), (1880, 1000), (1955, 1020), (1955, 1065), (1870, 1060), (1810, 1020)], -1)],
    tras=[((1752, 1264), [(1585, 1240), (1752, 1255), (1752, 1275), (1730, 1300), (1650, 1315), (1585, 1310)], 1), ((1804, 1264), [(1972, 1240), (1804, 1255), (1804, 1275), (1826, 1300), (1906, 1315), (1972, 1310)], -1)])
def leque(p, asas, x0, y0):
    """a asa do próprio desenho em leque: some o contorno parado, aparecem as cópias giradas; o corpo não muda"""
    K = cv2.cvtColor((p[..., :3] / 255).astype(np.float32), cv2.COLOR_BGR2LAB); cor = (K[..., 0] > 47) & (K[..., 2] > 17); W = []
    for (hx, hy), pol, lado in asas:
        m = np.zeros(p.shape[:2], np.uint8); cv2.fillPoly(m, [np.int32([((x - x0) * T, (y - y0) * T) for x, y in pol])], 1); m = (m > 0) & (p[..., 3] > 8); lb, n = nd.label(nd.binary_opening(m & cor, iterations=1)); z = nd.sum(m, lb, range(1, n + 1)) if n else []; m = nd.binary_closing(np.isin(lb, [k + 1 for k in range(n) if z[k] > 400]), iterations=4) & m; W.append((cv2.GaussianBlur(nd.binary_dilation(m, iterations=1).astype(np.float32), (0, 0), 1.), ((hx - x0) * T, (hy - y0) * T), lado))
    R = []
    for base, ang in ((.90, ()), (.50, ((9, .50), (17, .58))), (.34, ((-8, .42), (-16, .62))), (.52, ((-9, .46), (10, .46)))):
        o = p.copy(); o[..., :3] *= o[..., 3:] / 255; f = np.zeros_like(o)
        for w, (hx, hy), lado in W:
            w3 = w[..., None]; camada = o * 0 + np.dstack([p[..., :3] * (p[..., 3:] / 255), p[..., 3]]) * w3; o = o * (1 - w3) + o * w3 * base
            for g, al in ang: q = cv2.warpAffine(camada, cv2.getRotationMatrix2D((hx, hy), g * lado, 1.), p.shape[1::-1], flags=cv2.INTER_LINEAR) * al; f = q + f * (1 - q[..., 3:] / 255)
        o = o + f * (1 - o[..., 3:] / 255); R.append(np.dstack([np.clip(o[..., :3] / np.maximum(o[..., 3:] / 255, .03), 0, 255), o[..., 3]]))
    return R
def grava(n, L):
    o = np.vstack([np.hstack(L[k]) for k in range(5)]); s = o.clip(0, 255).round().astype(np.uint8); s[s[..., 3] < 8] = 0; v = s[..., 3] > 8; j = nd.distance_transform_edt(~v, return_distances=False, return_indices=True); s[..., :3] = s[..., :3][tuple(j)]; cv2.imwrite('assets/mon/bambar_r%d.png' % n, s)
if __name__ == '__main__':
    R0, R1, R2, R3, R4 = {}, {}, {}, {}, {}
    for v, (L, y0, y1) in LIN.items():
        f3 = tira('f3', y0, y1); P = [solta(f3[:, int((c - 187) * T):int((c + 187) * T)]) for c in COL3]; off = [(c - int((c - 187) * T) / T) * T for c in COL3]; R0[L] = [casa(P[k], off[k], (PE[v] - y0) * T) for k in range(4)]; o3 = olho(P[0]); o3 = o3 and (o3[0] - off[0], o3[1] - (PE[v] - y0) * T)
        f6 = tira('f6', y0 + (0 if L > 1 else 25), y1 + 20); yb = y0 + (0 if L > 1 else 25); wd = 200; c6 = COLV['f6']; Q = [solta(f6[:, int((c - wd) * T):int((c + wd) * T)]) for c in c6]; o6 = olho(Q[0]); ba = [(c - int((c - wd) * T) / T) * T for c in c6]
        if o3 and o6: dx, dy = o6[0] - o3[0] - ba[0], o6[1] - o3[1]
        else: dx, dy = 0, None
        if dy is None: to = lambda p: np.nonzero(p[..., 3].max(1) > 128)[0][0]; dy = to(Q[0]) - (to(P[0]) - (PE[v] - y0) * T)          # de costas: pela ponta do chifre
        R1[L] = [casa(Q[k], ba[k] + dx, dy) for k in range(4)]; f7 = tira('f7', yb, y1 + 20); c = COLV['f7'][3]; x0 = int((c - wd) * T) / T; q = solta(f7[:, int((c - wd) * T):int((c + wd) * T)]); R2[L] = [casa(p, ba[3] + dx, dy) for p in leque(q, ASA[v], x0, yb)]; 
        a0, a1 = y0 - (0 if v != 'frente' else 10), y1 + 24; d1 = tira('d1', a0, a1); w1 = 196; P = [solta(d1[:, int((c - w1) * T):int((c + w1) * T)], True) for c in COLD]; b1 = [(c - int((c - w1) * T) / T) * T for c in COLD]; od = olho(P[0])
        if o3 and od: ex, ey = od[0] - o3[0] - b1[0], od[1] - o3[1]
        else: to = lambda p: np.nonzero(p[..., 3].max(1) > 128)[0][0]; ex, ey = 0, to(P[0]) - (to(solta(f3[:, int((COL3[0] - 187) * T):int((COL3[0] + 187) * T)])) - (PE[v] - y0) * T)
        R3[L] = [casa(P[k], b1[k] + ex, ey) for k in (1, 2, 3)]; m2 = tira('m2', a0, a1); w2 = 184; c0 = [int((c - w2) * T) for c in COLM]; R4[L] = [casa(solta(m2[:, x:x + int(2 * w2 * T)], True), c * T - x + ex, ey) for c, x in zip(COLM, c0)]
        print(v, 'olho', o3, o6, 'desvio %.1f %.1f' % (dx / T, dy / T - (PE[v] - yb)), flush=True)
    for k, q in enumerate((R0, R1, R2, R3, R4)): grava(k, q)
    A = lambda row, seq, fps: dict(row=row, n=len(seq), seq=seq, fps=fps); J = json.load(open('data/mon_sheets.json'))
    J['bambar'] = dict(cell=C, esp=True, ground=CHAO, cx=C // 2, anims=dict(Idle=A(0, [0], 4), Walk=A(0, [0, 1, 2, 3], 9), Run=A(0, [0, 1, 2, 3], 16), Horn=A(0, [0], 8), Open=A(1, [0, 1, 2, 3], 9), Close=A(1, [2, 1, 0], 10), Warn=A(1, [0, 1, 1, 1, 1, 1, 0], 9), Fly=A(2, [0, 1, 0, 2, 3, 2], 26),
        Hurt=A(3, [0, 1, 2], 11), Fall=A(4, [0, 1, 2, 3, 4, 3, 4, 5, 5, 5, 5], 10), Fall2=A(4, [3, 4, 4, 5, 5, 5, 5, 5, 5, 5, 5], 10), Flip=A(4, [1, 2, 3], 13), Back=A(4, [3, 4], 7), Up=A(4, [3, 2, 1], 11)))
    json.dump(J, open('data/mon_sheets.json', 'w'), separators=(',', ':'))
