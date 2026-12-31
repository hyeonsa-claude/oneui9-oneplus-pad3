# refcheck.sh: every framework method/field that the Pad3* classes use must really exist (stubs can lie, a miss crashes system_server)
cd /root/port; J=out/refs; mkdir -p $J; D=out/jw/d/classes.dex; [ -f $D ] || D=$(find out -path '*jw/d/classes.dex' | head -1)
if [ ! -s $J/have ]; then BT=$1/../downloads/fwbt.jar; cp "$BT" $J/fwbt.jar; BT=$J/fwbt.jar
 for f in s/system/system/framework/framework.jar $BT s/system/system/framework/ext.jar out/services.jar $(find s -path '*javalib/core-oj.jar' | head -1) $(find s -path '*javalib/core-libart.jar' | head -1); do [ -f "$f" ] && echo "$f"; done | tee $J/jars; fi
python3 - $D $J <<'P'
import sys,struct,zipfile,pickle,os
def dex(b):
    u=lambda o:struct.unpack_from('<I',b,o)[0]; h=lambda o:struct.unpack_from('<H',b,o)[0]
    def leb(o):
        r=s=0
        while 1:
            c=b[o]; o+=1; r|=(c&127)<<s; s+=7
            if c<128: return r,o
    base=0
    ns,so,nt,to,np,po,nf,fo,nm,mo,nc,co=[u(0x38+4*i) for i in range(12)]
    def S(i): n,o=leb(u(so+4*i)); return b[o:b.index(0,o)].decode('utf8','replace')
    T=[S(u(to+4*i)) for i in range(nt)]
    def P(i):
        r=T[u(po+12*i+4)]; a=u(po+12*i+8); l=[]
        if a: l=[T[h(a+4+2*k)] for k in range(u(a))]
        return '('+''.join(l)+')'+r
    M=lambda i:(T[h(mo+8*i)],S(u(mo+8*i+4)),P(h(mo+8*i+2)))
    F=lambda i:(T[h(fo+8*i)],S(u(fo+8*i+4)),T[h(fo+8*i+2)])
    cls={}
    for i in range(nc):
        o=co+32*i; me=T[u(o)]; sup=T[u(o+8)] if u(o+8)!=0xffffffff else None; it=[]
        if u(o+12): a=u(o+12); it=[T[h(a+4+2*k)] for k in range(u(a))]
        mem=set(); d=u(o+24)
        if d:
            n=[]; 
            for _ in range(4): v,d=leb(d); n.append(v)
            for c in n[:2]:
                x=0
                for _ in range(c): v,d=leb(d); x+=v; _a,d=leb(d); f=F(x); mem.add((f[1],f[2]))
            for c in n[2:]:
                x=0
                for _ in range(c): v,d=leb(d); x+=v; _a,d=leb(d); _a,d=leb(d); m=M(x); mem.add((m[1],m[2]))
        cls[me]=(sup,it,mem)
    return cls,[M(i) for i in range(nm)],[F(i) for i in range(nf)]
mine,ms,fs=dex(open(sys.argv[1],'rb').read()); J=sys.argv[2]+'/have'
if not os.path.exists(J):
    al={}
    for j in open(sys.argv[2]+'/jars').read().split():
        z=zipfile.ZipFile(j)
        for n in z.namelist():
            if n.endswith('.dex'):
                try:
                    pass
                    i=z.getinfo(n); i.CRC=None
                    f=z.open(i); f._expected_crc=None
                    for k,v in dex(f.read())[0].items(): al.setdefault(k,v)
                except Exception as e: print('skip',j,n,e)
    pickle.dump(al,open(J,'wb'))
al=pickle.load(open(J,'rb')); al.update(mine)
def has(c,k):
    q=[c]; miss=[]; itf=set()
    while q:
        c=q.pop(); v=al.get(c)
        if not v:
            if c!='Ljava/lang/Object;' and c not in itf: miss.append(c)
            continue
        if k in v[2]: return True
        itf|={x for x in v[1] if x.startswith('Ljava/')}; q+= [v[0]]*(v[0] is not None)+v[1]
    return miss or False
bad=0
for c,n,s in ms+fs:
    if c.startswith('[') or c.startswith('Ljava/'): continue
    if c=='Landroid/app/ContextImpl;': bad+=1; print('NOT ACCESSIBLE (package-private class)',c,n); continue
    r=has(c,(n,s))
    if r is True or (r and all(x.startswith('Ljava/') for x in r)): continue
    bad+=1; print('MISSING',c,n,s,'' if r is False else 'unknown: '+' '.join(r))
print('checked',len(ms)+len(fs),'references, problems',bad)
for c in ('Landroid/os/Binder;',): print(c, c in al, [x for x in al[c][2] if 'ttach' in x[0] or 'intf' in x[0]] if c in al else '')
sys.exit(bad>0)
P
