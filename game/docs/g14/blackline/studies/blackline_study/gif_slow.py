# gif.py <clip>: builds the review GIFs. The ground is painted here and slides past at exactly the walking speed, so a planted foot must stay on its patch.
import sys, math, random, glob
from PIL import Image, ImageDraw, ImageFont
C=sys.argv[1]; V=1.6; LEN=2.4
F=ImageFont.truetype('arialbd.ttf',15)
YAW={0:0,1:65.63,2:90,3:135,4:180,5:245.63,6:270,7:315}
def ground(w,h,pv,k,yaw,t,z=1):   # patches repeat every LEN*V metres so the loop is seamless
    im=Image.new('RGBA',(w,h),(110,126,106,255)); d=ImageDraw.Draw(im); R=random.Random(5); P=V*LEN; a=math.radians(yaw)
    span=max(w,h)/(8*k)/1.0
    for i in range(int(span*9)):
        x0=R.uniform(0,P); y=R.uniform(-span,span); r=R.choice([.03,.05,.09]); c=R.choice([(98,114,95,255),(120,135,114,255),(92,104,88,255)])
        for n in range(-int(span/P)-2,int(span/P)+3):
            x=x0+n*P-V*t; X=x*math.cos(a)-y*math.sin(a); Y=x*math.sin(a)+y*math.cos(a)
            sx=pv[0]+(X-Y)*8*k; sy=pv[1]+(X+Y)*4*k
            if -20<sx<w+20 and -20<sy<h+20: d.ellipse((sx-r*11*k,sy-r*5.5*k,sx+r*11*k,sy+r*5.5*k),fill=c)
    return im
def save(fr,path,ms):
    m=Image.new('RGB',(fr[0].width,fr[0].height*6))
    for i in range(6): m.paste(fr[i*len(fr)//6].convert('RGB'),(0,i*fr[0].height))
    for q in range(6): m.paste((255,58,36),(q*3,0,q*3+3,3))
    pal=m.quantize(255,method=Image.Quantize.MEDIANCUT,dither=0)
    o=[f.convert('RGB').quantize(palette=pal,dither=0) for f in fr]
    o[0].save(path,save_all=True,append_images=o[1:],duration=ms,loop=0,optimize=False); print(path,fr[0].size,len(fr))
def close(name,yaw,px,step,sel):
    out=[]
    for i in sel:
        s=Image.open(f'out/{C}/{name}_{i:03d}.png').convert('RGBA'); pv=(int(s.width*px),int(s.height*.72))
        g=ground(s.width,s.height,pv,9,yaw,i*step); g.alpha_composite(s); out.append(g)
    return out
def label(fs,t):
    for f in fs: ImageDraw.Draw(f).text((8,6),t,font=F,fill=(24,30,24))
    return fs
side=close('side',315,.40,.01,range(240))
save(label(side[::2],'Close-up, 4x slow motion'),f'blackline_{C}_slow.gif',80)
