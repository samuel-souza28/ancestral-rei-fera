#!/usr/bin/env python3
"""Planta da cidade com os prédios em desenho (reino_predios.py), sem mexer no jogo: roda uma cópia de reino_mapa.py numa pasta à parte.
uso: reino_desenho.py <saida.png>"""
import json, os, re, shutil, subprocess, sys, cv2
R = os.getcwd(); D = '/tmp/desenho'; shutil.rmtree(D, ignore_errors=True); os.makedirs(D + '/tools'); os.makedirs(D + '/assets')
for a in os.listdir('assets'):
    if a not in ('reino', 'hud'): os.symlink(R + '/assets/' + a, D + '/assets/' + a)
shutil.copytree('assets/reino', D + '/assets/reino'); os.makedirs(D + '/assets/hud/mapas'); shutil.copytree('data', D + '/data'); os.makedirs(D + '/tools/reino_nobre'); shutil.copytree('tools/reino_nobre/pecas', D + '/tools/reino_nobre/pecas')
shutil.copy('tools/reino_nobre/caminho.png', D + '/tools/reino_nobre/'); T = json.load(open('data/reino_pecas.json')); N = [f[:-5] for f in os.listdir('/tmp/predios') if f.endswith('.webp')]
for n in N: shutil.copy('/tmp/predios/%s.webp' % n, D + '/assets/reino/'); h, w = cv2.imread('/tmp/predios/%s.webp' % n, -1).shape[:2]; T[n] = [w, h]
json.dump(T, open(D + '/data/reino_pecas.json', 'w'))
s = open('tools/reino_mapa.py').read(); s = s.replace("{'castelo_rei_frente': 1 / 1.3, **", "{**")
for f in ('casas', 'ricos'): a = {'casas': 'CASA', 'ricos': 'RICA'}[f] + ' = ['; i = s.index(a); j = s.index(']', i); s = s[:i] + a + ', '.join("'%s'" % v for v in sorted(N) if v.startswith(f)) + s[j:]
s = s.replace("('oficinas_carpinteiro_frente', 4, 12700)", "('oficinas_carpinteiro_frente', 4, 12700), ('oficinas_carroceiro_frente', 4, 13900)")
i = s.index("for x, y in ((344, 556)"); s = s[:i] + s[s.index("\n", i) + 1:]                                # bandeiras presas nos prédios de agora
s = s.replace("('predios_banco_frente', 1, 8700), ('predios_templo_frente', 1, 7300)", "('predios_banco_frente', 1, 9700), ('predios_templo_frente', 1, 6300)")   # o castelo novo é mais alto
s = s.replace("if n == 'guilda_guilda_frente':", "if 0:").replace("if n == 'predios_quartel_frente':", "if 0:")
open(D + '/tools/reino_mapa.py', 'w').write(s); subprocess.run([sys.executable, 'tools/reino_mapa.py'], cwd=D, check=True); shutil.move('/tmp/planta.png', sys.argv[1])
