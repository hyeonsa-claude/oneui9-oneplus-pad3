"""Samsung's video editor closes itself on chips it does not list (SM8750P). Fall back to SM8750 instead of UNKNOWN.
usage: vechip.py in.apk out.apk   (one field index changed; every other zip entry keeps its offset)"""
import sys,struct,zlib,hashlib
b=bytearray(open(sys.argv[1],'rb').read()); C='Lcom/sec/android/app/ve/specification/ChipSet;'
eo=b.rfind(b'PK\5\6'); n,=struct.unpack_from('<H',b,eo+10); p,=struct.unpack_from('<I',b,eo+16); hit=0
for _ in range(n):
    crc,cs,us,nl,el,cl=struct.unpack_from('<IIIHHH',b,p+16); lo,=struct.unpack_from('<I',b,p+42); name=bytes(b[p+46:p+46+nl])
    if name==b'classes2.dex':
        a,x=struct.unpack_from('<HH',b,lo+26); s=lo+30+a+x; d=bytearray(zlib.decompress(bytes(b[s:s+cs]),-15)); assert len(d)==us
        u=lambda f,o:struct.unpack_from('<'+f,d,o)
        ss,so,ts,to,ps,po,fs,fo,ms,mo,cn,co=u('12I',56)
        def leb(o):
            r=k=0
            while 1:
                c=d[o]; o+=1; r|=(c&127)<<k; k+=7
                if c<128: return r,o
        def st(i): _,o=leb(u('I',so+4*i)[0]); return d[o:d.index(0,o)].decode('utf8','replace')
        ty=lambda i:st(u('I',to+4*i)[0])
        F={}
        for i in range(fs):
            c,t,m=u('HHI',fo+8*i)
            if ty(c)==C and st(m) in('UNKNOWN','SM8750'): F[st(m)]=i
        for i in range(cn):
            if ty(u('I',co+32*i)[0])!=C: continue
            o=u('I',co+32*i+24)[0]; v=[]
            for _j in range(4): r,o=leb(o); v.append(r)
            for _j in range(v[0]+v[1]): _r,o=leb(o); _r,o=leb(o)
            for k in v[2:]:
                m=0
                for _j in range(k):
                    q,o=leb(o); m+=q; _r,o=leb(o); code,o=leb(o)
                    if st(u('I',mo+8*m+4)[0])=='findByName':
                        L=u('I',code+12)[0]*2; at=[y for y in range(code+16,code+16+L,2) if d[y]==0x62 and u('H',y+2)[0]==F['UNKNOWN']]
                        assert len(at)==1,at; struct.pack_into('<H',d,at[0]+2,F['SM8750']); hit+=1
        assert hit==1
        d[12:32]=hashlib.sha1(d[32:]).digest(); struct.pack_into('<I',d,8,zlib.adler32(d[12:]))
        for q in(lo+6,p+8): struct.pack_into('<H',b,q,struct.unpack_from('<H',b,q)[0]&~8)  # sizes are in the header, no trailing descriptor
        z=zlib.compressobj(9,8,-15,9); y=z.compress(bytes(d))+z.flush(); new=struct.pack('<III',zlib.crc32(d),len(y),us)
        ent=bytes(b[lo:lo+14])+new+struct.pack('<HH',nl,0)+name+y; ent+=bytes(-len(ent)%4096); b[lo+30+a+x:s+cs]=bytes(cs)
        b[p+16:p+28]=new; at_cd=p
    p+=46+nl+el+cl
assert hit==1; cd,=struct.unpack_from('<I',b,eo+16); g=cd  # new copy goes in front of the signing block, which must stay next to the directory
if b[cd-16:cd]==b'APK Sig Block 42': g=cd-8-struct.unpack_from('<Q',b,cd-24)[0]
struct.pack_into('<I',b,at_cd+42,g); struct.pack_into('<I',b,eo+16,cd+len(ent)); b[g:g]=ent
open(sys.argv[2],'wb').write(b); print('patched',len(b))
