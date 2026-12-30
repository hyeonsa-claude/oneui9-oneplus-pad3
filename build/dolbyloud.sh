# speakers locked: Dolby on with loud tones; peak and purity of the output (clipping would lower purity)
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; S=com.samsung.android.app.soundpicker
lk(){ bash scripts/q.sh 5 <<< 'nsenter -t 1 -m -- grep -cE "aw_dev_[0-9]_switch\" value=\"Enable\"" /odm/etc/mixer_paths.xml; tinymix -D 0 2>/dev/null | grep -E "aw_dev_[0-9]_switch" | grep -vc Disable' | tr '\n' ' '; }
[ "$(lk)" = "0 0 " ] || { echo "SPEAKERS NOT LOCKED"; exit 1; }
$A shell "am start -n com.sec.android.app.soundalive/.activity.DolbyAtmosActivity >/dev/null 2>&1; sleep 1.5; input tap 2700 320; sleep 1"
for f in t_m20 t_m1; do $A push downloads/$f.wav /sdcard/Music/pad3_t.wav >/dev/null
 $A shell "cmd media_session volume --stream 3 --set 15 >/dev/null; am start -n $S/com.samsung.android.app.musiclibrary.ui.player.soundplayer.SoundPlayerActivity -a android.intent.action.VIEW -d file:///sdcard/Music/pad3_t.wav -t audio/x-wav >/dev/null"; sleep 3.5
 rm -rf downloads/fmq; bash scripts/q.sh 25 < scripts/fmq.sh >/dev/null; $A pull /data/local/tmp/fmq downloads/fmq >/dev/null; echo "[$f, locked: $(lk)]"; python scripts/quietgate.py | tail -3; $A shell am force-stop $S; done
$A shell "am start -n com.sec.android.app.soundalive/.activity.DolbyAtmosActivity >/dev/null 2>&1; sleep 1.5; input tap 2700 320; sleep 1; cmd media_session volume --stream 3 --set 0 >/dev/null; rm -f /sdcard/Music/pad3_t.wav; input keyevent KEYCODE_HOME"
bash scripts/q.sh 4 <<< 'echo "amp starts $(dmesg | grep -c "aw882xx_start_pa: start success")"'
