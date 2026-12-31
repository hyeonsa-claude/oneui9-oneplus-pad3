# cammode.sh NAME X Y KIND(p|v|n) ... : open each mode in "more", shoot, count new files and errors
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
while [ $# -gt 0 ]; do
$A shell "am force-stop com.sec.android.app.camera; b=\$(ls /sdcard/DCIM/Camera | wc -l); c0=\$(logcat -d -b crash | grep -cE 'FATAL|Fatal signal'); T=\$(date +'%m-%d %H:%M:%S.000'); am start -n com.sec.android.app.camera/.Camera >/dev/null 2>&1; sleep 2; input tap 2103 2145; sleep 1; input tap $2 $3; sleep 2; input tap 3203 1500; case $4 in p) sleep 4;; n) sleep 6;; v) sleep 5; input tap 3203 1420; sleep 3;; esac
echo \"$1: new=\$(( \$(ls /sdcard/DCIM/Camera | wc -l) - b )) crash=\$(( \$(logcat -d -b crash | grep -cE 'FATAL|Fatal signal') - c0 )) focus=\$(dumpsys window | grep mCurrentFocus | grep -oE '[a-zA-Z.]+}' ) camerr=\$(logcat -d -T \"\$T\" | grep -cE 'notifyError|CAMERA_ERROR|ERROR_CAMERA')\"; ls -lt /sdcard/DCIM/Camera | sed -n 2p | tr -s ' ' | cut -d' ' -f5,8" 2>/dev/null
shift 4; done
