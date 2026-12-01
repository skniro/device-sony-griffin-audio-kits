#!/bin/sh
set -e
SRC=/mnt/e/j9110/port/A14_v2/vendor_v4.img
DST=/mnt/e/j9110/vendor_hal64_exp_20261121.img
BIN=/mnt/e/j9110/work/hal64_probe/ct72/android.hardware.audio.service_64

cp -f "$SRC" "$DST"
debugfs -w "$DST" <<EOF
rm /bin/hw/android.hardware.audio.service
write $BIN /bin/hw/android.hardware.audio.service
set_inode_field /bin/hw/android.hardware.audio.service mode 0100755
set_inode_field /bin/hw/android.hardware.audio.service uid 0
set_inode_field /bin/hw/android.hardware.audio.service gid 2000
ea_set /bin/hw/android.hardware.audio.service security.selinux u:object_r:hal_audio_default_exec:s0\000
EOF

e2fsck -fn "$DST"
debugfs -R 'stat /bin/hw/android.hardware.audio.service' "$DST" 2>/dev/null | head -n 16
rm -f /tmp/check_svc
debugfs -R 'dump -p /bin/hw/android.hardware.audio.service /tmp/check_svc' "$DST" 2>/dev/null
printf 'ELF_CLASS='; od -An -tx1 -j4 -N1 /tmp/check_svc
sha256sum "$DST"
