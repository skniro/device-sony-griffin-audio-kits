#!/system/bin/sh
# Test CT72 360 spatializer processor libs (no audio_effects entry).
KIT=/data/local/tmp/kit360
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null

# restore original audio_effects and remove the 03 upmix entry/libs
if [ -f "$KIT/audio_effects.xml.orig" ]; then
  cp -f "$KIT/audio_effects.xml.orig" "$V/etc/audio_effects.xml"
  chmod 0644 "$V/etc/audio_effects.xml"; chown 0:0 "$V/etc/audio_effects.xml"
  chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
fi
rm -f "$V/lib/soundfx/lib360raupmix.so" "$V/lib/lib360raupmix.so" "$V/lib64/lib360raupmix.so"

# spatializer processors + deps
for f in lib360ravirtualizer.so lib360raspeakervirtualizer.so libupmix-lib.so libXtcApi.so libiVptApi.so libiVptLibC.so libiVptHkiDec.so; do
  [ -f "$KIT/vendor/lib/$f" ] && cp -f "$KIT/vendor/lib/$f" "$V/lib/$f"
  [ -f "$KIT/vendor/lib64/$f" ] && cp -f "$KIT/vendor/lib64/$f" "$V/lib64/$f"
done
cp -f "$KIT/vendor/etc/XTC_speaker_coef.hki" "$V/etc/XTC_speaker_coef.hki"
chmod 0644 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib/libXtcApi.so "$V"/lib/libiVpt*.so "$V"/etc/XTC_speaker_coef.hki 2>/dev/null
chown 0:0 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib/libXtcApi.so "$V"/lib/libiVpt*.so "$V"/etc/XTC_speaker_coef.hki 2>/dev/null
chcon u:object_r:vendor_file:s0 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib/libXtcApi.so "$V"/lib/libiVpt*.so 2>/dev/null
chcon u:object_r:vendor_configs_file:s0 "$V/etc/XTC_speaker_coef.hki" 2>/dev/null
sync

mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null

echo "--- installed"
ls -l "$V/lib/lib360ravirtualizer.so" "$V/lib/lib360raspeakervirtualizer.so" "$V/lib/libXtcApi.so" "$V/lib/libiVptApi.so" 2>&1
echo "--- restart audio HAL"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 3
echo "--- policy/flinger spatial"
dumpsys media.audio_policy 2>/dev/null | grep -iE 'spatial|360' | head -30 || true
dumpsys media.audio_flinger 2>/dev/null | grep -iE 'spatial|360ra|360ra_vir' | head -30 || true
echo "--- logs"
logcat -d -b all -v brief 2>/dev/null | grep -iE '360ra|virtualizer|Spatializer|spatializer|Sia' | tail -60
echo "--- done"
