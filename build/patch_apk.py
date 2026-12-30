"""Make given void methods of a stored classes.dex return at once, in place (zip layout and signing block kept).
usage: patch_apk.py in.apk out.apk 'Lpkg/Cls;->name(sig)V' ..."""
import sys,struct,zlib,hashlib
src,dst,*want=sys.argv[1:]; b=bytearray(open(src,'rb').read()); want=set(want); u=lambda f,o:struct.unpack_from('<'+f,b,o)
eo=b.rfind(b'PK\5\6'); n,=u('H',eo+10); cd,=u('I',eo+16); p=cd
def width(op):  # code units of the first instruction: its tail must become nops or ART rejects the whole class
    for lo,hi,w in ((0x01,0x01,1),(0x04,0x04,1),(0x07,0x07,1),(0x0a,0x12,1),(0x1d,0x1e,1),(0x21,0x21,1),(0x13,0x13,2),(0x15,0x16,2),(0x19,0x1a,2),(0x1c,0x1c,2),(0x1f,0x20,2),(0x22,0x23,2),(0x32,0x3d,2),(0x44,0x6d,2),(0x14,0x14,3),(0x17,0x17,3),(0x1b,0x1b,3),(0x6e,0x72,3),(0x74,0x78,3)):
        if lo<=op<=hi: return w
    raise SystemExit('unknown first opcode %#x'%op)
def leb(o):
    r=s=0
    while 1:
        c=b[o]; o+=1; r|=(c&127)<<s; s+=7
        if c<128: return r,o
for _ in range(n):
    meth,=u('H',p+10); size,=u('I',p+24); nl,el,cl=u('HHH',p+28); lo,=u('I',p+42); name=bytes(b[p+46:p+46+nl]).decode()
    if name.startswith('classes') and name.endswith('.dex'):
        assert meth==0,name; a,c=u('HH',lo+26); D=lo+30+a+c
        ss,so,ts,to,ps,po,fs,fo,ms,mo,cs,co=u('12I',D+56)
        def st(i):
            _,o=leb(D+u('I',D+so+4*i)[0]); return b[o:b.index(0,o)].decode('utf8','replace')
        ty=lambda i:st(u('I',D+to+4*i)[0])
        def sig(i):
            _,r,q=u('III',D+po+12*i); k=u('I',D+q)[0] if q else 0
            return '('+''.join(ty(u('H',D+q+4+2*j)[0]) for j in range(k))+')'+ty(r)
        classes={w.split('->')[0] for w in want}; hit=0
        for i in range(cs):
            t,=u('I',D+co+32*i); x,=u('I',D+co+32*i+24)
            if ty(t) not in classes or not x: continue
            o=D+x; v=[]
            for _j in range(4): r,o=leb(o); v.append(r)
            for _j in range(v[0]+v[1]): _r,o=leb(o); _r,o=leb(o)
            for k in v[2:]:
                m=0
                for _j in range(k):
                    d,o=leb(o); m+=d; _r,o=leb(o); code,o=leb(o)
                    pr,=u('H',D+mo+8*m+2); nm,=u('I',D+mo+8*m+4); full=ty(t)+'->'+st(nm)+sig(pr)
                    if full in want: assert full.endswith('V'); w=width(b[D+code+16]); b[D+code+16:D+code+16+2*w]=b'\x0e\0'+bytes(2*w-2); want.discard(full); hit+=1; print('patched',full)
        if hit:
            b[D+12:D+32]=hashlib.sha1(b[D+32:D+size]).digest(); struct.pack_into('<I',b,D+8,zlib.adler32(b[D+12:D+size]))
            crc=zlib.crc32(b[D:D+size]); struct.pack_into('<I',b,p+16,crc)
            if not u('H',lo+6)[0]&8: struct.pack_into('<I',b,lo+14,crc)
            else: print('note: data descriptor present')
    p+=46+nl+el+cl
assert not want,want; open(dst,'wb').write(b)
