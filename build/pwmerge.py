# Merge Samsung's vendor users into OnePlus's vendor passwd/group. Never overrides an OnePlus name or id.
import sys
src,out=sys.argv[1:3]
for f in ('passwd','group'):
    a=[l for l in open(f'{src}/o/vendor/etc/{f}').read().splitlines() if l]
    b=[l for l in open(f'{src}/s/vendor/etc/{f}').read().splitlines() if l]
    n={l.split(':')[0]:l for l in a}; i={l.split(':')[2]:l for l in a}; r=list(a)
    for l in b:
        k=l.split(':')
        if k[0] in n:
            if n[k[0]].split(':')[2]!=k[2]: print('NAME CLASH',f,n[k[0]],'|',l)
        elif k[2] in i: print('ID CLASH',f,i[k[2]],'|',l)
        else: r.append(l)
    open(f'{out}/{f}','w',newline='\n').write('\n'.join(r)+'\n'); print(f,len(a),'+',len(b),'->',len(r))
