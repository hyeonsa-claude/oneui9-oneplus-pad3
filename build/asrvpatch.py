# asrvpatch.py <audioserver> <out>: Samsung's AudioPolicyClientImpl::setDeviceConnectedState only says "done" and never tells
# the audio HAL about an external device. OnePlus' AIDL audio HAL needs that call, or USB and Bluetooth headsets stay silent.
# Put the plain Android behaviour back: return AudioSystem::get_audio_flinger()->setDeviceConnectedState(port, state)
import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); o=0x2c1024; end=0x2c1104  # .text file offset == address
GET,DEC=0x2dce38,0x2d8098  # plt: get_audio_flinger (result pointer in x8), RefBase::decStrong
w=lambda a:struct.unpack_from('<I',b,a)[0]
def bl(a,t): return 0x94000000|((t-a)//4&0x3ffffff)
assert w(o)==0xd503233f and w(end)==0xd503233f and w(0x2c1040)==bl(0x2c1040,GET) and w(0x2c10c8)==bl(0x2c10c8,DEC),'not the known audioserver'
c=[0xd503233f, # paciasp
 0xd100c3ff,   # sub sp,sp,#0x30
 0xa9017bfd,   # stp x29,x30,[sp,#16]
 0xa90253f3,   # stp x19,x20,[sp,#32]
 0x910043fd,   # add x29,sp,#16
 0xaa0103f3,   # mov x19,x1  (port)
 0x2a0203f4,   # mov w20,w2  (state)
 0xf90007ff,   # str xzr,[sp,#8]
 0x910023e8,   # add x8,sp,#8
 'GET',
 0xf94007e0,   # ldr x0,[sp,#8]
 'CBZ',
 0xf9400008,   # ldr x8,[x0]
 0xf9410108,   # ldr x8,[x8,#512]  IAudioFlinger::setDeviceConnectedState
 0xaa1303e1,   # mov x1,x19
 0x2a1403e2,   # mov w2,w20
 0xd63f0100,   # blr x8
 0x2a0003f3,   # mov w19,w0
 0xf94007e8,   # ldr x8,[sp,#8]
 0xf9400109,   # ldr x9,[x8]
 0xf85e8129,   # ldur x9,[x9,#-24]
 0x8b090100,   # add x0,x8,x9
 0x910023e1,   # add x1,sp,#8
 'DEC',
 'B',
 0x12800013,   # fail: mov w19,#-1
 0x2a1303e0,   # out: mov w0,w19
 0xa94253f3,   # ldp x19,x20,[sp,#32]
 0xa9417bfd,   # ldp x29,x30,[sp,#16]
 0x9100c3ff,   # add sp,sp,#0x30
 0xd50323bf,   # autiasp
 0xd65f03c0]   # ret
fail=25; out=26
for i,v in enumerate(c):
    a=o+4*i
    if v=='GET': v=bl(a,GET)
    elif v=='DEC': v=bl(a,DEC)
    elif v=='CBZ': v=0xb4000000|(fail-i)<<5
    elif v=='B': v=0x14000000|(out-i)
    struct.pack_into('<I',b,a,v)
for a in range(o+4*len(c),end,4): struct.pack_into('<I',b,a,0xd4200000)  # unused rest: brk
open(sys.argv[2],'wb').write(b)
