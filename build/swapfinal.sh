# swapfinal.sh <final|finaldbg> <part...>: from running One UI (adb) or fastbootd, replace the named parts; user data stays
set -e; T=./tools/platform-tools-dl/platform-tools; F=$T/fastboot.exe; S=$1; shift; D=/d/oneui_port/$S
for p in "$@"; do ( [ "$(sha256sum $D/$p.img | cut -d' ' -f1)" = "$(cut -d' ' -f1 $D/$p.sha)" ] && echo "ok $p" || echo "bad $p" ) & done > downloads/swap.chk; wait; cat downloads/swap.chk; ! grep -q bad downloads/swap.chk; [ "$(grep -c ok downloads/swap.chk)" = $# ]
timeout 5 $T/adb.exe reboot fastboot 2>/dev/null || true
for i in $(seq 1 40); do [ "$(timeout 5 $F getvar is-userspace 2>&1 | head -1 | tr -d '\r')" = "is-userspace: yes" ] && break; sleep 2; done; echo "$(date +%T) fastbootd"
[ "$i" -lt 40 ]; sleep 4; for p in "$@"; do $F flash ${p}_a D:/oneui_port/$S/$p.img > downloads/flash_$p.log 2>&1 || { sleep 4; $F flash ${p}_a D:/oneui_port/$S/$p.img > downloads/flash_$p.log 2>&1; } || { cat downloads/flash_$p.log; echo "FAILED $p, not restarting"; exit 1; }; tail -1 downloads/flash_$p.log; done
$F getvar slot-successful:a 2>&1 | head -1; $F reboot 2>&1 | tail -1; echo "$(date +%T) restarted"
