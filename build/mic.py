import numpy as np,os
F=int(os.environ.get('HZ','1000'))
r=48000; a=np.fromfile('downloads/mic.raw','<i2').astype(float); W=2400; t=np.arange(W)/r; h=np.hanning(W)
lv=np.array([2*abs((a[i:i+W]*h*np.exp(-2j*np.pi*F*t)).sum())/h.sum() for i in range(0,len(a)-W,W)]); base=np.median(lv)
print('recorded %.1f s, overall peak %d of 32767, tone floor %.1f'%(len(a)/r,abs(a).max(),base))
on=lv>max(base*4,lv.max()*.05); runs=[]; i=0
while i<len(on):
    if on[i]:
        j=i
        while j<len(on) and on[j]: j+=1
        if j-i>=8: runs.append((i,j))
        i=j
    i+=1
def mag(x,f): k=np.arange(len(x))/r; w=np.hanning(len(x)); return 2*abs((x*w*np.exp(-2j*np.pi*f*k)).sum())/w.sum()
quiet=np.concatenate([a[i*W:(i+1)*W] for i in range(len(lv)) if lv[i]<base*1.5][:20] or [a[:W]])
for i,j in runs:
    x=a[(i+3)*W:(j-3)*W]; x=x-x.mean(); f=mag(x,F); H=[mag(x,F*k) for k in range(2,6)]; e=x.std(); res=np.sqrt(max(e**2-f*f/2,0))
    print('burst %.2f-%.2f s: tone %.0f (%.1f dB over floor)  THD %.1f%%  other sound rms %.0f vs room %.0f  peak %d'%(i*.05,j*.05,f,20*np.log10(f/base),100*np.hypot.reduce(H)/f,res,quiet.std(),abs(x).max()))
print('bursts',len(runs))
