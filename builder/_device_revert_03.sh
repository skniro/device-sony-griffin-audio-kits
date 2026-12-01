#!/system/bin/sh
# Revert manual test 03 (360 Upmix).
KIT=/data/local/tmp/kit03
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
cp -f "$KIT/vendor/etc/audio_effects.xml.orig" "$V/etc/audio_effects.xml" 2>/dev/null
chown 0:0 "$V/etc/audio_effects.xml"
chmod 0644 "$V/etc/audio_effects.xml"
chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
rm -f "$V/lib/soundfx/libtsrupmix.so" "$V/lib/libupmix-lib.so"
rm -f "$V/lib64/soundfx/libtsrupmix.so" "$V/lib64/libupmix-lib.so"
sync
echo "--- hash"
sha256sum "$V/etc/audio_effects.xml"
grep -n 'name="upmix"' "$V/etc/audio_effects.xml" || echo "no upmix entry"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 2
dumpsys media.audio_flinger 2>/dev/null | grep -A4 -i 'Library upmix' || echo "no upmix library"
echo "--- done"
