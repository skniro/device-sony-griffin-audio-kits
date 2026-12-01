#!/system/bin/sh
SKIPUNZIP=0
ui_print "************************************************"
ui_print " J9110 Audio 02 - DE72 360RA Spatializer (experimental)"
ui_print "************************************************"
ui_print " Systemless vendor overlay: 360RA spatializer/XTC/iVpt libs + spatializer effect. Existing A14 360RA apps are unchanged."
ui_print " "
[ "$API" -lt 30 ] && abort "! Android 11 (SDK 30) or newer required"
case "$ARCH" in
  arm64) ;;
  *) abort "! This kit is for arm64 only (ARCH=$ARCH)" ;;
esac

for mm in j9110_audio_01_dolby j9110_audio_02_360ra j9110_audio_03_upmix j9110_audio_05_windnoise; do
  [ "$mm" = "j9110_audio_02_360ra" ] && continue
  if [ -d "/data/adb/modules/$mm" ]; then
    ui_print "! WARNING: $mm is also installed."
    ui_print "! Both ship /vendor/etc/audio_effects.xml; install one at a time."
  fi
done

set_perm_recursive "$MODPATH" 0 0 0755 0644
for f in customize.sh post-fs-data.sh service.sh uninstall.sh; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0755
done

ui_print "- Installed (systemless). Reboot to apply."
ui_print "- ROM packages are NOT modified."
ui_print "- Log: /data/adb/j9110_audio_02_360ra.log"
