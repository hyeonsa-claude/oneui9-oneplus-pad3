# shotinfo.py <name>: size and exposure facts of a photo or video from stdin; never shows the picture
import sys,io,struct
d=sys.stdin.buffer.read()
if d[4:8]==b'ftyp':
    i=d.find(b'mvhd'); ts,du=struct.unpack('>II',d[i+16:i+24]) if d[i+4]==0 else struct.unpack('>IQ',d[i+24:i+36]); print(sys.argv[1],len(d),'sec',round(du/ts,2),'tracks',d.count(b'trak'))
else:
    from PIL import Image,ImageStat
    i=Image.open(io.BytesIO(d)); i.load(); e=i._getexif() or {}; print(sys.argv[1],len(d),i.size,'f35',e.get(41989),'exp',e.get(33434),'iso',e.get(34855),'mean',[round(x) for x in ImageStat.Stat(i.convert('RGB').resize((160,120))).mean])
