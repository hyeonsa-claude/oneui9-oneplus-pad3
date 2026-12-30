# dolbyui.sh: only after dolbytest.sh locked the speakers. Dolby switched in Samsung's own page, level measured each time
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; S=com.samsung.android.app.soundpicker
bash scripts/q.sh 5 <<< 'nsenter -t 1 -m -- grep -cE "aw_dev_[0-9]_switch\" value=\"Enable\"" /odm/etc/mixer_paths.xml' | grep -qx 0 || { echo "SPEAKERS NOT LOCKED"; exit 1; }
$A push downloads/tiny1k.wav /sdcard/Music/pad3_tiny.wav >/dev/null
m(){ $A shell "cmd media_session volume --stream 3 --set 15 >/dev/null; am start -n $S/com.samsung.android.app.musiclibrary.ui.player.soundplayer.SoundPlayerActivity -a android.intent.action.VIEW -d file:///sdcard/Music/pad3_tiny.wav -t audio/x-wav >/dev/null"; sleep 3
 rm -rf downloads/fmq; echo 'rm -rf /data/local/tmp/fmq' | bash scripts/q.sh 3; bash scripts/q.sh 25 < scripts/fmq.sh >/dev/null; $A pull /data/local/tmp/fmq downloads/fmq >/dev/null; echo "[$1]"; python scripts/quietgate.py | tail -3; $A shell "dumpsys media.audio_flinger | grep -E 'Dolby_FX ' | sort -u | tr '\n' ' '; am force-stop $S; am start -n com.sec.android.app.soundalive/.activity.DolbyAtmosActivity >/dev/null 2>&1; sleep 1"; echo; }
t(){ $A shell "input tap $1 $2; sleep 1; dumpsys window | grep -m1 mCurrentFocus | grep -o 'com[^}]*'"; }
m off; t 2700 320; m auto-on; t 2700 320; m off-again
$A shell "cmd media_session volume --stream 3 --set 0 >/dev/null; rm -f /sdcard/Music/pad3_tiny.wav"
