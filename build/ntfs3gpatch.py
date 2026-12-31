"""ntfs3gpatch.py <in> <out>: OnePlus' ntfs-3g cuts the disk name at a comma, and Android names disks "public:8,1".
The comma is kept as byte 1 while the options are taken apart and put back right before mount()."""
import sys,struct,subprocess,tempfile,os
b=bytearray(open(sys.argv[1],'rb').read()); T=tempfile.mkdtemp()
secs=subprocess.run(['readelf','-SW',sys.argv[1]],capture_output=True,text=True).stdout
l=[x.split(']')[1].split() for x in secs.splitlines() if ' .text ' in x][0]; off=int(l[2],16)-int(l[3],16)
w=lambda a:struct.unpack_from('<I',b,a-off)[0]
def p(a,v): struct.pack_into('<I',b,a-off,v)
bl=lambda a,t:0x94000000|((t-a)//4&0x3ffffff)
CAVE,END=0x267fc,0x268a0   # handling of the "large_read" option (Linux 2.4)
assert w(0x267f4)==0x71002f3f and w(0x267f8)==0x54000001|((0x268a0-0x267f8)//4)<<5 and w(0x1e338)==bl(0x1e338,0x1d974) and w(0x26c6c)==bl(0x26c6c,0x26230)
open(T+'/a.s','w').write('''.text
A: stp x29,x30,[sp,#-32]!
 str x0,[sp,#16]
 bl append
 ldr x9,[sp,#16]
 ldr x10,[x9]
 cbz x10,3f
1: ldrb w11,[x10],#1
 cbnz w11,1b
 sub x10,x10,#1
2: ldrb w11,[x10,#-1]!
 cmp w11,#'='
 b.eq 3f
 cmp w11,#','
 b.ne 2b
 mov w11,#1
 strb w11,[x10]
 b 2b
3: ldp x29,x30,[sp],#32
 ret
.global B
B: mov x10,x28
4: ldrb w11,[x10],#1
 cbz w11,5f
 cmp w11,#1
 b.ne 4b
 mov w11,#','
 sturb w11,[x10,#-1]
 b 4b
5: b next
''')
X='aarch64-linux-gnu-'; r=lambda *a:subprocess.run(a,check=True)
r(X+'as','-o',T+'/a.o',T+'/a.s'); r(X+'ld','-Ttext',hex(CAVE),'-e','0','--defsym','append=0x1d974','--defsym','next=0x26230','-o',T+'/a',T+'/a.o'); r(X+'objcopy','-O','binary','-j','.text',T+'/a',T+'/a.bin')
c=open(T+'/a.bin','rb').read(); assert len(c)<=END-CAVE,len(c)
B=int([x.split()[0] for x in subprocess.run([X+'nm',T+'/a'],capture_output=True,text=True).stdout.splitlines() if x.split()[-1]=='B'][0],16)
b[CAVE-off:CAVE-off+len(c)]=c; p(0x267f8,0x14000000|(0x268a0-0x267f8)//4); p(0x1e338,bl(0x1e338,CAVE)); p(0x26c6c,bl(0x26c6c,B))
open(sys.argv[2],'wb').write(b); print('ntfs-3g',len(c),hex(B))
