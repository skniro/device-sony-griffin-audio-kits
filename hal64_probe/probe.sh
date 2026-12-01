#!/bin/sh
cd /tmp
for n in x1ii_a11 x1iii_a12; do
  img=/mnt/e/j9110/work/$n/parts/vendor_a.img
  echo "== $n"
  printf 'class='; od -An -tx1 -j4 -N1 svc_$n
  sha256sum svc_$n
  debugfs -R 'ls -l /bin/hw' $img 2>/dev/null | grep -iE 'audio'
  mkdir -p /mnt/e/j9110/work/hal64_probe/$n
  cp svc_$n /mnt/e/j9110/work/hal64_probe/$n/android.hardware.audio.service
done
