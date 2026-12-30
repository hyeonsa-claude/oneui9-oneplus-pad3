# no shutter / recording / panorama start-end sounds; the self-timer beep stays
import sys
p=sys.argv[1]; s=open(p).read()
a="    iget-object v0, p0, Ly7/m;->a:Lj9/l;\n"
assert s.count(a)==1
s=s.replace(a,a+'''
    invoke-virtual {v0}, Ljava/lang/Enum;->name()Ljava/lang/String;

    move-result-object v1

    const-string v2, ".*(SHUTTER|RECORDING|PANORAMA_[SE]).*"

    invoke-virtual {v1, v2}, Ljava/lang/String;->matches(Ljava/lang/String;)Z

    move-result v1

    if-eqz v1, :pad3_play

    return-void

    :pad3_play
''')
open(p,'w').write(s)
