# round.sh <dbg|"">: build system_ext, install it with data kept, wait for the start
export WSL_UTF8=1 MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; R=$(wsl.exe -d Ubuntu -- wslpath -a "$(cygpath -m "$PWD")/scripts" | tr -d '\r')
timeout 200 wsl.exe -d Ubuntu -u root -- bash "$R/extfinal.sh" "$R" $1 < /dev/null | tee downloads/ef.log; grep -q 'DONE system_ext' downloads/ef.log || exit 1
[ "$2" = build ] && exit 0
timeout 110 bash scripts/swapfinal.sh final$1 system_ext || exit 1
for i in $(seq 1 60); do [ "$(timeout 3 $A shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && { P=$($A shell pidof system_server | tr -d '\r'); sleep 25; Q=$(timeout 5 $A shell pidof system_server 2>/dev/null | tr -d '\r'); [ -n "$P" ] && [ "$P" = "$Q" ] && { echo "UP $(date +%T) system stayed up"; exit 0; }; echo "RESTARTING: system_server $P -> $Q, run scripts/rescue.sh"; exit 1; }; sleep 1; done; echo "NOT UP"; exit 1
