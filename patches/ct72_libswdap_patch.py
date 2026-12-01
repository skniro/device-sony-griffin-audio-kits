#!/usr/bin/env python3
# Patch CT72 32-bit libswdap serviceDeathHandle() to return instead of
# __android_log_assert("dms service died, restart current process!").
from pathlib import Path
import hashlib, shutil

src = Path(r"E:/j9110/work/ct72_dolby_payload/vendor/lib/soundfx/libswdap.so")
outdir = Path(r"E:/j9110/work/ct72_libswdap_patch")
outdir.mkdir(parents=True, exist_ok=True)
orig = outdir / "libswdap_orig.so"
patched = outdir / "libswdap_patched.so"

shutil.copy2(src, orig)
data = bytearray(src.read_bytes())
off = 0x11549C
assert data[off:off+4] == bytes.fromhex("05 f1 f0 ea"), data[off:off+4].hex()
print("before:", data[off:off+8].hex(" "))
# Thumb: pop {r7, pc} ; nop
data[off:off+4] = bytes.fromhex("80 bd 00 bf")
print("after :", data[off:off+8].hex(" "))
patched.write_bytes(data)

def sha(p): return hashlib.sha256(Path(p).read_bytes()).hexdigest()
print("orig  ", len(Path(orig).read_bytes()), sha(orig))
print("patched", len(patched.read_bytes()), sha(patched))
