# opens every listed settings screen and saves the resulting window and crashes per screen; device side
# error dialogs are hidden meanwhile: one left open blocks every later screen and makes the result worthless
cd /data/local/tmp; rm -f sweep.txt; old=$(settings get global hide_error_dialogs); settings put global hide_error_dialogs 1
trap '[ "$old" = null ] && settings delete global hide_error_dialogs >/dev/null || settings put global hide_error_dialogs $old' EXIT
input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; logcat -b crash -c; n0=0
while read a; do input keyevent KEYCODE_WAKEUP; r=$(am start -a $a </dev/null 2>&1 | grep -iE "error|exception" | head -1 | cut -c1-90); sleep 0.8
 f=$(dumpsys window displays </dev/null | grep -m1 mCurrentFocus | sed -E 's/.* ([^ ]+)\}.*/\1/'); n1=$(logcat -b crash -d | grep -c "FATAL EXCEPTION"); echo "$a|$f|crash=$((n1-n0))|$r" >> sweep.txt; [ $n1 != $n0 ] && { am force-stop com.android.settings; sleep 0.5; }; n0=$n1; done < act2.txt
logcat -b crash -d > sweep_crash.txt; am force-stop com.android.settings; input keyevent 3; echo DONE >> sweep.txt
