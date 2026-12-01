# 06 - OEM A11 Dolby Fallback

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
