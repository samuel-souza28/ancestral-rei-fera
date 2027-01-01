#!/usr/bin/env python3
"""Bordas das cavernas no padrão aprovado pelo Samuel (31/12): contorno em curva suave, fileira de lajes de largura igual, parede inteira até a quina (com a face lateral na sombra) e pé arredondado.
uso: gruta_bordas.py N [--prova x y w h]   repinta o andar inteiro em /home/claude/gruta_base/aN (sem a espessura das lajes, que é do saia_borda.py N) e atualiza a colisão e data/gruta_frente_N.json
O andar 4 passa pelo cantos_mirante.py, que usa estas mesmas funções."""
import sys, os, json, gzip, pickle, time, gc
import cv2, numpy as np
sys.path.insert(0, 'tools')
def carrega(N):
    """roda o gerador até antes da pintura, sem apagar nem regravar nada do andar"""
    import gruta_rocha as GR
    src = open('tools/gerar_gruta.py').read(); src = src[:src.index('import multiprocessing as mp')].replace('[os.remove(f) for f in glob.glob(', '[None for f in glob.glob('); i = src.index('_ch = GR.chao('); src = src[:i] + '_ch = None' + src[src.index('\n', i):]
    fs = ('assets/cavernas/a%s_luz.webp' % N, 'assets/cavernas/a%s_chao.webp' % N, 'data/gruta_frente_%s.json' % N, 'data/gruta_%s.bin' % N, 'data/gruta_%s.json' % N); sv = {f: open(f, 'rb').read() for f in fs if os.path.exists(f)}; av = sys.argv; sys.argv = ['gerar_gruta.py', N]; g = {'__name__': 'gruta', '__file__': 'tools/gerar_gruta.py'}
    try: GR.Ardosia.LATERAL = False; exec(compile(src, 'gerar_gruta.py', 'exec'), g)
    finally: [open(f, 'wb').write(v) for f, v in sv.items()]; sys.argv = av; GR.Ardosia.LATERAL = True
    return g, sv['data/gruta_%s.bin' % N]
def troca_chao(g, F, PAR):
    """o contorno novo entra no gerador: sombras, musgo e capim seguem a parede nova"""
    d = cv2.distanceTransform(F, cv2.DIST_L2, 5) * 2; kS = np.zeros_like(g['kS']); c = np.zeros(F.shape[1], np.float32); sob = F > 0
    for y in range(F.shape[0] - 1, -1, -1): c = np.where(F[y] > 0, c + 2, 0); kS[y] = c
    for _ in range(g['AL']): sob[:-1] |= sob[1:]
    g.update(F=F, PAR=PAR, M_=sob & ~(F > 0), topo=~sob, dis=d, kS=kS, TUFO=[q for q in g['TUFO'] if d[int(q[1] / 2), int(q[0] / 2)] > 10 and kS[int(q[1] / 2), int(q[0] / 2)] > 44])
def colisao(bin0, F0, F, W, H):
    """sólido novo = parede nova + o que os outros passos acrescentaram"""
    f = (W // 4 + 7) // 8; S = np.unpackbits(np.frombuffer(gzip.decompress(bin0), np.uint8).reshape(H // 4, f), axis=1, bitorder='little'); so = lambda F: cv2.dilate((F == 0).astype(np.uint8), np.ones((3, 19), np.uint8))[::2, ::2]; a, b = so(F0), so(F); n = a.shape[1]; S[:, :n] = (S[:, :n] & ~a) | b; return S
def grava(S, arq): open(arq, 'wb').write(gzip.compress(np.packbits(S, axis=1, bitorder='little').tobytes(), 9, mtime=0))
def enxuga(g):
    """solta da memória o que a pintura dos blocos não usa (cada processo carrega tudo junto)"""
    import types
    usa, fila = set(), ['um_bloco']
    def nomes(c):
        r = set(c.co_names)
        for k in c.co_consts:
            if isinstance(k, types.CodeType): r |= nomes(k)
        return r
    while fila:
        n = fila.pop()
        if n in usa: continue
        usa.add(n); v = g.get(n)
        if isinstance(v, types.FunctionType): fila += list(nomes(v.__code__))
        elif isinstance(v, type): fila += [m for q in vars(v).values() if isinstance(q, types.FunctionType) for m in nomes(q.__code__)]
    fora = 0
    for n, v in list(g.items()):
        if n not in usa and isinstance(v, np.ndarray) and v.nbytes > 4e6: fora += v.nbytes; del g[n]
        elif isinstance(v, np.ndarray) and v.dtype == np.float64 and v.nbytes > 4e6: g[n] = v.astype(np.float32); fora += v.nbytes // 2
    P = g['PAR']; fica = set()
    for k in type(P).__mro__[:-1]: fica |= {m for q in vars(k).values() if isinstance(q, types.FunctionType) and q.__name__ in ('janela', '_janela', '_aro', '_k', '_veste', 'em') for m in nomes(q.__code__)}
    for n, v in list(P.__dict__.items()):
        if isinstance(v, np.ndarray) and v.nbytes > 4e6 and n not in fica: fora += v.nbytes; delattr(P, n)
        elif isinstance(v, np.ndarray) and v.dtype == np.float64 and v.nbytes > 4e6: setattr(P, n, v.astype(np.float32))
    gc.collect()
    try: import ctypes; ctypes.CDLL('libc.so.6').malloc_trim(0)
    except OSError: pass
    print('soltou %.1f GB' % (fora / 1e9), flush=True)
def pinta(g, N, B, proc=2):
    """repinta os blocos B em gruta_base; devolve os que têm arte"""
    import multiprocessing as mp, glob, shutil
    BASE = '/home/claude/gruta_base/a%s/' % N; NOVO = '/home/claude/gruta_base/novo%s/' % N; os.makedirs(NOVO, exist_ok=True); im = cv2.imwrite
    class C:
        def __getattr__(s, k): return getattr(cv2, k)
        def imwrite(s, f, o, *q): return im(f.replace('assets/cavernas/a%s/' % N, NOVO), o, *q)
    class O:
        def __getattr__(s, k): return getattr(os, k)
    o = O(); o.path = type('P', (), {'__getattr__': lambda s, k: getattr(os.path, k), 'getsize': staticmethod(lambda f: os.path.getsize(f.replace('assets/cavernas/a%s/' % N, NOVO)))})(); g['cv2'] = C(); g['os'] = o; INI = float(os.environ.get('RESTO', 0)); global _faz
    def _faz(b):
        f = NOVO + 'b_%d_%d.webp' % tuple(b)
        if INI and os.path.exists(f) and os.path.getmtime(f) > INI: return b, True
        return b, bool(g['um_bloco'](tuple(b)))
    cv2.setNumThreads(1); enxuga(g); t = time.time(); tem = []
    falta = [tuple(b) for b in B]; feitos = set()
    while falta:          # se o sistema matar um processo por falta de memória, o pedaço dele volta para a fila
        with mp.get_context('fork').Pool(proc, maxtasksperchild=8) as po:
            it = po.imap_unordered(_faz, falta)
            while True:
                try: b, z = it.next(timeout=100)
                except StopIteration: break
                except mp.TimeoutError: print('processo perdido, recomeça com o que falta', flush=True); po.terminate(); break
                feitos.add(tuple(b)); z and tem.append(list(b))
                if len(feitos) % 10 == 0: print(len(feitos), 'de', len(B), round(time.time() - t), 's', flush=True)
        falta = [b for b in falta if b not in feitos]
    return tem
def publica(N, tem):
    """os blocos novos viram a base do andar; a lista do json acompanha"""
    import glob, shutil
    BASE = '/home/claude/gruta_base/a%s/' % N; NOVO = '/home/claude/gruta_base/novo%s/' % N; nomes = {'b_%d_%d.webp' % tuple(b) for b in tem}; os.makedirs(BASE, exist_ok=True); [os.remove(f) for f in glob.glob(BASE + 'b_*.webp')]; [shutil.move(NOVO + n, BASE + n) for n in nomes]; shutil.rmtree(NOVO); d = json.load(open('data/gruta_%s.json' % N)); d['blocos'] = sorted(tem, key=lambda b: (b[1], b[0])); json.dump(d, open('data/gruta_%s.json' % N, 'w')); pas = 'assets/cavernas/a%s/' % N
    for f in glob.glob(pas + 'b_*.webp'):
        if os.path.basename(f) not in nomes: os.remove(f); os.path.exists(f + '.import') and os.remove(f + '.import')
if __name__ == '__main__':
    N = sys.argv[1]; PV = [int(v) for v in sys.argv[sys.argv.index('--prova') + 1:][:4]] if '--prova' in sys.argv else None; import gruta_rocha as GR; CA = '/tmp/gb_%s.pkl' % N
    g, bin0 = carrega(N); W, H, BL, AL = g['W'], g['H'], 512, g['AL']; F0 = g['F']; ex, YB = g['ex'], g['YB']; F = GR.suaviza(F0, 9., [(ex - 330, ex + 330, 0, YB + 330)]); print('chão mudou %.2f%%' % (100 * (F != F0).mean()), flush=True); sob = F > 0
    for _ in range(AL): sob[:-1] |= sob[1:]
    PAR = GR.Ardosia(F, ~sob, AL, g['PAR'].luz, g['SEM'], g['umido'], g['LUX']); luz0 = g['PAR']; troca_chao(g, F, PAR); del luz0, sob; gc.collect()
    if PV:
        x, y, w, h = PV; C, A = PAR.janela(x, y, w, h); np.savez('/tmp/pv_cru.npz', C=C, A=A); C, A = PAR.saia(C, A, x, y); L = cv2.resize(g['LUX'].astype(np.float32), (W, H), interpolation=cv2.INTER_LINEAR)[y:y + h, x:x + w]; ch = cv2.imread('assets/cavernas/a%s_chao.webp' % N)[..., ::-1].astype(np.float32); ch = np.tile(ch, (H // 1536 + 1, W // 1536 + 1, 1))[y:y + h, x:x + w]; o = (C * A[..., None] + ch * (1 - A[..., None])) * L; cv2.imwrite('/tmp/pv.png', o.clip(0, 255).astype(np.uint8)[..., ::-1]); np.savez('/tmp/pv_lat.npz', L=np.packbits(PAR.LAT)); ys, xs = np.where(PAR.LAT[::8, ::8]); print('quinas em', sorted({(int(a) * 16 // 400 * 400, int(b) * 16 // 400 * 400) for a, b in zip(xs, ys)})[:80]); sys.exit()
    json.dump(PAR.frente(W, H, BL), open('data/gruta_frente_%s.json' % N, 'w'), separators=(',', ':')); pickle.dump((PAR.PED, F, PAR.LAT, PAR.H, PAR.sem), open('/home/claude/gruta_base/par_%s.pkl' % N, 'wb')); S = colisao(bin0, F0, F, W, H); tem = pinta(g, N, [(x, y) for y in range(0, H, BL) for x in range(0, W, BL)], int(os.environ.get('PROC', 2))); grava(S, 'data/gruta_%s.bin' % N); publica(N, tem); print('PINTADO', N, len(tem), flush=True)
