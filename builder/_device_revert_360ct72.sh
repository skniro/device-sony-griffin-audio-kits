#!/system/bin/sh
KIT=/data/local/tmp/kit360
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
if [ -f "$KIT/audio_effects.xml.orig" ]; then
  cp -f "$KIT/audio_effects.xml.orig" "$V/etc/audio_effects.xml"
  chmod 0644 "$V/etc/audio_effects.xml"; chown 0:0 "$V/etc/audio_effects.xml"
  chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
fi
rm -f "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib/libXtcApi.so "$V"/lib/libiVpt*.so
rm -f "$V"/lib64/lib360ra*.so "$V"/lib64/libupmix-lib.so "$V"/lib64/libXtcApi.so "$V"/lib64/libiVpt*.so
rm -f "$V"/lib/soundfx/lib360raupmix.so "$V"/lib64/soundfx/lib360raupmix.so
rm -f "$V/etc/XTC_speaker_coef.hki"
sync
echo "--- xml hash"
sha256sum "$V/etc/audio_effects.xml"
echo "--- leftovers"
ls -l "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib/libXtcApi.so "$V"/lib/libiVpt*.so "$V"/etc/XTC_speaker_coef.hki 2>&1 | head
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 2
echo "--- done"
