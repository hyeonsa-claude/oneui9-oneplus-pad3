"""edgepatch.py in.apk out.apk: the edge panel's "open apps" dialog offers the pop-up choice without Good Lock's Home Up.
Samsung's launcher already has the three choices (full screen, split, pop-up) but hides the third one, never stores it, and reads
only 0/1 back. In place, same size: zip layout kept. 2 = pop-up is stored in the same system setting, split_view_by_tapping."""
import sys,struct,zlib,hashlib
src,dst=sys.argv[1:]; b=bytearray(open(src,'rb').read()); u=lambda f,o:struct.unpack_from('<'+f,b,o)
NOP=0
def goto(at,to): return 0x28|((to-at)&0xff)<<8
def move(a,c): return 0x01|a<<8|c<<12
# method -> [(code unit, expected units, new units)]
A='Lcom/samsung/app/honeyspace/edge/appsedge/app/AppsEdgeSettings;->t'
P={
 # remember the tapped choice from the int argument: the pop-up row passes null for the boxed one
 'Lrm/c;->a':[(0x1e,(0x0838,0x11),(move(7,9),NOP)),(0x20,None,(NOP,NOP,NOP,NOP))],
 # keep 2 as it is instead of turning everything but 1 into 0
 'Ltm/d;->b':[(0x8a,(0x9633,4),(goto(0x8a,0x8f),NOP))],
 # dialog: without Home Up take the state from the setting, show the third row and let it be tapped
 A:[(0x4d,(0x2133,4),(goto(0x4d,0x52),move(8,1))),(0x4f,(0x2101,0x0228),(goto(0x4f,0x5a),NOP)),
    (0x58,(goto(0x58,0x5a),),(goto(0x58,0x4e),)),
    (0x6e,(0x0738,4),(goto(0x6e,0x72),NOP)),(0x7e,(0x0738,4),(goto(0x7e,0x82),NOP)),
    (0x94,None,(goto(0x94,0xbd),NOP)),(0x96,None,(NOP,NOP)),(0x98,None,(NOP,NOP,NOP,NOP))],
}
want=set(P)
def leb(o):
    r=s=0
    while 1:
        c=b[o]; o+=1; r|=(c&127)<<s; s+=7
        if c<128: return r,o
p,=u('I',b.rfind(b'PK\5\6')+16)
while b[p:p+4]==b'PK\1\2':
    meth,=u('H',p+10); size,=u('I',p+24); nl,el,cl=u('HHH',p+28); lo,=u('I',p+42); name=bytes(b[p+46:p+46+nl]).decode('utf8','replace')
    if name.startswith('classes') and name.endswith('.dex'):
        assert meth==0,name; x,y=u('HH',lo+26); D=lo+30+x+y; so,to,mo,cs,co=u('I',D+60)[0],u('I',D+68)[0],u('I',D+92)[0],*u('II',D+96)
        def st(i):
            _,o=leb(D+u('I',D+so+4*i)[0]); return bytes(b[o:b.index(0,o)]).decode('utf8','replace')
        ty=lambda i:st(u('I',D+to+4*i)[0]); cl_={w.split('->')[0] for w in want}; hit=0
        for i in range(cs):
            t,=u('I',D+co+32*i); cd,=u('I',D+co+32*i+24)
            if not cd or ty(t) not in cl_: continue
            o=D+cd; v=[]
            for _ in range(4): r,o=leb(o); v.append(r)
            for _ in range(v[0]+v[1]): _r,o=leb(o); _r,o=leb(o)
            for k in v[2:]:
                m=0
                for _ in range(k):
                    d,o=leb(o); m+=d; _r,o=leb(o); code,o=leb(o); full=ty(t)+'->'+st(u('I',D+mo+8*m+4)[0])
                    if full not in want: continue
                    want.discard(full); hit+=1; I=D+code+16
                    for at,old,new in P[full]:
                        n=len(new); cur=u('%dH'%n,I+2*at)
                        if old: assert cur[:len(old)]==tuple(old),(full,hex(at),[hex(c) for c in cur])
                        struct.pack_into('<%dH'%n,b,I+2*at,*new); print('%s +%#x %s -> %s'%(full.split('/')[-1],at,' '.join('%04x'%c for c in cur),' '.join('%04x'%c for c in new)))
        if hit:
            b[D+12:D+32]=hashlib.sha1(b[D+32:D+size]).digest(); struct.pack_into('<I',b,D+8,zlib.adler32(b[D+12:D+size]))
            crc=zlib.crc32(b[D:D+size]); struct.pack_into('<I',b,p+16,crc)
            if not u('H',lo+6)[0]&8: struct.pack_into('<I',b,lo+14,crc)
            print(name,'patched methods:',hit)
    p+=46+nl+el+cl
assert not want,want; open(dst,'wb').write(b)
