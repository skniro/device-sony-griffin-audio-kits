# 03 - DE72 360 Upmix (experimental)

- Independent Magisk/KernelSU kit. Does not touch the ROM package.
- Adds OEM DE72 `libtsrupmix.so` + `libupmix-lib.so` (32/64) and the `upmix`
  entry to `/vendor/etc/audio_effects.xml`.
- Existing A14 360RA apps are unchanged and may control the effect.
- **Risk**: the effect outputs `AUDIO_CHANNEL_OUT_13POINT_360RA` (13.1.8); the A11 HAL
  may not support it. It may load but produce no sound / fall back.
- audio_effects.xml conflicts with 01/02/05; install one at a time.
- Log: `/data/adb/j9110_audio_03_upmix.log`.
