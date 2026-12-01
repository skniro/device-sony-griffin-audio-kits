#!/system/bin/sh
# Manual test 03: DE72 360 Upmix (libtsrupmix + libupmix-lib + XML).
KIT=/data/local/tmp/kit03
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

[ -f "$KIT/vendor/etc/audio_effects.xml.orig" ] || cp -f "$V/etc/audio_effects.xml" "$KIT/vendor/etc/audio_effects.xml.orig"

find "$KIT/vendor" -type f | while read src; do
  rel=${src#$KIT/vendor/}
  case "$rel" in
    *.orig) continue;;
  esac
  dst=$V/$rel
  mkdir -p "$(dirname "$dst")"
  cp -f "$src" "$dst"
  case "$rel" in
    lib/*|lib64/*) chmod 0644 "$dst"; chown 0:0 "$dst"; chcon u:object_r:vendor_file:s0 "$dst" 2>/dev/null;;
    etc/*) chmod 0644 "$dst"; chown 0:0 "$dst"; chcon u:object_r:vendor_configs_file:s0 "$dst" 2>/dev/null;;
  esac
done
sync

mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null
setprop vendor.360ra.effect 1 2>/dev/null || true

echo "--- installed"
ls -lZ "$V/lib/soundfx/libtsrupmix.so" "$V/lib/libupmix-lib.so" "$V/lib64/soundfx/libtsrupmix.so" "$V/lib64/libupmix-lib.so" 2>&1
grep -n -e 'name="upmix"' "$V/etc/audio_effects.xml"

echo "--- restart audio HAL"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 3

echo "--- flinger"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 -i 'Library upmix' || echo "(upmix library not listed)"
echo "--- logs"
logcat -d -v brief 2>/dev/null | grep -iE 'upmix|tsr|EffectsFactoryConfigLoader|threesixty|360ra' | tail -40
echo "--- done"
