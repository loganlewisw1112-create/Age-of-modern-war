from PIL import Image, ImageDraw, ImageFont
F=ImageFont.truetype('arial.ttf',17);B=ImageFont.truetype('arialbd.ttf',20)
def c(n): i=Image.open('out/'+n).convert('RGBA');return i.crop(i.getbbox())
R=[('A. Normal detail','x1',1,8),('B. Hi-def (2x detail)','x2',2,4),('C. Extra hi-def (3x detail)','x3',3,3),('D. 2x, unit 30% bigger','d2',2,4)]
s=Image.new('RGBA',(1500,len(R)*290),(24,26,28,255));d=ImageDraw.Draw(s)
for n,(t,p,k,z) in enumerate(R):
    y=n*290;s.paste((110,126,106,255),(300,y+4,1496,y+286));d.text((10,y+110),t,font=B,fill=(236,236,230));x=310
    for q,f in(('low',0),('low',1),('low',7),('aim',0),('aim',7)):
        i=c('%s_%s_%d.png'%(p,q,f));i=i.resize((i.width*z,i.height*z),0);s.alpha_composite(i,(x,y+280-i.height));x+=235
s.save('options.png')
