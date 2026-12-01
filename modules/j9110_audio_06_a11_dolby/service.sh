#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_06_a11_dolby.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_06_a11_dolby service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
pm disable-user --user 0 com.dolby.daxappui2 >/dev/null 2>&1 && echo "disabled A14 com.dolby.daxappui2"
appops set com.dolby.daxservice AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore >/dev/null 2>&1
appops set com.dolby.daxappui AUTO_REVOKE_PERMISSIONS_IF_UNUSED ignore >/dev/null 2>&1
echo "--- packages"
pm path com.dolby.daxservice || true
pm path com.dolby.daxappui || true
echo "--- processes"
ps -A | grep -Ei 'dolby|dms' || true
echo "--- DAP"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 'Library dap' || true

