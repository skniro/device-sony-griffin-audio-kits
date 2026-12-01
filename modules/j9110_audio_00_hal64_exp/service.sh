#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_00_hal64_exp.log
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_00_hal64_exp service ==="
i=0
while [ $i -lt 60 ]; do
  [ "$(getprop sys.boot_completed)" = "1" ] && break
  sleep 2; i=$((i+1))
done
echo "--- ps audio"
ps -A | grep -iE 'audio|sound' || true
echo "--- lshal audio"
lshal 2>/dev/null | grep -iE 'android.hardware.audio|soundtrigger' || true
echo "--- audio_flinger"
dumpsys media.audio_flinger 2>/dev/null | head -n 40 || true
echo "--- logcat avc/hal"
logcat -d 2>/dev/null | grep -iE 'avc:.*hal_audio|android.hardware.audio.service|IEffectsFactory|IDevicesFactory' | tail -n 50 || true
