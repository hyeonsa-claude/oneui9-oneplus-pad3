# warn.py <logfile> [n]: warnings and errors grouped by message shape
import re,collections,sys
c=collections.Counter(); ex={}; tot=collections.Counter()
for l in open(sys.argv[1],encoding='utf8',errors='replace'):
    m=re.match(r'\d\d-\d\d \d\d:\d\d:\d\d\.\d+ +\d+ +\d+ ([WEF]) (.*?): (.*)',l)
    if not m: continue
    if re.match(r'\s*(at |\.\.\. \d|Caused by)',m[3]): continue
    k=(m[1],m[2].strip(),re.sub(r'\d+|0x[0-9a-f]+','#',m[3])[:46]); c[k]+=1; tot[m[1]]+=1; ex.setdefault(k,m[3][:135])
print(dict(tot),'shapes',len(c))
for k,n in c.most_common(int(sys.argv[2]) if len(sys.argv)>2 else 60): print(n,k[0],k[1],'|',ex[k])
