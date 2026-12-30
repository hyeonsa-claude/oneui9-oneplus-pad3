import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); o=0x65734  # std::string getRotValue(), result pointer in x8; .text file offset == address
w=lambda i:struct.unpack_from('<I',b,o+4*i)[0]
assert w(0)==0xd503233f and w(1)==0xd10203ff,(hex(w(0)),hex(w(1)))
for i,v in enumerate((0xd503233f,0xa9007d1f,0xf900091f,0xd50323bf,0xd65f03c0)): struct.pack_into('<I',b,o+4*i,v)  # paciasp; stp xzr,xzr,[x8]; str xzr,[x8,#16]; autiasp; ret
open(sys.argv[2],'wb').write(b)
