# dolbytest.sh: speakers locked (nothing audible), quiet tone playing, level of the mixer output with Dolby off and on
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; S=com.samsung.android.app.soundpicker
bash scripts/q.sh 15 <<'Q'
T=/data/local/tmp/pad3q/mixlock.xml; sed -E '/aw_dev_[0-9]_switch/s/value="Enable"/value="Disable"/' /odm/etc/mixer_paths.xml > $T; chmod 644 $T; chcon u:object_r:vendor_configs_file:s0 $T
setprop ctl.stop audioserver; sleep 0.5; nsenter -t 1 -m -- mount --bind $T /odm/etc/mixer_paths.xml; kill $(pidof audiohalservice.qti); sleep 3; setprop ctl.start audioserver; sleep 3
echo "locked: enables left $(nsenter -t 1 -m -- grep -cE 'aw_dev_[0-9]_switch" value="Enable"' /odm/etc/mixer_paths.xml), audioserver $(getprop init.svc.audioserver)"; dmesg | grep -c 'aw882xx_start_pa: start success' > /data/local/tmp/pad3q/n0
Q
$A push downloads/fxset.dex /data/local/tmp/ >/dev/null; $A push ${WAV:-downloads/tiny1k.wav} /sdcard/Music/pad3_tiny.wav | tail -1 | cut -c1-60
fx(){ $A shell "CLASSPATH=/data/local/tmp/fxset.dex app_process / FxSet $*" | cut -c1-120; }
for m in "g_effect_dolby_enable=0" "g_effect_dolby_enable=1 g_effect_dolby_profile=1" "g_effect_dolby_enable=0"; do fx $m
 $A shell "for o in CONTROL_AUDIO CONTROL_AUDIO_PARTIAL; do cmd appops set $S \$o allow; done; cmd media_session volume --stream 3 --set 15 >/dev/null; am start -n $S/com.samsung.android.app.musiclibrary.ui.player.soundplayer.SoundPlayerActivity -a android.intent.action.VIEW -d file:///sdcard/Music/pad3_tiny.wav -t audio/x-wav >/dev/null"; sleep 2.5
 rm -rf downloads/fmq; bash scripts/q.sh 25 < scripts/fmq.sh >/dev/null; $A pull /data/local/tmp/fmq downloads/fmq >/dev/null; echo "[$m]"; python scripts/quietgate.py | tail -4; $A shell "am force-stop $S"; done
$A shell "cmd media_session volume --stream 3 --set 0 >/dev/null; rm -f /sdcard/Music/pad3_tiny.wav /data/local/tmp/fxset.dex"
bash scripts/q.sh 5 <<< 'echo "amp starts before $(cat /data/local/tmp/pad3q/n0) after $(dmesg | grep -c "aw882xx_start_pa: start success")"; logcat -d | grep -iE "dolby|dax" | grep -v "adbd\|media.codec" | tail -12 | cut -c1-170'
