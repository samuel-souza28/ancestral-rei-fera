"""Recomprime, sem perder um pixel, as texturas sem perda (WebP VP8L) dentro dos .ctex do APK: esforço máximo, uns 12% menores. Guarda num cache por conteúdo.
uso: python3 tools/ctex_aperta.py build/X.apk (só enche o cache; quem troca dentro do APK é o apk_enxuga.py)"""
import hashlib, io, os, struct, sys, zipfile
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
CACHE = "/home/claude/cache_ctex/"
def chave(d): return CACHE + hashlib.sha1(d).hexdigest()
def aperta(d):
    if d[:4] != b"GST2" or struct.unpack_from("<I", d, 36)[0] != 2: return d
    o = bytearray(d[:52]); p = 52
    while p < len(d):
        n = struct.unpack_from("<I", d, p)[0]; w = d[p + 4:p + 4 + n]; p += 4 + n
        if len(w) != n: return d
        if w[:4] == b"RIFF" and w[12:16] == b"VP8L":
            a = Image.open(io.BytesIO(w)); a.load(); b = io.BytesIO(); a.save(b, "WEBP", lossless=True, quality=100, method=6, exact=True); v = b.getvalue()
            c = Image.open(io.BytesIO(v)); c.load()
            if len(v) < n and v[12:16] == b"VP8L" and c.mode == a.mode and c.tobytes() == a.tobytes() and (v[24] >> 4 & 1) == (w[24] >> 4 & 1): w = v
        o += struct.pack("<I", len(w)) + w
    return bytes(o)
def faz(d):
    k = chave(d)
    if not os.path.exists(k):
        v = aperta(d); open(k + ".t", "wb").write(v); os.replace(k + ".t", k)
    return len(d), os.path.getsize(k)
def pega(d):
    k = chave(d); return open(k, "rb").read() if os.path.exists(k) else d
if __name__ == "__main__":
    os.makedirs(CACHE, exist_ok=True); z = zipfile.ZipFile(sys.argv[1]); L = sorted((i for i in z.infolist() if i.filename.endswith(".ctex") and "etc2" not in i.filename), key=lambda i: -i.file_size); a = b = 0
    with ProcessPoolExecutor(2) as ex:
        for n, (x, y) in enumerate(ex.map(faz, (z.read(i) for i in L), chunksize=1)):
            a += x; b += y
            if n % 100 == 0: print(n, round(a / 1e6, 1), round(b / 1e6, 1), flush=True)
    print("pronto", len(L), round(a / 1e6, 1), "->", round(b / 1e6, 1), "MB", flush=True)
