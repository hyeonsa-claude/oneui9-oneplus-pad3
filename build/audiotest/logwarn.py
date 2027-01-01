# logwarn.py <logcat file> [top]: group W/E/F lines by tag and normalised text; addresses, numbers and e-mails are masked
import re,sys,collections as C
c=C.Counter(); tags=C.Counter(); span=[None,None]; n=C.Counter()
for l in open(sys.argv[1],encoding='utf-8-sig',errors='replace'):
    m=re.match(r'(\d\d-\d\d \d\d:\d\d:\d\d)\S*\s+(?:\S+\s+)?\d+\s+\d+ ([VDIWEF]) (.*?)\s*: (.*)',l)
    if not m: continue
    t,p,g,x=m.groups(); span[0]=span[0] or t; span[1]=t; n[p]+=1
    if p not in 'WEF': continue
    x=re.sub(r'\S+@\S+\.\w+','<mail>',x); x=re.sub(r'([0-9A-Fa-fXx*]{2}:){3,}\S+','<addr>',x); x=re.sub(r'0x[0-9a-fA-F]+|[0-9a-f]{8,}|\d+','N',x)[:150]
    c[(p,g,x)]+=1; tags[(p,g)]+=1
print('span',span,'levels',dict(n)); k=int(sys.argv[2]) if len(sys.argv)>2 else 90
for (p,g,x),v in c.most_common(k): print(v,p,g,'|',x)