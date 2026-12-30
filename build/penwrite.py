# penwrite.py <x0> <y0> <size>: handwriting "가나다" as pen digitizer frames for a landscape (rotation 1) screen -> downloads/pen.bin, pen.idx
import struct,sys
x0,y0,S=map(float,sys.argv[1:4])
# strokes in a 1x1 cell per syllable
G=[[(.08,.2),(.42,.2),(.36,.5),(.1,.82)]]; A=[[(.7,.05),(.7,.95)],[(.7,.45),(.92,.45)]]; N=[[(.1,.2),(.1,.72),(.5,.68)]]; D=[[(.1,.2),(.48,.2)],[(.1,.2),(.1,.74),(.52,.7)]]
W=[(i,s) for i,c in enumerate((G+A,N+A,D+A)) for s in c]
ev=lambda t,c,v: struct.pack('<qqHHi',0,0,t,c,v)
out=b''; idx=[]
def frame(*e):
    global out
    b=b''.join(ev(*x) for x in e)+ev(0,0,0); out+=b; idx.append(len(b)//24)
def pos(i,p): sx=x0+(i*1.15+p[0])*S; sy=y0+p[1]*S; return (3,0,int((2400-sy)*10)),(3,1,int(sx*10))
for i,s in W:
    P=[]
    for a,b in zip(s,s[1:]):
        n=max(4,int((abs(a[0]-b[0])+abs(a[1]-b[1]))*45)); P+=[(a[0]+(b[0]-a[0])*k/n,a[1]+(b[1]-a[1])*k/n) for k in range(n)]
    P.append(s[-1]); m=len(P)
    for k in range(3): frame((1,0x140,1),*pos(i,P[0]),(3,25,1),(3,24,0))
    for k,p in enumerate(P): frame(*pos(i,p),(3,25,0),(3,24,int(3000+9000*k/m)),*(((1,0x14a,1),) if k==0 else ()))
    frame((1,0x14a,0),(3,24,0),(3,25,1)); frame((1,0x140,0))
open('downloads/pen.bin','wb').write(out); open('downloads/pen.idx','w',newline='\n').write('\n'.join(map(str,idx))+'\n'); print(len(idx),'frames')
