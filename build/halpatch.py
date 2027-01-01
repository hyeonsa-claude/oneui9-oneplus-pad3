# halpatch.py <libaudiohal@aidl.so> <out>: Samsung divides the output buffer size reported by the audio HAL by 8 unless the HAL answers
# "l_uhq_buffer_scaling=0". Only Samsung's HAL knows that question, so OnePlus' sizes (192 frames, ...) became 24, 18, 240 and apps were told so.
# Keep the HAL's own numbers, in getBufferSize and in the latency computed from it.
import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); assert b.count(b'l_uhq_buffer_scaling\0')==1
def put(a,old,new,before,after):
    assert struct.unpack_from('<III',b,a-4)==(before,old,after),'not the known library at %#x'%a; struct.pack_into('<I',b,a,new)
if len(sys.argv)==2:
    for a in (0x155e64,0x160aac): print(hex(a),[hex(x) for x in struct.unpack_from('<III',b,a-4)])
    sys.exit()
put(0x155e64,0xd343fd08,0xd503201f,0xf9400268,0xf9000268)  # lsr x8,x8,#3 -> nop
put(0x160aac,0xd343fd0a,0xaa0803ea,0x2a290149,0x7200013f)  # lsr x10,x8,#3 -> mov x10,x8
open(sys.argv[2],'wb').write(b); print('patched')