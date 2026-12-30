# Samsung Camera only creates its photo processor when the sensor reports DYNAMIC_SHOT_INFO (Samsung HAL only);
# the front camera's beauty path uses the processor anyway and drops the picture silently. Always create, resume and release it.
import re,sys
p=sys.argv[1]; s=open(p,encoding='utf8').read(); n=0
def fix(m):
    global n
    b=m.group(0)
    b,k=re.subn(r'(CamCapability;->r\(\)Ljava/lang/Boolean;.*?booleanValue\(\)Z.*?move-result v0\s*?\n(?:\s*\n|\s*\.line \d+\s*\n)*)\s*if-eqz v0, :cond_\w+\n',r'\1',b,count=1,flags=re.S); n+=k; return b
for name in ('initializeMaker(','onCamDeviceConnected()','releaseMaker('):
    s=re.sub(r'\.method public '+re.escape(name)+r'.*?\n\.end method',fix,s,count=1,flags=re.S)
assert n==3,n
open(p,'w',encoding='utf8',newline='\n').write(s); print('photo processor gates removed:',n)
