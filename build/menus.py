# menus.py: read every visible title and summary of the main settings menus (no taps except scrolling)
import subprocess,re,time,xml.etree.ElementTree as ET
A='./tools/platform-tools-dl/platform-tools/adb.exe'
def sh(c): return subprocess.run([A,'shell',c],capture_output=True,timeout=30).stdout.decode('utf8','replace')
import sys; P=sys.argv[1:]
for a in P:
    o=sh('am force-stop com.android.settings; am start -a %s 2>&1; sleep 1.8'%a)
    if 'Error' in o or 'Exception' in o: print('##',a,'| does not open'); continue
    print('##',a,sh('dumpsys window | grep mCurrentFocus').strip()[-90:]); seen=[]
    for _ in range(8):
        x=sh('uiautomator dump /data/local/tmp/m.xml >/dev/null 2>&1; cat /data/local/tmp/m.xml; rm -f /data/local/tmp/m.xml'); i=x.find('<?xml')
        try: r=ET.fromstring(x[i:x.rindex('>')+1])
        except Exception: break
        new=[n.get('text') for n in r.iter('node') if n.get('text') and n.get('text') not in seen]
        if not new: break
        seen+=new; sh('input swipe 2340 1950 2340 750 350; sleep 0.8')
    print('  '+' / '.join(t[:70].replace('\n',' ') for t in seen),flush=True)
