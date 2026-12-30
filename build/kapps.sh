# kapps.sh: Hangul typing in several apps; prints what the text field really contains
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell 'cmd window user-rotation lock 1; sleep 1'
K=$(python -I scripts/htype.py 'dkssudgktpdy_rkqt')
t(){ $A shell "$2; sleep 3; $3 sleep 2"; f=$($A shell 'dumpsys input_method | grep -m1 -o "mInputShown=[a-z]*"; dumpsys window | grep mCurrentFocus | grep -oE "u0 [^}]*"' | tr -d '\r' | tr '\n' ' ')
 case "$f" in *mInputShown=true*) ;; *) echo "$1 | no keyboard, not typing | $f"; return;; esac
 $A shell "$K; sleep 1; uiautomator dump /sdcard/u.xml >/dev/null 2>&1; cat /sdcard/u.xml; rm -f /sdcard/u.xml" > downloads/k_$1.txt; echo "$1 | $f| $(grep -c '안녕하세요 값' downloads/k_$1.txt) | $(grep -oE 'text="[^"]*안[^"]*"' downloads/k_$1.txt | head -1)"; $A exec-out screencap -p > downloads/k_$1.png; $A shell 'input keyevent 4; input keyevent 4; input keyevent 3'; }
t settings 'am force-stop com.android.settings; am start -a android.settings.APP_SEARCH_SETTINGS >/dev/null' ''
t contacts 'am start -a android.intent.action.INSERT -t vnd.android.cursor.dir/contact >/dev/null' 'input tap 1700 785;'
t myfiles 'am start -n com.sec.android.app.myfiles/.external.ui.MainActivity >/dev/null 2>&1 || monkey -p com.sec.android.app.myfiles 1 >/dev/null 2>&1' 'input keyevent 84;'
