#!/system/bin/sh
# Manual test 01 v0.3 (CT72 Dolby DMS2/DAP + patched 32-bit libswdap).
KIT=/data/local/tmp/kit01v03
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

# 64-bit libstagefright_foundation from Xperia 1 III A12 (61.1.A.11.88),
# required by the A12/VNDK31 DMS 2.0 service. Not part of the A11 vendor.
if [ -f "$KIT/extra/lib64/libstagefright_foundation.so" ]; then
  mkdir -p "$V/lib64"
  cp -f "$KIT/extra/lib64/libstagefright_foundation.so" "$V/lib64/libstagefright_foundation.so"
  chmod 0644 "$V/lib64/libstagefright_foundation.so"
  chown 0:0 "$V/lib64/libstagefright_foundation.so"
  chcon u:object_r:vendor_file:s0 "$V/lib64/libstagefright_foundation.so" 2>/dev/null
  echo "installed A12 lib64/libstagefright_foundation.so"
fi

sync
echo "--- installed"
ls -lZ "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service" "$V/lib/soundfx/libswdap.so" "$V/lib64/soundfx/libswdap.so"
sha256sum "$V/lib/soundfx/libswdap.so"
grep -n -e 'name="dvl"' -e 'name="gamedap"' -e 'name="vqe"' "$V/etc/audio_effects.xml"
echo "--- done; reboot required"
