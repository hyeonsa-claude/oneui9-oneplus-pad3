# logsum.sh: crashes, restarting services, denied accesses and the most repeated errors since boot
export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
$A logcat -b all -d -v threadtime > downloads/full.log 2>/dev/null; bash scripts/q.sh 8 <<< 'dmesg > /data/local/tmp/dm.txt; chmod 644 /data/local/tmp/dm.txt'; $A pull /data/local/tmp/dm.txt downloads/dm.txt >/dev/null; $A shell rm -f /data/local/tmp/dm.txt
python -I - <<'E'
import re,collections as C
L=open('downloads/full.log',encoding='utf8',errors='replace').read().split('\n'); D=open('downloads/dm.txt',encoding='utf8',errors='replace').read()
print('lines',len(L)); c=C.Counter(); 
for l in L:
    m=re.search(r'(Process: \S+|>>> \S+ <<<|Fatal signal.*|ANR in \S+)',l)
    if m: c[re.sub(r'\d{3,}','N',m.group(1))[:110]]+=1
print('CRASH/ANR',c.most_common(12))
r=C.Counter(re.findall(r"init: Service '([^']+)' \(pid \d+\) (exited with status [1-9]\d*|received \S+)",D)); print('SERVICES failing (kernel log window)',r.most_common(14))
a=C.Counter()
for m in re.finditer(r'avc: *denied *\{ ([^}]*)\}.*?scontext=u:(?:object_)?r:([^:]+).*?tcontext=u:(?:object_)?r:([^: ]+).*?tclass=(\w+)',D+'\n'.join(L)): a[m.group(2)+' -> '+m.group(3)+' '+m.group(4)+' {'+m.group(1).strip()+'}']+=1
print('DENIED',len(a)); [print('  ',n,k) for k,n in a.most_common(28)]
e=C.Counter()
for l in L:
    m=re.match(r'\S+ \S+ +\d+ +\d+ E ([^:]+): (.*)',l)
    if m: e[m.group(1).strip()+': '+re.sub(r'0x[0-9a-f]+|\d+','N',m.group(2))[:120]]+=1
print('ERRORS'); [print('  ',n,k) for k,n in e.most_common(45)]
E
