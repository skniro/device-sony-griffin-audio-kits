#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_01_dolby.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_01_dolby post-fs-data ==="
mkdir -p /data/vendor/dolby
chmod 0770 /data/vendor/dolby
chown media:media /data/vendor/dolby 2>/dev/null
echo "DE72 DMS 2.0 binary mapped to the A11 1.0 service path."
echo "audio_effects.xml (Dolby) overlaid."

