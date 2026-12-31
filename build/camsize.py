# Samsung's photo size table has no 4160-wide sizes; the OnePlus 13 MP rear sensor offers only those. Turn the Tab S9 rear sizes into them.
import re,sys
p=sys.argv[1]; s=open(p,encoding='utf8').read()
m=re.search(r'\.method public constructor <init>\(Ljava/lang/String;IIIILj9/b;I\)V\n    \.registers 8\n',s); assert m
t=''
for i,(w,h,nw,nh) in enumerate([(4128,3096,4160,3120),(4128,2322,4160,2340),(3088,3088,3120,3120)]):
    assert f'"RESOLUTION_{w}X{h}"' in s and f'"RESOLUTION_{nw}X{nh}"' not in s
    t+=f'''    const/16 v0, 0x{w:x}
    if-ne p4, v0, :pad3_{i}
    const/16 v0, 0x{h:x}
    if-ne p5, v0, :pad3_{i}
    const/16 p4, 0x{nw:x}
    const/16 p5, 0x{nh:x}
    goto :pad3_done
    :pad3_{i}
'''
s=s[:m.start()]+m.group(0).replace('.registers 8','.registers 9')+t+'    :pad3_done\n'+s[m.end():]
open(p,'w',encoding='utf8',newline='\n').write(s); print('rear photo sizes: 3')
# saved choice of an earlier version, before anything reads the settings
q=sys.argv[2]; s=open(q,encoding='utf8').read()
s,n=re.subn(r'(    invoke-super \{p0\}, Landroid/app/Application;->onCreate\(\)V\n)',r'\1\n    invoke-static {p0}, Lcom/samsung/android/camera/core2/Pad3Cam;->migrate(Landroid/content/Context;)V\n',s); assert n==1
open(q,'w',encoding='utf8',newline='\n').write(s)
