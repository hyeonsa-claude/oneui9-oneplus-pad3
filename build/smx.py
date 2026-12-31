import re,sys
# smx.py <file> <method|@line>...: print a smali method, compact
s=open(sys.argv[1]).read()
skip=re.compile(r'\s*\.(line|local|end local|param|restart|prologue)|\s*$')
for q in sys.argv[2:]:
    for x in re.finditer(r'^\.method.*?^\.end method',s,re.S|re.M):
        h=x.group(0).split('\n')[0]
        if q[0]=='@':
            a=s.count('\n',0,x.start())+1; b=a+x.group(0).count('\n')
            if not a<=int(q[1:])<=b: continue
        elif ' '+q+'(' not in h: continue
        t=[re.sub(r'L[\w/$]+/','',l.strip()) for l in x.group(0).split('\n') if not skip.match(l)]
        print('\n'.join(t)[:3000]); print('-----')
