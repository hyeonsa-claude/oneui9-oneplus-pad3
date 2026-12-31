export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; C=com.sec.android.app.camera
$A shell "svc power stayon usb; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; am force-stop $C; am start -n $C/.Camera >/dev/null 2>&1; sleep 3; input tap 2103 2145; sleep 1; input tap 1100 1490; sleep 3; echo AUTO; logcat -d -s Pad3Cam | grep frame | tail -1 | cut -c30-; input tap 188 1270; sleep 1"
for y in 1100 1900; do $A shell "for i in 1 2 3 4; do input swipe 428 1500 428 $y 200; sleep 0.6; done; sleep 4; echo \"K \$(logcat -d -s MakerPublicSettings | grep colorTemperature | tail -1 | grep -o 'value.*')\"; logcat -d -s Pad3Cam | grep frame | tail -1 | cut -c30-; input tap 3203 1500; sleep 3"
f=$($A shell 'ls -t /sdcard/DCIM/Camera/2*.jpg | head -1' | tr -d '\r'); $A pull "$f" downloads/x.jpg >/dev/null; python -I -c "
from PIL import Image,ImageStat
i=Image.open('downloads/x.jpg').convert('RGB').resize((200,150)); print('photo RGB',[round(v,1) for v in ImageStat.Stat(i).mean])"; done
$A shell "input tap 188 1900; sleep 1; am force-stop $C; logcat -d -b crash | grep -cE 'FATAL|Fatal signal'"
