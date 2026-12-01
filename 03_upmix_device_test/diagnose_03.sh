#!/system/bin/sh
# Post-reboot diagnostics for the 03 Upmix v0.2 test.
echo "=== props ==="
getprop vendor.360ra.effect
getprop ro.audio.ignore_effects
getprop ro.360ra.music_stream
echo "=== /data/vendor/360ra ==="
ls -laZ /data/vendor/360ra 2>&1 | head -40
echo "=== upmix effect in audio_flinger ==="
dumpsys media.audio_flinger 2>/dev/null | grep -iE -A6 'upmix|tsr|NOT loaded' | head -60
echo "=== audio_policy effects ==="
dumpsys media.audio_policy 2>/dev/null | grep -iE 'upmix|tsr' | head -20
echo "=== logcat ==="
logcat -d 2>/dev/null | grep -iE 'TsrUpm|360ra|upm lib|root path|avc:.*(360ra|threesixty)' | tail -n 100
echo "=== selinux ==="
getenforce
