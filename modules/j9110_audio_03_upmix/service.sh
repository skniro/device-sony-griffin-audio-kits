#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_03_upmix.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_03_upmix service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
if command -v resetprop >/dev/null 2>&1; then
  resetprop -n vendor.360ra.effect 1
  # same props as the known-working Xperia 5 V upmix module (read-only reference)
  resetprop -n ro.audio.ignore_effects false
  resetprop -n ro.360ra.music_stream true
fi
echo "--- prop vendor.360ra.effect=$(getprop vendor.360ra.effect)"
echo "--- /data/vendor/360ra (coef files deployed by ThreeSixtyRASystem?)"
ls -laZ /data/vendor/360ra 2>&1
echo "--- effects"
dumpsys media.audio_flinger 2>/dev/null | grep -iE -A3 'upmix|tsr|NOT loaded' || true
echo "--- logcat"
logcat -d 2>/dev/null | grep -iE 'TsrUpm|360ra|upm lib|root path|avc:.*360ra' | tail -n 80

