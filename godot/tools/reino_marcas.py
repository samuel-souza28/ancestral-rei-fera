# Marcas dos comércios no mapa do Reino Nobre: medalhões feitos das próprias artes (tools/reino_mobilia/*.jpg) e a porta de cada prédio.
# Gera assets/mapa/icones/arte_loja_*.png e data/reino_marcas.json. Rodar depois de reino_mapa.py e reino_mobilia.py.
import cv2, json, re, sys, numpy as np
sys.path.insert(0, 'tools'); import reino_mobilia as M
ART = dict(emporio=('emporio', 'm', 0, None), padaria=('padaria', 'f', 0, (0, 1 / 4)), armas=('armas', 'm', 5, None), alquimia=('alquimia', 'f', 1, (1 / 6, 2 / 6)), joias=('joias', 'f', 3, (2 / 5, 3 / 5)), alfaiate=('alfaiate', 'm', 1, None), bar=('bar', 'f', 0, (0, 1 / 6)), guilda=('guilda', 'f', 0, (0, 1 / 4)), banco=('banco', 'm', 0, None), ferreiro=('armas', 'm', 7, None), oficina=('armas', 'm', 8, None), madeireira=('bar', 'm', 1, None))
AB = {}
for n, (fo, tp, i, corte) in ART.items():
    if fo not in AB: AB[fo] = M.abre(fo)
    q = M.M[fo]['moveis' if tp == 'm' else 'fileiras'][i]; p = AB[fo]
    if tp == 'm': c, _, _ = M.peca(p, q[1], q[2], q[3] * 4 + 72, 860, 1.)
    else: c, _, _ = M.peca(p, q[1], q[2], 636, 215, 1.); w = c.shape[1]; c = c[:, int(w * corte[0]):int(w * corte[1])]; y, x = np.where(c[..., 3] > 60); c = c[y.min():y.max() + 1, x.min():x.max() + 1]
    e = 88 / max(c.shape[:2]); e = min(e, 88 / np.hypot(*c.shape[:2]) * 1.18); c = cv2.resize(c, None, fx=e, fy=e, interpolation=cv2.INTER_AREA if e < 1 else cv2.INTER_CUBIC); o = np.zeros((128, 128, 4), np.float32); y, x = (128 - c.shape[0]) // 2, (128 - c.shape[1]) // 2; o[y:y + c.shape[0], x:x + c.shape[1]] = np.clip(c, 0, 255); cv2.imwrite(f'assets/mapa/icones/arte_loja_{n}.png', M.solta(o))
d = json.load(open('data/reino_cidade.json')); pec = d['pecas'] if 'pecas' in d else json.load(open('data/reino.json'))['pecas']
NOME = {'lojas_geral_frente': ('Empório', 'emporio'), 'lojas_padaria_frente': ('Padaria', 'padaria'), 'equip_armas_frente': ('Casa das Armas', 'armas'), 'lojas_alquimia_frente': ('Alquimista', 'alquimia'), 'equip_joias_frente': ('Joalheria', 'joias'), 'equip_alfaiate_frente': ('Alfaiataria', 'alfaiate'), 'guilda_bar_frente': ('Bar do Magno', 'bar'), 'guilda_guilda_frente': ('Guilda', 'guilda'), 'predios_banco_frente': ('Banco Real', 'banco'), 'oficinas_ferreiro_frente': ('Ferreiro', 'ferreiro'), 'oficinas_carroceiro_frente': ('Oficina do Umber', 'oficina'), 'oficinas_carpinteiro_frente': ('Madeireira', 'madeireira')}
R = [[NOME[p[0]][0], float(p[1]), float(p[2]) - 60, 'loja_' + NOME[p[0]][1]] for p in pec if p[0] in NOME]
json.dump(R, open('data/reino_marcas.json', 'w'), ensure_ascii=False); print(len(R)); [print(r) for r in R]
