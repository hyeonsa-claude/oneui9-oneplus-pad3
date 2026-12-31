# play pure zeros while a pretend headset is registered and show where the audio system sends them (no sound anywhere)
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; $A push downloads/btconn.dex downloads/zeroout.dex /data/local/tmp/ >/dev/null 2>&1
$A shell 'cd /data/local/tmp; cn(){ CLASSPATH=/data/local/tmp/btconn.dex timeout 10 app_process / BtConn "$@"; }; m=$(printf "02%s" ":00:00:00:00"):01
for t in "0x20000000 0x0 LE" "0x80 0x200000 A2DP" "0 0 none"; do set -- $t; logcat -c; [ $3 = none ] || echo "== $3 connect $(cn $1 1 $2 $m)"
[ $3 = none ] && echo "== after disconnect (should be the speaker)"
(CLASSPATH=/data/local/tmp/zeroout.dex timeout 12 app_process / ZeroOut 1 0 0 2>&1 | tail -2 | tr "\n" " ") & sleep 2; dumpsys media.audio_flinger | grep -E "Output devices?:|Standby: no" | sort | uniq -c; wait
[ $3 = none ] || echo "disconnect $(cn $1 0 $2 $m)"
logcat -d | grep -E "createAudioPatch returned|changing device to|PAL.*(fail|nvalid)|AHAL.*(fail|rror)|F DEBUG" | sed -E "s/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<addr>/g; s/^.{33}//" | cut -c1-190 | sort | uniq -c | sort -rn | head -16; done; rm -f btconn.dex zeroout.dex'
