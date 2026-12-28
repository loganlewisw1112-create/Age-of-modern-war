from PIL import Image,ImageChops
import glob,os
for f in sorted(glob.glob('out/ref/*.png')):
    n=os.path.basename(f);a=Image.open('out/new/'+n).convert('RGBA');b=Image.open(f).convert('RGBA');d=[max(p) for p in ImageChops.difference(a,b).getdata()]
    print(n,'differ>1:',sum(x>1 for x in d),'>12:',sum(x>12 for x in d),[ (i%a.width,i//a.width,a.getpixel((i%a.width,i//a.width)),b.getpixel((i%a.width,i//a.width))) for i,x in enumerate(d) if x>12][:4])
