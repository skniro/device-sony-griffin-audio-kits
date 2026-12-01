#!/system/bin/sh
SKIPUNZIP=0
ui_print "************************************************"
ui_print " J9110 Audio 06 - OEM A11 Dolby Fallback"
ui_print "************************************************"
ui_print " Systemless fallback: replace A14 Dolby apps with OEM A11 DaxUI+daxService; vendor DMS 1.0 untouched."
ui_print " "
[ "$API" -lt 30 ] && abort "! Android 11 (SDK 30) or newer required"
case "$ARCH" in
  arm64) ;;
  *) abort "! This kit is for arm64 only (ARCH=$ARCH)" ;;
esac
if [ -d /data/adb/modules/j9110_audio_01_dolby ]; then
  abort "! Conflict: j9110_audio_01_dolby is installed. Remove it first."
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
for f in customize.sh post-fs-data.sh service.sh uninstall.sh; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0755
done
for f in system/priv-app/DaxUI/DaxUI.apk system/priv-app/daxService/daxService.apk; do
  [ -f "$MODPATH/$f" ] && set_perm "$MODPATH/$f" 0 0 0644
done
[ -f "$MODPATH/system/framework/dolby_dax.jar" ] && set_perm "$MODPATH/system/framework/dolby_dax.jar" 0 0 0644

ui_print "- Installed (systemless). Reboot to apply."
ui_print "- ROM packages are NOT modified."
ui_print "- Log: /data/adb/j9110_audio_06_a11_dolby.log"
