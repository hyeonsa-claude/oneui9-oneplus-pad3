# OnePlus HAL has no samsung.android.scaler.availableVideoConfigurations, so every recording size was refused before the camera opened.
# P() is used only for that size check: return sizes both HAL cameras list as outputs, plus 3840x2160 (rear only; the app offers it per camera-feature.xml).
import re,sys
p=sys.argv[1]; s=open(p,encoding='utf8').read()
sizes=[(3840,2160),(1920,1440),(1920,1080),(1440,1080),(1280,960),(1280,720),(1728,1080),(1080,1080),(720,720),(720,480),(640,480)]
data=''.join('        0x%x\n'%v for w,h in sizes for v in (w,h,15,30,0,0))
body=f'''    .registers 3

    const/16 v0, 0x{len(sizes)*6:x}

    new-array v0, v0, [I

    fill-array-data v0, :pad3_sizes

    invoke-static {{v0}}, Lcom/samsung/android/camera/core2/container/VideoStreamConfig;->a([I)Ljava/util/ArrayList;

    move-result-object v0

    return-object v0

    :pad3_sizes
    .array-data 4
{data}    .end array-data
.end method'''
s,n=re.subn(r'(\.method public final P\(\)Ljava/util/List;\n).*?\n\.end method',lambda m:m.group(1)+body,s,flags=re.S)
assert n==1,n; open(p,'w',encoding='utf8',newline='\n').write(s); print('video sizes:',len(sizes))
