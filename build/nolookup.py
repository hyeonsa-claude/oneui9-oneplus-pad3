"""nolookup.py <samsung lib64> <out>: libraries that look for Samsung-only security / performance parts answer "absent" at once, without asking or logging."""
import sys,struct,re,subprocess
S,O=sys.argv[1:]
RET=0xD65F03C0; BTI=0xD503245F
def stub(b,f,sym):
    """file offset of the call stub of an imported symbol (code addresses equal file offsets in these libraries)"""
    r=subprocess.run(['readelf','-rW',f],capture_output=True,text=True).stdout
    got=[int(l.split()[0],16) for l in r.splitlines() if re.search(r'JUMP_SLOT.* '+sym,l)]; assert len(got)==1,(f,sym,got)
    hit=[]
    for o in range(0,len(b)-12,4):
        a,l,_,j=struct.unpack_from('<4I',b,o) if o+16<=len(b) else (0,0,0,0)
        if j==0xD61F0220 and a&0x9F00001F==0x90000010 and l&0xFFC003FF==0xF9400211:
            imm=((a>>5&0x7FFFF)<<2|(a>>29&3)); imm-=(imm>>20&1)<<21
            if (o&~0xFFF)+(imm<<12)+((l>>10&0xFFF)<<3)==got[0]: hit.append(o)
    assert len(hit)==1,(f,sym,hit); return hit[0]
def do(name,*edits):
    f=S+'/'+name; b=bytearray(open(f,'rb').read())
    for at,old,new in edits:
        o=stub(b,f,at) if isinstance(at,str) else at
        if old is not None: assert struct.unpack_from('<I',b,o)[0]==old,(name,hex(o),hex(struct.unpack_from('<I',b,o)[0]))
        struct.pack_into('<%dI'%len(new),b,o,*new); print(name,at,hex(o))
    open(O+'/'+name,'wb').write(b)
LOG=('__android_log_print',None,[RET])
do('libhyperintf.so',(0x228c,0xD503233F,[0x2A1F03E0,RET]),LOG)
do('aidl_comm_kg_client.so',(0x44ec,0xD503233F,[BTI,0xA9007D1F,RET]))
do('libvkmanager.so',('\\S*ISehVaultKeeper10getService',None,[0xF900011F,RET]),LOG)
do('lib.engmode.samsung.so',('\\S*ISehEngmode10getService',None,[0xF900011F,RET]),LOG)
