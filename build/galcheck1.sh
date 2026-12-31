# galcheck1.sh: things reported broken on other tablets' ports (screen features). Restores what it changes. About a minute.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell '
F(){ dumpsys window | grep -E "mCurrentFocus" | tail -1 | sed "s/.*u0 //;s/}//"; }
input keyevent WAKEUP; wm dismiss-keyguard; S0=$(pidof system_server); U0=$(pidof com.android.systemui); logcat -c
echo "== split screen"; am start -f 0x10000000 -n com.android.settings/.Settings >/dev/null 2>&1; sleep 2; am start -f 0x10001000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n com.sec.android.app.myfiles/.ui.MultiInstanceLaunchActivity >/dev/null 2>&1 || monkey -p com.sec.android.app.myfiles 1 >/dev/null; sleep 3
dumpsys activity activities | grep -E "^ *\* Task\{|mode=multi" | grep -E "visible=true" | cut -c1-170 | head -5
screencap -p /data/local/tmp/split.png
input keyevent HOME; sleep 1
echo "== navigation / recents"; input keyevent APP_SWITCH; sleep 2; F; input keyevent HOME; sleep 1; F
echo "== search with circle"; settings get secure assistant; cmd overlay list 2>/dev/null | grep -c "\[x\]"
echo "== wifi QR"; am start -a android.settings.WIFI_SETTINGS >/dev/null; sleep 2; F; input keyevent HOME
echo "== wallpaper"; dumpsys wallpaper | grep -E "mWallpaperComponent|mCropHint|cropHint=|name=" | head -6 | cut -c1-160
echo "== rotation"; settings get system accelerometer_rotation; dumpsys window | grep -E "mCurrentRotation|mUserRotation" | head -2
echo "alive: $S0=$(pidof system_server) $U0=$(pidof com.android.systemui)"; logcat -d -b crash | head -20 | cut -c1-180'
$A pull /data/local/tmp/split.png downloads/split.png >/dev/null; $A shell rm /data/local/tmp/split.png
