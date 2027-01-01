# kernlog.py <dmesg text>: group kernel lines by normalised text; level <N> shown when present
import re,sys,collections as C
c=C.Counter(); lv=C.Counter(); first={}; n=0; pat=re.compile(r'error|fail|warn|denied|unable|cannot|invalid|timeout|timed out|BUG|Call trace|Oops|panic|corrupt|not found|no such|abort|refused|exited|killed|SIG|lockup|stall|overflow',re.I)
for l in open(sys.argv[1],encoding='utf-8',errors='replace'):
    m=re.match(r'(?:<(\d+)>)?\[\s*([\d.]+)\]\s*(?:\[[^\]]*\])?\s*(.*)',l)
    if not m: continue
    n+=1; p=int(m[1])&7 if m[1] else None; lv[p]+=1; x=m[3]
    if not ((p is not None and p<=4) or pat.search(x)): continue
    k=re.sub(r'([0-9a-f]{2}:){3,}\S+','<addr>',x); k=re.sub(r'audit\([^)]*\)','audit()',k); k=re.sub(r'0x[0-9a-fA-F]+|\d+','N',k)[:210]; c[(p,k)]+=1; first.setdefault((p,k),m[2])
print('lines',n,'levels',dict(lv))
for (p,k),v in c.most_common(int(sys.argv[2])): print(v,'t='+first[(p,k)],'' if p is None else '<%d>'%p,k)