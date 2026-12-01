#!/system/bin/sh
# Revert manual test 01 (DE72 Dolby DMS2/DAP) on device.
KIT=/data/local/tmp/kit01
V=/vendor
BK=$KIT/backup/vendor

blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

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
grep -n -e 'name="dvl"' -e 'name="gamedap"' -e 'name="vqe"' "$V/etc/audio_effects.xml" || echo "no kit dolby entries"

echo "--- restart audio HAL + audioserver"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 2

echo "--- restart DMS 1.0"
stop dms-hal-1-0
sleep 1
start dms-hal-1-0
sleep 2

echo "--- restart A14 daxService"
killall com.dolby.daxservice 2>/dev/null
sleep 2
echo "--- status"
ps -A | grep -Ei 'dolby|dms|audioserver|vendor.audio-hal' || true
dumpsys media.audio_flinger 2>/dev/null | grep -A5 'Library dap' || true
echo "--- done"
