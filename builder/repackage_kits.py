#!/usr/bin/env python3
# Repackage existing module source trees without deleting them.
from pathlib import Path
import zipfile, hashlib, csv

ROOT = Path(r"E:/j9110/work/audio_kits_20261120")
MODS = ROOT / "modules"
DIST = ROOT / "dist"
VERSION = "v0.1-20261120"

def sha256(p):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()

def module_version(d):
    p = d / "module.prop"
    if p.exists():
        for line in p.read_text(encoding="utf-8", errors="ignore").splitlines():
            if line.startswith("version="):
                return line.split("=", 1)[1].strip()
    return VERSION

def zip_module(d):
    ver = module_version(d)
    out = DIST / f"{d.name}_{ver}.zip"
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for p in sorted(d.rglob("*")):
            if p.is_dir():
                continue
            arc = p.relative_to(d).as_posix()
            mode = 0o755 if p.suffix == ".sh" else 0o644
            if p.name in ("module.prop", "README.md", "placeholder.apk"):
                mode = 0o644
            zi = zipfile.ZipInfo(arc)
            zi.external_attr = (mode & 0xFFFF) << 16
            zi.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(zi, p.read_bytes())
    return out

def main():
    DIST.mkdir(parents=True, exist_ok=True)
    outs = []
    for d in sorted(MODS.iterdir()):
        if not d.is_dir():
            continue
        outs.append(zip_module(d))
    with open(DIST / "SHA256SUMS", "w", newline="\n") as f:
        for z in outs:
            f.write(f"{sha256(z)}  {z.name}\n")
    with open(DIST / "MANIFEST.csv", "w", newline="\n", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["zip", "size_bytes", "sha256"])
        for z in outs:
            w.writerow([z.name, z.stat().st_size, sha256(z)])
    for z in outs:
        print(z.name, z.stat().st_size, sha256(z))

if __name__ == "__main__":
    main()
