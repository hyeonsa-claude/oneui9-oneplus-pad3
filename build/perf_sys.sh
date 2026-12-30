# perf_sys.sh <tag>: display modes, refresh behaviour, CPU/GPU limits, scheduler and power settings; read only except one screen wake and scrolling Settings
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell 'P=/data/local/tmp/pd.txt; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; am start -a android.settings.SETTINGS >/dev/null; sleep 2
echo "== cpu"; for p in /sys/devices/system/cpu/cpufreq/policy*; do echo "$p gov=$(cat $p/scaling_governor 2>&1) min=$(cat $p/scaling_min_freq 2>&1) max=$(cat $p/scaling_max_freq 2>&1) hwmax=$(cat $p/cpuinfo_max_freq 2>&1)"; done; cat /sys/devices/system/cpu/online
echo "== gpu"; for f in max_gpuclk devfreq/max_freq devfreq/min_freq devfreq/governor gpu_model thermal_pwrlevel; do echo "$f $(cat /sys/class/kgsl/kgsl-3d0/$f 2>&1)"; done
echo "== refresh"; dumpsys SurfaceFlinger > $P; grep -iE "refresh-rate|activeMode|active mode|renderRate|DisplayModePolicy|primaryRanges|appRequestRanges|vsyncRate" $P | head -14 | cut -c1-260
settings list system | grep -iE "refresh|frame_rate"; settings list secure | grep -iE "refresh_rate"
for i in 1 2 3; do input swipe 2500 1900 2500 700 250; dumpsys SurfaceFlinger > $P; grep -m2 -oE "activeMode=[^,}]*|refresh-rate *: *[0-9.]+|renderRate=[0-9.]+ Hz" $P | tr "\n" " "; done; echo
echo "== gfx"; pk=$(dumpsys window | grep mCurrentFocus | grep -oE "com\.[a-z.]+/" | tr -d /); dumpsys gfxinfo $pk reset >/dev/null; for i in 1 2 3 4 5 6; do input swipe 2500 1900 2500 700 220; input swipe 2500 700 2500 1900 220; done; dumpsys gfxinfo $pk > $P; grep -E "Total frames|Janky frames:|50th|90th|95th|99th|Pipeline" $P | head -9
echo "== mem/thermal"; grep -E "MemAvail|SwapTotal|SwapFree" /proc/meminfo; dumpsys thermalservice > $P; grep -E "Thermal Status" $P; grep -A14 "Current temperatures" $P | grep -E "SKIN|CPU|BATTERY" | head -4 | cut -c1-110; rm -f $P' > downloads/perf_$1.txt 2>&1; cat downloads/perf_$1.txt
