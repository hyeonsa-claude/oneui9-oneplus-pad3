# exit 0 only if every active audio queue is a pure tone no louder than -37 dBFS on both channels; unknown data = fail
import numpy as np,glob,os,sys
B=int(os.environ.get('HZ','1000'))//1000
ok=n=0
for p in sorted(glob.glob('downloads/fmq/*.*')):
    d=open(p,'rb').read()
    if not any(d): continue
    n+=1; body={16384:d[16:15376],8192:d[16:7696]}.get(len(d))
    if body is None or any(d[len(body)+16:]): print(os.path.basename(p),len(d),'unknown layout BAD'); continue
    w=np.frombuffer(body,'<i4').reshape(-1,2)/2**24; pk=abs(w).max(); pure=tot=0
    for ch in (0,1):
        for i in range(0,len(w)-48,24):
            y=w[i:i+48,ch]; y=y-y.mean(); e=(y**2).sum(); tot+=1; pure+=e>1e-9 and np.abs(np.fft.fft(y)[B])**2*2/48/e>.99
    good=.0005<pk<.0141 and pure>=.9*tot; ok+=good
    print(os.path.basename(p),'peak %.5f (%.1f dBFS) pure %d/%d %s'%(pk,20*np.log10(max(pk,1e-9)),pure,tot,'ok' if good else 'BAD'))
print('snapshots',n,'good',ok); sys.exit(0 if n>=5 and ok==n else 1)
