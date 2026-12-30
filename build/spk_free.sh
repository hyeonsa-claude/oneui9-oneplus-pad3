# spk_free.sh: for builds with speakers unlocked. Silent signal check behind a temporary lock, then the image's own path with a tiny tone.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; S=com.samsung.android.app.soundpicker
starts(){ bash scripts/q.sh 5 <<< 'dmesg | grep -c "aw882xx_start_pa: start success"' | tail -1; }
bash scripts/q.sh 15 <<'Q'
T=/data/local/tmp/pad3q/mixlock.xml; sed -E '/aw_dev_[0-9]_switch/s/value="Enable"/value="Disable"/' /odm/etc/mixer_paths.xml > $T; chmod 644 $T; chcon u:object_r:vendor_configs_file:s0 $T
setprop ctl.stop audioserver; sleep 0.5; nsenter -t 1 -m -- mount --bind $T /odm/etc/mixer_paths.xml; kill $(pidof audiohalservice.qti); sleep 3; setprop ctl.start audioserver; sleep 3
echo "temporary lock: enables $(nsenter -t 1 -m -- grep -cE 'aw_dev_[0-9]_switch" value="Enable"' /odm/etc/mixer_paths.xml), audioserver $(getprop init.svc.audioserver)"
Q
n0=$(starts); bash scripts/gate.sh dry > downloads/gate.txt 2>&1; g=$?; tail -3 downloads/gate.txt; n1=$(starts); echo "gate rc=$g, amp starts $n0 -> $n1"
$A shell "am force-stop $S; cmd media_session volume --stream 3 --set 0 >/dev/null"
if [ $g != 0 ] || [ "$n0" != "$n1" ]; then echo "NOT CLEAN, staying locked"; exit 1; fi
bash scripts/q.sh 15 <<'Q'
setprop ctl.stop audioserver; sleep 0.5; nsenter -t 1 -m -- umount /odm/etc/mixer_paths.xml; kill $(pidof audiohalservice.qti); sleep 3; setprop ctl.start audioserver; sleep 3; rm -f /data/local/tmp/pad3q/mixlock.xml
echo "image's own file: enables $(nsenter -t 1 -m -- grep -cE 'aw_dev_[0-9]_switch" value="Enable"' /odm/etc/mixer_paths.xml), audioserver $(getprop init.svc.audioserver)"
Q
$A push downloads/tiny1k.wav /sdcard/Music/pad3_tiny.wav >/dev/null; $A push downloads/micrec.dex /data/local/tmp/ >/dev/null
$A shell "cmd media_session volume --stream 3 --set 8 >/dev/null; (cd /data/local/tmp; CLASSPATH=/data/local/tmp/micrec.dex timeout 9 app_process / MicRec x /data/local/tmp/mic.raw >/dev/null 2>&1) & sleep 2; for o in CONTROL_AUDIO CONTROL_AUDIO_PARTIAL; do cmd appops set $S \$o allow; done; am start -n $S/com.samsung.android.app.musiclibrary.ui.player.soundplayer.SoundPlayerActivity -a android.intent.action.VIEW -d file:///sdcard/Music/pad3_tiny.wav -t audio/x-wav >/dev/null; sleep 3; am force-stop $S; wait"
$A pull /data/local/tmp/mic.raw downloads/mic.raw | tail -1; python scripts/mic.py; rm -f downloads/mic.raw
$A shell "rm -f /data/local/tmp/mic.raw /sdcard/Music/pad3_tiny.wav; cmd media_session volume --stream 3 --set 1 >/dev/null; for s in 1 2 3 4 5; do cmd media_session volume --stream \$s --get 2>/dev/null | grep 'volume is'; done; input keyevent KEYCODE_HOME"
bash scripts/q.sh 6 <<< 'sleep 2; echo "amp starts $(dmesg | grep -c "aw882xx_start_pa: start success") fails $(dmesg | grep -ciE "aw882xx.*(start fail|start failed|clip|over.?temp)"), on now $(tinymix -D 0 2>/dev/null | grep -E "aw_dev_[0-9]_switch" | grep -vc Disable)"'
