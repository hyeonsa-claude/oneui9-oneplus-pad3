import zipfile,os,sys
d,o=sys.argv[1:3]; b=os.path.basename(d.rstrip('/\\')); t=o+'.part'
with zipfile.ZipFile(t,'w',allowZip64=True) as z:
    for r,_,fs in os.walk(d):
        for f in sorted(fs):
            p=os.path.join(r,f); z.write(p,os.path.join(b,os.path.relpath(p,d)),zipfile.ZIP_DEFLATED,1)
os.replace(t,o); print(os.path.getsize(o))
