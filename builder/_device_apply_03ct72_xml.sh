#!/system/bin/sh
# Test CT72 lib360raupmix registered as a standard AudioEffect.
KIT=/data/local/tmp/kit360
V=/vendor
blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
cp -f "$KIT/vendor/lib/lib360raupmix.so" "$V/lib/soundfx/lib360raupmix.so"
chmod 0644 "$V/lib/soundfx/lib360raupmix.so"
chown 0:0 "$V/lib/soundfx/lib360raupmix.so"
chcon u:object_r:vendor_file:s0 "$V/lib/soundfx/lib360raupmix.so" 2>/dev/null
sed 's/libtsrupmix.so/lib360raupmix.so/' "$KIT/audio_effects_upmix.xml" > "$V/etc/audio_effects.xml"
chmod 0644 "$V/etc/audio_effects.xml"
chown 0:0 "$V/etc/audio_effects.xml"
chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null
sync
echo "--- xml"
grep -n 'name="upmix"' "$V/etc/audio_effects.xml"
stop vendor.audio-hal
stop audioserver
sleep 1
start vendor.audio-hal
start audioserver
sleep 3
echo "--- flinger"
dumpsys media.audio_flinger 2>/dev/null | grep -A6 -i 'upmix' || echo "(no upmix)"
echo "--- logs"
logcat -d -v brief 2>/dev/null | grep -iE '360ra|upmix|EffectsFactoryConfigLoader' | tail -50
echo "--- done"
