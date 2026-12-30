import struct,zipfile,sys,os,glob
def axml(d):
    o=8; S=[]; out=[]
    while o+8<=len(d):
        t,h,n=struct.unpack_from('<HHI',d,o)
        if n==0: break
        if t==1:
            c,_,fl,ss,_=struct.unpack_from('<IIIII',d,o+8)
            for i in range(c):
                p=o+ss+struct.unpack_from('<I',d,o+h+4*i)[0]
                if fl&256:
                    p+=2 if d[p]&128 else 1
                    L=d[p]; p+=1
                    if L&128: L=((L&127)<<8)|d[p]; p+=1
                    S.append(d[p:p+L].decode('utf8','replace'))
                else:
                    L=struct.unpack_from('<H',d,p)[0]; p+=2
                    S.append(d[p:p+2*L].decode('utf-16le','replace'))
        elif t==0x102:
            nm=struct.unpack_from('<I',d,o+20)[0]; st,sz,cnt=struct.unpack_from('<HHH',d,o+24); a={}
            for i in range(cnt):
                q=o+16+st+i*sz; _,k,raw,_,_,ty,v=struct.unpack_from('<IIIHBBI',d,q); a[S[k]]=S[raw] if raw!=0xffffffff else (S[v] if ty==3 else v)
            out.append((S[nm],a))
        o+=n
    return out
def info(p):
    r={'pb':set(),'perm':set(),'uid':'','pkg':'','prov':set()}
    try: E=axml(zipfile.ZipFile(p).read('AndroidManifest.xml'))
    except Exception as e: return None
    for n,a in E:
        if n=='manifest': r['pkg']=a.get('package'); r['uid']=a.get('sharedUserId','')
        if n=='protected-broadcast': r['pb'].add(a.get('name'))
        if n=='permission': r['perm'].add(a.get('name'))
        if n=='provider': r['prov'].add(str(a.get('authorities')))
    return r
rm=[l.split() for l in open(sys.argv[1]) if l.strip()]; root='/root/port/s/'
D=[os.path.join(root,'system/system',d[len('system/'):]) if d.startswith('system/') else None for _,d in rm]
D=[x for x in D if x]
keepb=set(); keepp=set(); R=[]
A=[os.path.join(dp,f) for b in('system','system_ext','product') for dp,_,fs in os.walk(root+b) for f in fs if f.endswith('.apk')]
for a in A:
    i=info(a)
    if not i: continue
    if any(a.startswith(x+'/') for x in D): R.append((a,i))
    else: keepb|=i['pb']; keepp|=i['perm']
print(len(A),'apks,',len(R),'removed')
for a,i in R: print(i['pkg'],'uid='+str(i['uid']),'| lost broadcasts',sorted(i['pb']-keepb),'| lost permissions',sorted(str(x) for x in i['perm']-keepp))
