# peek.py out.png in1 in2 ... : lay test renders side by side on ground colour
import sys
from PIL import Image
ims=[Image.open('out/'+n).convert('RGBA') for n in sys.argv[2:]]
ims=[i.crop(i.getbbox()) for i in ims]
H=max(i.height for i in ims)+20;s=Image.new('RGBA',(sum(i.width+20 for i in ims),H),(110,126,106,255));x=10
for i in ims: s.alpha_composite(i,(x,H-10-i.height));x+=i.width+20
s.save('out/'+sys.argv[1])
