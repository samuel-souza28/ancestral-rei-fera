#!/usr/bin/env python3
"""Troca o graveto do Jin pelo cajado de âmbar (tools/ambar/cajado.png, do Samuel) nas folhas cast_idle e cast_walk.
Parte sempre dos originais em tools/ambar/antes. Mão e ponta do graveto de cada quadro marcadas à mão."""
import os, sys, json, cv2, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ambar_pose as A
R = A.R
I = [(178,157,205,146),(445,102,450,78),(693,95,710,66),(945,157,972,146),(175,418,203,402),(428,354,443,326),(695,337,721,309),(942,418,970,402),(140,678,183,667),(330,632,314,594),(692,620,732,608),(908,678,956,667),(103,932,143,932),(316,874,312,833),(682,890,717,888),(872,936,908,945),
     (82,1186,53,1211),(318,1122,320,1092),(600,1154,577,1189),(855,1174,832,1211),(80,1434,48,1462),(322,1370,310,1339),(575,1414,542,1444),(836,1429,812,1461),(85,1674,57,1642),(340,1644,310,1610),(580,1647,542,1634),(856,1681,815,1676),(168,1952,183,1921),(426,1890,433,1858),(689,1844,688,1806),(937,1892,946,1859)]
WA = [(179,152,200,157),(438,128,449,98),(701,121,741,94),(948,148,975,148),(176,378,188,353),(429,376,444,345),(686,348,724,321),(941,405,963,405),(82,672,128,690),(406,645,436,604),(692,633,721,604),(926,657,948,625),(72,914,89,943),(396,886,431,858),(684,886,721,860),(886,906,921,875),
      (79,1172,48,1166),(336,1146,328,1106),(581,1137,541,1114),(846,1169,814,1149),(69,1420,29,1409),(328,1394,306,1359),(579,1387,536,1366),(856,1422,816,1421),(81,1679,42,1666),(336,1654,321,1621),(586,1646,543,1630),(856,1669,819,1659),(162,1946,176,1916),(419,1886,428,1854),(682,1844,682,1806),(929,1886,941,1856)]
CJ = np.array(Image.open(R + "tools/ambar/cajado.png").convert("RGBA"))[0:64, 0:64]; ys, xs = np.nonzero(CJ[..., 3] > 0); CJ = CJ[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
def amplia(i, f):
    """dobra duas vezes seguindo as bordas (scale2x), para o cajado crescer sem quadradinhos"""
    for _ in range(f):
        p = np.pad(i, ((1, 1), (1, 1), (0, 0))); E, B, H, D, F = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]; q = lambda a, b: (a == b).all(-1)[..., None]
        ok = ~q(B, H) & ~q(D, F); o = np.zeros((i.shape[0] * 2, i.shape[1] * 2, 4), np.uint8); o[::2, ::2] = np.where(ok & q(D, B), D, E); o[::2, 1::2] = np.where(ok & q(B, F), F, E); o[1::2, ::2] = np.where(ok & q(D, H), D, E); o[1::2, 1::2] = np.where(ok & q(H, F), F, E); i = o
    return i
G4 = amplia(CJ, 3).astype(np.float32); GH, GW = G4.shape[:2]; G4[..., :3] *= G4[..., 3:] / 255; G4 = cv2.GaussianBlur(G4, (0, 0), 1.6)
PEGA = .50; COMP = 96.                              # onde a mão segura (fração a partir da ponta de âmbar) e o comprimento
def faz(n, L):
    im = np.array(Image.open(R + f"tools/ambar/antes/{n}.png").convert("RGBA")); pontas = []
    for k, (hx, hy, tx, ty) in enumerate(L):
        d = k // 4; X, Y = k % 4 * 256, k // 4 * 256; q = im[Y:Y + 256, X:X + 256].copy(); h = np.float32([hx - X, hy - Y]); t = np.float32([tx - X, ty - Y]); u = (t - h) / np.hypot(*(t - h)); a, prata, pele, couro, cab, v = A.cores(q)
        gy, gx = np.mgrid[0:256, 0:256].astype(np.float32); s = (gx - h[0]) * u[0] + (gy - h[1]) * u[1]; w = np.abs(-(gx - h[0]) * u[1] + (gy - h[1]) * u[0]); L_ = np.hypot(*(t - h))
        rgb = q[..., :3].astype(int); marrom = a & (rgb[..., 0] >= rgb[..., 2] + 6) & ~prata; azul = a & (rgb[..., 2] > rgb[..., 0] + 14)
        # apaga o graveto: as pontas da forquilha abrem até 10 px
        z = (s > 6) & (s < L_ + 9) & (w < 3.5 + np.clip(s / L_, 0, 1.2) * 9.5) & a & (marrom | (v < 60)) & ~(pele & (s < 13)) & ~azul
        sobre = (n, k) in {("cast_idle", 12), ("cast_idle", 15), ("cast_walk", 8), ("cast_walk", 13), ("cast_walk", 15)}     # o graveto passa na frente do corpo
        cheio = cv2.morphologyEx(np.uint8(a & ~z), cv2.MORPH_CLOSE, A.EL(39 if sobre else 13)) > 0; dentro = z & cheio & (sobre | (cv2.dilate(np.uint8(a & ~z), A.EL(7)) > 0)); fora = z & ~dentro
        if dentro.any(): q[..., :3] = np.where(dentro[..., None], cv2.inpaint(q[..., :3], np.uint8(z) * 255, 4, cv2.INPAINT_TELEA), q[..., :3])
        q[fora] = 0
        nc, lb, st, _ = cv2.connectedComponentsWithStats(np.uint8(q[..., 3] > 40), connectivity=8)
        for i in range(1, nc):
            if st[i, 4] < 60: q[lb == i] = 0
        # o cajado inteiro cabe na célula: escorrega na mão se a ponta passar da borda
        frente = COMP * PEGA; lim = min([((253 if u[i] > 0 else 3) - h[i]) / u[i] for i in (0, 1) if abs(u[i]) > .05] + [999]); frente = min(frente, lim); tras = COMP - frente
        lim2 = min([((253 if -u[i] > 0 else 3) - h[i]) / -u[i] for i in (0, 1) if abs(u[i]) > .05] + [999]); esc = COMP / GH; nn = np.float32([-u[1], u[0]]); pt = h + u * frente
        M = np.column_stack([nn * esc, -u * esc]); T = pt - M @ np.float32([GW / 2, 0]); K = 4; Mk = np.column_stack([M * K, (T + .5) * K]); c = cv2.warpAffine(G4, np.float32(Mk), (256 * K, 256 * K), flags=cv2.INTER_AREA if 0 else cv2.INTER_LINEAR); c = cv2.resize(c, (256, 256), interpolation=cv2.INTER_AREA)
        al = np.clip(c[..., 3] / 255 * 1.15, 0, 1); cor = c[..., :3] / np.maximum(c[..., 3:] / 255, .05)
        a2 = q[..., 3] > 120; _, prata, pele, couro, _, v = A.cores(q); mao = (np.hypot(gx - h[0], gy - h[1]) < 11) & (pele | couro | (a2 & (v < 60)))
        esconde = mao | (a2 if d in (0, 1, 7) else (a2 & (s < -9) if d in (2, 6) else np.zeros_like(a2)))           # de costas o cajado fica na frente do corpo dele, longe de nós
        al = al * ~esconde; f = q.astype(np.float32); fa = f[..., 3] / 255; na = al + fa * (1 - al); f[..., :3] = (cor * al[..., None] + f[..., :3] * (fa * (1 - al))[..., None]) / np.maximum(na, .01)[..., None]; f[..., 3] = na * 255
        im[Y:Y + 256, X:X + 256] = np.clip(f, 0, 255); g = pt - u * 6; pontas.append([int(round(g[0])), int(round(g[1]))])
    Image.fromarray(im).save(R + f"assets/jin/{n}.png", optimize=False); return pontas
if __name__ == "__main__":
    P = {"castIdle": faz("cast_idle", I), "castWalk": faz("cast_walk", WA)}
    print("FIRE_TIPS", json.dumps({k: [p[d * 4 + 2] for d in range(8)] for k, p in P.items()})); print("FIRE_TIPS1", json.dumps({k: [p[d * 4 + 1] for d in range(8)] for k, p in P.items()}))
