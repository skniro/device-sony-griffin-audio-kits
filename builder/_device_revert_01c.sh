#!/system/bin/sh
# Revert manual test 01c (CT72 Dolby stack).
KIT=/data/local/tmp/kit01c
V=/vendor
BK=$KIT/backup/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null

# Restore the original A11 1.0 service explicitly (it is not under $KIT/vendor).
if [ -f "$BK/bin/hw/vendor.dolby.hardware.dms@1.0-service" ]; then
  cp -f "$BK/bin/hw/vendor.dolby.hardware.dms@1.0-service" "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service"
  chmod 0755 "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service"
  chown 0:0 "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service"
  chcon u:object_r:hal_dms_default_exec:s0 "$V/bin/hw/vendor.dolby.hardware.dms@1.0-service" 2>/dev/null
  echo "restored 1.0 service"
fi

find "$KIT/vendor" -type f | while read src; do
  rel=${src#$KIT/vendor/}
  dst=$V/$rel
  if [ -f "$BK/$rel" ]; then
    cp -f "$BK/$rel" "$dst"
    case "$rel" in
      bin/hw/*) chmod 0755 "$dst"; chown 0:0 "$dst"; chcon u:object_r:hal_dms_default_exec:s0 "$dst" 2>/dev/null;;
      lib/*|lib64/*) chmod 0644 "$dst"; chown 0:0 "$dst"; chcon u:object_r:vendor_file:s0 "$dst" 2>/dev/null;;
      etc/*) chmod 0644 "$dst"; chown 0:0 "$dst"; chcon u:object_r:vendor_configs_file:s0 "$dst" 2>/dev/null;;
    esac
    echo "restored $rel"
  else
    rm -f "$dst"
    echo "removed $rel"
  fi
done
sync
echo "--- audio_effects hash"
sha256sum "$V/etc/audio_effects.xml"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 2
stop dms-hal-1-0
sleep 1
start dms-hal-1-0
sleep 2
killall com.dolby.daxservice 2>/dev/null
echo "--- done"
