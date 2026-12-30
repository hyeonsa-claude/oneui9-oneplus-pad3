# htype.py <qwerty letters>: tap keys on Samsung's landscape keyboard. '~'=han/eng, '_'=space, capital=shift, '<'=backspace
import sys
pos={}
for row,y,x0 in(("qwertyuiop",1676,383),("asdfghjkl",1842,540),("zxcvbnm",2007,645)):
    for i,c in enumerate(row): pos[c]=(x0+int(i*262.5),y)
pos['_']=(1562,2173); pos['~']=(2480,2173); pos['<']=(3006,1676)
o=[]
for c in sys.argv[1]:
    if c.isupper(): o.append('input tap 383 2007'); c=c.lower()
    o.append('input tap %d %d'%pos[c])
print('; '.join(o))
