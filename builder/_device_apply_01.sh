#!/system/bin/sh
# Temporary manual test for kit 01 (DE72 Dolby DMS2/DAP) without Magisk.
# Backups are kept in /data/local/tmp/kit01/backup/vendor.
KIT=/data/local/tmp/kit01
V=/vendor
BK=$KIT/backup/vendor

blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

rm -rf "$BK"
find "$KIT/vendor" -type f | while read src; do
  rel=${src#$KIT/vendor/}
  dst=$V/$rel
  if [ -e "$dst" ]; then
    mkdir -p "$BK/$(dirname "$rel")"
    cp -p "$dst" "$BK/$rel"
  fi
  mkdir -p "$(dirname "$dst")"
  cp -f "$src" "$dst"
  case "$rel" in
    bin/hw/*)
      chmod 0755 "$dst"; chown 0:0 "$dst"
      chcon u:object_r:hal_dms_default_exec:s0 "$dst" 2>/dev/null
      ;;
    lib/*|lib64/*)
      chmod 0644 "$dst"; chown 0:0 "$dst"
      chcon u:object_r:vendor_file:s0 "$dst" 2>/dev/null
      ;;
    etc/*)
      chmod 0644 "$dst"; chown 0:0 "$dst"
      chcon u:object_r:vendor_configs_file:s0 "$dst" 2>/dev/null
      ;;
  esac
done
sync

echo "--- installed binaries"
ls -lZ "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service" \
       "$V/lib/soundfx/libswdap.so" "$V/lib64/soundfx/libswdap.so" \
       "$V/lib64/vendor.dolby.hardware.dms@2.0.so" "$V/lib64/vendor.dolby.hardware.dms@2.0-impl.so" 2>&1
echo "--- audio_effects dolby entries"
grep -n -e 'name="dvl"' -e 'name="gamedap"' -e 'name="vqe"' -e 'name="dap"' "$V/etc/audio_effects.xml"

echo "--- restart audio HAL + audioserver"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 2

echo "--- restart DMS (1.0 path now carries the 2.0 binary)"
stop dms-hal-1-0
sleep 1
start dms-hal-1-0
sleep 2

echo "--- restart A14 daxService"
killall com.dolby.daxservice 2>/dev/null
sleep 2
am start-service -n com.dolby.daxservice/.DaxService 2>/dev/null
sleep 2

echo "--- processes"
ps -A | grep -Ei 'dolby|dms|audioserver|vendor.audio-hal' || true
echo "--- lshal"
lshal 2>/dev/null | grep -i dolby || echo "(lshal not available / no dolby)"
echo "--- DAP"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 'Library dap' || true
echo "--- recent logs"
logcat -d -v brief 2>/dev/null | grep -iE 'dolby|dms|hal_dms|DAP library' | tail -40
echo "--- done"
