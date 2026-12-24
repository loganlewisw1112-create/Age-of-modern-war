# python suplook.py name name ... : puts renders side by side on the sheet green, out/support/_look.png
import sys
from PIL import Image
a=[]
for n in sys.argv[1:]:
    i=Image.open(f'out/support/{n}.png'); a.append(i.crop(i.getbbox()))
S=Image.new('RGBA',(sum(i.width+30 for i in a),max(i.height for i in a)+20),(110,126,106,255)); x=15
for i in a: S.alpha_composite(i,(x,10)); x+=i.width+30
S.convert('RGB').save('out/support/_look.png'); print(S.size)
