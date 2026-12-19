#!/usr/bin/env python3
"""Minimal APK Signature Scheme v2 signer (RSA PKCS#1 v1.5 + SHA-256, alg 0x0103).

Also acts as a stand-in for Android's `apksigner` when called as:
  apksigner sign [--verbose] --ks KS --ks-pass pass:PW --ks-key-alias ALIAS [--ks-key-pass pass:PW] APK
  apksigner verify [--verbose] APK
"""
import hashlib
import struct
import sys

from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import padding
from cryptography.hazmat.primitives.serialization import pkcs12

MAGIC = b"APK Sig Block 42"
V2_ID = 0x7109871A
ALG = 0x0103
CHUNK = 1024 * 1024


def lp(b):
    return struct.pack("<I", len(b)) + b


def find_eocd(data):
    i = data.rfind(b"PK\x05\x06", max(0, len(data) - 65557))
    if i < 0:
        raise SystemExit("EOCD not found")
    cd_size, cd_off = struct.unpack_from("<II", data, i + 12)
    return i, cd_off, cd_size


def strip_signing_block(data):
    eocd, cd_off, cd_size = find_eocd(data)
    if cd_off >= 24 and data[cd_off - 16:cd_off] == MAGIC:
        size = struct.unpack_from("<Q", data, cd_off - 24)[0]
        start = cd_off - size - 8
        data = data[:start] + data[cd_off:]
        eocd2 = eocd - (cd_off - start)
        data = bytearray(data)
        struct.pack_into("<I", data, eocd2 + 16, start)
        data = bytes(data)
    return data


def chunk_digest(sections):
    digests = []
    for s in sections:
        for o in range(0, len(s), CHUNK):
            c = s[o:o + CHUNK]
            digests.append(hashlib.sha256(b"\xa5" + struct.pack("<I", len(c)) + c).digest())
    return hashlib.sha256(b"\x5a" + struct.pack("<I", len(digests)) + b"".join(digests)).digest()


def apk_digest(data):
    eocd, cd_off, cd_size = find_eocd(data)
    s1 = data[:cd_off]
    s3 = data[cd_off:eocd]
    s4 = bytearray(data[eocd:])
    struct.pack_into("<I", s4, 16, cd_off)
    return chunk_digest([s1, s3, bytes(s4)])


def sign(apk, ks, pw, alias, keypw=None):
    key, cert, _ = pkcs12.load_key_and_certificates(open(ks, "rb").read(), pw.encode())
    data = strip_signing_block(open(apk, "rb").read())
    eocd, cd_off, cd_size = find_eocd(data)
    digest = apk_digest(data)
    cert_der = cert.public_bytes(serialization.Encoding.DER)
    pub = key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    digests = lp(lp(struct.pack("<I", ALG) + lp(digest)))
    certs = lp(lp(cert_der))
    signed_data = digests + certs + lp(b"")
    sig = key.sign(signed_data, padding.PKCS1v15(), hashes.SHA256())
    signer = lp(signed_data) + lp(lp(struct.pack("<I", ALG) + lp(sig))) + lp(pub)
    value = lp(lp(signer))
    pair = struct.pack("<Q", 4 + len(value)) + struct.pack("<I", V2_ID) + value
    size = len(pair) + 8 + 16
    block = struct.pack("<Q", size) + pair + struct.pack("<Q", size) + MAGIC
    out = bytearray(data[:cd_off] + block + data[cd_off:])
    struct.pack_into("<I", out, eocd + len(block) + 16, cd_off + len(block))
    open(apk, "wb").write(bytes(out))
    print("Signed", apk)


def verify(apk):
    data = open(apk, "rb").read()
    eocd, cd_off, cd_size = find_eocd(data)
    if data[cd_off - 16:cd_off] != MAGIC:
        raise SystemExit("DOES NOT VERIFY: no APK Signing Block")
    size = struct.unpack_from("<Q", data, cd_off - 24)[0]
    start = cd_off - size - 8
    assert struct.unpack_from("<Q", data, start)[0] == size
    p = start + 8
    v2 = None
    while p < cd_off - 24:
        ln, pid = struct.unpack_from("<QI", data, p)
        if pid == V2_ID:
            v2 = data[p + 12:p + 8 + ln]
        p += 8 + ln
    if v2 is None:
        raise SystemExit("DOES NOT VERIFY: no v2 block")
    unsigned = data[:start] + data[cd_off:]
    unsigned = bytearray(unsigned)
    struct.pack_into("<I", unsigned, eocd - (cd_off - start) + 16, start)
    want = apk_digest(bytes(unsigned))

    def rd(b, o):
        n = struct.unpack_from("<I", b, o)[0]
        return b[o + 4:o + 4 + n], o + 4 + n

    signers, _ = rd(v2, 0)
    signer, _ = rd(signers, 0)
    sd, o = rd(signer, 0)
    sigs, o = rd(signer, o)
    pubder, o = rd(signer, o)
    sig1, _ = rd(sigs, 0)
    alg = struct.unpack_from("<I", sig1, 0)[0]
    sigbytes, _ = rd(sig1, 4)
    pubkey = serialization.load_der_public_key(pubder)
    pubkey.verify(sigbytes, sd, padding.PKCS1v15(), hashes.SHA256())
    dg, o2 = rd(sd, 0)
    d1, _ = rd(dg, 0)
    got, _ = rd(d1, 4)
    if got != want or alg != ALG:
        raise SystemExit("DOES NOT VERIFY: digest mismatch")
    print("Verifies (v2 scheme)")


def main(argv):
    if not argv:
        raise SystemExit(__doc__)
    cmd, rest = argv[0], argv[1:]
    opts, pos, i = {}, [], 0
    while i < len(rest):
        a = rest[i]
        if a in ("--ks", "--ks-pass", "--ks-key-alias", "--key-pass", "--ks-key-pass", "--out", "--min-sdk-version", "--v1-signing-enabled", "--v2-signing-enabled", "--v3-signing-enabled"):
            opts[a] = rest[i + 1]
            i += 2
        elif a.startswith("--"):
            i += 1
        else:
            pos.append(a)
            i += 1
    if cmd == "sign":
        pw = opts["--ks-pass"]
        pw = pw[5:] if pw.startswith("pass:") else pw
        sign(pos[-1], opts["--ks"], pw, opts.get("--ks-key-alias"))
    elif cmd == "verify":
        verify(pos[-1])
    elif cmd == "--version" or cmd == "version":
        print("0.9 (apksign_v2.py)")
    else:
        raise SystemExit("unsupported: " + cmd)


if __name__ == "__main__":
    main(sys.argv[1:])
