#!/usr/bin/env python3
# Build independent OEM-only Magisk/KernelSU test kits for J9110 A14 audio parts.
# NO third-party module files are read. NO device/ROM modification is performed.
from pathlib import Path
import shutil, zipfile, hashlib, csv, os, textwrap

ROOT = Path(r"E:/j9110/work/audio_kits_20261120")
DE72 = Path(r"E:/j9110/work/de72_audio_export")
A11  = Path(r"E:/j9110/work/a11_dolby_fallback_export")
BASE_XML = A11 / "etc/audio_effects.xml"
DIST = ROOT / "dist"
MODS = ROOT / "modules"
VERSION = "v0.1-20261120"

def wf(p: Path, text: str):
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(text.replace("\r\n", "\n").encode("utf-8"))

def cp(src: Path, dst: Path):
    dst.parent.mkdir(parents=True, exist_ok=True)
    if not src.exists():
        raise FileNotFoundError(src)
    shutil.copy2(src, dst)

def sha256(p: Path):
    h = hashlib.sha256()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()

# ---------------- audio_effects.xml generation ----------------
def add_libs(xml: str, items):
    block = "\n".join(f'        <library name="{n}" path="{p}"/>' for n, p in items)
    return xml.replace("    </libraries>", block + "\n    </libraries>", 1)

def add_effects(xml: str, items):
    block = "\n".join(f'        <effect name="{n}" library="{l}" uuid="{u}"/>' for n, l, u in items)
    return xml.replace("    </effects>", block + "\n    </effects>", 1)

def add_postprocess_music(xml: str, effect: str):
    old = ('        <stream type="music">\n'
           '            <apply effect="music_helper"/>\n'
           '        </stream>')
    new = ('        <stream type="music">\n'
           '            <apply effect="music_helper"/>\n'
           f'            <apply effect="{effect}"/>\n'
           '        </stream>')
    return xml.replace(old, new, 1) if old in xml else xml

def add_preprocess(xml: str, effect: str, streams=("mic", "camcorder")):
    for s in streams:
        old = (f'        <stream type="{s}">\n'
               '            <apply effect="ZNR"/>')
        new = (f'        <stream type="{s}">\n'
               f'            <apply effect="{effect}"/>\n'
               '            <apply effect="ZNR"/>')
        if old in xml:
            xml = xml.replace(old, new, 1)
    return xml

def make_xml(feature: str) -> str:
    xml = BASE_XML.read_text(encoding="utf-8")
    if feature == "dolby":
        xml = add_libs(xml, [("dvl", "libdlbvol.so"),
                             ("gamedap", "libswgamedap.so"),
                             ("vqe", "libswvqe.so")])
        xml = add_effects(xml, [
            ("dlb_music_listener", "dvl", "40f66c8b-5aa5-4345-8919-53ec431aaa98"),
            ("dlb_ring_listener", "dvl", "21d14087-558a-4f21-94a9-5002dce64bce"),
            ("dlb_alarm_listener", "dvl", "6aff229c-30c6-4cc8-9957-dbfe5c1bd7f6"),
            ("dlb_system_listener", "dvl", "874db4d8-051d-4b7b-bd95-a3bebc837e9e"),
            ("dlb_notification_listener", "dvl", "1f0091e3-6ad8-40fe-9b09-5948f9a26e7e"),
            ("dlb_voice_call_listener", "dvl", "58d13383-b41d-05df-d94e-bb23db293260"),
            ("gamedap", "gamedap", "3783c334-d3a0-4d13-874f-0032e5fb80e2"),
            ("vqe", "vqe", "64a0f614-7fa4-48b8-b081-d59dc954616f"),
        ])
        xml = add_postprocess_music(xml, "dlb_music_listener")
    elif feature == "360ra":
        xml = add_libs(xml, [("spatializer", "libtsrspatializer.so")])
        xml = add_effects(xml, [("spatializer", "spatializer", "93f04452-e4fe-41cc-91fa-e475b6d1d6a0")])
    elif feature == "upmix":
        xml = add_libs(xml, [("upmix", "libtsrupmix.so")])
        xml = add_effects(xml, [("upmix", "upmix", "eced456e-a166-fcf1-5c7b-44a2701daa1c")])
    elif feature == "wind":
        xml = add_libs(xml, [("dnnr", "libdnnrwrapper.so")])
        xml = add_effects(xml, [("DNNR", "dnnr", "fa3cce18-254f-4573-bcec-6bd279476034")])
        xml = add_preprocess(xml, "DNNR")
    return xml

# ---------------- module templates ----------------
def customize_sh(m):
    conflict = m.get("conflict", "")
    perms = m.get("perms", "")
    return f'''#!/system/bin/sh
SKIPUNZIP=0
ui_print "************************************************"
ui_print " {m["name"]}"
ui_print "************************************************"
ui_print " {m["desc"]}"
ui_print " "
[ "$API" -lt 30 ] && abort "! Android 11 (SDK 30) or newer required"
case "$ARCH" in
  arm64) ;;
  *) abort "! This kit is for arm64 only (ARCH=$ARCH)" ;;
esac
{conflict}
set_perm_recursive "$MODPATH" 0 0 0755 0644
for f in customize.sh post-fs-data.sh service.sh uninstall.sh; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0755
done
{perms}
ui_print "- Installed (systemless). Reboot to apply."
ui_print "- ROM packages are NOT modified."
ui_print "- Log: /data/adb/{m["id"]}.log"
'''

def generic_post_fs(m, body):
    return f'''#!/system/bin/sh
MODDIR=${{0%/*}}
LOG=/data/adb/{m["id"]}.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) {m["id"]} post-fs-data ==="
{body}
'''

def generic_service(m, body):
    return f'''#!/system/bin/sh
MODDIR=${{0%/*}}
LOG=/data/adb/{m["id"]}.log
exec >>"$LOG" 2>&1
echo "=== $(date) {m["id"]} service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
{body}
'''

def generic_uninstall(m, body=""):
    return f'''#!/system/bin/sh
{body}
exit 0
'''

COMMON_CONFLICT_XML = '''
for mm in j9110_audio_01_dolby j9110_audio_02_360ra j9110_audio_03_upmix j9110_audio_05_windnoise; do
  [ "$mm" = "{mid}" ] && continue
  if [ -d "/data/adb/modules/$mm" ]; then
    ui_print "! WARNING: $mm is also installed."
    ui_print "! Both ship /vendor/etc/audio_effects.xml; install one at a time."
  fi
done
'''

# ---------------- module definitions ----------------
def dolby_files():
    out = []
    src_root = DE72 / "01_dolby"
    for sub in ("lib", "lib64"):
        for p in (src_root / sub).rglob("*"):
            if not p.is_file():
                continue
            if p.name.startswith("libcodec2_"):
                continue  # C2 decoders are out of scope for the DAP kit
            out.append((p, "system/vendor/" + p.relative_to(src_root).as_posix()))
    out.append((src_root / "bin" / "vendor.dolby.hardware.dms@2.0-service",
                "system/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service"))
    out.append((src_root / "etc" / "dax-default.xml",
                "system/vendor/etc/dolby/dax-default.xml"))
    out.append((src_root / "etc" / "media_codecs_dolby_audio.xml",
                "system/vendor/etc/media_codecs_dolby_audio.xml"))
    out.append((src_root / "etc" / "vendor.dolby.hardware.dms.xml",
                "system/vendor/etc/vintf/manifest/vendor.dolby.hardware.dms.xml"))
    return out

def ra_files():
    out = []
    src_root = DE72 / "02_360ra"
    keep = {"libtsrspatializer.so", "libtsrspkenhance.so", "libXtcApi.so",
            "libiVptApi.so", "libiVptHkiDec.so", "libiVptLibC.so"}
    for sub in ("lib", "lib64"):
        for p in (src_root / sub).rglob("*"):
            if p.is_file() and p.name in keep:
                out.append((p, "system/vendor/" + p.relative_to(src_root).as_posix()))
    out.append((src_root / "etc" / "XTC_speaker_coef.hki",
                "system/vendor/etc/XTC_speaker_coef.hki"))
    return out

def upmix_files():
    out = []
    src_root = DE72 / "02_360ra"
    keep = {"libtsrupmix.so", "libupmix-lib.so"}
    for sub in ("lib", "lib64"):
        for p in (src_root / sub).rglob("*"):
            if p.is_file() and p.name in keep:
                out.append((p, "system/vendor/" + p.relative_to(src_root).as_posix()))
    return out

def wind_files():
    out = []
    for p in [
        DE72 / "04_windnoise/lib64/soundfx/libdnnrwrapper.so",
        DE72 / "04_windnoise/lib/soundfx/libznrwrapper.so",
        DE72 / "04_windnoise/lib64/soundfx/libznrwrapper.so",
        DE72 / "04_windnoise/etc/windnoise_reduction.data",
        DE72 / "04_windnoise/etc/windnoise_reduction_back.data",
        DE72 / "04_windnoise/etc/windnoise_reduction_stat.data",
        DE72 / "04_windnoise/etc/windnoise_reduction_stat_back.data",
    ]:
        rel = p.relative_to(DE72 / "04_windnoise").as_posix()
        out.append((p, "system/vendor/" + rel))
    return out

def a11_files():
    return [
        (A11 / "system_ext/app/DaxUI/DaxUI.apk", "system/priv-app/DaxUI/DaxUI.apk"),
        (A11 / "system_ext/app/daxService/daxService.apk", "system/priv-app/daxService/daxService.apk"),
        (A11 / "system/framework/dolby_dax.jar", "system/framework/dolby_dax.jar"),
    ]

MODULES = [
    dict(
        id="j9110_audio_01_dolby",
        name="J9110 Audio 01 - DE72 Dolby DMS2/DAP (experimental)",
        desc="Systemless vendor overlay: DE72 Dolby DMS 2.0 + DAP libs, mapped onto the A11 DMS 1.0 service path. Keeps A14 Dolby apps.",
        files=dolby_files(),
        xml="dolby",
        conflict='''if [ -d /data/adb/modules/j9110_audio_06_a11_dolby ]; then
  abort "! Conflict: j9110_audio_06_a11_dolby is installed. Remove it first."
fi
''' + COMMON_CONFLICT_XML.replace("{mid}", "j9110_audio_01_dolby"),
        perms='''set_perm "$MODPATH/system/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service" 0 0 0755
''',
        post_body='''mkdir -p /data/vendor/dolby
chmod 0770 /data/vendor/dolby
chown media:media /data/vendor/dolby 2>/dev/null
echo "DE72 DMS 2.0 binary mapped to the A11 1.0 service path."
echo "audio_effects.xml (Dolby) overlaid."
''',
        service_body='''if command -v resetprop >/dev/null 2>&1; then
  resetprop -n ro.vendor.dolby.dax.version DAX3_3.7.0.8_r1
  resetprop -n ro.vendor.sony.effect.dolby_atmos true
fi
if ! dumpsys media.audio_flinger 2>/dev/null | grep -q "DAP FULL"; then
  echo "DAP FULL not present; restarting com.dolby.daxservice"
  killall com.dolby.daxservice 2>/dev/null
fi
sleep 2
echo "--- processes"
ps -A | grep -Ei 'dolby|dms' || true
echo "--- DAP"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 'Library dap' || true
''',
        readme='''# 01 - DE72 Dolby DMS2/DAP (experimental)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Overlays OEM DE72 vendor files:
  - DE72 `vendor.dolby.hardware.dms@2.0-service` is installed at the **A11 1.0 service path**
    (`/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service`), so init starts it with the existing
    `hal_dms_default_exec` SELinux context.
  - DE72 `libswdap/libswgamedap/libswvqe/libdlbvol`, DMS 2.0 libs, `dax-default.xml`,
    `media_codecs_dolby_audio.xml`.
  - `/vendor/etc/audio_effects.xml` gets Dolby DAP/GAME/VQE/Volume entries.
- Keeps the A14 `DolbySound`/`daxService` apps (they already expect DMS 2.0).
- The DE72 2.0 **rc is intentionally not included**: the existing A11 1.0 rc starts
  the mapped binary. The 2.0 VINTF fragment is included.
- **Conflicts with 06 (A11 fallback). Install only one Dolby kit.**
- **J9110 real-device result (2026-11-21)**: the DMS 2.0 service **does register**
  (VINTF fragment + 1.0 path mapping), `dap`/`gamedap` load, and A14 daxService
  connects (`DAP library version: MOBILE v1.6.1`). However the 32-bit OEM `libswdap`
  SIGABRTs in `dolby::EffectContext::serviceDeathHandle()` on the A11 32-bit audio HAL,
  and the A14 SoundEnhancement Dolby switch stays off. Experimental; not a final solution.
- Main risks: `hal_dms_default` SELinux may deny new 2.0 operations;
  VINTF still declares 1.0; C2 Dolby decoders are not included.
- Verify: `dumpsys media.audio_flinger | grep -A6 "Library dap"`; logcat for `hal_dms_default` denials.
- Log: `/data/adb/j9110_audio_01_dolby.log`.
''',
    ),
    dict(
        id="j9110_audio_02_360ra",
        name="J9110 Audio 02 - DE72 360RA Spatializer (experimental)",
        desc="Systemless vendor overlay: 360RA spatializer/XTC/iVpt libs + spatializer effect. Existing A14 360RA apps are unchanged.",
        files=ra_files(),
        xml="360ra",
        conflict=COMMON_CONFLICT_XML.replace("{mid}", "j9110_audio_02_360ra"),
        perms='',
        post_body='''mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null
echo "360RA spatializer libs and XTC coefficient overlaid."
''',
        service_body='''if command -v resetprop >/dev/null 2>&1; then
  resetprop -n vendor.360ra.effect 1
fi
echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'tsr|spatial' || true
''',
        readme='''# 02 - DE72 360RA Spatializer (experimental)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Adds OEM DE72 vendor libs: `libtsrspatializer`, `libtsrspkenhance`, `libXtcApi`,
  `libiVptApi/libiVptLibC/libiVptHkiDec`, `XTC_speaker_coef.hki`.
- Adds `spatializer` to `/vendor/etc/audio_effects.xml`.
- Existing A14 360RA apps (`jp.co.sony.threesixtyra.*`) are unchanged.
- **Expected not to fully work**: the A11 audio policy has no `spatial output`
  (`AUDIO_OUTPUT_FLAG_SPATIALIZER`) port, and the A11 HAL may not support 13.1.8.
  This kit is for testing the effect/library loading only.
- audio_effects.xml conflicts with 01/03/05; install one at a time.
- Log: `/data/adb/j9110_audio_02_360ra.log`.
''',
    ),
    dict(
        id="j9110_audio_03_upmix",
        name="J9110 Audio 03 - DE72 360 Upmix (experimental)",
        desc="Systemless vendor overlay: 360 Upmix effect (libtsrupmix + libupmix-lib) and upmix effect entry.",
        files=upmix_files(),
        xml="upmix",
        conflict=COMMON_CONFLICT_XML.replace("{mid}", "j9110_audio_03_upmix"),
        perms='',
        post_body='''mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null
echo "360 Upmix libs overlaid."
''',
        service_body='''if command -v resetprop >/dev/null 2>&1; then
  resetprop -n vendor.360ra.effect 1
fi
echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'upmix|tsr' || true
''',
        readme='''# 03 - DE72 360 Upmix (experimental)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Adds OEM DE72 `libtsrupmix.so` + `libupmix-lib.so` (32/64) and the `upmix`
  entry to `/vendor/etc/audio_effects.xml`.
- Existing A14 360RA apps are unchanged and may control the effect.
- **Risk**: the effect outputs `AUDIO_CHANNEL_OUT_13POINT_360RA` (13.1.8); the A11 HAL
  may not support it. It may load but produce no sound / fall back.
- audio_effects.xml conflicts with 01/02/05; install one at a time.
- Log: `/data/adb/j9110_audio_03_upmix.log`.
''',
    ),
    dict(
        id="j9110_audio_05_windnoise",
        name="J9110 Audio 05 - DE72 Intelligent Wind Noise (DNNR)",
        desc="Systemless vendor overlay: DE72 DNNR wind-noise effect + data, plus 64-bit ZNR. Most likely to work.",
        files=wind_files(),
        xml="wind",
        conflict=COMMON_CONFLICT_XML.replace("{mid}", "j9110_audio_05_windnoise"),
        perms='',
        post_body='''echo "DNNR libs/data overlaid; audio_effects.xml (DNNR) overlaid."
''',
        service_body='''echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'dnnr|znr' || true
''',
        readme='''# 05 - DE72 Intelligent Wind Noise (DNNR)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Adds OEM DE72 `libdnnrwrapper.so` (64-bit only), the four
  `windnoise_reduction*.data` files, and 64-bit `libznrwrapper.so`.
- Adds `DNNR` to `/vendor/etc/audio_effects.xml` and applies it to
  `mic` / `camcorder` preprocess.
- **J9110 real-device result (2026-11-21): BLOCKED**. J9110's
  `/vendor/bin/hw/android.hardware.audio.service` is 32-bit and its
  `EffectsFactoryConfigLoader` searches `/vendor/lib/soundfx`. DE72 only ships
  `lib64/soundfx/libdnnrwrapper.so`, so the loader reports
  `Could not find library in effect directories: libdnnrwrapper.so`.
  No 32-bit OEM DNNR exists; this kit cannot work on J9110 unless a 32-bit lib
  or a 64-bit audio HAL is available.
- Even if the library loads, the SoundEnhancement toggle is sent via
  `AudioManager.setParameters`; the A11 HAL may not recognize it, so the effect
  may be always-on or always-off.
- audio_effects.xml conflicts with 01/02/03; install one at a time.
- Log: `/data/adb/j9110_audio_05_windnoise.log`.
''',
    ),
    dict(
        id="j9110_audio_06_a11_dolby",
        name="J9110 Audio 06 - OEM A11 Dolby Fallback",
        desc="Systemless fallback: replace A14 Dolby apps with OEM A11 DaxUI+daxService; vendor DMS 1.0 untouched.",
        files=a11_files(),
        xml=None,
        conflict='''if [ -d /data/adb/modules/j9110_audio_01_dolby ]; then
  abort "! Conflict: j9110_audio_01_dolby is installed. Remove it first."
fi
''',
        perms='''for f in system/priv-app/DaxUI/DaxUI.apk system/priv-app/daxService/daxService.apk; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0644
done
[ -f "$MODPATH/system/framework/dolby_dax.jar" ] && set_perm "$MODPATH/system/framework/dolby_dax.jar" 0 0 0644
''',
        post_body='''# Wait for system_ext
i=0
while [ $i -lt 40 ] && [ ! -e /system_ext/priv-app/daxService/daxService.apk ]; do
  sleep 0.25; i=$((i+1))
done
hide_apk() {
  f="$1"
  [ -e "$f" ] || { echo "missing $f"; return; }
  if grep -q " $f " /proc/mounts; then echo "already hidden $f"; return; fi
  mount -o bind "$MODDIR/placeholder.apk" "$f" && echo "hidden $f" || echo "FAILED hide $f"
}
hide_apk /system_ext/priv-app/daxService/daxService.apk
hide_apk /system_ext/priv-app/DolbySound/DolbySound.apk
FLAG=/data/adb/j9110_audio_06_a11_dolby_cleanup
if [ ! -e "$FLAG" ]; then
  echo "first-run cleanup"
  rm -f /data/vendor/dolby/dap_sqlite3.db /data/vendor/dolby/dax_sqlite3.db
  rm -rf /data/data/com.dolby.daxservice /data/user/0/com.dolby.daxservice /data/user_de/0/com.dolby.daxservice
  touch "$FLAG"
fi
''',
        service_body='''pm disable-user --user 0 com.dolby.daxappui2 >/dev/null 2>&1 && echo "disabled A14 com.dolby.daxappui2"
appops set com.dolby.daxservice AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore >/dev/null 2>&1
appops set com.dolby.daxappui AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore >/dev/null 2>&1
echo "--- packages"
pm path com.dolby.daxservice || true
pm path com.dolby.daxappui || true
echo "--- processes"
ps -A | grep -Ei 'dolby|dms' || true
echo "--- DAP"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 'Library dap' || true
''',
        uninstall_body='''pm enable com.dolby.daxappui2 >/dev/null 2>&1
rm -f /data/adb/j9110_audio_06_a11_dolby_cleanup
''',
        readme='''# 06 - OEM A11 Dolby Fallback

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Replaces the A14 Dolby apps with OEM J9110 A11 `DaxUI` + `daxService`
  (both platform-signed; same Sony cert as A14).
- The A14 `/system_ext/priv-app/daxService` and `DolbySound` APKs are hidden with
  bind-mounted empty placeholders; the A11 apps are added under `/system/priv-app`.
- Vendor is **not modified**; it already contains the complete OEM A11 DMS 1.0 stack.
- Keeps A14 `SoundEnhancement` (its `DolbyEffectActivity` controls the DAP effect).
- Conflicts with 01 (DE72 Dolby). Install only one Dolby kit.
- First boot clears the old DAP database and daxService app data.
- **J9110 real-device result (2026-11-21)**: A11 `DaxUI` installed as a user app
  works with A14 system + A11 DMS 1.0: UI opens, power toggle works, DAP opens
  (`DAP library version: 2.7.0.3`). A11 `daxService` **cannot** be installed as a
  user-app update (`INSTALL_FAILED_INVALID_APK: ... persistent app ... not updateable`),
  so the full module must place it in `/system/priv-app` (Magisk/system).
- Risks: `DAP_PARAMS_UPDATE` broadcast contract differs; A11 `DaxUI` uses
  `DOLBY_UPDATE_BROADCAST` which A14 framework-res does not define; hidden API;
  UI will be the older DAX3_1.1.1.
- Verify: see `VERIFY_ON_DEVICE.sh`.
- Log: `/data/adb/j9110_audio_06_a11_dolby.log`.
''',
    ),
]

# ---------------- build ----------------
def build_module(m):
    mid = m["id"]
    d = MODS / mid
    if d.exists():
        shutil.rmtree(d)
    d.mkdir(parents=True)
    wf(d / "module.prop", f'''id={mid}
name={m["name"]}
version={VERSION}
versionCode=1
author=AI-assisted, OEM components only
description={m["desc"]}
''')
    wf(d / "customize.sh", customize_sh(m))
    wf(d / "post-fs-data.sh", generic_post_fs(m, m["post_body"]))
    wf(d / "service.sh", generic_service(m, m["service_body"]))
    wf(d / "uninstall.sh", generic_uninstall(m, m.get("uninstall_body", "")))
    wf(d / "README.md", m["readme"])
    if m["id"].endswith("06_a11_dolby"):
        (d / "placeholder.apk").write_bytes(b"")
    for src, rel in m["files"]:
        cp(src, d / rel)
    if m.get("xml"):
        wf(d / "system/vendor/etc/audio_effects.xml", make_xml(m["xml"]))
    # zip
    out = DIST / f'{mid}_{VERSION}.zip'
    out.parent.mkdir(parents=True, exist_ok=True)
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
    if not BASE_XML.exists():
        raise SystemExit("missing base audio_effects.xml: " + str(BASE_XML))
    MODS.mkdir(parents=True, exist_ok=True)
    DIST.mkdir(parents=True, exist_ok=True)
    outs = []
    for m in MODULES:
        outs.append(build_module(m))
    # DSEE analysis-only part
    dsee = ROOT / "04_dsee_ultimate"
    dsee.mkdir(parents=True, exist_ok=True)
    wf(dsee / "README.md", '''# 04 - DSEE Ultimate (analysis only, no module)

**Not built as an installable kit.**

- DE72 `libsonydseehxwrapper.so` uses `SonyDseeHx(int,int,int,int)`.
- J9110 A11 `audio.primary.msmnile.so` calls `SonyDseeHx(int,int,int)` and
  `getHeqCodecType()`; DE72 replaced it with `getDrxCodecType()`.
- Dropping in the DE72 wrapper breaks audio HAL loading. Replacing the HAL requires
  `audio.primary.kalama.so` (taro/SM8475), which cannot run on msmnile/SM8150.
- Keep the current A11 DSEE HX wrapper; DSEE Ultimate is not portable as a standalone kit.

See `E:/j9110/HANDOFF_AUDIO_20261120.md` and `de72_audio_export/README...` for details.
''')
    # top-level build manifest
    rows = []
    for z in outs:
        rows.append((z.name, z.stat().st_size, sha256(z)))
    with open(ROOT / "dist" / "SHA256SUMS", "w", newline="\n") as f:
        for name, size, h in rows:
            f.write(f"{h}  {name}\n")
    with open(ROOT / "dist" / "MANIFEST.csv", "w", newline="\n", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["zip", "size_bytes", "sha256"])
        for name, size, h in rows:
            w.writerow([name, size, h])
    print("built:")
    for name, size, h in rows:
        print(f"  {name}  {size}  {h}")

if __name__ == "__main__":
    main()
