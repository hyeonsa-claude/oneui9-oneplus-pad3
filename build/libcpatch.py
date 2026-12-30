import subprocess,re,struct,sys
src='/root/port/out/rt/s/libc.so'; dst='/root/port/out/libc_zero.so'
d=bytearray(open(src,'rb').read())
sec={}
for l in subprocess.run(['readelf','-SW',src],capture_output=True,text=True).stdout.split('\n'):
    m=re.match(r'\s*\[\s*\d+\]\s+(\S+)\s+\S+\s+([0-9a-f]+)\s+([0-9a-f]+)\s+([0-9a-f]+)',l)
    if m: sec[m[1]]=(int(m[2],16),int(m[3],16),int(m[4],16))
def off(va):
    for n,(a,o,s) in sec.items():
        if a and a<=va<a+s and n!='.bss': return va-a+o
def va(o):
    for n,(a,f,s) in sec.items():
        if a and f<=o<f+s and n!='.bss': return o-f+a
sym={}
for l in subprocess.run(['readelf','-Ws',src],capture_output=True,text=True).stdout.split('\n'):
    p=l.split()
    if len(p)>=8 and p[-1] in('config_malloc_conf','je_opt_zero','je_malloc_conf','je_opt_junk_alloc','malloc_slow_flags') or (len(p)>=8 and 'malloc_conf_init' in p[-1]) : sym[p[-1]]=(int(p[1],16),p[2],p[6]); print(p)
c=sym['config_malloc_conf'][0]; o=off(c); ptr=struct.unpack('<Q',d[o:o+8])[0]
print('config_malloc_conf @%x file %x -> %x'%(c,o,ptr), bytes(d[off(ptr):off(ptr)+20]) if off(ptr) else None)
r=subprocess.run(['readelf','-rW',src],capture_output=True,text=True).stdout
print('reloc lines:',[l for l in r.split('\n') if '%016x'%c in l or l.strip().startswith('%x'%c)][:3])
s=b'<jemalloc>: Error in munmap(): %s\n'; i=d.find(s); print('donor string at',hex(i), 'count',d.count(s))
if False:
    d[i:i+len(s)+1]=b'zero:true\0'+b'\0'*(len(s)+1-10)
    d[o:o+8]=struct.pack('<Q',va(i)); open(dst,'wb').write(d); print('written; new ptr %x'%va(i))
pat=struct.pack('<QQQ',c,0x403,0x20399); k=d.find(pat); print('raw rela at',k, 'count',bytes(d).count(pat))
asm=open('/root/port/out/libc.asm').read().split('\n'); fn=''; reg={}
for l in asm:
    m=re.match(r'^[0-9a-f]+ <(.+)>:',l)
    if m: fn=m[1]; reg={}; continue
    m=re.search(r'adrp\s+(x\d+), ([0-9a-f]+)',l)
    if m: reg[m[1]]=int(m[2],16); continue
    m=re.search(r'(?:ldr\s+\S+, \[(x\d+), #(\d+)\]|add\s+\S+, (x\d+), #0x([0-9a-f]+))',l)
    if m:
        b=m[1] or m[3]; o2=int(m[2]) if m[2] else int(m[4],16)
        if b in reg and reg[b]+o2==c: print('used in',fn[:60],l.strip()[:70])
if '--write' in sys.argv and k>0:
    d=bytearray(open(src,'rb').read()); d[i:i+len(s)+1]=b'zero:true\0'+b'\0'*(len(s)+1-10)
    d[k+16:k+24]=struct.pack('<Q',va(i)); open(dst,'wb').write(d); print('written, addend %x'%va(i), 'size',len(d))
