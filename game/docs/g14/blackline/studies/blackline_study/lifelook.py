# python -I mastlook.py name... : crops stills in out/life onto sand and writes _name.png
from PIL import Image
import sys
for n in sys.argv[1:]:
    im=Image.open(f'out/life/{n}.png'); im=im.crop(im.getbbox()); bg=Image.new('RGB',im.size,(110,126,106)); bg.paste(im,mask=im.split()[3]); bg.save(f'out/life/_{n}.png'); print(n,bg.size)
