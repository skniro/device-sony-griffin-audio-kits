# 02 - DE72 360RA Spatializer (experimental)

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
