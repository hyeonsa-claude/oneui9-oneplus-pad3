# fullcheck.sh: non-interactive functional probe, one line per item: OK / BAD / INFO. Never presses consent, never shows user data.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
cat > downloads/fc.dev.sh <<'D'
T=/data/local/tmp/fc.t; unalias -a; p(){ echo "$1 | $2 | $3"; }; t(){ if [ "$3" = "$4" ]; then p OK "$1" "$2"; else p BAD "$1" "$2 (want $4, got $3)"; fi; }
ge(){ if [ "${3:-0}" -ge "$4" ] 2>/dev/null; then p OK "$1" "$2 $3"; else p BAD "$1" "$2 $3 < $4"; fi; }
t 부팅 "부팅 완료" "$(getprop sys.boot_completed)" 1
t 신원 "모델" "$(getprop ro.product.model)" SM-X710
t 신원 "제조사" "$(getprop ro.product.manufacturer)" samsung
t 언어 "언어" "$(getprop ro.csc.sales_code)" KOO
t 보안 "SELinux" "$(getenforce)" Enforcing
t 보안 "데이터 암호화" "$(getprop ro.crypto.state)" encrypted
t 시간 "시간대" "$(getprop persist.sys.timezone)" Asia/Seoul
service list > $T; ge 서비스 "시스템 서비스 수" "$(wc -l < $T)" 300
for s in SurfaceFlinger activity package window input_method display audio media.camera sensorservice wifi bluetooth_manager usb power thermalservice battery notification fingerprint face lock_settings vibrator_manager uwb nfc location media_projection print companiondevice; do grep -qE "[0-9]+[[:space:]]+$s:" $T && echo "INFO | 서비스 | $s 있음" || echo "INFO | 서비스 | $s 없음"; done | sort | awk -F'|' '{print}' | grep 없음
dumpsys sensorservice > $T; n=$(grep -cE '^0x[0-9a-f]+\)' $T); ge 센서 "센서 수" "$n" 10
for s in accelerometer gyroscope light magnetic_field gravity rotation_vector; do grep -q "android.sensor.$s" $T && p OK 센서 "$s" || p INFO 센서 "$s 없음"; done
dumpsys media.camera > $T 2>/dev/null; t 카메라 "카메라 수" "$(grep -m1 -oE 'Number of camera devices: [0-9]+' $T | grep -oE '[0-9]+$')" 2
dumpsys SurfaceFlinger > $T; p INFO 화면 "$(grep -m1 -oE 'activeMode=\{[^}]*' $T | grep -oE 'resolution=[0-9x]+|vsyncRate=[0-9.]+ Hz' | tr '\n' ' ')"
grep -qiE 'HDR10|hdr10' $T && p OK 화면 HDR || p INFO 화면 "HDR 표시 없음"
settings get system screen_brightness | sed 's/^/INFO | 화면 | 밝기 /'
ge 메모리 "여유 MB" "$(awk '/MemAvail/{print int($2/1024)}' /proc/meminfo)" 4000
ge 메모리 "압축 스왑 MB" "$(awk '/SwapTotal/{print int($2/1024)}' /proc/meminfo)" 8000
ge 저장소 "남은 MB" "$(df -k /data | awk "END{print int(\$4/1024)}")" 5000
dumpsys thermalservice > $T 2>&1; t 온도 "과열 단계" "$(grep -m1 -oE 'Thermal Status: [0-9]+' $T | grep -oE '[0-9]+')" 0
dumpsys battery > $T; p INFO 배터리 "$(grep -E '^  (level|temperature|voltage|health):?' $T | tr -s ' ' | tr '\n' ' ')"
grep -qE 'mSavedBatteryAsoc: [0-9]+' $T && p OK 배터리 "수명 값 $(grep -oE 'mSavedBatteryAsoc: [0-9]+' $T)" || p INFO 배터리 "$(grep mSavedBatteryAsoc $T)"
cmd wifi status > $T; grep -q 'Wifi is enabled' $T && p OK 와이파이 "켜짐" || p BAD 와이파이 "꺼짐"; grep -q 'connected to' $T && p OK 와이파이 "연결됨" || p INFO 와이파이 "연결 안 됨"
cmd wifi start-scan >/dev/null; sleep 4; ge 와이파이 "검색된 공유기" "$(cmd wifi list-scan-results | tail -n +2 | wc -l)" 1
ping -c 2 -W 2 8.8.8.8 >/dev/null 2>&1 && p OK 인터넷 "핑 응답" || p INFO 인터넷 "연결 없음"
dumpsys bluetooth_manager > $T; grep -qE 'State: +ON|state: ON' $T && p OK 블루투스 "켜짐" || p BAD 블루투스 "꺼짐"
dumpsys input > $T; for d in touchpanel touchpanel_pen gpio-keys pmic_pwrkey; do grep -qE ": $d\$" $T && p OK 입력 "$d" || p BAD 입력 "$d 없음"; done
if grep -q 'Stylo 2 Keyboard' $T; then grep -A3 'Stylo 2 Keyboard' $T | grep -q ALPHAKEY && p BAD 펜 "외장 키보드로 인식됨" || p OK 펜 "연결됨, 키보드로 인식 안 됨"; else p INFO 펜 "연결 안 됨"; fi
dumpsys audio > $T 2>/dev/null; grep -qi 'speaker' $T && p OK 소리 "스피커 경로"; cmd media.audio_policy 2>/dev/null | head -1 >/dev/null
for k in com.samsung.android.honeyboard com.google.android.gms com.android.vending com.sec.android.app.launcher com.samsung.android.app.notes com.google.android.webview com.sec.android.gallery3d com.sec.android.app.myfiles com.samsung.android.bixby.agent com.samsung.android.smartsuggestions; do pm path $k >/dev/null 2>&1 && p OK 앱 "$k" || p INFO 앱 "$k 없음"; done
t 키보드 "기본 키보드" "$(settings get secure default_input_method | cut -d/ -f1)" com.samsung.android.honeyboard
ps -A -o STAT,NAME | awk '$1 ~ /^Z/' > $T; t 프로세스 "좀비 프로세스" "$(wc -l < $T)" 0
getprop | grep -E 'init.svc\.[^]]*\]: \[restarting' > $T; t 프로세스 "재시작 반복 서비스" "$(wc -l < $T)" 0; cat $T
t 충돌 "충돌 수" "$(logcat -b crash -d | grep -c 'Process:\|>>> ')" 0
rm -f $T
D
$A push downloads/fc.dev.sh /data/local/tmp/fc.sh >/dev/null; $A shell 'sh /data/local/tmp/fc.sh; rm -f /data/local/tmp/fc.sh' | tr -d '\r' > downloads/fullcheck.txt
grep -vE '^OK' downloads/fullcheck.txt; echo "OK $(grep -c '^OK' downloads/fullcheck.txt) / BAD $(grep -c '^BAD' downloads/fullcheck.txt)"
