"""Regrava só a transparência (ALPH) dos quadros WebP de um .bin com a melhor compressão sem perda: a cor fica byte a byte igual e a transparência, ponto a ponto igual.
Os lugares dos quadros mudam: devolve a lista [(início antigo, tamanho antigo, início novo, tamanho novo)]."""
import io, struct, numpy as np
from PIL import Image
def partes(b):
    q = 12; L = []
    while q < len(b): z = struct.unpack('<I', b[q + 4:q + 8])[0]; L.append((b[q:q + 4], b[q + 8:q + 8 + z])); q += 8 + z + (z & 1)
    return L
def filtros(a):                                      # filtros do formato: 0 nenhum, 1 horizontal, 2 vertical, 3 gradiente
    a = a.astype(np.int16); e = np.zeros_like(a); e[:, 1:] = a[:, :-1]; e[1:, 0] = a[:-1, 0]; c = np.zeros_like(a); c[1:] = a[:-1]; c[0, 1:] = a[0, :-1]; d = np.zeros_like(a); d[1:, 1:] = a[:-1, :-1]; g = np.clip(e + c - d, 0, 255); g[0] = e[0]; g[1:, 0] = a[:-1, 0]
    return [(k, ((a - p) & 255).astype(np.uint8)) for k, p in enumerate((0 * a, e, c, g))]
def vp8l(p, m=6):
    r = np.zeros(p.shape + (3,), np.uint8); r[..., 1] = p; s = io.BytesIO(); Image.fromarray(r).save(s, 'WEBP', lossless=True, quality=100, method=m); d = dict(partes(s.getvalue()))[b'VP8L']; return d[5:]
def monta(L):
    o = b''.join(t + struct.pack('<I', len(d)) + d + b'\0' * (len(d) & 1) for t, d in L); return b'RIFF' + struct.pack('<I', len(o) + 4) + b'WEBP' + o
def melhora(b):
    L = partes(b); al = dict(L).get(b'ALPH')
    if al is None: return b
    A = np.array(Image.open(io.BytesIO(b)).convert('RGBA')); m = al
    for k, p in filtros(A[..., 3]):
        d = bytes([1 | k << 2 | (al[0] & 0x30)]) + vp8l(p)
        if len(d) < len(m): m = d
    o = monta([(t, m if t == b'ALPH' else d) for t, d in L]); assert np.array_equal(np.array(Image.open(io.BytesIO(o)).convert('RGBA')), A); return o
def separa(b):
    p = 0; Q = []
    while p < len(b): z = struct.unpack('<I', b[p + 4:p + 8])[0] + 8; Q.append((p, z)); p += z
    return Q
if __name__ == '__main__':
    import sys, time; b = open(sys.argv[1], 'rb').read(); Q = separa(b)[::int(sys.argv[2])]; t = time.time(); a = n = 0
    for p, z in Q: o = melhora(b[p:p + z]); a += z; n += len(o)
    print(len(Q), a, n, round(1 - n / a, 4), round((time.time() - t) / len(Q), 2), 's por quadro')
