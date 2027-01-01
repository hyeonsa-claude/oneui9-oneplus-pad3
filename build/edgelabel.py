"""edgelabel.py in.apk out.apk: name the edge panel's choice for what it does.
Samsung's texts are about split screen only ("Open in split screen view": "Touch and hold" / "Tap"). With the pop-up row the menu
entry and title say "Open app" and the rows "full screen / split screen / pop-up", all strings the launcher already has in every
language. In place: a packed file must not grow."""
import sys,struct,zlib,hashlib
src,dst=sys.argv[1:]; b=bytearray(open(src,'rb').read()); u=lambda f,o:struct.unpack_from('<'+f,b,o); I=lambda v:struct.pack('<I',v); done=[]
TITLE=(0x7f14064a,0x7f14037c)
XML={'res/QTi.xml':[TITLE],                                              # settings menu
     'res/4uo.xml':[(0x7f14064e,0x7f1406dc),(0x7f14064d,0x7f1406e3),      # dialog: full screen, split screen
                    (0x7f14064b,0x7f1406e2),(0x7f14064f,None)]}           # pop-up; no "drag the app" line under full screen
p,=u('I',b.rfind(b'PK\5\6')+16)
while b[p:p+4]==b'PK\1\2':
    meth,=u('H',p+10); cs,us=u('II',p+20); nl,el,cl=u('HHH',p+28); lo,=u('I',p+42); name=bytes(b[p+46:p+46+nl]).decode(); x,y=u('HH',lo+26); D=lo+30+x+y; crc=None
    if name=='classes5.dex':
        k=b'\x14\x05'+I(TITLE[0]); assert meth==0 and b.count(k,D,D+us)==1; i=b.index(k,D); b[i+2:i+6]=I(TITLE[1])
        b[D+12:D+32]=hashlib.sha1(b[D+32:D+us]).digest(); struct.pack_into('<I',b,D+8,zlib.adler32(b[D+12:D+us])); crc=zlib.crc32(b[D:D+us])
    elif name in XML:
        assert meth==8; d=bytearray(zlib.decompress(bytes(b[D:D+cs]),-15)); best=None
        for old,new in XML[name]:
            k=b'\x08\0\0\x01'+I(old); assert d.count(k)==1,hex(old); i=d.index(k); d[i:i+8]=b'\x08\0\0\x01'+I(new) if new else b'\x08\0\0\0'+I(0)
        # line numbers in the compiled XML are for error messages only: make them equal so the file packs no larger than before
        o=8
        while o<len(d):
            t,_h,n=struct.unpack_from('<HHI',d,o)
            if 0x100<=t<=0x104: struct.pack_into('<I',d,o+8,1)
            o+=n
        assert o==len(d)==us; d=bytes(d)
        for lv in range(1,10):
            for ml in range(1,10):
                c=zlib.compressobj(lv,8,-15,ml); q=c.compress(d)+c.flush()
                if best is None or len(q)<len(best): best=q
        assert len(best)<=cs,(name,len(best),cs); b[D:D+len(best)]=best; crc=zlib.crc32(d); struct.pack_into('<I',b,p+20,len(best))
        if not u('H',lo+6)[0]&8: struct.pack_into('<I',b,lo+18,len(best))
        print(name,'packed',cs,'->',len(best))
    if crc is not None:
        struct.pack_into('<I',b,p+16,crc)
        if not u('H',lo+6)[0]&8: struct.pack_into('<I',b,lo+14,crc)
        done.append(name)
    p+=46+nl+el+cl
assert sorted(done)==sorted(['classes5.dex',*XML]),done; open(dst,'wb').write(b); print('ok',done)