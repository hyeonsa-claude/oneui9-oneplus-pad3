# edgetest.sh: tap an app in the edge panel for each stored choice and report the window mode it opens in
. /data/local/tmp/ui.sh; W; input keyevent KEYCODE_HOME; sleep 2; O=$(settings get system split_view_by_tapping)
set -- $(dumpsys window displays | grep -oE "cur=[0-9]+x[0-9]+" | head -1 | sed 's/cur=//;s/x/ /'); X=$1
F=$(dumpsys window windows | grep -A25 "CocktailBarService}:" | grep -m1 -oE "SkRegion\(\([0-9,]+" | grep -oE "[0-9,]+$"); set -- $(echo $F | tr ',' ' '); Y=$(((${2:-618}+${4:-618})/2)); [ $Y -gt 0 ] || Y=618; echo "handle y=$Y width=$X"
for v in 0 2 1; do
  settings put system split_view_by_tapping $v; input keyevent KEYCODE_HOME; sleep 1
  [ $v = 1 ] && { am start -a android.settings.SETTINGS >/dev/null 2>&1; sleep 2; }
  input swipe $((X-12)) $Y $((X-700)) $Y 200; sleep 1; echo "== choice $v"; input tap $((X-182)) 1826; sleep 3
  dumpsys activity activities | grep -E "^ *\* Task\{.*(sbrowser|settings)" | head -4 | grep -oE "A=[0-9]+:[^ ]+|visible=[a-z]+|mode=[a-z-]+" | tr '\n' ' '; echo
  dumpsys window | grep mCurrentFocus
  screencap -p /sdcard/e$v.png
done
input keyevent KEYCODE_HOME; if [ "$O" = null ]; then settings delete system split_view_by_tapping; else settings put system split_view_by_tapping $O; fi; echo "setting back to $O"; logcat -d -b crash | head -5