# Lays the raw renders out as review sheets. Only pastes (and whole-number enlarges) the renderer's pixels.
from PIL import Image, ImageDraw, ImageFont
import os
D=os.path.dirname(os.path.abspath(__file__));O=D+'/out/'
BG=(110,126,106,255);PAN=(30,34,30,255);F=ImageFont.truetype('arial.ttf',18)
def op(n): return Image.open(O+n).convert('RGBA')
def crop(im,p=6): b=im.getbbox();return im.crop((b[0]-p,b[1]-p,b[2]+p,b[3]+p))
h=crop(op('h0.png'),24);b=Image.new('RGBA',h.size,BG);b.alpha_composite(h);b.save(D+'/buggy_large.png');h.save(D+'/buggy_large_transparent.png')
def grid(ims,cols,z,path,labels):
    ims=[i.resize((i.width*z,i.height*z),0) for i in ims]
    w=max(i.width for i in ims);ht=max(i.height for i in ims);rows=-(-len(ims)//cols)
    s=Image.new('RGBA',(cols*(w+6)+6,rows*(ht+34)+6),PAN);d=ImageDraw.Draw(s)
    for n,i in enumerate(ims):
        x=6+n%cols*(w+6);y=6+n//cols*(ht+34);c=Image.new('RGBA',(w,ht),BG)
        c.alpha_composite(i,((w-i.width)//2,(ht-i.height)//2));s.paste(c,(x,y));d.text((x+6,y+ht+4),labels[n],font=F,fill=(230,230,220))
    s.save(path);print(path,s.size)
grid([crop(op('f%d.png'%i)) for i in range(8)],4,1,D+'/buggy_8_facings.png',['Facing %d'%i for i in range(8)])
fig=op('fig.png');g=fig.crop(fig.getbbox())
def withman(n,z):   # soldier stands beside the vehicle, same scale
    c=crop(op(n),4);m=g.resize((g.width*z,g.height*z),0);o=Image.new('RGBA',(c.width+m.width+2*z,max(c.height,m.height+8)))
    o.alpha_composite(c,(0,o.height-c.height));o.alpha_composite(m,(c.width+z,o.height-m.height-6*z));return o
for i in range(8): print(i,crop(op('x1_%d.png'%i),0).size)
grid([withman('x1_%d.png'%i,1) for i in range(8)],4,8,D+'/buggy_game_size.png',['Game size, facing %d (shown x8)'%i for i in range(8)])
grid([withman('x2_%d.png'%i,2) for i in range(8)],4,4,D+'/buggy_hd_2x.png',['Hi-def @2x, facing %d (shown x4)'%i for i in range(8)])
grid([withman('x12_%d.png'%i,12) for i in range(1)],1,1,D+'/buggy_size_check.png',['Large ATV size: 2.45 m long, soldier 1.8 m'])
