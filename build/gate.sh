# gate.sh <dry|live>: plays tiny.wav (-45 dBFS), checks the running signal is a clean, quiet tone, and only for "live"
# switches ONE amplifier on for 1 s. The re-lock is armed on the tablet before the amp is switched on.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; S=com.samsung.android.app.soundpicker
end(){ $A shell "am force-stop $S; cmd media_session volume --stream 3 --set 0 >/dev/null; rm -f /sdcard/Music/pad3_tiny.wav; for o in CONTROL_AUDIO CONTROL_AUDIO_PARTIAL; do cmd appops set $S \$o foreground; done"; }
trap end EXIT; rm -rf downloads/fmq; $A push ${WAV:-downloads/tiny1k.wav} /sdcard/Music/pad3_tiny.wav | tail -1
$A shell "for o in CONTROL_AUDIO CONTROL_AUDIO_PARTIAL; do cmd appops set $S \$o allow; done; cmd media_session volume --stream 3 --set 15 >/dev/null; am start -n $S/com.samsung.android.app.musiclibrary.ui.player.soundplayer.SoundPlayerActivity -a android.intent.action.VIEW -d file:///sdcard/Music/pad3_tiny.wav -t audio/x-wav >/dev/null"
sleep 3; bash scripts/q.sh 25 < scripts/fmq.sh; $A pull /data/local/tmp/fmq downloads/fmq | tail -1
python scripts/quietgate.py || { echo "GATE: signal not clean and quiet, amplifier stays locked"; exit 1; }
[ "$1" = live ] || { echo "DRY RUN: amplifier not switched on"; exit 0; }
{ echo "L='${2:-0}'"; cat <<'X'
# each listed amp alone, 1 s on, 2 s pause; every switch-on is preceded by its own armed re-lock
g(){ tinymix -D 0 2>/dev/null | grep -E "aw_dev_[0-9]_switch" | grep -vc Disable; }
off(){ for t in 1 2 3; do for d in 0 1 2 3 5 6; do tinymix -D 0 aw_dev_${d}_switch Disable >/dev/null 2>&1; done; sleep 0.2; done; [ "$(g)" = 0 ] || setprop ctl.stop audioserver; }
for n in $L; do
 [ "$(g)" = 0 ] && [ "$(getprop init.svc.audioserver)" = running ] || { echo "not locked, stopping"; setprop ctl.stop audioserver; break; }
 ( sleep 1; off ) & 
 tinymix -D 0 aw_dev_${n}_switch Enable; c=$(g); wait; echo "amp $n: on $c, after $(g)"; sleep 1
done; echo "enabled at end: $(g), audioserver $(getprop init.svc.audioserver), amp starts: $(dmesg | grep -c 'aw882xx_start_pa: start success')"
X
} | bash scripts/q.sh 30
