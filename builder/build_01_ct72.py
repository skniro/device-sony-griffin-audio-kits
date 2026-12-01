#!/usr/bin/env python3
# Replace module 01 payload with the OEM CT72 (A14 system / A12 vendor) Dolby stack.
from pathlib import Path
import shutil

ROOT = Path(r"E:/j9110/work/audio_kits_20261120")
MOD = ROOT / "modules/j9110_audio_01_dolby"
SRC = Path(r"E:/j9110/work/ct72_dolby_payload/vendor")

src_vendor = SRC
dst_vendor = MOD / "system/vendor"
if dst_vendor.exists():
    shutil.rmtree(dst_vendor, ignore_errors=True)
dst_vendor.mkdir(parents=True, exist_ok=True)

for p in src_vendor.rglob("*"):
    if not p.is_file():
        continue
    rel = p.relative_to(src_vendor).as_posix()
    if rel == "bin/hw/vendor.dolby.hardware.dms@2.0-service":
        rel = "bin/hw/vendor.dolby.hardware.dms@1.0-service"
    dst = dst_vendor / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(p, dst)
    print("copied", rel, dst.stat().st_size)

(MOD / "module.prop").write_bytes(f'''id=j9110_audio_01_dolby
name=J9110 Audio 01 - CT72 OEM Dolby DMS2/DAP
version=v0.2-ct72-20261121
versionCode=2
author=AI-assisted, OEM components only
description=Systemless vendor overlay: CT72 (A14 system / A12 vendor baseline) Dolby DMS 2.0 + DAP, mapped to the A11 1.0 service path. Keeps A14 Dolby apps; conflicts with 06.
'''.replace("\r\n", "\n").encode())

(MOD / "README.md").write_bytes('''# 01 - CT72 OEM Dolby DMS2/DAP (experimental, best OEM source so far)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Source: **XQ-CT72 64.2.A.2.265** OEM vendor (TW and CN Dolby files are byte-identical).
  CT72 is A14 system but its vendor baseline is **A12** (`pdx223:12/SKQ1.220714.001`),
  much closer to J9110 A11 vendor than DE72's A13 vendor.
- Overlays:
  - CT72 `vendor.dolby.hardware.dms@2.0-service` mapped to the **A11 1.0 service path**
    (`/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service`), so init starts it with
    the existing `hal_dms_default_exec` context.
  - CT72 32/64 `libswdap`, `libswgamedap`, `libswvqe`, `libdlbvol`, DMS 2.0 libs,
    `libdlbdsservice`, `libdapparamstorage`, `libdlbpreg`, `libdeccfg`,
    `dax-default.xml`, `media_codecs_dolby_audio.xml`.
  - `/vendor/etc/audio_effects.xml` gets Dolby DAP/GAME/VQE/DVL entries.
- Keeps A14 `DolbySound`/`daxService` (CT72 system_ext apps match this vendor).
- **J9110 real-device result (2026-11-21)**:
  - DMS 2.0 registers (`vendor.dolby.hardware.dms@2.0::IDms/default`).
  - `dap`, `gamedap`, `dvl`, `znrwrapper` libraries load.
  - A14 Dolby app (`com.dolby.daxappui2.MainActivity`) **stays open**,
    creates a global `DolbyAudioEffect`, power button/controls work,
    and DAP `setParam(gebs=...)` is observed.
  - Boot still has a 32-bit `libswdap` SIGABRT in
    `dolby::EffectContext::serviceDeathHandle()`; DMS/audio HAL restart and recover.
    This is the same A11-32-bit-HAL incompatibility as DE72, but CT72 is functional
    enough for UI/control testing. Not yet a clean production solution.
- Conflicts with 06 (A11 fallback). Install only one Dolby kit.
- Log: `/data/adb/j9110_audio_01_dolby.log`.
'''.replace("\r\n", "\n").encode())

print("module updated:", MOD)
