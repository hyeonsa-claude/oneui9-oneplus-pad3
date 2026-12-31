import sys,struct
b=bytearray(open(sys.argv[1],'rb').read()); o=0x65734  # std::string getRotValue(), result pointer in x8; .text file offset == address
w=lambda i:struct.unpack_from('<I',b,o+4*i)[0]
assert w(0)==0xd503233f and w(1)==0xd10203ff,(hex(w(0)),hex(w(1)))
for i,v in enumerate((0xd503233f,0xa9007d1f,0xf900091f,0xd50323bf,0xd65f03c0)): struct.pack_into('<I',b,o+4*i,v)  # paciasp; stp xzr,xzr,[x8]; str xzr,[x8,#16]; autiasp; ret
# NTFS: Samsung allows it with ntfs-3g only when the device calls itself "laptop"; take that way always
for a,old,to in ((0x103184,0x36000000,0x103238),(0x1028ec,0x54000000,0x102c34),(0x102a44,0x54000000,0x102cc0),(0x103630,0x54000000,0x103a2c)):
    x=struct.unpack_from('<I',b,a)[0]; d=(to-a)//4
    assert x==(old|(d&0x3fff)<<5|8) if old==0x36000000 else x==(old|(d&0x7ffff)<<5),(hex(a),hex(x))
    struct.pack_into('<I',b,a,0x14000000|d)
# NTFS sticks: Samsung's vold looks for tools this system image does not have; OnePlus' own tools are at the top of system_ext (same length paths)
for a,c in ((b'/system/bin/ntfs-3g',b'/system_ext/ntfs-3g'),(b'/system/bin/ntfsfix',b'/system_ext/ntfsfix'),(b'/system/bin/mkntfs',b'/system_ext/mkntfs')):
    assert len(a)==len(c) and b.count(a+b'\0')==1,a; b=b.replace(a+b'\0',c+b'\0')
open(sys.argv[2],'wb').write(b)
