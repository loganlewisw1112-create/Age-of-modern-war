# python -I plan.py : measured drawings straight from the model (groups.bin) -> out/plan_top.png and out/plan_ends.png
import struct
from PIL import Image,ImageDraw,ImageFont
d=open('groups.bin','rb').read(); G={}; i=0
while i<len(d):
    n,=struct.unpack_from('<I',d,i); nm=d[i+4:i+4+n].decode(); i+=4+n; c,=struct.unpack_from('<I',d,i); i+=4; G[nm]=(i,c); i+=c*4
def tris(nm):
    o,c=G[nm]; f=struct.unpack_from('<%df'%c,d,o); return [f[k:k+9] for k in range(0,c,9)]
F=lambda s:ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',s)
BG=(24,27,31); BOX=(86,94,103); BOT=(150,158,168); PAIR=(186,170,140); GUN=(120,150,176); MEC=(255,176,40); MEC2=(255,214,130); INK=(232,236,240); DIM=(110,214,190)
def shade(c,t,ax):
    ux,uy,uz=t[3]-t[0],t[4]-t[1],t[5]-t[2]; vx,vy,vz=t[6]-t[0],t[7]-t[1],t[8]-t[2]
    n=(uy*vz-uz*vy,uz*vx-ux*vz,ux*vy-uy*vx); l=(n[0]**2+n[1]**2+n[2]**2)**.5 or 1
    k=.45+.55*abs(n[ax])/l
    return tuple(int(q*k) for q in c)
def draw(size,items,proj,ax,sign):      # items: (name, colour, keep(triangle))
    im=Image.new('RGB',size,BG); dr=ImageDraw.Draw(im); L=[]
    for nm,c,keep in items:
        for t in tris(nm):
            if keep is None or keep(t): L.append((sign*(t[ax]+t[3+ax]+t[6+ax]),t,c))
    L.sort(key=lambda q:q[0])
    for _,t,c in L: dr.polygon([proj(t[k:k+3]) for k in (0,3,6)],fill=shade(c,t,ax))
    return im,dr
SS=2
def fin(im): return im.resize((im.width//SS,im.height//SS),Image.LANCZOS).convert('RGBA')
def dim(dr,a,b,txt,s=50,off=(0,-66)):
    dr.line([a,b],fill=DIM,width=5)
    for p in (a,b):
        q=(0,14) if a[1]==b[1] else (14,0); dr.line([(p[0]-q[0],p[1]-q[1]),(p[0]+q[0],p[1]+q[1])],fill=DIM,width=5)
    m=((a[0]+b[0])/2+off[0],(a[1]+b[1])/2+off[1]); w=dr.textlength(txt,font=F(s)); dr.rectangle([m[0]-w/2-8,m[1]-4,m[0]+w/2+8,m[1]+s*1.35],fill=BG); dr.text((m[0]-w/2,m[1]-2),txt,font=F(s),fill=DIM)
FL=1.68
# seen from above, roof cut away
K=147*SS; W,H=int(17.6*K),int(4.3*K)
P=lambda p:((p[0]+8.75)*K,(p[1]+2.15)*K)
keep=lambda t:max(t[2],t[5],t[8])<3.95 and max(t[0],t[3],t[6])<8.5 and min(t[0],t[3],t[6])>-8.7 and min(t[2],t[5],t[8])>1.5
names=sorted(G)
a=[n for n in names if n.startswith('aft_r')]; f=[n for n in names if n.startswith('fore_r')]; l=[n for n in names if n.startswith('launch_r')]
def pick(ns,step):
    o,last=[],None
    for n in ns:
        q=tris(n); c=(sum(t[0] for t in q)/len(q),sum(t[1] for t in q)/len(q))
        if last is None or abs(c[0]-last[0])+abs(c[1]-last[1])>step: o.append((n,c)); last=c
    return o
pa=pick(a,1.25); pf=pick(f,1.02)
its=[('box_use',BOX,keep)]+[('bot%d'%k,BOT,None) for k in range(24)]+[('pair_heavy',PAIR,None),('pair_spotter',PAIR,None),('store_gun',PAIR,None),('rise00',GUN,None),('home_r',MEC2,None)]+[(n,MEC,None) for n,_ in pa+pf]
im,dr=draw((W,H),its,P,2,1)
def track(ns):
    c=[]
    for n in ns:
        q=tris(n); c.append(P(((min(t[0] for t in q)+max(t[0] for t in q))/2,(min(t[1] for t in q)+max(t[1] for t in q))/2,0)))
    for k in range(0,len(c)-1,2): dr.line([c[k],c[k+1]],fill=(255,240,200),width=7)
track(l[-1:]+a); track(f)
fin(im).save('out/plan_top.png')
# looking along the trailer from behind, sliced
K2=310*SS; W2,H2=int(4.0*K2),int(3.35*K2)
E=lambda p:((p[1]+2.0)*K2,(4.86-p[2])*K2)
def sl(x0,x1,ztop=9): return lambda t:max(t[0],t[3],t[6])<x1 and min(t[0],t[3],t[6])>x0-(.0) and max(t[2],t[5],t[8])<ztop
def cut(im,dr,x0,x1,solid=()):
    pass
def shell(dr,hatch=False):
    q=lambda y0,y1,z0,z1:dr.rectangle([E((0,y0,z1)),E((0,y1,z0))],fill=(66,72,80))
    q(-1.90,-1.78,1.5,4.36); q(1.78,1.90,1.5,4.36); q(-1.9,1.9,1.5,1.68)
    if hatch: q(-1.9,-.66,4.24,4.36); q(.66,1.9,4.24,4.36)
    else: q(-1.9,1.9,4.24,4.36)
def ends(items,hatch=False):
    im,dr=draw((W2,H2),items,E,0,-1); shell(dr,hatch); return im,dr
near=lambda ns,x:min(ns,key=lambda n:abs(sum(t[0] for t in tris(n))/len(tris(n))-x))
def span(n):
    q=tris(n); y=[v for t in q for v in (t[1],t[4],t[7])]; z=[v for t in q for v in (t[2],t[5],t[8])]; return min(y),max(y),min(z),max(z)
bx=[t for t in tris('bot5')]; x5=sum(t[0] for t in bx)/len(bx)
rack=('box_shut',BOX,sl(x5-.45,x5+.45,3.9))
n=near(a,x5); s=span(n); yl=span('bot5')[1]; yr=span('bot17')[0]; z=FL+.32
A,dA=ends([rack,('bot5',BOT,None),('bot17',BOT,None),(n,MEC,None)])
zz=(s[2]+s[3])/2
dim(dA,E((0,yl,zz)),E((0,s[0],zz)),'%.2f m'%(s[0]-yl)); dim(dA,E((0,s[1],zz)),E((0,yr,zz)),'%.2f m'%(yr-s[1])); dim(dA,E((0,yl,z)),E((0,yr,z)),'%.2f m between the rows'%(yr-yl),50,(0,18))
h=[k for k in names if k.startswith('hwalk')]; hh=near(h,x5); s=span(hh)
B,dB=ends([rack,('bot5',BOT,None),('bot17',BOT,None),(hh,PAIR,None)])
dim(dB,E((0,yl,2.9)),E((0,s[0],2.9)),'%.2f m'%(s[0]-yl)); dim(dB,E((0,s[1],2.9)),E((0,yr,2.9)),'%.2f m'%(yr-s[1]))
A2,dD=ends([('box_shut',BOX,sl(5.7,8.0,3.9)),('rise00',GUN,None),('pair_heavy',PAIR,None),('pair_spotter',PAIR,None),(near(f,6.3),MEC,None)])
s=span(near(f,6.3)); hy=span('pair_heavy')[1]; sy=span('pair_spotter')[0]; zz=(s[2]+s[3])/2
dim(dD,E((0,hy,zz)),E((0,s[0],zz)),'%.2f m'%(s[0]-hy),50,(0,-104)); dim(dD,E((0,s[1],zz)),E((0,sy,zz)),'%.2f m'%(sy-s[1]),50,(0,-104))
n=near(f[:-12],7.0)
C2,dC=ends([('box_use',BOX,sl(6.8,8.0,3.9)),('up_full',GUN,None),('gunner00',BOT,None),(n,MEC,None)],True)
s=span(n); pz=[v for t in tris('up_full') if max(t[2],t[5],t[8])<3.6 and abs(t[1])<.3 and max(t[0],t[3],t[6])<7.9 for v in (t[2],t[5],t[8])]
dim(dC,E((0,.95,s[3])),E((0,.95,min(pz))),'%.2f m'%(min(pz)-s[3]),50,(150,-34))
print('platform underside',min(pz)-FL,'mechanic top',s[3]-FL)
for k,q in enumerate([A,B,A2,C2]): fin(q).save('out/plan_end%d.png'%k)
