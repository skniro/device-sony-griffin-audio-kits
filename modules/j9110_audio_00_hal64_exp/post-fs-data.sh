#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_00_hal64_exp.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_00_hal64_exp post-fs-data ==="
SVC="$MODDIR/system/vendor/bin/hw/android.hardware.audio.service"
if [ -f "$SVC" ]; then
  chmod 0755 "$SVC"
  chown 0:2000 "$SVC" 2>/dev/null
  chcon u:object_r:hal_audio_default_exec:s0 "$SVC" 2>/dev/null
fi
ls -lZ "$SVC" 2>&1
