# camtouch.sh: in every camera mode, front and rear: touch to focus, hold to lock, pinch-free zoom buttons; report any crash and where
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; C=com.sec.android.app.camera
cat > downloads/ct.sh <<X
n() { logcat -d -b crash | grep -c 'FATAL EXCEPTION'; }; B=\$(n)
c() { m=\$(n); r=ok; [ \$m != \$B ] && r="CRASH"; pidof $C >/dev/null || r="\$r (closed)"; echo "\$1: \$r"; B=\$m; }
svc power stayon usb; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; am force-stop $C
go() { am start -n $C/.Camera >/dev/null 2>&1; sleep 2.5; }
t() { input tap 1700 1000; sleep 1.5; input swipe 1300 800 1300 800 900; sleep 1; }
go; t; c "photo rear"; input tap 219 1442; sleep 1; t; c "photo tele/zoom"; input tap 3203 1206; sleep 2; t; c "photo front"; input tap 3203 1206; sleep 2
input tap 1893 2145; sleep 2; t; c "video rear"; input tap 1474 2145; sleep 2; t; c "portrait or side mode"
for m in "pro 1100 1490" "provideo 1400 1490" "night 1700 1490" "food 2000 1490" "panorama 2300 1490" "hyperlapse 1100 1790" "portraitvideo 1400 1790"; do set -- \$m; am force-stop $C; go; input tap 2103 2145; sleep 1; input tap \$2 \$3; sleep 2; t; c \$1; done
am force-stop $C; dumpsys media.camera > /data/local/tmp/mc; grep -c "REMOVE device" /data/local/tmp/mc; rm /data/local/tmp/mc
X
$A push downloads/ct.sh /data/local/tmp/ct.sh >/dev/null; $A shell 'sh /data/local/tmp/ct.sh; rm /data/local/tmp/ct.sh'
