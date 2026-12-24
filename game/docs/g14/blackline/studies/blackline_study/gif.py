# gif.py <clip>: builds the review GIFs. The ground is painted here and slides past at exactly the walking speed, so a planted foot must stay on its patch.
import sys, math, random, glob
from PIL import Image, ImageDraw, ImageFont
C=sys.argv[1]; V=2.1; LEN=3.2; N=80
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
    pal=m.quantize(244,method=Image.Quantize.MEDIANCUT,dither=0).getpalette()[:244*3]
    for c in [(255,58,36),(255,52,38),(255,190,160),(196,150,70),(150,110,52),(120,86,40),(230,180,90),(160,115,50),(74,111,160),(190,196,200),(130,140,130),(15,15,17)]: pal+=c
    pi=Image.new('P',(1,1)); pi.putpalette(pal); pal=pi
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
side=close('side',315,.40,.02,range(N*2))
a=[f.copy() for f in side[::2]]; b=close('front',0,.45,.04,range(N)); both=[]
for p,q in zip(a,b):
    m=Image.new('RGBA',(p.width,p.height*2+4),(24,26,28,255)); m.paste(p,(0,0)); m.paste(q,(0,p.height+4)); both.append(m)
save(label(both,'Close-up, normal speed'),f'blackline_{C}_closeup.gif',40)
save(label(side,'Close-up, 4x slow motion'),f'blackline_{C}_slow.gif',80)
Z=2; out=[]
for i in range(N):
    c=[]
    for r in range(8):
        s=Image.open(f'out/{C}/s{r}_{i:03d}.png').convert('RGBA'); g=ground(s.width,s.height,(s.width/2,s.height*.72),3,YAW[r],i*.04); g.alpha_composite(s)
        c.append(g.crop((26,8,s.width-26,s.height)))
    w,h=c[0].size; m=Image.new('RGBA',(w*4+9,h*2+3),(24,26,28,255))
    for r in range(8): m.paste(c[r],((r%4)*(w+3),(r//4)*(h+3)))
    out.append(m.resize((m.width*Z,m.height*Z),0))
save(label(out,'Game sprites (3x), all 8 directions, shown x2'),f'blackline_{C}_8_directions.gif',40)
# actual screen size at closest and normal game zoom
out=[]
for i in range(N):
    m=Image.new('RGBA',(560,150),(110,126,106,255)); x=0
    for z,w in((2.5,190),(1.0,90)):
        for r in(7,0):
            s=Image.open(f'out/{C}/s{r}_{i:03d}.png').convert('RGBA'); s=s.resize((round(s.width*z/3),round(s.height*z/3)),Image.LANCZOS)
            g=ground(s.width,s.height,(s.width/2,s.height*.72),z,YAW[r],i*.04); g.alpha_composite(s); l=(g.width-w)//2; m.paste(g.crop((max(0,l),0,max(0,l)+min(w,g.width),g.height)),(x,28)); x+=w
    out.append(m)
save(label(out,'True screen size: closest zoom, then normal zoom'),f'blackline_{C}_true_size.gif',40)
