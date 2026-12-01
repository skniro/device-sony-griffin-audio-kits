#!/system/bin/sh
# Manual 03 Upmix v0.2 test on top of the integrated Dolby (vendor_v4).
# No Magisk: write vendor directly; ro.* props go into /vendor/build.prop.
KIT=/data/local/tmp/kit03
V=/vendor
BK=$KIT/backup

blockdev --setrw /dev/block/by-name/vendor_a 2>/dev/null
mount -o remount,rw /vendor 2>/dev/null
mount | grep ' /vendor '

rm -rf "$BK"
mkdir -p "$BK"

echo "--- backup"
cp -p "$V/etc/audio_effects.xml" "$BK/audio_effects.xml" || exit 1
cp -p "$V/build.prop" "$BK/build.prop" || exit 1

echo "--- install 4 upmix libs"
for rel in lib/libupmix-lib.so lib/soundfx/libtsrupmix.so \
           lib64/libupmix-lib.so lib64/soundfx/libtsrupmix.so; do
  mkdir -p "$(dirname "$V/$rel")"
  cat "$KIT/vendor/$rel" > "$V/$rel"
  chmod 0644 "$V/$rel"
  chown 0:0 "$V/$rel"
  chcon u:object_r:vendor_file:s0 "$V/$rel" 2>/dev/null
  echo "  $rel"
done

echo "--- combined audio_effects.xml (Dolby + upmix)"
cat "$KIT/etc/audio_effects_combined.xml" > "$V/etc/audio_effects.xml"
chmod 0644 "$V/etc/audio_effects.xml"
chown 0:0 "$V/etc/audio_effects.xml"
chcon u:object_r:vendor_configs_file:s0 "$V/etc/audio_effects.xml" 2>/dev/null

echo "--- build.prop props"
grep -v -E '^(vendor\.360ra\.effect|ro\.audio\.ignore_effects|ro\.360ra\.music_stream)=' \
    "$V/build.prop" > "$KIT/build.prop.new"
cat >> "$KIT/build.prop.new" <<'EOF'
vendor.360ra.effect=1
ro.audio.ignore_effects=false
ro.360ra.music_stream=true
EOF
cat "$KIT/build.prop.new" > "$V/build.prop"
grep -nE '^(vendor\.360ra\.effect|ro\.audio\.ignore_effects|ro\.360ra\.music_stream)=' "$V/build.prop"

sync
echo "--- installed; reboot required"
echo "after reboot run: sh $KIT/diagnose_03.sh"
