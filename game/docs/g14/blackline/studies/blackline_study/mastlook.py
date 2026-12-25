# python -I mastlook.py name... : crops stills in out/mast onto sand and writes _name.png
from PIL import Image
import sys
for n in sys.argv[1:]:
    im=Image.open(f'out/mast/{n}.png'); im=im.crop(im.getbbox()); bg=Image.new('RGB',im.size,(196,170,128)); bg.paste(im,mask=im.split()[3]); bg.save(f'out/mast/_{n}.png'); print(n,bg.size)
