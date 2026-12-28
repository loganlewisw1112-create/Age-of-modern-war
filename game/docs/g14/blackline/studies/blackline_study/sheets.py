# Lays the raw renders out as review sheets. Only pastes and whole-number enlarges the renderer's own pixels.
from PIL import Image, ImageDraw, ImageFont
O='out/';F=ImageFont.truetype('arial.ttf',18);B=ImageFont.truetype('arialbd.ttf',22)
GR=(110,126,106,255);PAN=(24,26,28,255)
def op(n): return Image.open(O+n).convert('RGBA')
def crop(im,p=0): b=im.getbbox();return im.crop((b[0]-p,b[1]-p,b[2]+p,b[3]+p))
def up(im,z): return im.resize((im.width*z,im.height*z),0)
def cell(im,w,h,bg=GR,base=None):
    c=Image.new('RGBA',(w,h),bg);c.alpha_composite(im,((w-im.width)//2,(h-im.height)//2 if base is None else base-im.height));return c
def grid(ims,cols,path,labels,title,bg=GR):
    w=max(i.width for i in ims)+16;h=max(i.height for i in ims)+16;rows=-(-len(ims)//cols)
    s=Image.new('RGBA',(cols*(w+6)+6,rows*(h+30)+46),PAN);d=ImageDraw.Draw(s);d.text((10,9),title,font=B,fill=(236,236,230))
    for n,i in enumerate(ims):
        x=6+n%cols*(w+6);y=42+n//cols*(h+30);s.paste(cell(i,w,h,bg),(x,y));d.text((x+6,y+h+4),labels[n],font=F,fill=(210,210,204))
    s.save(path);print(path,s.size)
D=['Direction %d'%i for i in range(1,9)]
for p,t in(('low','LOW READY'),('aim','AIM / FIRE')):
    grid([crop(op('f_%s_%d.png'%(p,i))) for i in range(8)],4,'blackline_%s_8_directions.png'%p,D,'BLACKLINE - %s, all 8 directions (enlarged render)'%t)
grid([crop(op('big_low_0.png')),crop(op('big_aim_7.png'))],2,'blackline_closeup.png',['Low ready','Aim / fire'],'BLACKLINE - close-up')
# real game size: 1x and hi-def 2x, both poses
for z,m,n in((1,6,"game size"),(2,3,"hi-def 2x"),(3,3,"extra hi-def 3x")):
    grid([up(crop(op('x%d_%s_%d.png'%(z,p,i)),1),m) for p in('low','aim') for i in range(8)],8 if z<3 else 4,"blackline_%s.png"%{1:"game_size",2:"hd_2x",3:"hd_3x"}[z],['%s %d'%(p,i+1) for p in('low','aim') for i in range(8)],'BLACKLINE - %s sprites, shown x%d'%(n,m))
# size line-up at game scale, feet level
L=[('Human soldier 1.8 m',crop(op('fig.png'))),('Blackline 2.1 m',crop(op('x1_low_0.png'))),('Enforcer 2.1 m',crop(op('enf1_0.png')))]
z=10;W=[max(i.width*z,210)+20 for _,i in L];s=Image.new('RGBA',(sum(W),380),GR);d=ImageDraw.Draw(s);x=0
for (t,i),w in zip(L,W): u=up(i,z);s.alpha_composite(u,(x+(w-u.width)//2,335-u.height));d.text((x+8,350),t,font=F,fill=(20,24,20));x+=w
s.save('blackline_size_check.png')
# six on different grounds, actual pixels x4, with a plain human for reference
G=[('Grass',(96,112,72)),('Desert',(178,156,116)),('Dark asphalt',(58,60,62)),('Snow',(214,220,224)),('Night',(24,30,40))]
s=Image.new('RGBA',(980,len(G)*172),PAN);d=ImageDraw.Draw(s)
for n,(t,c) in enumerate(G):
    r=Image.new('RGBA',(245,42),c+(255,))
    for j in range(6): r.alpha_composite(op('x1_%s_%d.png'%('low' if j<3 else 'aim',0 if j<3 else 7)).crop((18,8,58,50)),(4+j*34,0))
    r.alpha_composite(crop(op('fig.png')),(218,14));s.paste(up(r,4),(0,n*172));d.text((8,n*172+6),t,font=B,fill=(255,255,255) if sum(c)<330 else (20,20,20))
s.save('blackline_ground_test.png')
