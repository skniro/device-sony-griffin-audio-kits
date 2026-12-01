#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_02_360ra.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_02_360ra service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
if command -v resetprop >/dev/null 2>&1; then
  resetprop -n vendor.360ra.effect 1
fi
echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'tsr|spatial' || true

