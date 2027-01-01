# mp4info.py <file>: track type, duration, samples, longest gap between samples
import struct,sys
d=open(sys.argv[1],'rb').read()
def boxes(a,b):
    while a+8<=b:
        n,t=struct.unpack('>I4s',d[a:a+8]); h=8
        if n==1: n=struct.unpack('>Q',d[a+8:a+16])[0]; h=16
        if n==0: n=b-a
        if n<h: return
        yield t.decode('latin1'),a+h,a+n; a+=n
def get(r,*p):
    for k in p:
        r=next(((a,b) for t,a,b in boxes(*r) if t==k),None)
        if r is None: return None
    return r
mv=get((0,len(d)),'moov')
for t,a,b in boxes(*mv):
    if t!='trak': continue
    h=get((a,b),'mdia','hdlr'); md=get((a,b),'mdia','mdhd'); o=md[0]; ts,du=struct.unpack('>IQ',d[o+20:o+32]) if d[o] else struct.unpack('>II',d[o+12:o+20])
    st=get((a,b),'mdia','minf','stbl'); s=get(st,'stts'); c=struct.unpack('>I',d[s[0]+4:s[0]+8])[0]; e=[struct.unpack('>II',d[s[0]+8+8*i:s[0]+16+8*i]) for i in range(c)]
    f=get(st,'stsd'); n=sum(x for x,_ in e)
    print(d[h[0]+8:h[0]+12].decode(),d[f[0]+12:f[0]+16].decode(),'%.2fs'%(du/ts),'samples',n,'rate %.2f/s'%(n/(du/ts)),'longest gap %.0f ms'%(max(y for _,y in e)*1000/ts))