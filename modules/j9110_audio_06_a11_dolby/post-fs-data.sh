#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_06_a11_dolby.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_06_a11_dolby post-fs-data ==="
# Wait for system_ext
i=0
while [ $i -lt 40 ] && [ ! -e /system_ext/priv-app/daxService/daxService.apk ]; do
  sleep 0.25; i=$((i+1))
done
hide_apk() {
  f="$1"
  [ -e "$f" ] || { echo "missing $f"; return; }
  if grep -q " $f " /proc/mounts; then echo "already hidden $f"; return; fi
  mount -o bind "$MODDIR/placeholder.apk" "$f" && echo "hidden $f" || echo "FAILED hide $f"
}
hide_apk /system_ext/priv-app/daxService/daxService.apk
hide_apk /system_ext/priv-app/DolbySound/DolbySound.apk
FLAG=/data/adb/j9110_audio_06_a11_dolby_cleanup
if [ ! -e "$FLAG" ]; then
  echo "first-run cleanup"
  rm -f /data/vendor/dolby/dap_sqlite3.db /data/vendor/dolby/dax_sqlite3.db
  rm -rf /data/data/com.dolby.daxservice /data/user/0/com.dolby.daxservice /data/user_de/0/com.dolby.daxservice
  touch "$FLAG"
fi

