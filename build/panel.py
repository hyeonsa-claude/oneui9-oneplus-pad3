"""panel.py: brightness of the Pad 3 panel for Samsung's display code.
arsc(bytes): Samsung's slider table (0..255 = slider, ..456 = outdoors) with the nits of this panel: same as Samsung when dim, 615 at the top of the slider, 930 outdoors.
lut(): panel level (0..1 of 2047) for each of the 457 steps, from OnePlus' measured table."""
import re,struct,sys
B='/root/port/'; N=457
def measured():
    s=open(B+'stock/my_product/vendor/etc/display_brightness_config_P_D.xml',encoding='utf8').read(); m=0; r=[]
    for x in re.findall(r'<level>([^<]*)</level>',s):
        m=max(m,float(x.split(',')[2])); r.append(m)
    assert len(r)==2048 and r[-1]==930; return r
def find(a):
    p=a.index(struct.pack('<If',0x04000008,2.311)); st=p-16  # entry 0: name, size/type, value
    for i in range(N): assert struct.unpack_from('<I',a,st+12*i)[0]==0x01000001+i,i
    assert struct.unpack_from('<I',a,st-4)[0]==N
    return st
def old(a):
    st=find(a); r=[]
    for i in range(N):
        t,v=struct.unpack_from('<II',a,st+12*i+4); assert t>>24 in (4,16),hex(t); r.append(float(v) if t>>24==16 else struct.unpack('<f',struct.pack('<I',v))[0])
    return r
def new(o):
    assert o[255]==420 and o[456]==750; return [n*(1+(615/420-1)*(i/255)**1.5) if i<=255 else 615+(n-420)*315/330 for i,n in enumerate(o)]
def arsc(a):
    a=bytearray(a); st=find(a); n=new(old(a)); assert all(y>x for x,y in zip(n,n[1:]))
    for i,x in enumerate(n): struct.pack_into('<If',a,st+12*i+4,0x04000008,round(x,3))
    return bytes(a)
def lut(o):
    m=measured(); r=[]
    for x in new(o):
        j=next(k for k in range(1,2048) if m[k]>=x-1e-6); lo=m[j-1] if j>1 else m[1]
        r.append(max(1,j if m[j]==lo else j-1+(x-lo)/(m[j]-lo))/2047)
    assert all(b>=a for a,b in zip(r,r[1:])); return r
if __name__=='__main__':
    import zipfile
    a=zipfile.ZipFile(B+'s/product/overlay/framework-res__gts9wifixx__auto_generated_rro_product.apk').read('resources.arsc'); o=old(a); n=new(o); l=lut(o)
    for i in (0,3,10,30,60,100,128,160,200,230,255,300,400,456): print('step',i,'samsung',round(o[i],1),'-> nits',round(n[i],1),'level',round(l[i]*2047))
    arsc(a); i=a.find(struct.pack('<II',0x10000008,111)); print('auto table',hex(i), struct.unpack_from('<%dI'%60,a,i-12*12-4) if i>0 else [hex(m.start()) for m in re.finditer(re.escape(struct.pack('<f',111.0)),a)])
