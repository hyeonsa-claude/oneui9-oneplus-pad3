# leroute.sh: register a made-up headset (no link, no sound) and see where zeros of each usage go; 2 = voice call, 1 = media, 13 = touch sounds
cd /data/local/tmp; export CLASSPATH=/data/local/tmp/autest.dex; m=02:00:00:00:00:01
t(){ for u in 2 3 1 13; do timeout 12 app_process / AuTest zero $u 0 800 2>&1 | grep -oE "usage [0-9]+|route [a-z0-9]+|head [0-9]+ of [0-9]+|underruns [0-9]+|error.*" | tr "\n" " "; echo; done; }
echo "== nothing connected"; t
for d in "0x20000000 0x0 LE" "0x80 0x200000 A2DP"; do set -- $d
echo "== $3 $(app_process / AuTest conn $1 1 $2 $m 2>&1 | tail -1)"; t; echo "$(app_process / AuTest conn $1 0 $2 $m 2>&1 | tail -1)"; done
echo "== after disconnect"; t; pidof audioserver audiohalservice.qti