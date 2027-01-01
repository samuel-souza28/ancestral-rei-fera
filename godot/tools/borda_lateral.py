#!/usr/bin/env python3
"""Refaz as curvas das bordas de um andar (Samuel, 31/12): a parede vai inteira até a quina e a fileira de cima faz a curva e sobe. Só repinta os blocos que mudaram.
uso: borda_lateral.py N [--conta]   depois: saia_borda.py N (espessura das lajes)   blocos sem espessura: /home/claude/gruta_base/aN"""
import sys, os, json, pickle, time, gc
import cv2, numpy as np
sys.path.insert(0, 'tools'); N = sys.argv[1]; CONTA = '--conta' in sys.argv; sys.argv = ['gerar_gruta.py', N]; BASE = '/home/claude/gruta_base/a%s/' % N
src = open('tools/gerar_gruta.py').read(); src = src[:src.index('import multiprocessing as mp')]; src = src.replace('[os.remove(f) for f in glob.glob(', '[None for f in glob.glob('); i = src.index('_ch = GR.chao('); src = src[:i] + '_ch = None' + src[src.index('\n', i):]
sv = {f: open(f, 'rb').read() for f in ('assets/cavernas/a%s_luz.webp' % N, 'data/gruta_frente_%s.json' % N, 'data/gruta_%s.bin' % N)}; import gruta_rocha as GR
GR.Ardosia.LATERAL = False; g = {'__name__': 'gruta', '__file__': 'tools/gerar_gruta.py'}
try: exec(compile(src, 'gerar_gruta.py', 'exec'), g)
finally: [open(f, 'wb').write(v) for f, v in sv.items()]
GR.Ardosia.LATERAL = True; P0 = g['PAR']; PAR = GR.Ardosia(g['F'], g['topo'], g['AL'], P0.luz, g['SEM'], g['umido'], g['LUX']); M = PAR.junta(P0); W, H, BL = g['W'], g['H'], 512
B = [b for b in json.load(open('data/gruta_%s.json' % N))['blocos'] if M[max(0, b[1] // 2 - 6):(b[1] + BL) // 2 + 6, max(0, b[0] // 2 - 6):(b[0] + BL) // 2 + 6].any()]; print('ANDAR', N, len(B), 'blocos para repintar', flush=True)
if CONTA: sys.exit()
json.dump(PAR.frente(W, H, BL), open('data/gruta_frente_%s.json' % N, 'w'), separators=(',', ':')); pickle.dump((PAR.PED, g['F'], PAR.LAT, PAR.H, PAR.sem), open('/tmp/par_%s.pkl' % N, 'wb')); g['PAR'] = PAR; del P0, M; gc.collect()
import multiprocessing as mp
cv2.setNumThreads(1); t = time.time(); INI = float(os.environ.get('RESTO', 0)); B = [b for b in B if not (INI and os.path.getmtime(BASE + 'b_%d_%d.webp' % tuple(b)) > INI)]
ALVO = BASE + 'b_%d_%d.webp'; _im = cv2.imwrite; g['cv2'] = type('C', (), {'__getattr__': lambda s, k: getattr(cv2, k), 'imwrite': staticmethod(lambda f, o, *q: _im(f.replace('assets/cavernas/a%s/' % N, BASE), o, *q))})()
def faz(b):
    try: g['um_bloco'](tuple(b))
    except FileNotFoundError: pass          # getsize do destino trocado
    return b
with mp.get_context('fork').Pool(int(os.environ.get('PROC', 2)), maxtasksperchild=6) as pool:
    for k, b in enumerate(pool.imap_unordered(faz, B)): (k % 10 == 9) and print(k + 1, 'de', len(B), round(time.time() - t), flush=True)
print('PINTADO', N, flush=True)
