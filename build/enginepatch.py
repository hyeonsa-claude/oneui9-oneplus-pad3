# enginepatch.py <libaudiopolicyenginedefault.so> <out>: call sounds use the last connected headset unless its type is in a list of exclusions.
# LE Audio headsets are in that list, so an app that gives up its chosen device before its last sound (Discord's leave tone) is sent to the
# speaker. Replace LE Audio headset in the list by hearing aid, which is in it already. An app that picks the speaker still gets the speaker.
import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); a=0xcfa0; old=(0x08000000,0x20000004,0x20000000,0x400,0x8000,0x800,0x2)
assert struct.unpack_from('<7I',b,a)==old and b.count(struct.pack('<7I',*old))==1,'not the known exclusion list'
struct.pack_into('<I',b,a+8,0x08000000)
open(sys.argv[2],'wb').write(b); print('patched')