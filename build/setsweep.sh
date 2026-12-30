# opens every listed settings screen, notes the resulting window, and saves the crash log per screen; device side
cd /data/local/tmp; rm -f sweep.txt; svc power stayon usb; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; logcat -b crash -c
while read a; do n0=$(logcat -b crash -d | grep -c "FATAL EXCEPTION"); r=$(am start -a $a </dev/null 2>&1 | grep -iE "error|exception" | head -1 | cut -c1-90); sleep 0.9
 dumpsys window displays </dev/null > sw.txt; f=$(grep -m1 mCurrentFocus sw.txt | sed -E 's/.* ([^ ]+)\}.*/\1/'); n1=$(logcat -b crash -d | grep -c "FATAL EXCEPTION"); echo "$a|$f|crash=$((n1-n0))|$r" >> sweep.txt; done < act2.txt
logcat -b crash -d > sweep_crash.txt; am force-stop com.android.settings; echo DONE >> sweep.txt
