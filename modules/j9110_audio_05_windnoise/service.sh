#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_05_windnoise.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_05_windnoise service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'dnnr|znr' || true

