# cammenu.sh: motion photo, filters (photo, front, video), exposure, timer and the camera's settings page
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; C=com.sec.android.app.camera
cat > downloads/cm.sh <<X
n() { logcat -d -b crash | grep -c 'FATAL EXCEPTION'; }; B=\$(n); c() { m=\$(n); r=ok; [ \$m != \$B ] && r=CRASH; echo "\$1: \$r \$(ls -t /sdcard/DCIM/Camera | head -1)"; B=\$m; }
svc power stayon usb; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; am force-stop $C; am start -n $C/.Camera >/dev/null 2>&1; sleep 3
input tap 3202 862; sleep 4; input tap 3203 1500; sleep 6; c "motion photo"; input tap 3202 862; sleep 1
input tap 3202 731; sleep 2; c "filter list"; screencap -p /data/local/tmp/f.png; input tap 3203 1500; sleep 3; c "original picture"; input tap 222 1060; sleep 2; c "choose filter"; input tap 3203 1500; sleep 3; c "filter picture"; input tap 3203 1206; sleep 2; input tap 222 886; sleep 2; c "front filter"; input tap 3203 1206; sleep 2; input tap 222 1296; sleep 1; input tap 3202 731; sleep 1
input tap 1893 2145; sleep 2; input tap 3202 731; sleep 2; input tap 222 1060; sleep 2; c "video filter"; input tap 3203 1500; sleep 4; input tap 3203 1500; sleep 2; c "video with filter"; input tap 222 1296; sleep 1; input tap 3202 731; sleep 1; input tap 1696 2144; sleep 2
X
$A push downloads/cm.sh /data/local/tmp/cm.sh >/dev/null; $A shell 'sh /data/local/tmp/cm.sh; rm /data/local/tmp/cm.sh'; $A pull /data/local/tmp/f.png downloads/c3.png >/dev/null; $A shell rm /data/local/tmp/f.png
