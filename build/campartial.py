# OnePlus HAL announces 2 partial results, but AE/AF state never reaches the app that way; it then waits 5 s before every shot.
# Take AE/AF state from the complete result, as the app already does in several shooting modes.
import re,sys
p=sys.argv[1]; s=open(p,encoding='utf8').read()
s,n=re.subn(r'(\.method public usePartialCaptureResult\(\)Z\n).*?\n\.end method',r'\1    .registers 2\n\n    const/4 v0, 0x0\n\n    return v0\n.end method',s,flags=re.S)
assert n==1,n; open(p,'w',encoding='utf8',newline='\n').write(s); print('AE/AF state from complete results')
