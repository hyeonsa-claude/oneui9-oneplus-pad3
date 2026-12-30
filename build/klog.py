# klog.py <bugreport.zip>: split the kernel log out of a bug report and count its messages by shape
import zipfile,re,sys,collections
z=zipfile.ZipFile(sys.argv[1]); n=max((i for i in z.infolist() if i.filename.startswith('dumpstate-') and i.filename.endswith('.txt') or i.filename.startswith('bugreport')),key=lambda i:i.file_size)
t=z.read(n).decode('utf8','replace'); open('downloads/bug/br.txt','w',encoding='utf8').write(t)
secs=[(m.start(),m.group(0)[:90]) for m in re.finditer(r'^------ .* ------.*$',t,re.M)]
k=''
for i,(p,h) in enumerate(secs):
    if 'KERNEL LOG' in h or 'dmesg' in h or 'LAST KMSG' in h or 'pstore' in h:
        e=secs[i+1][0] if i+1<len(secs) else len(t); print(h,e-p)
        if 'LAST' not in h and 'pstore' not in h: k+=t[p:e]
open('downloads/bug/kernel.txt','w',encoding='utf8').write(k); L=k.splitlines(); print(len(L),L[1][:120] if len(L)>1 else '',L[-1][:120] if L else '')
bad=re.compile(r'(?i)error|fail|warn|bug:|oops|panic|timeout|timed out|denied|corrupt|invalid|unable|overrun|underrun|reset|abort|stall|hung|leak|not found|crash|over.?current')
c=collections.Counter(); ex={}
for l in L:
    if not bad.search(l): continue
    m=re.sub(r'^<?\d*>?\[[^\]]*\](\[[^\]]*\])*\s*','',l); s=re.sub(r'0x[0-9a-f]+|\d+','#',m)[:110]; c[s]+=1; ex.setdefault(s,m[:200])
print(sum(c.values()),'suspicious lines,',len(c),'shapes')
for s,q in c.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 70): print(q,ex[s])
