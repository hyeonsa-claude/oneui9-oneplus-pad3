"""pwrapk.py <in.apk> <out.apk>: battery capacity in Samsung's power profile (SM-X710: 8160/8400 mAh) -> Pad 3 (12140 mAh), and the brightness table (panel.py)."""
import sys,zipfile,struct
a=zipfile.ZipFile(sys.argv[1]); x=bytearray(a.read('res/xml/power_profile.xml'))
# binary xml: 8 byte header, then a string pool chunk
t,h,size,n,styles,flags,start,_=struct.unpack_from('<HHIIIIII',x,8); assert t==1 and flags&256 and styles==0,(t,flags,styles)
o=struct.unpack_from(f'<{n}I',x,8+h); base=8+start; S=[]
for i in o:
    p=base+i; assert x[p]<128 and x[p+1]<128; S.append(bytes(x[p+2:p+2+x[p+1]]))
assert S.count(b'8400')==1 and S.count(b'8160')==1
S=[{b'8400':b'12140',b'8160':b'12140'}.get(s,s) for s in S]
d=b'';off=[]
for s in S: off.append(len(d)); d+=bytes([len(s.decode()),len(s)])+s+b'\0'
d+=b'\0'*(-len(d)%4); pool=struct.pack('<HHIIIIII',1,h,start+len(d),n,0,flags,start,0)+struct.pack(f'<{n}I',*off); pool+=b'\0'*(start-len(pool))+d
new=bytes(x[:4])+struct.pack('<I',8+len(pool)+len(x)-8-size)+pool+bytes(x[8+size:])
sys.path.insert(0,__file__.rsplit('/',1)[0]); import panel
arsc=bytearray(panel.arsc(a.read('resources.arsc')))
# automatic brightness in direct sun (50000 lux): this panel's outdoor maximum
k=b''.join(struct.pack('<III',0x01000001+i,0x10000008,v) for i,v in enumerate((11,15,22,26,31,35,46,62,79,88,93,99,111,162,200,400,600,750,750,750))); assert arsc.count(k)==1; struct.pack_into('<I',arsc,arsc.index(k)+19*12+8,930)
with zipfile.ZipFile(sys.argv[2],'w') as z:
    for i in a.infolist():
        data=new if i.filename.endswith('power_profile.xml') else bytes(arsc) if i.filename=='resources.arsc' else a.read(i); q=zipfile.ZipInfo(i.filename,(2009,1,1,0,0,0)); q.compress_type=i.compress_type
        if i.compress_type==0: q.extra=b'\0'*((-(z.fp.tell()+30+len(i.filename)))%4)
        z.writestr(q,data)
# keep the original signing block (certificate identity); system files are not digest-checked. Same method as patch_apk.py
r=open(sys.argv[1],'rb').read(); e=r.rfind(b'PK\5\6'); cd=struct.unpack_from('<I',r,e+16)[0]; assert r[cd-16:cd]==b'APK Sig Block 42'
bs=struct.unpack_from('<Q',r,cd-24)[0]+8; blk=r[cd-bs:cd]
w=bytearray(open(sys.argv[2],'rb').read()); e=w.rfind(b'PK\5\6'); cd=struct.unpack_from('<I',w,e+16)[0]; struct.pack_into('<I',w,e+16,cd+bs)
open(sys.argv[2],'wb').write(w[:cd]+blk+w[cd:]); assert zipfile.ZipFile(sys.argv[2]).testzip() is None
print([s for s in S if b'140' in s ],len(new))
