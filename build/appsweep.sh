# appsweep.sh: start each Samsung app, keep a small screenshot, count crashes. Never presses anything.
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe; mkdir -p downloads/apps; rm -f downloads/apps/*.png
$A shell 'svc power stayon usb; cmd window user-rotation lock 1; logcat -b crash -c; input keyevent 224; wm dismiss-keyguard; input keyevent 3'
for p in ${@:-$(tr -d '\r' < scripts/seclist.txt)}; do
 $A shell "a=\$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER $p | tail -1); am start -W -n \$a 2>&1 </dev/null | grep -E 'TotalTime|Error' | tr '\n' ' '; sleep 1.5; dumpsys window > /data/local/tmp/w; grep mCurrentFocus /data/local/tmp/w | sed 's/.*u0 //'; rm /data/local/tmp/w" < /dev/null | tr -d '\r' | sed "s/^/$p | /"
 $A exec-out screencap -p < /dev/null > downloads/apps/$p.png; $A shell "input keyevent 3; am force-stop $p" </dev/null; done
$A shell 'logcat -b crash -d | grep -E "Process:|>>> " | sort | uniq -c; echo crashcheck'
python -I - <<'P'
from PIL import Image,ImageDraw; import glob,os
f=sorted(glob.glob('downloads/apps/*.png')); W,H=560,396; n=4; c=Image.new('RGB',(W*n,(H+18)*((len(f)+n-1)//n)),'black'); d=ImageDraw.Draw(c)
for k,p in enumerate(f):
    i=Image.open(p).convert('RGB'); i.thumbnail((W,H)); x,y=W*(k%n),(H+18)*(k//n); c.paste(i,(x,y+18)); d.text((x+4,y+3),os.path.basename(p)[:-4],fill='white')
c.save('downloads/apps_sheet.png')
P
