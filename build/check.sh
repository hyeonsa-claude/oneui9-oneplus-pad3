# after build 12 boots: amp lock, 8.24 config, camera patch, pen, crashes
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
for i in $(seq 1 90); do [ "$(timeout 4 $A shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break; sleep 1; done
$A shell 'getprop ro.build.display.id; getprop ro.product.system.model; uptime'
bash scripts/q.sh 12 <<'E'
touch /dev/pad3hold
echo "amps enabled in live config: $(grep -cE 'aw_dev_[0-9]_switch" value="Enable' /odm/etc/mixer_paths.xml)"
echo "8_24 lines: $(grep -c FIXED_Q_8_24 /odm/etc/audio/audio_module_config_primary.xml)"
md5sum /system/priv-app/SamsungCamera/SamsungCamera.apk; echo "pen $(cat /proc/touchpanel/pencil_connected)"; echo "audioserver $(getprop init.svc.audioserver)"
echo "amp starts: $(dmesg | grep -ciE 'aw.*start(ed)? (success|ok)')"
E
$A shell 'logcat -b crash -d > /data/local/tmp/c.txt; grep -E "Process:|>>> " /data/local/tmp/c.txt | sort | uniq -c; echo "crash check done"'
