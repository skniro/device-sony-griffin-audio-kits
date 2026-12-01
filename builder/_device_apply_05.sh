#!/system/bin/sh
# Temporary manual test for kit 05 (windnoise DNNR) without Magisk.
# Reversible: backup of audio_effects.xml is kept in /data/local/tmp/kit05/.
KIT=/data/local/tmp/kit05
V=/vendor

blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

[ -f "$KIT/audio_effects.xml.orig" ] || cp -f "$V/etc/audio_effects.xml" "$KIT/audio_effects.xml.orig"

cp -f "$KIT/libdnnrwrapper.so" "$V/lib64/soundfx/libdnnrwrapper.so"
cp -f "$KIT/libznrwrapper.so"  "$V/lib64/soundfx/libznrwrapper.so"
for f in windnoise_reduction.data windnoise_reduction_back.data windnoise_reduction_stat.data windnoise_reduction_stat_back.data; do
  cp -f "$KIT/$f" "$V/etc/$f"
done
cp -f "$KIT/audio_effects.xml" "$V/etc/audio_effects.xml"

chown 0:0 "$V/lib64/soundfx/libdnnrwrapper.so" "$V/lib64/soundfx/libznrwrapper.so"
chmod 0644 "$V/lib64/soundfx/libdnnrwrapper.so" "$V/lib64/soundfx/libznrwrapper.so"
chcon u:object_r:vendor_file:s0 "$V/lib64/soundfx/libdnnrwrapper.so" "$V/lib64/soundfx/libznrwrapper.so" 2>/dev/null
chown 0:0 "$V"/etc/windnoise_reduction*.data "$V/etc/audio_effects.xml"
chmod 0644 "$V"/etc/windnoise_reduction*.data "$V/etc/audio_effects.xml"
chcon u:object_r:vendor_configs_file:s0 "$V"/etc/windnoise_reduction*.data "$V/etc/audio_effects.xml" 2>/dev/null
sync

echo "--- installed"
ls -lZ "$V/lib64/soundfx/libdnnrwrapper.so" "$V/lib64/soundfx/libznrwrapper.so" "$V"/etc/windnoise_reduction*.data "$V/etc/audio_effects.xml"
grep -n 'dnnr\|DNNR' "$V/etc/audio_effects.xml"

echo "--- restart audioserver"
stop audioserver
sleep 1
start audioserver
sleep 3
echo "--- done"
