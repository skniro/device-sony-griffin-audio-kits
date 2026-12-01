#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_05_windnoise.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_05_windnoise post-fs-data ==="
echo "DNNR libs/data overlaid; audio_effects.xml (DNNR) overlaid."

