import re,sys,collections as C
L=[l.rstrip('\n') for l in open(sys.argv[1],encoding='utf-8',errors='replace')]
strip=lambda l:re.sub(r'^(?:<\d+>)?\[\s*[\d.]+\]\s*(?:\[[^\]]*\])?\s*','',l); ts=lambda l:(re.search(r'\[\s*([\d.]+)\]',l) or [0,'?'])[1]
a=C.Counter(); ex={}
for l in L:
    m=re.search(r'avc:\s+denied\s+\{ ([^}]*)\}(.*?)scontext=u:(?:object_)?r:([^:\s]+).*?tcontext=u:(?:object_)?r:([^:\s]+).*?tclass=(\w+)',l)
    if m: k=(m[3],m[4],m[5],m[1].strip()); a[k]+=1; ex.setdefault(k,(ts(l),' '.join(re.findall(r'(?:comm|name|path)="[^"]*"',m[2]))[:110]))
print('== avc kinds',len(a),'total',sum(a.values()))
for k,v in a.most_common(70): print(v,*k,'| t=%s %s'%ex[k])
print('== property / service refusals'); c=C.Counter()
for l in L:
    if re.search(r'Unable to set property|selinux_check_access|Could not find|Do not have permission',l): c[re.sub(r'pid:?\s*\d+|\b\d{3,}\b','N',strip(l))[:230]]+=1
for k,v in c.most_common(30): print(v,k)
print('== init'); c=C.Counter()
for l in L:
    s=strip(l)
    if s.startswith('init:') and re.search(r'exited with status [1-9]|received signal|fail|error|could not|cannot|unable|not found|ignor',s,re.I) and 'Unable to set property' not in s: c[re.sub(r'pid \d+|\b\d{3,}\b','N',s)[:220]]+=1
for k,v in c.most_common(70): print(v,k)
print('== kernel traces')
for i,l in enumerate(L):
    if re.search(r'cut here|WARNING: CPU|BUG:|Call trace|Kernel panic|Oops|hung_task|blocked for more|rcu.*stall|I/O error|f2fs.*(error|corrupt)|EXT4-fs error|erofs.*(error|fail)|oom|lowmemorykiller.*kill',s:=strip(l),re.I): print(ts(l),s[:200])