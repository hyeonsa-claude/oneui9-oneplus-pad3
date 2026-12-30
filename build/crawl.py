# crawl.py [category regex]: walk Settings as a user would: every category, every row in it, every switch on each page
import sys,re,time,os
src=open('scripts/swtest.py',encoding='utf8').read(); args=sys.argv[1:]; exec(src[:src.index("sh('svc power")])
NOROW=re.compile(r'sign in|account|reset|galaxy ai|intelligence|emergency|erase|passkey|legal|developer|factory|autofill|passwords|software update|download and install|smart ?things|find my|google|location|lock screen and|biometr|fingerprint|face rec|usb|contact us|tips|remote support|samsung cloud|back up|transfer|quick share|install|permission|agree|about tablet|user manual|private|restart|power off|clean now|optimi[sz]e',re.I)
TAP='input tap %d %d; sleep 1.1'
def pkg(): m=re.search(r'mCurrentFocus=.* (\S+?)/(\S+?)}',sh('dumpsys window | grep mCurrentFocus')); return m.groups() if m else ('?','?')
def titles(r,lo,hi):
    o=[]
    for n in r.iter('node'):
        rid=n.get('resource-id','')
        if n.get('text') and rid.endswith(('id/title','icon_title','id/home_title','id/preference_title','id/text_title')):
            x,y=mid(n)
            if lo<x<hi and 150<y<2260: o.append((n.get('text').strip(),x,y))
    return o
def crash(): return sh('logcat -b crash -d | grep "Process: "; logcat -b crash -c').strip().replace('\n',' ')[-160:]
def switches(where,r,seen):
    ok=0
    for lab,x,y,c,e in rows(r):
        if lab in seen or not 150<y<2300: continue
        seen.add(lab)
        if SKIP.search(lab): log(where,'SWITCH',lab,'skipped'); continue
        if e!='true': log(where,'SWITCH',lab,'greyed out'); continue
        sh(TAP%(x,y)); a=find(lab)
        if a in('gone',None): sh('input keyevent KEYCODE_BACK; sleep 1'); b=find(lab); log(where,'SWITCH',lab,'opened a dialog or page, then %s -> %s'%(c,b)); 
        else:
            sh(TAP%(x,y)); b=find(lab)
            if b in('gone',None): sh('input keyevent KEYCODE_BACK; sleep 1'); b=find(lab)
            if a!=c and b==c: ok+=1
            else: log(where,'SWITCH',lab,'PROBLEM %s -> %s -> %s'%(c,a,b))
        if b in('gone',None): return ok,False
    return ok,True
def log(*a): print(' | '.join(map(str,a)),flush=True)
def home(cat):
    sh('am force-stop com.android.settings; input keyevent KEYCODE_HOME; am start -f 0x10008000 -a android.settings.SETTINGS >/dev/null; sleep 1.5')
    for _ in range(5):
        r=dump(); h=[t for t in titles(r,0,1290) if t[0]==cat] if r is not None else []
        if h: sh(TAP%h[0][1:]+'; sleep .5'); return True
        sh('input swipe 700 1900 700 800 350; sleep .7')
def page(where,cat=None):
    seen=set(); rowsv={}; tot=0; last=''; n=0
    for i in range(8):
        r=dump()
        if r is None: break
        for t in titles(r,1290,3400): rowsv.setdefault(t[0],i)
        k,alive=switches(where,r,seen); tot+=k
        if not alive: break
        s=' '.join(x[0] for x in titles(r,1290,3400))
        if s==last: break
        last=s; sh('input swipe 2340 1950 2340 750 350; sleep 0.7')
    c=crash(); log(where,'items: '+' / '.join(rowsv),'switches ok %d'%tot,'crash: '+(c or 'none')); return rowsv
sh('svc power stayon usb; input keyevent KEYCODE_WAKEUP; wm dismiss-keyguard; logcat -b crash -c; am force-stop com.android.settings; input keyevent KEYCODE_HOME; am start -f 0x10008000 -a android.settings.SETTINGS >/dev/null; sleep 2')
cats=[]
for _ in range(5):
    for t in titles(dump(),0,1290):
        if t[0] not in cats: cats.append(t[0])
    sh('input swipe 700 1900 700 800 350; sleep .7')
log('CATEGORIES',cats)
for cat in cats:
    if args and not re.search(args[0],cat): continue
    if len(args)>1 and re.search(args[1],cat): continue
    if NOROW.search(cat): log(cat,'not opened'); continue
    if not home(cat): log(cat,'NOT FOUND'); continue
    p=pkg(); rv=page(cat)
    for row,i in rv.items():
        if NOROW.search(row): log(cat,row,'not opened'); continue
        if not home(cat): break
        for _ in range(i): sh('input swipe 2340 1950 2340 750 350; sleep 0.6')
        r=dump(); h=[t for t in titles(r,1290,3400) if t[0]==row] if r is not None else []
        if not h: log(cat,row,'row not reached'); continue
        b0=' '.join(x[0] for x in titles(r,1290,3400)); sh(TAP%(min(h[0][1],1700),h[0][2])+'; sleep .5'); q=pkg(); r2=dump()
        if q[0]=='?' : log(cat,row,'no window','crash: '+(crash() or 'none')); continue
        if r2 is not None and ' '.join(x[0] for x in titles(r2,1290,3400))==b0 and q==p: log(cat,row,'nothing opened (inline item)','crash: '+(crash() or 'none')); continue
        if q[0] not in('com.android.settings','com.samsung.android.lool'): log(cat,row,'opens '+q[0],'crash: '+(crash() or 'none')); continue
        page(cat+' > '+row)
log('DONE')
