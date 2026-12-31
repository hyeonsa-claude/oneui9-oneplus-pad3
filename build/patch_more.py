# Samsung-only HALs that never exist on Pad 3: look once instead of waiting forever
W='Landroid/os/ServiceManager;->waitForService('
for c in ('com/android/server/knox/dar/ddar/ta/TAProxy','com/android/server/enterprise/hdm/HdmVendorController','com/samsung/android/displayquality/SemDisplayQualityAidlClient'):
    edit(c,W,'Landroid/os/ServiceManager;->checkService(')

# Samsung display/battery/touch settings -> Pad 3 hardware (java/com/android/server/health/Pad3Hw.java)
K='Lcom/android/server/health/Pad3Hw;->'
W=T+'jw/'; shutil.rmtree(W,ignore_errors=True); os.makedirs(W+'c'); os.makedirs(W+'d')
import glob
src=[R+'/java/com/android/server/health/Pad3Hw.java',R+'/java/com/android/server/health/Pad3Pen.java',R+'/java/com/android/server/health/Pad3Rate.java']+glob.glob(R+'/stub/**/*.java',recursive=True)
subprocess.run(['javac','--release','17','-d',W+'c']+src,check=True)
subprocess.run(['java','-cp','/root/port/d8/r8.jar','com.android.tools.r8.D8','--min-api','34','--release','--output',W+'d',*glob.glob(W+'c/com/android/server/health/Pad3*.class')],check=True)
subprocess.run(['bash',R+'/refcheck.sh',R],check=True)  # a wrong stub once crashed system_server
subprocess.run(['java','com.android.tools.smali.baksmali.Main','d','-o',W+'s',W+'d/classes.dex'],env=dict(os.environ,CLASSPATH='/root/port/tools/*'),check=True)
for f in glob.glob(W+'s/com/android/server/health/*.smali'): shutil.copy(f,T+'sm0/'+H); print('added',os.path.basename(f))
M='com/samsung/android/hardware/display/SemMdnieManagerService'
def head(c,sig,code):
    p=path(c); s=open(p).read(); i=s.index(sig); j=s.index('\n',s.index('.registers',i))+1; assert s.count(sig)==1,sig
    open(p,'w').write(s[:j]+code+s[j:]); print('patched',c,sig[-40:])
handled=lambda pth,val:f'''
    invoke-static {{{pth}, {val}}}, {K}display(Ljava/lang/String;Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :pad3_no

    const/4 v0, 0x1

    return v0

    :pad3_no
'''
head(M,'.method public static sysfsWriteSting(Ljava/lang/String;Ljava/lang/String;)Z',handled('p0','p1'))
head(M,'.method public static sysfsWrite(ILjava/lang/String;)Z','''
    invoke-static {p0}, Ljava/lang/Integer;->toString(I)Ljava/lang/String;

    move-result-object v1
'''+handled('p1','v1'))
p=path(M); s=open(p).read(); i=s.index('.method public static sysfsWrite_CB('); j=s.index('    const/4 p2, 0x0\n',i)
s=s[:j]+handled('p1','p0')+'\n'+s[j:]; open(p,'w').write(s); print('patched CB')
s=open(p).read(); i=s.index('.method public final setNightMode(ZI)Z'); k='    const-string v4, "/sys/class/mdnie/mdnie/night_mode"\n'; j=s.index(k,i); g=re.search(r'\n    :goto_1b8\n',s[j:]); assert g
s=s[:j]+f'''    invoke-virtual {{v0}}, L{M};->getNightModeCct()I

    move-result v5

    invoke-static {{v1, v4, v5}}, {K}night(ZII)V

    goto/16 :goto_1b8

'''+s[j:]; open(p,'w').write(s); print('patched night')
head('com/android/server/battery/BattUtils','.method public static writeNode(Ljava/lang/String;Ljava/lang/String;)Z',handled('p0','p1').replace('display(','batteryNode('))
edit('com/android/server/policy/PhoneWindowManagerExt$SettingsObserver$$ExternalSyntheticLambda0','    iput-boolean v4, p1, Lcom/android/server/policy/PhoneWindowManagerExt;->mIsDoubleTapToWakeUp:Z\n',f'''    iput-boolean v4, p1, Lcom/android/server/policy/PhoneWindowManagerExt;->mIsDoubleTapToWakeUp:Z

    invoke-static {{v4}}, {K}doubleTap(Z)V
''')
p=T+'sm0/'+H+'Pad3HealthBridge.smali'; s=open(p).read(); a='    new-instance v2, Lvendor/samsung/hardware/health/SehHealthInfo;\n'; assert s.count(a)==1
open(p,'w').write(s.replace(a,f'    iget v2, v0, Landroid/hardware/health/HealthInfo;->batteryLevel:I\n    invoke-static {{v2}}, {K}level(I)V\n'+a)); print('patched level')

# Face unlock: OnePlus HAL is a plain AOSP IFace, without Samsung's ISehFace extension -> use Samsung's own "JDM" (standard HAL) path, face only
edit('com/android/server/biometrics/SemBiometricFeature','    sput-boolean v0, Lcom/android/server/biometrics/SemBiometricFeature;->FEATURE_JDM_HAL:Z\n','''    const/4 v1, 0x1

    sput-boolean v1, Lcom/android/server/biometrics/SemBiometricFeature;->FEATURE_JDM_HAL:Z
''')

# factory test-line link: its daemon is not started on this tablet, so it only fails every 5 seconds
edit('com/android/server/SystemServer','    const-string/jumbo v0, "SatsService"\n\n','    goto :goto_8c\n\n    const-string/jumbo v0, "SatsService"\n\n')
# battery level straight from the gauge the Pad 3 has
head('com/android/server/BatteryService$LocalService','.method public final getBatteryLevelRaw()I',"""
    invoke-static {}, Lcom/android/server/health/Pad3Hw;->rawSoc()I

    move-result p0

    return p0
""")
# no GPS hardware, so this monitor is never connected; the caller already handles null
edit('com/android/server/location/LocationManagerService','''    const-string/jumbo p0, "NSMonitorService is not connected, return null"\n\n    invoke-static {v1, p0}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;)I\n\n''','')

# RAM Plus: this kernel has no storage-backed swap, so the setting sizes the compressed swap instead (8 GB + choice; 4 GB = stock's 12 GB). fstab.zram.<MB>
def body(c,sig,code):
    p=path(c); s=open(p).read(); assert s.count(sig)==1,sig; i=s.index(sig)+len(sig); j=s.index('.end method',i); open(p,'w').write(s[:i]+'\n'+code+s[j:]); print('replaced',c,sig[-50:])
NS='com/android/server/NandswapManager'
body(NS,'.method public static getAvailSizeList()Ljava/lang/String;','    .registers 1\n\n    const-string v0, "2,4,6,8"\n\n    return-object v0\n')
body(NS,'.method public static getDefaultRamExpandSize()I','    .registers 1\n\n    const/16 v0, 0x1000\n\n    return v0\n')
body(NS,'.method public static -$$Nest$smisBackingDevSet()Z','    .registers 1\n\n    const/4 v0, 0x1\n\n    return v0\n')
head(NS,'.method public static -$$Nest$smsetExpandSizeAndList(Landroid/content/Context;I)V',"""
    if-gez p1, :pad3_set

    const/16 p1, 0x1000

    :pad3_set
""")
# the same missing storage swap: its write-back quota is always 0 here, reading the absent node only logged a warning every few seconds
body('com/android/server/chimera/ppn/PerProcessNandswap$ZramInfo','.method public static readZramWritebackLimit()J','    .registers 2\n\n    const-wide/16 v0, 0x0\n\n    return-wide v0\n')
# white balance sliders: the code only writes when Samsung's node exists; Pad3Hw answers for it
p=path(M); s=open(p).read(); i=s.index('AP setWhiteBalanceMode : Main RGB offset ('); g=re.compile(r'    invoke-static \{v8\}, Lcom/android/server/BatteryService\$\$ExternalSyntheticOutline0;->m\(Ljava/lang/String;\)Z\n(?:\s*\n)*    move-result p1\n').search(s,i); assert g and g.start()-i<6000
s=s[:g.end()]+'\n    const/4 p1, 0x1\n'+s[g.end():]; open(p,'w').write(s); print('patched white balance')

# magnetic cover: Samsung's own code for a cover sensor (0 = closed, 1 = open), pointed at the sensor of the Pad 3 (same values, wake-up sensor)
CV='com/android/server/sepunion/cover/CoverManagerServiceImpl'; p=path(CV); s=open(p).read()
a='    const p2, 0x10040\n'; b='    invoke-virtual {p1, p2}, Landroid/hardware/SensorManager;->getDefaultSensor(I)Landroid/hardware/Sensor;\n'
assert s.count(a)==1 and s.count(b)==1
s=s.replace(a,'    const p2, 0x1fa263a\n\n    const/4 v1, 0x1\n').replace(b,'    invoke-virtual {p1, p2, v1}, Landroid/hardware/SensorManager;->getDefaultSensor(IZ)Landroid/hardware/Sensor;\n')
a='    iput-boolean v1, v0, L'+CV+';->mSupportHallIcSensor:Z\n'; assert s.count(a)==1
s=s.replace(a,'    const/4 v1, 0x1\n\n'+a); open(p,'w').write(s); print('patched cover sensor')

# battery nodes of Samsung drivers that this kernel does not have: no failed reads and writes
BU='com/android/server/battery/BattUtils'
head(BU,'.method public static writeNode(Ljava/lang/String;Ljava/lang/String;)Z',f"""
    invoke-static {{p0}}, {K}absent(Ljava/lang/String;)Z

    move-result v0

    if-eqz v0, :pad3_there

    const/4 v0, 0x0

    return v0

    :pad3_there
""")
head(BU,'.method public static readNode(Ljava/lang/String;Z)Ljava/lang/String;',f"""
    invoke-static {{p0}}, {K}batteryRead(Ljava/lang/String;)Ljava/lang/String;

    move-result-object v0

    if-eqz v0, :pad3_real

    return-object v0

    :pad3_real
""")
edit(BU,'    invoke-static {p0}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I\n','    invoke-virtual {p0}, Ljava/lang/String;->isEmpty()Z\n\n    move-result v0\n\n    if-eqz v0, :pad3_num\n\n    const/4 p0, -0x1\n\n    return p0\n\n    :pad3_num\n    invoke-static {p0}, Ljava/lang/Integer;->parseInt(Ljava/lang/String;)I\n')

# 144 Hz in the apps OnePlus lists for this panel
Q='Lcom/android/server/health/Pad3Rate;->'; MD='com/android/server/display/mode/DisplayModeDirector'; SP='L'+MD+'$DesiredDisplayModeSpecs;'
head(MD,'.method public final getDesiredDisplayModeSpecs(I)'+SP,f"""
    invoke-static/range {{p0 .. p1}}, {Q}director(L{MD};I)V
""")
edit(MD,'    monitor-exit v7\n\n    return-object v18\n',f'    invoke-static/range {{v18 .. v18}}, {Q}specs({SP})V\n\n    monitor-exit v7\n\n    return-object v18\n')
head('com/android/server/wm/ActivityTaskManagerService','.method public final setLastResumedActivityUncheckLocked(Lcom/android/server/wm/ActivityRecord;Ljava/lang/String;)V',f"""
    iget-object v0, p1, Lcom/android/server/wm/ActivityRecord;->packageName:Ljava/lang/String;

    invoke-static {{v0}}, {Q}focus(Ljava/lang/String;)V
""")

# double tap on the pen's barrel arrives over Bluetooth (Pad3Pen) and starts Samsung's own S Pen double tap action
SG='com/android/server/smartclip/SpenGestureManagerService'
p=path(SG+'$4'); s=open(p).read(); i=s.index('.method public synthetic constructor <init>' if '.method public synthetic constructor <init>' in s else '<init>('); j=s.index('    return-void\n',i)
s=s[:j]+'    invoke-static {p0}, Lcom/android/server/health/Pad3Pen;->tap(Ljava/lang/Runnable;)V\n\n'+s[j:]; open(p,'w').write(s); print('patched pen tap')
head(SG+'$4','.method public final run()V',f"""
    iget-object v0, p0, L{SG}$4;->this$0:L{SG};

    iget-object v1, v0, L{SG};->mLastDoubleTapPosition:Landroid/graphics/Point;

    if-nez v1, :pad3_pos

    new-instance v1, Landroid/graphics/Point;

    invoke-direct {{v1}}, Landroid/graphics/Point;-><init>()V

    iput-object v1, v0, L{SG};->mLastDoubleTapPosition:Landroid/graphics/Point;

    :pad3_pos
""")

# no GPS receiver: apps that ask for "gps" only are given the combined (fused) location
LM='com/android/server/location/LocationManagerService'; p=path(LM); s=open(p).read(); LS='.method public final getLocationProviderManager(Ljava/lang/String;)Lcom/android/server/location/provider/LocationProviderManager;'
i=s.index(LS); j=s.index('.end method',i); b=s[i:j]; assert b.count('    .registers 5\n')==1
b=b.replace('    .registers 5\n','    .registers 6\n\n    move-object v3, p0\n'); k=b.rindex('    return-object v0'); assert ':cond_26' in b[k-60:k]
b=b[:k]+f"""    invoke-static {{p1}}, {K}gps(Ljava/lang/String;)Z

    move-result v1

    if-eqz v1, :pad3_none

    const-string p1, "fused"

    invoke-virtual {{v3, p1}}, L{LM};->getLocationProviderManager(Ljava/lang/String;)Lcom/android/server/location/provider/LocationProviderManager;

    move-result-object v0

    :pad3_none
"""+b[k:]; open(p,'w').write(s[:i]+b+s[j:]); print('patched gps')

# brightness: Samsung hands the panel a level of its own tablet's display; use the level that gives the same nits on this panel
sys.path.insert(0,R); import panel as _pn, struct as _st
_l=_pn.lut(_pn.old(zipfile.ZipFile('/root/port/s/product/overlay/framework-res__gts9wifixx__auto_generated_rro_product.apk').read('resources.arsc')))
_c='com/android/server/display/LocalDisplayAdapter$BacklightAdapter'
edit(_c,'.method public final setBacklight(FFFFII)V\n    .registers 10\n','.method public final setBacklight(FFFFII)V\n    .registers 10\n\n    iget-boolean v0, p0, L'+_c+';->mIsFirstDisplay:Z\n\n    if-eqz v0, :pad3_other\n\n    invoke-static {p1}, Lcom/android/server/display/Pad3Panel;->level(F)F\n\n    move-result p1\n\n    invoke-static {p3}, Lcom/android/server/display/Pad3Panel;->level(F)F\n\n    move-result p3\n\n    :pad3_other\n')
_t=open(R+'/smali/Pad3Panel.smali').read().replace('#TABLE#','\n'.join('        '+hex(_st.unpack('<I',_st.pack('<f',x))[0]) for x in _l))
open(path(_c).rsplit('/',1)[0]+'/Pad3Panel.smali','w').write(_t); print('patched panel levels',len(_l))

# sound to a USB-C / HDMI monitor
_w='com/android/server/WiredAccessoryManager$2'; _p=path(_w); _s=open(_p).read()
_m=re.findall(r"startObserving\(Ljava/lang/String;\)V.*?goto :goto_\w+\s+(:cond_\w+)\n",_s,re.S); assert len(_m)==1,_m
_k='    '+_m[0]+'\n'; assert _s.count(_k)==1
open(_p,'w').write(_s.replace(_k,_k+"    iget-object v0, p0, L"+_w+";->this$0:Lcom/android/server/WiredAccessoryManager;\n\n    iget-object v0, v0, Lcom/android/server/WiredAccessoryManager;->mAudioManager:Landroid/media/AudioManager;\n\n    invoke-static {v0}, Lcom/android/server/Pad3DpAudio;->start(Landroid/media/AudioManager;)V\n\n"))
shutil.copy(R+'/smali/Pad3DpAudio.smali',_p.rsplit('/',1)[0]+'/'); print('patched monitor sound')

# the same number check was copied into two callers; the wireless charger and pen dock nodes they read do not exist here
import re
for c in ('com/android/server/BatteryService','com/android/server/battery/MultiSbpController$BatteryConnectionChecker'):
    p=path(c); s=open(p).read()
    s,n=re.subn(r'(    const-string/jumbo v\d+, "\[readNodeAsInt\]NumberFormatException"\n(?:\s*\n|\s*\.line \d+\n)*)    invoke-static \{v\d+, v\d+\}, Landroid/util/Slog;->e\(Ljava/lang/String;Ljava/lang/String;\)I\n',r'\1',s); assert n==1,(c,n)
    open(p,'w').write(s); print('quiet',c)
