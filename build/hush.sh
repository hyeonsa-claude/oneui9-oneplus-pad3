# hush.sh: from the first moment adb answers in One UI, keep every volume at its minimum. Ends 40 s after boot completes.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
until [ "$(timeout 4 $A shell getprop ro.product.system.model 2>/dev/null | tr -d '\r')" = SM-X710 ]; do sleep 1; done
echo "$(date +%T) One UI answers"; end=0
while :; do
 b=$(timeout 15 $A shell 'for s in 1 2 3 5; do cmd media_session volume --stream $s --set 0; done >/dev/null 2>&1; cmd media_session volume --stream 4 --set 1 >/dev/null 2>&1; cmd audio set-ringer-mode SILENT >/dev/null 2>&1; settings put system lockscreen_sounds_enabled 0 2>/dev/null; settings put global power_sounds_enabled 0 2>/dev/null; settings put secure charging_sounds_enabled 0 2>/dev/null; getprop sys.boot_completed' 2>/dev/null | tr -d '\r')
 [ "$b" = 1 ] && [ $end = 0 ] && { end=$(( $(date +%s) + 40 )); echo "$(date +%T) boot completed"; }
 [ $end != 0 ] && [ $(date +%s) -gt $end ] && break; sleep 1
done
timeout 10 $A shell 'for s in 1 2 3 4 5; do cmd media_session volume --stream $s --get 2>/dev/null | grep "volume is"; done'
