#!/system/bin/sh
# Revert the 03 Upmix v0.2 test: restore audio_effects.xml + build.prop,
# remove the 4 upmix libs. Reboot afterwards.
KIT=/data/local/tmp/kit03
V=/vendor
BK=$KIT/backup

blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null

if [ -f "$BK/audio_effects.xml" ]; then
  cat "$BK/audio_effects.xml" > "$V/etc/audio_effects.xml"
  chmod 0644 "$V/etc/audio_effects.xml"
  chown 0:0 "$V/etc/audio_effects.xml"
  chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
  echo "restored audio_effects.xml"
fi

if [ -f "$BK/build.prop" ]; then
  cat "$BK/build.prop" > "$V/build.prop"
  echo "restored build.prop"
fi

for rel in lib/libupmix-lib.so lib/soundfx/libtsrupmix.so \
           lib64/libupmix-lib.so lib64/soundfx/libtsrupmix.so; do
  rm -f "$V/$rel"
  echo "removed $rel"
done

sync
echo "--- reverted; reboot required"
