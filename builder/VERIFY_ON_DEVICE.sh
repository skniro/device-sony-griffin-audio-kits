#!/system/bin/sh
# READ-ONLY verification for the J9110 audio kits.
# It does not modify the device.
echo "===== build ====="
getprop ro.build.version.release
getprop ro.vendor.build.version.release
getprop ro.vendor.dolby.dax.version
getprop ro.vendor.sony.effect.dolby_atmos
getprop vendor.360ra.effect

echo
echo "===== installed kits ====="
ls -1 /data/adb/modules 2>/dev/null | grep '^j9110_audio_' || echo "(none)"

echo
echo "===== packages ====="
pm list packages 2>/dev/null | grep -iE 'dolby|threesixty'

echo
echo "===== package paths ====="
for p in com.dolby.daxservice com.dolby.daxappui com.dolby.daxappui2 jp.co.sony.threesixtyra.system jp.co.sony.threesixtyra.settings; do
  echo "--- $p"
  pm path "$p" 2>/dev/null || true
done

echo
echo "===== processes ====="
ps -A 2>/dev/null | grep -Ei 'dolby|dms|threesixty|audioserver'

echo
echo "===== audio effect libraries ====="
dumpsys media.audio_flinger 2>/dev/null | grep -Ei 'Library (dap|dnnr|upmix|spatializer|znrwrapper|sonyeffect)|DAP FULL|DolbyEffect|DNNR|upmix|spatializer' | head -60

echo
echo "===== kit logs ====="
for f in /data/adb/j9110_audio_*.log; do
  [ -f "$f" ] || continue
  echo "--- $f"
  tail -40 "$f"
done

echo
echo "===== recent audio/SELinux denials ====="
logcat -d 2>/dev/null | grep -iE 'avc:.*(hal_dms|audioserver|dolby|dnnr|tsr|upmix|magisk)' | tail -40

echo
echo "===== done (read-only) ====="
