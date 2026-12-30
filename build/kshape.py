# kshape.py <dmesg.txt> [n]: count suspicious kernel messages by shape, permission denials apart
import re,sys,collections
L=open(sys.argv[1],encoding='utf8',errors='replace').read().splitlines()
bad=re.compile(r'(?i)error|fail|warn|bug:|oops|panic|timeout|timed out|corrupt|invalid|unable|overrun|underrun|abort|stall|hung|leak|not found|crash|over.?current|exited|killed|no such')
c=collections.Counter(); ex={}; t={}; av=collections.Counter()
for l in L:
    m=re.sub(r'^\[\s*([\d.]+)\]\s*(\[[^\]]*\])*\s*','',l)
    if 'avc:' in l:
        a=re.search(r'\{ ([^}]*)\}.*?scontext=u:r:([^:]+).*?tcontext=u:[^:]+:([^:]+).*?tclass=(\w+)',l)
        if a: av[a.groups()+(('name="'+re.search(r'(?:name|property)=([^ ]+)',l).group(1)) if re.search(r'(?:name|property)=([^ ]+)',l) else '',)]+=1
        continue
    if not bad.search(m): continue
    s=re.sub(r'0x[0-9a-f]+|\d+','#',m)[:90]; c[s]+=1; ex.setdefault(s,m[:200]); t[s]=l[1:13].strip()
print(len(L),'lines',sum(c.values()),'suspicious',len(c),'shapes')
for s,q in c.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 60): print(q,t[s],ex[s])
print('== denials',sum(av.values()))
for k,q in av.most_common(45): print(q,*k)
