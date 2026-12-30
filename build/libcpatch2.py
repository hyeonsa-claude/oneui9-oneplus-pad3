# Turn on jemalloc's opt.zero in Samsung's libc (OnePlus vendor blobs assume zero-filled heap, as with scudo)
import struct
d=bytearray(open('/root/port/out/rt/s/libc.so','rb').read())
import subprocess,re
t=[l for l in subprocess.run(['readelf','-SW','/root/port/out/rt/s/libc.so'],capture_output=True,text=True).stdout.split('\n') if ' .text ' in l][0]
m=re.search(r'\.text\s+\S+\s+([0-9a-f]+)\s+([0-9a-f]+)',t); delta=int(m[2],16)-int(m[1],16)
strb=0x39000000|(3036<<10)|(10<<5)|9
for va,old,new in [(0x70de4,0x39000000|1<<22|(3020<<10)|(8<<5)|8,0x52800029),(0x70de8,0x39000000|1<<22|(3024<<10)|(9<<5)|9,strb),(0x70df0,0x2a090508,0x52800008)]:
    o=va+delta; cur=struct.unpack('<I',d[o:o+4])[0]; assert cur==old,(hex(va),hex(cur),hex(old)); d[o:o+4]=struct.pack('<I',new)
open('/root/port/out/libc_zero.so','wb').write(d); print('patched 3 instructions')
