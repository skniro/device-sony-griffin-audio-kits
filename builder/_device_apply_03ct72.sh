#!/system/bin/sh
# Test CT72 360 upmix processor libs (no audio_effects entry first).
KIT=/data/local/tmp/kit360
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

[ -f "$KIT/audio_effects.xml.orig" ] || cp -f "$V/etc/audio_effects.xml" "$KIT/audio_effects.xml.orig"

for f in lib360raupmix.so lib360ravirtualizer.so libupmix-lib.so; do
  [ -f "$KIT/vendor/lib/$f" ] && cp -f "$KIT/vendor/lib/$f" "$V/lib/$f"
  [ -f "$KIT/vendor/lib64/$f" ] && cp -f "$KIT/vendor/lib64/$f" "$V/lib64/$f"
done
chmod 0644 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib64/lib360ra*.so "$V"/lib64/libupmix-lib.so 2>/dev/null
chown 0:0 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib64/lib360ra*.so "$V"/lib64/libupmix-lib.so 2>/dev/null
chcon u:object_r:vendor_file:s0 "$V"/lib/lib360ra*.so "$V"/lib/libupmix-lib.so "$V"/lib64/lib360ra*.so "$V"/lib64/libupmix-lib.so 2>/dev/null
sync

mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null

echo "--- installed"
ls -l "$V/lib/lib360raupmix.so" "$V/lib/lib360ravirtualizer.so" "$V/lib/libupmix-lib.so" 2>&1

echo "--- restart audio HAL"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 3

echo "--- logs"
logcat -d -v brief 2>/dev/null | grep -iE '360ra|SiaUpmix|virtualizer|upmix|EffectsFactoryConfigLoader' | tail -50
echo "--- done"
