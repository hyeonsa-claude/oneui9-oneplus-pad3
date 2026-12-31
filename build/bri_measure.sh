# bri_measure.sh: step the brightness slider and read the panel level (diagnostic build only)
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A shell 'input keyevent WAKEUP; wm dismiss-keyguard; settings put system screen_off_timeout 600000; settings put system screen_brightness_mode 0'
( bash scripts/q.sh 40 <<'E'
for i in $(seq 1 110); do echo "$(date +%s%N | cut -c1-12) $(cat /sys/class/backlight/panel0-backlight/brightness)"; sleep 0.2; done
E
) > downloads/bl.txt &
$A shell 'sleep 2; for v in 0 3 10 30 60 100 128 160 200 230 255; do settings put system screen_brightness $v; sleep 1.5; echo "$(date +%s%N | cut -c1-12) $v"; done; settings put system screen_brightness 65; settings put system screen_brightness_mode 1' | tr -d '\r' > downloads/sl.txt
wait; python -I - <<'P'
L=[tuple(map(int,l.split())) for l in open('downloads/bl.txt') if len(l.split())==2]
T=[(0,0),(400,51.89),(800,129.2),(1200,264.6),(1600,496.16),(2000,875.79),(2047,930)]
def n(x):
    for (a,b),(c,d) in zip(T,T[1:]):
        if a<=x<=c: return b+(d-b)*(x-a)/(c-a)
for l in open('downloads/sl.txt'):
    t,v=map(int,l.split()); p=[b for a,b in L if a<=t]; print('slider',v,'level',p[-1] if p else '?','about',round(n(p[-1])) if p else '?','nits')
P
