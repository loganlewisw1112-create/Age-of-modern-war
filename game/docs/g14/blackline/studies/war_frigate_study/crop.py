# python -I crop.py a b ... -> out/q.png, 2 per row
import sys
from PIL import Image
L=[Image.open(f'out/{n}.png') for n in sys.argv[1:]]; w=1000; T=[i.resize((w,int(i.height*w/i.width)),Image.LANCZOS) for i in L]; h=T[0].height
W=Image.new('RGB',(2*w,h*((len(T)+1)//2)))
for i,t in enumerate(T): W.paste(t,(i%2*w,i//2*h))
W.save('out/q.png')
