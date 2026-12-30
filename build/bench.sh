# bench.sh <tag>: CPU and GPU benchmarks with the real clock limits sampled under load -> downloads/bench_<tag>.txt
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; T=/data/local/tmp
$A push scripts/bench/cpu scripts/bench/gpu scripts/ktune.dev.sh $T/ >/dev/null; $A shell "chmod 755 $T/cpu $T/gpu; svc power stayon usb; input keyevent KEYCODE_WAKEUP"
{ $A shell 'getprop ro.build.display.id; dumpsys battery | grep -E "level|temperature"'
$A shell "cd $T; (for i in 1 2 3 4 5 6 7 8 9 10 11 12; do echo \"clk \$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq /sys/devices/system/cpu/cpufreq/policy6/scaling_cur_freq /sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq | tr '\n' ' ') gpu \$(cat /sys/class/kgsl/kgsl-3d0/gpuclk 2>/dev/null)\"; sleep 2; done) > clk.txt & ./cpu; ./gpu; wait; cat clk.txt; dumpsys battery | grep temperature"; } | tr -d '\r' > downloads/bench_$1.txt 2>&1
$A shell sh $T/ktune.dev.sh 2>/dev/null | tr -d '\r' | sort > downloads/ktune_$1.txt; $A shell rm -f $T/clk.txt $T/ktune.dev.sh; cat downloads/bench_$1.txt; wc -l downloads/ktune_$1.txt
