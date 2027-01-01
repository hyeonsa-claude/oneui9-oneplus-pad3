# standbypatch.py <audioserver> <out>: the mixer code is linked into audioserver itself (libaudioflinger.so is not used by it).
# A property of the OnePlus side sets the output standby delay to 1 s; waking an LE Audio headset takes about 1 s, so clicks after a
# short pause were lost. Use Samsung's and Android's own default of 3000 ms.
import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); a=0x1b08c4
assert struct.unpack_from('<III',b,a-4)==(0x52817701,0x9404a4bb,0x2a0003f3),'not the known audioserver'
struct.pack_into('<I',b,a,0x52817700)  # bl property_get_int32 -> mov w0,#3000
open(sys.argv[2],'wb').write(b); print('patched')