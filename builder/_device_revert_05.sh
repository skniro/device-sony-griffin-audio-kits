#!/system/bin/sh
# Revert manual test 05 (windnoise) on device.
KIT=/data/local/tmp/kit05
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null

if [ -f "$KIT/audio_effects.xml.orig" ]; then
  cp -f "$KIT/audio_effects.xml.orig" "$V/etc/audio_effects.xml"
  chown 0:0 "$V/etc/audio_effects.xml"
  chmod 0644 "$V/etc/audio_effects.xml"
  chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
fi
rm -f "$V/lib64/soundfx/libdnnrwrapper.so" "$V/lib64/soundfx/libznrwrapper.so"
rm -f "$V"/etc/windnoise_reduction*.data
sync
echo "--- after revert"
ls -l "$V/lib64/soundfx/libdnnrwrapper.so" 2>&1
ls -l "$V"/etc/windnoise_reduction*.data 2>&1
grep -n -e dnnr -e DNNR "$V/etc/audio_effects.xml" 2>/dev/null || echo "no DNNR in xml"
stop audioserver
sleep 1
start audioserver
sleep 3
echo "--- done"
