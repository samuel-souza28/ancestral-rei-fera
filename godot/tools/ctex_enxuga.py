"""Recomprime sem perda as texturas importadas que o Godot já guarda em WebP sem perda (.godot/imported/*.ctex): mesmos pontos, arquivo menor. Rodar depois do --import e antes do --export.
Uso: ctex_enxuga.py [--so N]. Guarda em .godot/ctex_ok.json o que já foi feito, para não repetir."""
import struct, io, os, sys, glob, json, hashlib
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
def marca(f):                                        # o Godot confere o md5 do que importou: sem isto ele importaria tudo de novo
    m = f[:-5] + '.md5'
    if os.path.exists(m): L = open(m).read().split('\n'); L = [('dest_md5="%s"' % hashlib.md5(open(f, 'rb').read()).hexdigest()) if l.startswith('dest_md5') else l for l in L]; open(m, 'w').write('\n'.join(L))
def um(f):
    b = open(f, 'rb').read(); i = b.find(b'RIFF')
    if i < 0 or b[i + 8:i + 16] != b'WEBPVP8L' or b.count(b'WEBPVP8L') != 1: return f, 0, 0
    n = struct.unpack('<I', b[i + 4:i + 8])[0] + 8; t = struct.unpack('<I', b[i - 4:i])[0]
    if t not in (n, n + (n & 1)) or i + t != len(b): return f, 0, 0
    a = Image.open(io.BytesIO(b[i:i + n])); a.load(); s = io.BytesIO(); a.save(s, 'WEBP', lossless=True, quality=100, method=6, exact=True); r = s.getvalue(); r += b'\0' * (len(r) & 1)
    if len(r) >= t: return f, len(b), 0
    c = Image.open(io.BytesIO(r)); c.load(); assert c.mode == a.mode and np.array_equal(np.asarray(a), np.asarray(c)), f
    open(f + '.t', 'wb').write(b[:i - 4] + struct.pack('<I', len(r)) + r); os.replace(f + '.t', f); marca(f); return f, len(b), t - len(r)
if __name__ == '__main__':
    C = '.godot/ctex_ok.json'; ok = json.load(open(C)) if os.path.exists(C) else {}; F = sorted((f for f in glob.glob('.godot/imported/*.ctex') if ok.get(f) != [os.path.getsize(f), int(os.path.getmtime(f))]), key=os.path.getsize, reverse=True)
    if len(sys.argv) > 2: F = F[:int(sys.argv[2])]
    g = 0
    with ProcessPoolExecutor(2) as ex:
        for k, (f, n, d) in enumerate(ex.map(um, F)):
            ok[f] = [os.path.getsize(f), int(os.path.getmtime(f))]; g += d
            if d > 60000: print(os.path.basename(f)[:40], n // 1024, '-', d // 1024, flush=True)
            if k % 20 == 0: json.dump(ok, open(C, 'w'))
    json.dump(ok, open(C, 'w')); print('total ganho', round(g / 1048576, 2), 'MB em', len(F))
