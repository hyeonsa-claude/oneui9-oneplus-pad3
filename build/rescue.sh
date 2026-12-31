# rescue.sh: wait for the tablet in any mode, save the crash log, then put the last good system_ext (v1.2) back; user data stays
export MSYS_NO_PATHCONV=1; T=./tools/platform-tools-dl/platform-tools; A=$T/adb.exe; F=$T/fastboot.exe
for i in $(seq 1 1200); do
 if [ "$(timeout 3 $A get-state 2>/dev/null | tr -d '\r')" = device ]; then echo "$(date +%T) adb"; timeout 20 $A shell 'uptime; logcat -d -b crash,system,main *:E' > downloads/crash1.txt 2>&1; timeout 15 $A shell 'dumpsys dropbox --print system_server_crash' > downloads/crash2.txt 2>&1; echo "$(date +%T) saved $(wc -c < downloads/crash1.txt)"; break; fi
 if timeout 3 $F devices | grep -q fastboot; then echo "$(date +%T) fastboot"; timeout 5 $F getvar is-userspace 2>&1 | grep -q yes || timeout 5 $F reboot fastboot 2>&1 | tail -1; break; fi
 sleep 1; done
timeout 200 bash scripts/swapfinal.sh final system_ext
