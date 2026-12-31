# camcheck.sh iso|wb|hyper|pano : the four camera repairs, each measured from the saved file
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; C=com.sec.android.app.camera; L=/sdcard/DCIM/Camera
last(){ $A shell "ls -t $L/$1 2>/dev/null | head -1" | tr -d '\r'; }
mode(){ $A shell "input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; am force-stop $C; am start -n $C/.Camera >/dev/null 2>&1; sleep 3; input tap 2103 2145; sleep 1; input tap $1 $2; sleep 2"; }
exif(){ $A pull "$1" downloads/x.jpg >/dev/null; python -I -c "
from PIL import Image,ImageStat
i=Image.open('downloads/x.jpg'); e=i._getexif(); print('$2 ISO',e.get(34855),'exposure',float(e.get(33434)),'mean RGB',[round(v,1) for v in ImageStat.Stat(i.convert('RGB').resize((200,150))).mean])"; }
case $1 in
iso) mode 1100 1490; $A shell 'input tap 188 1700; sleep 1'; for y in 1700 1200 1300; do $A shell "input swipe 428 1500 428 $y 400; sleep 2; input tap 3203 1500; sleep 3"; $A shell 'logcat -d | grep "key = CaptureRequest.Key(android.sensor.sensitivity)" | tail -1' | grep -o 'value = .*'; exif "$(last '2*.jpg')" iso; done;;
wb) mode 1100 1490; $A shell 'input tap 188 1270; sleep 1'; for y in 2000 1000; do $A shell "input swipe 428 1500 428 $y 300; sleep 1; input swipe 428 1500 428 $y 300; sleep 2; input tap 3203 1500; sleep 3"; $A shell 'logcat -d | grep "key = CaptureRequest.Key(samsung.android.control.colorTemperature)" | tail -1' | grep -o 'value = .*'; exif "$(last '2*.jpg')" wb; done;;
hyper) mode 1100 1790; $A shell 'input tap 3203 1500; sleep 12; input tap 3203 1500; sleep 3; logcat -d | grep -E "Pad3Cam|changeRecordingState" | tail -9 | cut -c7-120'; f=$(last '2*.mp4'); $A pull "$f" downloads/x.mp4 >/dev/null; python -I -c "
import struct
d=open('downloads/x.mp4','rb').read(); i=d.find(b'mvhd'); ts,du=struct.unpack('>II',d[i+16:i+24]) if d[i+4]==0 else struct.unpack('>IQ',d[i+24:i+36]); print('$f','video seconds',round(du/ts,2),'bytes',len(d))";;
pano) mode 2300 1490; $A exec-out screencap -p > downloads/c3.png; $A shell 'input tap 3203 1500; sleep 4; input tap 3203 1500; sleep 3; dumpsys window | grep mCurrentFocus | cut -c1-120; ls -t /sdcard/DCIM/Camera | head -1';;
esac
$A shell "echo crashes \$(logcat -d -b crash | grep -cE 'FATAL|Fatal signal'); am force-stop $C"
