# oatsha.py <services.jar> <services.odex>: the compiled file must come from exactly this jar (a mismatch stops the start-up)
import sys,zipfile
j,o=sys.argv[1:]; r=open(j,'rb').read(); od=open(o,'rb').read(); bad=0
for i in zipfile.ZipFile(j).infolist():
    if i.filename.endswith('.dex'):
        h=i.header_offset; a=h+30+int.from_bytes(r[h+26:h+28],'little')+int.from_bytes(r[h+28:h+30],'little'); ok=r[a+12:a+32] in od; bad|=not ok; print(i.filename,'compiled from this jar' if ok else 'STALE')
sys.exit(bad)
