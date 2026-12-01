# 05 - Intelligent Wind Noise (DNNR) — analysis update 2026-11-21

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- **2026-11-21 BE72 / AT52 recheck: the 32-bit DNNR library does exist**, so the
  earlier "32-bit vs 64-bit" block is solved:
  - XQ-BE72 (Xperia 5 III, A13) `vendor/lib/soundfx/libdnnrwrapper.so` is **32-bit**
    (`15e7f6f1...`, 134,512 B).
  - XQ-AT52 (Xperia 1 II, A10/A12) also ships 32-bit DNNR
    (`88b4a4da...` A10, `3971eec8...` A12).
- **But DNNR still cannot be used on J9110 A11.** The 32-bit wrapper has a
  dependency chain that J9110 does not satisfy:
  - `libdnnrwrapper.so` -> NEEDED `libaudiosnpewrapper.so`
  - `libaudiosnpewrapper.so` -> NEEDED `libaudiokeymgr.so`
  - `libaudiokeymgr.so` -> NEEDED `libdevice_security_vendor.so` and
    `devsec_get_secure_data`
  - J9110 A11 only has `secd@1.0`; its `libdevice_security_vendor.so` does **not**
    export `devsec_get_secure_data`. BE72/AT52 use `secd@1.1` for this call.
  - At load time `libaudiokeymgr.so` has an unresolved symbol, so
    `libaudiosnpewrapper.so` and `libdnnrwrapper.so` fail to load.
- The DNNR model itself is encrypted: `windnoise_reduction*.data` has random
  (non-DLC) magic, and no plain `.dlc` exists in BE72/AT52/DE72/CT72. The key is
  obtained via `devsec_get_secure_data` (`com.sonyericsson.sdo.appid.17`).
  Copying the AES/key-manager stack without the provisioning key does not work.
- Confirmed on device (read-only, at rest): the **32-bit**
  `android.hardware.audio.service` maps `/vendor/lib/libeffects.so` and all
  `/vendor/lib/soundfx/*` (including `libznrwrapper.so`); the 64-bit
  `audioserver` maps only `/system/lib64/libeffectsconfig.so`. DNNR is a
  mic/camcorder preprocess effect, so the 32-bit HAL service is the loader.
  A 32-bit DNNR is the correct target, and replacing
  `audio.primary.msmnile.so` does not change this.
- **Porting only `secd@1.1` is not enough.** 1.1 replaces the 1.0
  `get_credential` API with `get_secure_data`; it needs the 1.1 service +
  1.1 interface + a 1.1 client `libdevice_security_vendor.so` (J9110's client has
  no `devsec_get_secure_data`). BE72's 1.1 service also NEEDED `libifaa.so`,
  IFAA HAL, and the `soter64.mdt`/`tzifaa.mdt` TZ apps, which J9110 lacks.
  More importantly, J9110's secd 1.0 strings show appid 141/1 but **not**
  `com.sonyericsson.sdo.appid.17`; without that provisioned Secure Data Key,
  `get_secure_data` returns no key and the encrypted DNNR model cannot be
  decrypted. See §12 of `HANDOFF_05_WINDNOISE_DNNR_20261121.md`.
- Do **not** replace `libdevice_security_vendor.so` / `secd@1.0` with the
  BE72/AT52 `secd@1.1` stack as a casual test: it is a security HAL replacement,
  affects other services, and the appid-17 key may not be provisioned on J9110.
- The previous v0.1 kit (DE72 64-bit) remains unusable and should not be flashed.
  No v0.2 kit is built: it would fail at `libaudiokeymgr` load time.
- If the user later accepts a high-risk experiment, the only OEM path is:
  port the 32-bit `libdnnrwrapper.so` + `libaudiosnpewrapper.so` +
  `libaudiokeymgr.so` + `libdevice_security_vendor.so` + `secd@1.1` service
  from AT52/BE72, merge the DNNR entry into `/vendor/etc/audio_effects.xml`,
  and test on a fully backed-up device. Expect key provisioning failure.
- audio_effects.xml conflicts with 01/02/03; install one at a time.
- Log: `/data/adb/j9110_audio_05_windnoise.log`.

Analysis artifacts:
- `E:\j9110\work\be72_parts`（BE72 super 解包）
- `E:\j9110\work\at52_parts`、`work/at52_a11_parts`
- `HANDOFF_05_WINDNOISE_DNNR_20261121.md`（同项目根目录，含完整哈希/证据）
