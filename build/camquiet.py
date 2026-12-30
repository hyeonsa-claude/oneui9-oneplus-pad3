# keys the Pad 3 camera does not report: return "no value" at once instead of building an error line for each key of every frame
import sys,re
d=sys.argv[1]; n=0
for f,m in (('SemCaptureResult','a(Landroid/hardware/camera2/CaptureResult;Landroid/hardware/camera2/CaptureResult$Key;)Ljava/lang/Object;'),('SemCaptureRequest','b(Landroid/hardware/camera2/CaptureRequest$Builder;Landroid/hardware/camera2/CaptureRequest$Key;)Ljava/lang/Object;')):
    p=f'{d}/{f}.smali'; s=open(p).read(); i=s.index('.method public static '+m); e=s.index('.end method',i); b=s[i:e]
    assert b.count('move-exception p0')==1; b=b.replace('move-exception p0','move-exception p0\n\n    return-object v0',1); s=s[:i]+b+s[e:]; open(p,'w').write(s); n+=1
print('quiet',n)
