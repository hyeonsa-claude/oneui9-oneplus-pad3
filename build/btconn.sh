# register pretend LE Audio, A2DP and USB headsets and a cast target with the audio policy, silently; prints answer (0 = accepted) and what the audio HAL said
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A push downloads/btconn.dex /data/local/tmp/btconn.dex >/dev/null 2>&1
$A shell 'logcat -c; cn(){ CLASSPATH=/data/local/tmp/btconn.dex timeout 10 app_process / BtConn "$@" 2>&1 | head -3; }
m=$(printf "02%s" ":00:00:00:00"):01
for t in "0x20000000 0x0 LE $m" "0x80 0x200000 A2DP $m" "-1610612736 0x0 LEmic $m" "0x4000000 0x0 USB card=1;device=0" "0x8000 0x0 CAST 0"; do set -- $t
echo "== $3 connect $(cn $1 1 $2 "$4") | disconnect $(cn $1 0 $2 "$4")"; done; rm -f /data/local/tmp/btconn.dex
P="$(pidof audioserver) $(pidof audiohalservice.qti)"; echo "pids $P"; sleep 1
logcat -d | grep -E "connected [01] port|xternalDevice|createAudioPatch returned|could not find HW|avc.*audio|F DEBUG|is not found" | sed -E "s/([0-9A-Fa-f]{2}:){5}[0-9A-Fa-f]{2}/<addr>/g; s/mac: \[[^]]*\]/mac/" | cut -c1-260 | sort -k5 | uniq -c -f4 | head -60'
