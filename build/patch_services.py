"""Apply Pad 3 patches to the disassembled services.jar (fresh copy each run), assemble, pack."""
import subprocess,shutil,os,re,sys,zipfile
R=sys.argv[1]; B='/root/port/out/sv/'; T='/root/port/out/svp/'
shutil.rmtree(T,ignore_errors=True); 
for i in '01': shutil.copytree(B+'sm'+i,T+'sm'+i)
def path(c):
    for i in '01':
        p=T+'sm'+i+'/'+c+'.smali'
        if os.path.exists(p): return p
    raise SystemExit('class not found '+c)
def edit(c,old,new,count=1):
    p=path(c); s=open(p).read(); assert s.count(old)==count,(c,s.count(old),old[:60]); open(p,'w').write(s.replace(old,new)); print('patched',c)
H='com/android/server/health/'
edit(H+'HealthRegCallbackAidl','''    if-nez p0, :cond_23

    return-void

    :cond_23
''','''    if-nez p0, :cond_23

    return-void

    :cond_23
    if-nez p2, :pad3_have

    invoke-static {}, Lcom/android/server/health/Pad3Hw;->noAttest()V

    invoke-static {p0}, Lcom/android/server/health/Pad3HealthBridge;->start(Lcom/android/server/BatteryService$$ExternalSyntheticLambda11;)V

    return-void

    :pad3_have
''')
c=H+'HealthServiceWrapperAidl$ServiceCallback$$ExternalSyntheticLambda0'; p=path(c); s=open(p).read()
i=s.index("ServiceCallback: ISehHealth service instance isn"); j=s.index('    throw p0',i); s=s[:j]+'    return-void'+s[j+len('    throw p0'):]; open(p,'w').write(s); print('patched',c)
shutil.copy(R+'/smali/Pad3HealthBridge.smali',T+'sm0/'+H)
exec(open(R+'/patch_more.py').read()) if os.path.exists(R+'/patch_more.py') else None
env=dict(os.environ,CLASSPATH='/root/port/tools/*')
ps=[subprocess.Popen(['java','-Xmx10g','com.android.tools.smali.smali.Main','a','-j','14','-a','34','-o',T+f'classes{i}.dex',T+'sm'+i],env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True) for i in '01']
for q in ps:
    o=q.communicate()[0]; print('smali',q.returncode,o[-1500:])
    if q.returncode: sys.exit(1)
import struct
for i in '01':
    h=open(T+f'classes{i}.dex','rb').read(0x70); hs=struct.unpack('<I',h[0x24:0x28])[0]; print('dex header',h[:7],hex(hs)); assert hs==0x70 and h[4:7] in (b'039',b'040'),'bad dex header'
src='/root/port/s/system/system/framework/services.jar'; out='/root/port/out/services.jar'
with zipfile.ZipFile(src) as a, zipfile.ZipFile(out,'w',zipfile.ZIP_STORED) as z:
    def add(n,data):
        zi=zipfile.ZipInfo(n,(2008,1,1,0,0,0)); off=z.fp.tell()+30+len(n); zi.extra=b'\0'*((-off)%4); z.writestr(zi,data)
    add('classes.dex',open(T+'classes0.dex','rb').read()); add('classes2.dex',open(T+'classes1.dex','rb').read())
    for n in a.namelist():
        if not n.endswith('.dex'): add(n,a.read(n))
# jars behind services.jar on the system server classpath were compiled against Samsung's services.jar; ART compares only the
# combined CRC of the dex entries, so keep that number equal to the original or all of them run without compiled code
import struct
def dexes(p): return {i.filename:i for i in zipfile.ZipFile(p).infolist() if i.filename.endswith('.dex')}
want=0
for i in dexes(src).values(): want^=i.CRC
d=dexes(out)
for n,i in d.items():
    if n!='classes.dex': want^=i.CRC
b=bytearray(open(out,'rb').read()); h=d['classes.dex'].header_offset; struct.pack_into('<I',b,h+14,want); k=b.index(b'PK\1\2',max(i.header_offset+i.file_size for i in d.values()))
while b[k:k+4]==b'PK\1\2':
    nl,el,cl=struct.unpack_from('<HHH',b,k+28)
    if bytes(b[k+46:k+46+nl])==b'classes.dex': struct.pack_into('<I',b,k+16,want); print('checksum kept')
    k+=46+nl+el+cl
open(out,'wb').write(b)
print('jar',os.path.getsize(out),zipfile.ZipFile(out).namelist()[:6])
