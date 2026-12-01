#!/system/bin/sh
SKIPUNZIP=0
ui_print "************************************************"
ui_print " J9110 Audio 01 - DE72 Dolby DMS2/DAP (experimental)"
ui_print "************************************************"
ui_print " Systemless vendor overlay: DE72 Dolby DMS 2.0 + DAP libs, mapped onto the A11 DMS 1.0 service path. Keeps A14 Dolby apps."
ui_print " "
[ "$API" -lt 30 ] && abort "! Android 11 (SDK 30) or newer required"
case "$ARCH" in
  arm64) ;;
  *) abort "! This kit is for arm64 only (ARCH=$ARCH)" ;;
esac
if [ -d /data/adb/modules/j9110_audio_06_a11_dolby ]; then
  abort "! Conflict: j9110_audio_06_a11_dolby is installed. Remove it first."
fi

for mm in j9110_audio_01_dolby j9110_audio_02_360ra j9110_audio_03_upmix j9110_audio_05_windnoise; do
  [ "$mm" = "j9110_audio_01_dolby" ] && continue
  if [ -d "/data/adb/modules/$mm" ]; then
    ui_print "! WARNING: $mm is also installed."
    ui_print "! Both ship /vendor/etc/audio_effects.xml; install one at a time."
  fi
done

set_perm_recursive "$MODPATH" 0 0 0755 0644
for f in customize.sh post-fs-data.sh service.sh uninstall.sh; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0755
done
set_perm "$MODPATH/system/vendor/bin/hw/vendor.dolby.hardware.dms@1.0-service" 0 0 0755

ui_print "- Installed (systemless). Reboot to apply."
ui_print "- ROM packages are NOT modified."
ui_print "- Log: /data/adb/j9110_audio_01_dolby.log"
