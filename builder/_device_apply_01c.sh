#!/system/bin/sh
# Manual test 01c: CT72 OEM Dolby DMS2/DAP stack (A12 vendor baseline).
KIT=/data/local/tmp/kit01c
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
echo "--- installed"
ls -lZ "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service" "$V/lib/soundfx/libswdap.so" "$V/lib64/soundfx/libswdap.so"
grep -n -e 'name="dvl"' -e 'name="gamedap"' -e 'name="vqe"' "$V/etc/audio_effects.xml"
echo "--- done; reboot required"
