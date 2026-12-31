"""annot.py <elf> <asm> <from> <to>: listing with string arguments resolved"""
import re,sys
d=open(sys.argv[1],'rb').read(); a0,a1=int(sys.argv[3],16),int(sys.argv[4],16); pg={}
for l in open(sys.argv[2]):
    m=re.match(r'\s*([0-9a-f]+):\t(.*)',l)
    if not m: continue
    a=int(m[1],16)
    if a<a0-0x100: continue
    if a>a1: break
    t=m[2].rstrip(); x=re.match(r'adrp\s+(x\d+), ([0-9a-f]+)',t)
    if x: pg[x[1]]=int(x[2],16); continue
    x=re.match(r'add\s+x\d+, (x\d+), #0x([0-9a-f]+)',t); s=''
    if x and x[1] in pg:
        p=pg[x[1]]+int(x[2],16); c=d[p:d.find(b'\0',p)]
        if 0<len(c)<120 and all(31<y<127 for y in c): s='   ; "'+c.decode()+'"'
    if a>=a0: print(f'{a:x} {t.split("//")[0].strip()[:95]}{s}')
