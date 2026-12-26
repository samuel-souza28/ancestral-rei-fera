#!/usr/bin/env python3
"""A colina do castelo do Reino Nobre, esculpida e pintada com o mesmo sistema dos paredões (gerar_paredoes.py + pintar_paredoes.py): três patamares
de grama com muros de rocha, escadas de laje e o caminho calçado até a porta do castelo. Medidas em px da cidade; canto em (X0, Y0).
Saída: data/mtn_reino.bin, data/reino_montanha.json, data/reino_blocos.json, assets/mountains/b_9????_*.webp.   [--rapido] só a planta em /tmp/colina.png"""
import gzip, json, os, sys, glob
import cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gerar_paredoes as G, pintar_paredoes as T, reino_calca as PERS
RAIZ = G.RAIZ; OX = 90112; X0, Y0 = 4608, 2560; W, H = 3328, 2048; ALT = [100, 92, 86]; SEM = 7411; CX = (8000 - X0) // 2
class Colina(G.Macico): pass
def planta():
    M = Colina('reino', 0, 0, W, H, ALT, SEM); x, y = M.xx, M.yy
    def forma(b, esc, k): return G.lobulos(x, y, b) * esc + G.relevo_borda(M, k) * .9 > 0
    e = lambda cx, cy, rx, ry: (CX + cx / 2, (cy - Y0) / 2, rx / 2, ry / 2)
    p3 = forma([e(0, 4300, 1420, 500), e(-820, 4240, 720, 380), e(860, 4260, 740, 390)], 170, 3)
    p2 = forma([e(0, 4640, 1900, 760), e(-1150, 4540, 900, 580), e(1230, 4600, 880, 600), e(-350, 4950, 900, 420)], 190, 2)
    p1 = forma([e(0, 4980, 2350, 1010), e(-1500, 4780, 1050, 760), e(1560, 4820, 1030, 780), e(500, 5400, 1150, 480), e(-900, 5280, 1000, 520)], 200, 1)
    p2 |= G.sobe(p3[::-1], ALT[2] + 40)[::-1]; p1 |= G.sobe(p2[::-1], ALT[1] + 40)[::-1]
    for p in (p1, p2, p3):
        q = cv2.morphologyEx(p.astype(np.uint8), cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (15, 15))); cs, _ = cv2.findContours(q, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        q[:] = 0; cv2.drawContours(q, [max(cs, key=cv2.contourArea)], -1, 1, -1); p[:] = q > 0
    M.fecha([p1, p2, p3])
    f = lambda a, b: [(CX + a / 2, CX + b / 2)]
    M.poe_escadas(1, 1, 300, f(-420, 260), 26); M.poe_escadas(1, 1, 300, f(-1900, -1100)); M.poe_escadas(1, 1, 300, f(1000, 1900))
    M.poe_escadas(2, 1, 300, f(-420, 260), 26); M.poe_escadas(2, 1, 300, f(-1700, -900)); M.poe_escadas(2, 1, 300, f(900, 1700))
    M.poe_escadas(3, 1, 300, f(-420, 260), 26)
    return M
def caminhos(M):
    """linhas do calçamento em cada patamar: do pé de uma escada ao topo da de baixo, em px da cidade"""
    E = {}; L = []
    for e in M.escadas: E.setdefault(e['k'], []).append(((e['xt'] * 2 + X0, e['yr'] * 2 + Y0), (e['xb'] * 2 + X0, (e['yr'] + e['H']) * 2 + Y0), e['m']))
    c = lambda q, k: min(q, key=lambda e: abs(e[0][0] - 8000))
    t3 = c(E[3], 3); L.append(([t3[0], (t3[0][0], t3[0][1] - 46), (8000, 4700)], 84)); L.append(([(8000, 4716), (8000, 4500), (8000, 4300), (8000, 4100)], 92))   # passa pelo portão da muralha do castelo
    for k in (2, 1):
        for de in E[k + 1]:
            al = min(E[k], key=lambda e: abs(e[0][0] - de[1][0])); p, q = de[1], al[0]; L.append(([p, (p[0], p[1] + 46), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 + 20), (q[0], q[1] - 46), q], 74 if de[2] > 22 else 44))
    for al in E[2]: 
        p = c(E[3], 3)[1]; L.append(([p, (p[0], p[1] + 60), ((p[0] + al[0][0]) / 2, p[1] + 120), (al[0][0], al[0][1] - 40), al[0]], 60))
    return L
def calca(M, blocos, lv):
    """o mesmo paralelepípedo da cidade, com beirada quebrada, só no topo dos patamares"""
    L = caminhos(M); d = np.full((H, W), -400, np.float32); m = np.ones((H, W), np.uint8)
    for p, hw in L:
        p = np.float32(p); t = np.linspace(0, 1, len(p)); u = np.linspace(0, 1, 60); q = np.stack([np.interp(u, t, p[:, i]) for i in (0, 1)], 1)
        for _ in range(60): q[1:-1] = (q[:-2] + q[2:]) / 2 * .5 + q[1:-1] * .5
        m[:] = 1; cv2.polylines(m, [np.int32((q - [X0, Y0]) / 2)], False, 0, 1); d = np.maximum(d, hw - cv2.distanceTransform(m, cv2.DIST_L2, 5) * 2)
    m[:] = 0; cv2.ellipse(m, (CX, (4210 - Y0) // 2), (430, 62), 0, 0, 360, 1, -1); d = np.maximum(d, (cv2.distanceTransform(m, cv2.DIST_L2, 5) - cv2.distanceTransform(1 - m, cv2.DIST_L2, 5)) * 2)
    cv2.imwrite(f'{RAIZ}/tools/reino_nobre/caminho.png', np.clip(d + 128, 0, 255).astype(np.uint8))
    rua = cv2.cvtColor(cv2.imread(f'{RAIZ}/assets/reino/rua.webp'), cv2.COLOR_BGR2RGB); ter = cv2.cvtColor(cv2.imread(f'{RAIZ}/assets/reino/terra.webp'), cv2.COLOR_BGR2RGB); ter = cv2.resize(ter, (512, 320), interpolation=cv2.INTER_AREA).astype(np.float32) * .86
    n1 = G.ruido(H, W, 46, SEM + 5); n2 = G.ruido(H, W, 12, SEM + 6, 2); topo = ((lv >= 1) & (lv <= 9)).astype(np.uint8); dt = cv2.distanceTransform(topo, cv2.DIST_L2, 5) * 2; esc = (lv >= 20); perto = cv2.dilate(esc.astype(np.uint8), np.ones((25, 25), np.uint8)) > 0
    for (bx, by), b in blocos.items():
        lx, ly = (bx - OX - X0) // 2, (by - Y0) // 2; s = (slice(ly, ly + 256), slice(lx, lx + 256)); D = d[s]
        if D.max() < -60: continue
        up = lambda a: cv2.resize(a.astype(np.float32), (512, 512), interpolation=cv2.INTER_LINEAR)
        yy, xx = np.mgrid[by:by + 512, bx - OX:bx - OX + 512]; pe = PERS.calca(rua, xx.astype(np.float32), yy.astype(np.float32)); te = ter[yy % 320, xx % 512]; D = up(D); n = up(n1[s]) * 13 + up(n2[s]) * 5; tp = up(topo[s]) * T.liso(4, 12, np.where(up(perto[s]) > .5, 99, up(dt[s])))
        lu = (pe.mean(2) - 128) / 255; kr = T.liso(-3, 4, D + n + lu * 40) * tp; kt = T.liso(-8, 12, D + 22 + n * 1.8) * tp
        c = b[..., :3].astype(np.float32); c = c * (1 - kt[..., None]) + te * kt[..., None]; c = c * (1 - kr[..., None]) + pe * (1 - .3 * T.liso(16, 0, D + n))[..., None] * kr[..., None] if False else c * (1 - kr[..., None]) + pe * kr[..., None]
        b[..., :3] = c.clip(0, 255).astype(np.uint8)
def main():
    M = planta()
    for e in M.escadas: print('escada', e['k'], 'topo', e['xt'] * 2 + X0, e['yr'] * 2 + Y0, 'pé', e['xb'] * 2 + X0, (e['yr'] + e['H']) * 2 + Y0)
    lv = M.niveis(); C = np.array([[60, 40, 30], [60, 140, 60], [90, 170, 100], [150, 210, 150]], np.uint8); im = np.where((lv > 10)[..., None], np.array([90, 90, 100], np.uint8), C[np.minimum(lv, 3)])
    for e in M.escadas: im[M.mascara_escada(e)] = (0, 160, 255)
    q = cv2.imread(f'{RAIZ}/' + next(p for p in ('assets/reino/castelo_rei_frente.webp', 'tools/reino_nobre/pecas/castelo_rei_frente.webp') if os.path.exists(f'{RAIZ}/{p}')), -1); k = 1.7 * 1240 / 2 / q.shape[1]; q = cv2.resize(q, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); h, w = q.shape[:2]; x, y = CX - w // 2, (4130 - Y0) // 2 - h; a = max(0, -y); A = q[a:, :, 3:] / 255.; t = im[y + a:y + h, x:x + w]; t[:] = t * (1 - A) + q[a:, :, :3] * A
    cv2.imwrite('/tmp/colina.png', cv2.resize(im, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA))
    if '--rapido' in sys.argv: return
    G.pintar_paredoes = T; G_ = '/tmp/colina_base.pkl'; import pickle                # --chao: só refaz o calçamento por cima da pintura guardada
    if '--chao' in sys.argv and os.path.exists(G_): lv, blocos, M.escadas = pickle.load(open(G_, 'rb'))
    else: lv = M.final(); blocos = {(x + OX + X0, y + Y0): b.copy() for (x, y), b in M.pecas.items()}; pickle.dump((lv, blocos, M.escadas), open(G_, 'wb'))
    calca(M, blocos, lv); m = G.meta('reino', 0, 0, lv, M.escadas); m['x'] = OX + X0; m['y'] = Y0
    open(f'{RAIZ}/data/mtn_reino.bin', 'wb').write(gzip.compress(lv.tobytes(), 9, mtime=0)); json.dump([m], open(f'{RAIZ}/data/reino_montanha.json', 'w'), separators=(',', ':'))
    pasta = f'{RAIZ}/assets/mountains'; [os.remove(f) for f in glob.glob(pasta + '/b_9[4-9]???_*') + glob.glob(pasta + '/b_10????_*')]
    base = open(f'{RAIZ}/assets/arvores/carvalho_copa.png.import').read(); base = base[base.index('[params]'):].replace('compress/mode=0', 'compress/mode=1').replace('lossy_quality=0.7', 'lossy_quality=0.88'); n = []
    for (x, y), b in sorted(blocos.items()):
        if b[..., 3].max() > 3:
            f = f'assets/mountains/b_{x}_{y}.png'; cv2.imwrite(f'{RAIZ}/{f}', cv2.cvtColor(b, cv2.COLOR_RGBA2BGRA)); n.append([x, y]); open(f'{RAIZ}/{f}.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://{f}"\n\n{base}')
    json.dump(n, open(f'{RAIZ}/data/reino_blocos.json', 'w'), separators=(',', ':')); print(len(n), 'blocos')
if __name__ == '__main__': main()
