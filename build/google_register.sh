# google_register.sh: after a clean install the first Google check-in runs before Wi-Fi is up and then waits 2 h; until then push messages fail.
# Run once with Wi-Fi connected. Prints "id set: 1" when registered.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell am force-stop com.google.android.gms
bash scripts/q.sh 6 <<< 'P=/data/data/com.google.android.gms/shared_prefs/com.google.android.gms.checkin.internal; rm -f $P.network_backoff_shared_pref_name.xml $P.high_frequency_backoff_shared_pref_name.xml $P.checkin_scheduled_checkin_storage.xml $P.package_rate_limit_backoff_shared_pref_name.xml'
sleep 4; $A shell 'am broadcast -a android.server.checkin.CHECKIN_NOW -p com.google.android.gms | tail -1'; sleep 14
bash scripts/q.sh 6 <<< 'echo "id set: $(grep -cE "android_id|androidId|lastCheckinSuccessTime" /data/data/com.google.android.gms/shared_prefs/Checkin.xml | sed "s/^[1-9].*/1/")"'
