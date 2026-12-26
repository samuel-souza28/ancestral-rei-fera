"""Comprime sem perda, dentro do APK, as texturas ETC2 que o Godot guarda soltas (o Jin parado: 60 MB -> 9 MB), realinha e assina de novo.
uso: python3 tools/apk_enxuga.py build/X.apk KEYSTORE ARQUIVO_DA_SENHA ALIAS"""
import os, struct, sys, zipfile, zlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import apksign_v2 as S
import ctex_aperta as T
apk, ks, senha, alias = sys.argv[1:5]; b = S.strip_signing_block(open(apk, "rb").read()); b = b if isinstance(b, (bytes, bytearray)) else b[0]
open(apk + ".tmp", "wb").write(b); z = zipfile.ZipFile(apk + ".tmp"); o = bytearray(); cd = bytearray(); n = 0; ganho = 0
for i in z.infolist():
    p = i.header_offset; nl, el = struct.unpack_from("<HH", b, p + 26); a = p + 30 + nl + el; d = b[a:a + i.compress_size]; m = i.compress_type; nome = i.filename.encode()
    if m == 0 and i.filename.endswith(".etc2.ctex"):
        c = zlib.compressobj(9, zlib.DEFLATED, -15); q = c.compress(d) + c.flush()
        if len(q) < len(d) * .8: ganho += len(d) - len(q); d = q; m = 8
    crc = i.CRC; tam = i.file_size
    if m == 0 and i.filename.endswith(".ctex"):
        q = T.pega(bytes(d))
        if len(q) < len(d): ganho += len(d) - len(q); d = q; crc = zlib.crc32(d); tam = len(d)
    al = 16384 if m == 0 and i.filename.endswith(".so") else 4; f = len(o); ex = b""
    if m == 0:
        s = (-(f + 30 + len(nome))) % al
        if s and s < 6: s += al * ((6 - s + al - 1) // al)
        ex = struct.pack("<HHH", 0xD935, s - 4, al) + b"\0" * (s - 6) if s else b""
    dt = i.date_time; tm = dt[3] << 11 | dt[4] << 5 | dt[5] // 2; da = max(0, dt[0] - 1980) << 9 | dt[1] << 5 | dt[2]; fl = i.flag_bits & 0x800
    o += struct.pack("<IHHHHHIIIHH", 0x04034B50, 20, fl, m, tm, da, crc, len(d), tam, len(nome), len(ex)) + nome + ex + d
    cd += struct.pack("<IHHHHHHIIIHHHHHII", 0x02014B50, 20, 20, fl, m, tm, da, crc, len(d), tam, len(nome), 0, 0, 0, 0, i.external_attr, f) + nome; n += 1
z.close(); os.remove(apk + ".tmp"); f = len(o); o += cd + struct.pack("<IHHHHIIH", 0x06054B50, 0, 0, n, n, len(cd), f, 0); open(apk, "wb").write(o)
S.sign(apk, ks, open(senha).read().strip(), alias); print("menos %.1f MB; agora %.1f MB" % (ganho / 1048576, os.path.getsize(apk) / 1048576))
