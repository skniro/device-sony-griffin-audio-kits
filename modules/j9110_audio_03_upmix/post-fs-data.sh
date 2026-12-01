#!/system/bin/sh
MODDIR=${0%/*}
LOG=/data/adb/j9110_audio_03_upmix.log
mkdir -p /data/adb
exec >>"$LOG" 2>&1
echo "=== $(date) j9110_audio_03_upmix post-fs-data ==="
mkdir -p /data/vendor/360ra
chmod 0775 /data/vendor/360ra
chown audioserver:audio /data/vendor/360ra 2>/dev/null
chcon u:object_r:vendor_data_file:s0 /data/vendor/360ra 2>/dev/null
echo "360 Upmix libs overlaid."

