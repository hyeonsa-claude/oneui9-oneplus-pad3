"""Carry over rules from Samsung's vendor policy that only concern platform types,
because One UI system services depend on them and that vendor partition is not used here."""
import re, subprocess, collections
b='/root/port/'; S=b+'s/system/system/etc/selinux/'; X=b+'s/system_ext/etc/selinux/'; P=b+'s/product/etc/selinux/'; W=b+'o/vendor/etc/selinux/'; V='202404'
rd=lambda p: open(p,encoding='utf8',errors='ignore').read()
MARK=';; pad3 carried samsung rules'
sysx=rd(X+'system_ext_sepolicy.cil').split(MARK)[0]
plat={'s':rd(S+'plat_sepolicy.cil'),'x':sysx,'p':rd(P+'product_sepolicy.cil')}
def parse(t):
    st=[[]]
    for k in re.findall(r'\(|\)|"[^"]*"|;[^\n]*|[^\s()";]+',t):
        if k[0]==';': continue
        if k=='(': st.append([])
        elif k==')': x=st.pop(); st[-1].append(x)
        else: st[-1].append(k)
    return st[0]
def dump(x): return x if isinstance(x,str) else '('+' '.join(map(dump,x))+')'
types=set(); attrs=set(); cls=collections.defaultdict(set); commons={}; cc={}; tt=set()
for t in plat.values():
    for n in parse(t):
        k=n[0]
        if k=='type': types.add(n[1])
        elif k=='typeattribute': attrs.add(n[1])
        elif k=='class': cls[n[1]]|=set(n[2])
        elif k=='common': commons[n[1]]=set(n[2])
        elif k=='classcommon': cc[n[1]]=n[2]
        elif k=='typetransition': tt.add(tuple(map(str,n[1:4]))+((n[4],) if len(n)>5 else ()))
for c,m in cc.items(): cls[c]|=commons.get(m,set())
def base(n):
    if n=='self': return n
    m=re.sub(r'_33_0$','',n)
    return m if (m in types or m in attrs) and not m.startswith('base_typeattr') else None
out=[]; st=collections.Counter()
import os
srcs=[b+'s/vendor/etc/selinux/vendor_sepolicy.cil']+[p for p in [b+'s/odm/etc/selinux/odm_sepolicy.cil'] if os.path.exists(p)]
for src in srcs:
    for n in parse(rd(src)):
        k=n[0]
        if k in('allow','dontaudit'):
            a,o=base(n[1]),base(n[2])
            if not(a and o): st[k+' skipped (vendor-only type)']+=1; continue
            c=n[3][0]; pm=[p for p in n[3][1] if p in cls.get(c,())] if isinstance(n[3][1],list) else []
            if not pm: st[k+' skipped (class/perm)']+=1; continue
            out.append(f"({k} {a} {o} ({c} ({' '.join(pm)})))"); st[k+' carried']+=1
        elif k=='allowx':
            a,o=base(n[1]),base(n[2])
            if a and o and n[3][1] in cls: out.append(f'(allowx {a} {o} {dump(n[3])})'); st['allowx carried']+=1
        elif k=='typetransition':
            a,o,r=base(n[1]),base(n[2]),base(n[-1]); key=(a,o,n[3])+((n[4],) if len(n)>5 else ())
            if a and o and r and key not in tt: out.append(f"(typetransition {a} {o} {n[3]} {(n[4]+' ') if len(n)>5 else ''}{r})"); st['transition carried']+=1; tt.add(key)
        elif k=='typeattributeset' and n[1] in attrs and not n[1].startswith('base_typeattr') and all(isinstance(z,str) for z in n[2]):
            m=[z for z in map(base,n[2]) if z in types]
            if m: out.append(f"(typeattributeset {n[1]} ({' '.join(m)}))"); st['attribute carried']+=len(m)
out=list(dict.fromkeys(out)); print(dict(st),'unique',len(out))
print('key rules:'); [print(' ',l) for l in out if re.match(r'\(allow vold (self|exported_system_prop|\S*prop) ',l)]
open(X+'system_ext_sepolicy.cil','w',encoding='utf8',newline='\n').write(sysx.rstrip()+'\n'+MARK+'\n'+'\n'.join(out)+'\n')
L=[S+'plat_sepolicy.cil',S+f'mapping/{V}.cil',S+f'mapping/{V}.compat.cil',X+'system_ext_sepolicy.cil',X+f'mapping/{V}.cil',X+f'mapping/{V}.compat.cil',P+'product_sepolicy.cil',P+f'mapping/{V}.cil',W+'plat_pub_versioned.cil',W+'vendor_sepolicy.cil']
r=subprocess.run(['secilc',*L,'-m','-M','true','-G','-N','-c','30','-o',b+'out/policy3','-f','/dev/null'],capture_output=True,text=True)
print('secilc exit',r.returncode,(r.stdout+r.stderr)[:1500])
