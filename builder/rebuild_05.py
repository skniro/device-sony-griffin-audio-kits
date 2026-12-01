#!/usr/bin/env python3
# Restore the 05 module vendor payload after the failed build.
from pathlib import Path
import shutil, sys
sys.path.insert(0, r"E:/j9110/work/audio_kits_20261120")
import build_kits as bk

d = Path(r"E:/j9110/work/audio_kits_20261120/modules/j9110_audio_05_windnoise")
src = bk.DE72 / "04_windnoise"
pairs = [
    ("lib64/soundfx/libdnnrwrapper.so", "lib64/soundfx/libdnnrwrapper.so"),
    ("lib/soundfx/libznrwrapper.so", "lib/soundfx/libznrwrapper.so"),
    ("lib64/soundfx/libznrwrapper.so", "lib64/soundfx/libznrwrapper.so"),
    ("etc/windnoise_reduction.data", "etc/windnoise_reduction.data"),
    ("etc/windnoise_reduction_back.data", "etc/windnoise_reduction_back.data"),
    ("etc/windnoise_reduction_stat.data", "etc/windnoise_reduction_stat.data"),
    ("etc/windnoise_reduction_stat_back.data", "etc/windnoise_reduction_stat_back.data"),
]
for rel_src, rel_dst in pairs:
    s = src / rel_src
    dst = d / "system/vendor" / rel_dst
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(s, dst)
    print("copied", rel_dst, dst.stat().st_size)

xml = bk.make_xml("wind")
out = d / "system/vendor/etc/audio_effects.xml"
out.write_bytes(xml.encode("utf-8"))
print("wrote", out, out.stat().st_size)
