#!/bin/sh
cd /tmp
for p in ct72/super_parts de72/lp; do
  n=$(echo $p | cut -d/ -f1)
  img=/mnt/e/j9110/work/$p/vendor_a.img
  echo "== $n $(file -b $img | head -c 60)"
  debugfs -R 'ls -l /bin/hw' $img 2>/dev/null | grep -iE 'audio'
  debugfs -R 'ls /etc/init' $img 2>/dev/null | tr -s ' ' '\n' | grep -iE 'audio'
  for f in android.hardware.audio.service android.hardware.audio.service_64; do
    rm -f s; debugfs -R "dump -p /bin/hw/$f s" $img >/dev/null 2>&1
    if [ -s s ]; then printf "$f class="; od -An -tx1 -j4 -N1 s; sha256sum s | cut -c1-16
      mkdir -p /mnt/e/j9110/work/hal64_probe/$n; cp s /mnt/e/j9110/work/hal64_probe/$n/$f; fi
  done
  for r in android.hardware.audio.service.rc android.hardware.audio.service_64.rc; do
    debugfs -R "cat /etc/init/$r" $img 2>/dev/null
  done
done
