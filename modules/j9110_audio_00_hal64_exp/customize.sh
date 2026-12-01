#!/system/bin/sh
SKIPUNZIP=0
ui_print "- Installing J9110 Audio 00 (Experimental 64-bit Audio HAL)"
ui_print "- Source: CT72 OEM android.hardware.audio.service_64"
set_perm_recursive "$MODPATH/system/vendor/bin/hw" 0 2000 0755 0755
