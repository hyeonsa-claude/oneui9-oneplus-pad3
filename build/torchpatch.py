"""torchpatch.py <in> <out>: cameraserver: One UI has 5 flashlight steps, this flash 4; step 5 made the system interface crash. Ask the hardware for at most 4."""
import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); site,cave=0x1959a4,0xd4d00  # .text file offset == address
w=lambda o:struct.unpack_from('<I',b,o)[0]
assert w(site)==0x2a0103f3 and w(0x195a04)==0x2a1303e1 and all(w(cave+4*i) in (0,0xd503201f,0xd4200020) for i in range(-6,8))
br=lambda a,t:0x14000000|((t-a)//4&0x3ffffff)
struct.pack_into('<I',b,site,br(site,cave))
for i,v in enumerate((0x52800093,0x6b13003f,0x1a93b033,br(cave+12,site+4))): struct.pack_into('<I',b,cave+4*i,v)  # mov w19,#4; cmp w1,w19; csel w19,w1,w19,lt; b back
open(sys.argv[2],'wb').write(b)
