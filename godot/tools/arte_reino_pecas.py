#!/usr/bin/env python3
"""Recorta as folhas do Reino Nobre (fundo magenta) em peças com 2 px por px de mundo.
uso: arte_reino_pecas.py [folha ...]   entrada tools/reino_nobre/*.jpg   saída assets/reino/*.webp + data/reino_pecas.json"""
import sys, os, json, cv2, numpy as np
sys.path.insert(0, '/home/claude/sr')
from sr import sessao, x4
D = 'tools/reino_nobre/'; O = 'assets/reino/'; J = 'data/reino_pecas.json'
# px de mundo por px da folha (medida em 1344 de largura): a porta fica com ~150 px, 1,3 x o Jin
ESC = {'casas': 1.92, 'ricos': 1.75, 'mansoes': 1.97, 'lojas': 1.3, 'equip': 1.3, 'oficinas': 1.3, 'guilda': 1.5, 'predios': 1.45, 'muralha': 1.9, 'praca': .95, 'rua': .6, 'norte': 1.075, 'castelo': 1.7, 'bandeira': .62}
NOM = {'casas': ['palha', 'telha', 'madeira', 'dupla'], 'ricos': ['azul', 'dourada', 'tijolo'], 'mansoes': ['dourada', 'azul'],
       'lojas': ['geral', 'alquimia', 'padaria'], 'equip': ['armas', 'alfaiate', 'joias'], 'oficinas': ['ferreiro', 'carpinteiro', 'carroceiro'], 'guilda': ['guilda', 'bar'], 'predios': ['quartel', 'banco', 'templo'],
       'muralha': ['portao', 'torre', 'reta', 'diagonal', 'escada'],
       'norte': ['meio', 'sul', 'escada', 'porta'], 'castelo': ['rei'], 'bandeira': ['parede', 'real', 'mastro', 'flamula', 'rua', 'varal'],
       'praca': ['fonte', 'estatua', 'poco', 'quadro', 'barraca_frutas', 'barraca_peixe', 'barraca_barro', 'poste', 'banco', 'carroca'],
       'rua': ['bueiro', 'degraus', 'ponte', 'murinho', 'cerca', 'grade', 'placa', 'barril', 'caixas', 'sacos', 'lenha', 'feno', 'vaso', 'varal']}
LINHA = {'praca': 4, 'rua': 7}                              # peças na fileira de cima
S = None
def recorte(I, nome=''):
    """alfa e cor sem o magenta; só mexe perto do fundo, então toldo roxo e cristal ficam inteiros"""
    F = I.astype(np.float32); b, g, r = cv2.split(F); m = cv2.min(r, b) - g; EL = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
    def grandes(k, t):
        n, lab, st, _ = cv2.connectedComponentsWithStats(k, connectivity=8); ok = np.zeros(n, np.uint8); ok[1:] = st[1:, 4] > t; return ok[lab]
    nuc = grandes((m > 190).astype(np.uint8), 25); fora = grandes((m > 190).astype(np.uint8), 40000)
    perto = cv2.dilate(cv2.resize(fora, None, fx=.25, fy=.25, interpolation=cv2.INTER_NEAREST), EL(41)); perto = cv2.resize(perto, (I.shape[1], I.shape[0]), interpolation=cv2.INTER_NEAREST)
    # bolsos: magenta escurecido entre grades, correntes e dentro da chaminé
    bolso = grandes(((m > 70) & (np.abs(r - b) < 50) & (g < 95) & (perto > 0)).astype(np.uint8), 5)
    banda = cv2.dilate(nuc | bolso, EL(17))
    rosa = ((m > 45) & (r > 170)).astype(np.uint8); n, lab = cv2.connectedComponents(rosa | nuc)   # brilho do lampião
    lig = np.zeros(n, bool); lig[np.unique(lab[nuc > 0])] = True; lig[0] = False; banda |= lig[lab].astype(np.uint8)
    a = np.where(banda > 0, 1 - np.clip((m - 14) / 200, 0, 1), 1).astype(np.float32)
    bb = cv2.dilate(bolso, EL(5)); a = np.where(bb > 0, np.minimum(a, 1 - np.clip((m - 14) / 105, 0, 1)), a)
    # cor: o tom vem dos vizinhos limpos, a luz vem do verde do próprio ponto (o fundo não tem verde)
    bom = (((banda == 0) | (m < 8)) & (a > .9)).astype(np.float32); C = F * bom[..., None]; k = bom.copy()
    for _ in range(14):
        kk = cv2.blur(k, (3, 3)); cc = cv2.blur(C, (3, 3)); nv = (k == 0) & (kk > 0)
        if not nv.any(): break
        C[nv] = cc[nv] / kk[nv][:, None]; k[nv] = 1
    gp = np.clip((g - (1 - a) * 2) / np.maximum(a, .15), 0, 255); luz = np.clip(gp / np.maximum(C[..., 1], 6), .15, 1.15)
    C = np.where(bom[..., None] > 0, F, C * luz[..., None])
    if not (nome.startswith('lojas') and not nome.endswith('costas')):   # último véu rosado na beirada (as poções e o toldo roxo ficam)
        z = cv2.dilate(nuc | bolso, EL(41)) > 0; v = cv2.min(C[..., 0], C[..., 2]) - C[..., 1]
        z &= (v > 5) & (np.abs(C[..., 0] - C[..., 2]) < 60)
        for c in (0, 2): C[..., c] = np.where(z, np.minimum(C[..., c], C[..., 1] + 4), C[..., c])
    return np.clip(C, 0, 255), np.clip((a - .12) / .8, 0, 1)
def separa(a, n, cima=0):
    """cada prédio é um dos n maiores blocos ligados; o que está solto (barril, placa) vai com o mais perto"""
    m = cv2.dilate((a > .4).astype(np.uint8), np.ones((3, 3), np.uint8)); q, lab, st, ce = cv2.connectedComponentsWithStats(m, connectivity=8)
    g = sorted(range(1, q), key=lambda i: -st[i, 4])[:n]; por = lambda L, k: sorted(L, key=lambda i: st[i, k] + st[i, k + 2] / 2)
    g = por(por(g, 1)[:cima], 0) + por(por(g, 1)[cima:], 0) if cima else por(g, 0); dono = np.full(q, 255, np.uint8)
    for i in range(1, q):
        if st[i, 4] < 60: continue
        x0, x1 = st[i, 0], st[i, 0] + st[i, 2]
        dono[i] = g.index(i) if i in g else min(range(n), key=lambda k: max(st[g[k], 0] - x1, x0 - st[g[k], 0] - st[g[k], 2], 0) + max(st[g[k], 1] - st[i, 1] - st[i, 3], st[i, 1] - st[g[k], 1] - st[g[k], 3], 0))
    D = dono[lab]; K = np.ones((7, 7), np.uint8); return [cv2.dilate((D == k).astype(np.uint8), K) for k in range(n)]
def folha(nome, info):
    global S
    fam, pos = nome.split('_', 1); I = cv2.imread(D + nome + '.jpg'); W = I.shape[1]
    if W > 2000: I = cv2.resize(I, (1344, 756), interpolation=cv2.INTER_AREA)   # mesmo traço em todas as posições
    S = S or sessao('/home/claude/sr/realesr-animevideov3.pth'); I = np.rint(x4(S, I, t=378)).astype(np.uint8)
    f = ESC[fam] * (1.3 if fam == 'castelo' else 2) * 1344 / I.shape[1]
    C, a = recorte(I, nome); print(nome, I.shape, 'escala %.2f' % f, flush=True)
    P = np.dstack([C * a[..., None], a * 255]).astype(np.float32)
    for M, nm in zip(separa(a, len(NOM[fam]), LINHA.get(fam, 0)), NOM[fam]):
        x, y, w, h = cv2.boundingRect(M); q = P[y:y + h, x:x + w] * M[y:y + h, x:x + w, None]
        q = cv2.copyMakeBorder(q, 2, 2, 2, 2, cv2.BORDER_CONSTANT)
        q = cv2.resize(q, None, fx=f, fy=f, interpolation=cv2.INTER_AREA if f < 1 else cv2.INTER_CUBIC)
        A = np.clip(q[..., 3:], 0, 255); q[..., :3] = np.where(A > 1, q[..., :3] * 255 / np.maximum(A, 1), 0); q[..., 3:] = A
        q = np.clip(np.rint(q), 0, 255).astype(np.uint8); k = '%s_%s' % (fam, nm) + ('' if pos == 'kit' else '_' + pos)
        if k in ('muralha_reta', 'muralha_escada'): q = q[:, 6:-6]                  # pontas cheias, para emendar sem fresta
        if fam in ('muralha', 'norte', 'castelo'):                  # pedra clara: o véu rosado do fundo sai de vez
            z = q.astype(np.int16); v = (z[..., 2] > z[..., 0]) & (z[..., 0] > z[..., 1] - 5); q[..., 0] = np.where(v, np.clip(z[..., 1] - 5, 0, 255), z[..., 0]); q[..., 2] = np.where(v, np.minimum(z[..., 2], z[..., 1] + 12), z[..., 2])
        cv2.imwrite(O + k + '.webp', q, [cv2.IMWRITE_WEBP_QUALITY, 92])
        info[k] = [q.shape[1], q.shape[0]]
        if k == 'muralha_diagonal':                            # pedaço do meio: sem a face da ponta, que fica escondida pelo pedaço de perto
            m = q.copy(); m[536:, :286] = 0; cv2.imwrite(O + k + '_meio.webp', m, [cv2.IMWRITE_WEBP_QUALITY, 92]); info[k + '_meio'] = info[k]
if __name__ == '__main__':
    os.makedirs(O, exist_ok=True); info = json.load(open(J)) if os.path.exists(J) else {}
    L = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(D) if f.endswith('.jpg') and not f.startswith('tex_') and f != 'folha_de_estilo.jpg')
    for n in L: folha(n, info)
    json.dump(info, open(J, 'w'), indent=0, sort_keys=True); print(len(info), 'peças')
