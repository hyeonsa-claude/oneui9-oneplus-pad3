# ratio.sh: rear photo in each ratio (device side); prints the new file names
C=com.sec.android.app.camera; L=/sdcard/DCIM/Camera; ls $L > /data/local/tmp/b4; input keyevent 224; wm dismiss-keyguard; am force-stop $C; am start -a android.media.action.STILL_IMAGE_CAMERA >/dev/null; sleep 5; input tap 3203 1500; sleep 3
for y in 1566 1434 1698; do input tap 219 1787; sleep 1; input tap 219 1178; sleep 1; input tap 219 $y; sleep 3; input tap 3203 1500; sleep 4; done
am force-stop $C; ls $L > /data/local/tmp/af; grep -vxFf /data/local/tmp/b4 /data/local/tmp/af
