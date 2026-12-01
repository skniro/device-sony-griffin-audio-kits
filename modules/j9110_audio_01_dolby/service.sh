#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_01_dolby.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_01_dolby service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
if command -v resetprop >/dev/null 2>&1; then
  resetprop -n ro.vendor.dolby.dax.version DAX3_3.7.0.8_r1
  resetprop -n ro.vendor.sony.effect.dolby_atmos true
fi
if ! dumpsys media.audio_flinger 2>/dev/null | grep -q "DAP FULL"; then
  echo "DAP FULL not present; restarting com.dolby.daxservice"
  killall com.dolby.daxservice 2>/dev/null
fi
sleep 2
echo "--- processes"
ps -A | grep -Ei 'dolby|dms' || true
echo "--- DAP"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 'Library dap' || true

