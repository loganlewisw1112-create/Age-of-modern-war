# Lays rendered clip frames over a ground patch and writes a GIF. usage: clip.py <clip> <out.gif> <enlarge> <ms> <row dir> [...]
from PIL import Image
import sys,json,os,random
clip,out,z,ms=sys.argv[1],sys.argv[2],int(sys.argv[3]),int(sys.argv[4]);dirs=sys.argv[5:]
cols=4 if len(dirs)>4 else len(dirs)
def load(d):
    m=json.load(open(d+'/meta.json'));fr=[]
    ids=sorted(f[2:] for f in os.listdir(d) if f.startswith('b_'))
    ims={t:[Image.open(d+'/'+t+'_'+i).convert('RGBA') for i in ids if os.path.exists(d+'/'+t+'_'+i)] for t in 'cbf'}
    W,H=ims['b'][0].size;vx,vy=(m['fwd'][0]*m['loop'],m['fwd'][1]*m['loop']);rnd=random.Random(5);n=len(ids);s=max(1,round(m['k']/0.84))
    area=W*H/(s*s);specks=[(rnd.random(),rnd.random(),rnd.choice([(98,113,94),(98,113,94),(122,138,116),(88,101,82),(134,132,112)]),rnd.choice([1,1,1,2,3])) for _ in range(int(area/210))]
    dx,dy=m['fp'][0]-m['pv'][0],m['fp'][1]-m['pv'][1]
    # specks repeat along the travel direction every loop, so the ground closes with the clip
    ln=(vx*vx+vy*vy)**.5;ux,uy=vx/ln,vy/ln;R=int((W+H)/ln)+2
    for i in range(n):
        g=Image.new('RGBA',(W,H),(110,126,106,255));px=g.load();t=i%36/36 if clip.startswith('drive') else 0
        for a,b,c,w in specks:
            q=(b-.5)*2*(W+H)*.75
            for j in range(-R,R+1):
                along=(a+j-t)*ln;x=int((W/2+ux*along-uy*q)//s*s);y=int((H/2+uy*along+ux*q)//s*s)
                for yy in range(y,y+s):
                    for xx in range(x,x+w*s):
                        if 0<=xx<W and 0<=yy<H:px[xx,yy]=c+(255,)
        g.alpha_composite(ims['b'][i]);ox,oy=m['pos'][int(ids[i][:3])] if m.get('pos') else (0,0)
        if ims['c']:g.alpha_composite(ims['c'][i],(int(dx)+ox,int(dy)+oy))
        g.alpha_composite(ims['f'][i]);fr.append(g.convert('RGB'))
    return fr
A=[load(d) for d in dirs];w,h=A[0][0].size;rows=-(-len(A)//cols);res=[]
for i in range(len(A[0])):
    s=Image.new('RGB',(cols*(w+2)-2,rows*(h+2)-2),(30,34,30))
    for j,a in enumerate(A):s.paste(a[i],(j%cols*(w+2),j//cols*(h+2)))
    res.append(s)
key=Image.new('RGB',(res[0].width,res[0].height*4))
for q in range(4):key.paste(res[q*(len(res)-1)//3 if clip in('drive','drivehit','turn','reload') else [0,14,40,60][q]*len(res)//92],(0,q*res[0].height))
pal=key.quantize(256,dither=0)
res=[r.quantize(palette=pal,dither=0).resize((r.width*z,r.height*z),0) for r in res]
res[0].save(out,save_all=True,append_images=res[1:],duration=ms,loop=0,optimize=False,disposal=1)
print(out,res[0].size,len(res),os.path.getsize(out)//1024,'KB')
