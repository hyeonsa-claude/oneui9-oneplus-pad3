cd /data/local/tmp; m=02:00:00:00:00:01; L=0x20000000; id=1
zz(){ echo "$1: $(CLASSPATH=autest.dex timeout 12 app_process / AuTest zero 2 0 800 2>&1 | grep -oE 'route [a-z0-9]+')"; }
role(){ CLASSPATH=role.dex app_process / RoleTest $id "$@" 2>&1 | tail -1; }
CLASSPATH=autest.dex app_process / AuTest conn $L 1 0x0 $m | tail -1
role $L $m; zz "headset chosen (voice chat)"; role 0; zz "choice given up (leave tone)"
role 0x2 ""; zz "speaker chosen by the app"; role 0; zz "choice given up again"
CLASSPATH=autest.dex app_process / AuTest conn $L 0 0x0 $m | tail -1; zz "headset gone"
dumpsys media.audio_policy | grep -A4 "Device role per product strategy"