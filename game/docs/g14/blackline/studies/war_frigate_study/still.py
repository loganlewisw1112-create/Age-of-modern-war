# py -3.13 -I still.py <name> <state> <az> <el> [w=2400 h=1350 k=auto cx=0 cy=0 ss=3 fine=0 roll=0 bg=space]   -> out/<name>.png
# cx, cy move the ship in final pixels; k is the zoom (1 = true game size, about 11 px a metre across the screen)
import os,subprocess,json,sys,random,math
import numpy as np
from PIL import Image,ImageFilter,ImageChops,ImageDraw
H=os.path.dirname(os.path.abspath(__file__)); G=H+'/../G13_Dev/wt/game'; AN=H.replace(chr(92),'/')+'/craft/g13_anvil_dropship_model.gd'
def fbm(u,v,seed,oct=6,f=3.0):      # smooth layered noise
    g=np.random.default_rng(seed); o=np.zeros_like(u); amp=1.0; tot=0
    for i in range(oct):
        t=g.random((257,257)); t[-1]=t[0]; t[:,-1]=t[:,0]; x=(u*f+7.3*i)%256; y=(v*f+3.1*i)%256; xi=np.floor(x).astype(int); yi=np.floor(y).astype(int); a=x-xi; b=y-yi; xi%=256; yi%=256; a=a*a*(3-2*a); b=b*b*(3-2*b)
        o+=amp*((t[yi,xi]*(1-a)+t[yi,xi+1]*a)*(1-b)+(t[yi+1,xi]*(1-a)+t[yi+1,xi+1]*a)*b); tot+=amp; amp*=.55; f*=2.03
    return o/tot
def sky(w,h,seed=5,**o):      # planet at half size (it is soft anyway), stars at full size
    f=ground(w//2,h//2,seed,**o).resize((w,h),Image.BICUBIC); return ImageChops.lighter(f,ImageChops.multiply(ground(w,h,seed,ph=9),limb(w,h,**o)))
def limb(w,h,ph=.80,px=.70,pr=1.5,day=.5):      # white where there is open space
    L=Image.new('RGB',(w,h),'white'); R=w*pr; ImageDraw.Draw(L).ellipse((w*px-R,h*ph,w*px+R,h*ph+2*R),fill='black'); return L
def ground(w,h,seed=5,ph=.80,px=.70,pr=1.5,day=.5):      # ph = height of the horizon (share of the picture), pr = planet radius in widths, day = how much of it is sunlit
    r=np.random.default_rng(seed); y,x=np.mgrid[0:h,0:w].astype(np.float32); u=x/w; v=y/w
    n=fbm(u,v,seed+1,5,2.2); im=np.stack([5+n**3*16,7+n**3*22,12+n**3*42],-1)
    k=int(w*h/2600); sx=r.integers(0,w,k); sy=r.integers(0,h,k); b=40+190*r.random(k)**3; im[sy,sx]=np.maximum(im[sy,sx],np.stack([b,b,np.minimum(255,b*1.12)],-1))
    big=r.random(k)<.02
    for a,c,l in zip(sx[big],sy[big],b[big]): im[max(0,c-1):c+2,a]=l; im[c,max(0,a-1):a+2]=l
    if ph<5:
        R=w*pr; cx,cy=w*px,h*ph+R; dx=(x-cx)/R; dy=(y-cy)/R; rr=np.sqrt(dx*dx+dy*dy); z=np.sqrt(np.clip(1-rr*rr,0,1))
        lon=np.arctan2(dx,z+.02)*3.0; lat=np.arcsin(np.clip(dy,-1,1))*3.0; wx=(fbm(lon+9,lat+4,seed+7,4,3)-.5)*.45; land=fbm(lon+wx*.5+5,lat+3,seed+2,7,3.2); cl=fbm(lon*.8+wx*1.6+2,lat*1.5+wx+8,seed+3,7,4.5)
        L=np.clip((land-.53)*14,0,1)[...,None]; sea=np.array([18,48,78.]); dirt=np.array([74,80,66.])+(land[...,None]-.55)*np.array([260,200,130.]); c=sea*(1-L)+dirt*L; C=np.clip((cl-.50)*5.2,0,1)[...,None]**.8; c=c*(1-C)+np.array([196,208,220.])*C
        lit=np.clip((-dx*.55-dy*.62+z*.55)*1.35-(.62-day),.015,1)[...,None]; haze=np.clip(1-z*2.6,0,1)[...,None]**1.7; c=c*lit*.82; c=c*(1-haze*.72)+np.array([92,158,222.])*haze*.72*np.clip(lit+.18,0,1)
        m=np.clip((1-rr)*R/1.5,0,1)[...,None]; im=im*(1-m)+c*m
        o=np.clip(1-np.maximum(rr-1,0)*R/(w*.022),0,1)*(1-m[...,0]); im+=(o**3.2)[...,None]*np.array([70,142,220.])*.85
    return Image.fromarray(np.clip(im,0,255).astype(np.uint8))
def aim(p,az,el,roll):      # where a point of the ship (x,y,z metres) lands on screen at k=1; same turn as dump.gd
    a,e,t=map(math.radians,(az,el,roll)); cr=lambda a,b:(a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]); dt=lambda a,b:sum(x*y for x,y in zip(a,b)); nm=lambda a:tuple(x/math.sqrt(dt(a,a)) for x in a)
    v=(math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)); u=nm(tuple((0,0,1)[i]-v[i]*v[2] for i in range(3))); c=cr(v,u); u=tuple(u[i]*math.cos(t)+c[i]*math.sin(t) for i in range(3)); r=cr(u,v)
    V=nm((.6124,.6124,.5)); U=nm(tuple((0,0,1)[i]-V[i]*V[2] for i in range(3))); W=cr(U,V); q=[W[i]*dt(r,p)+U[i]*dt(u,p)+V[i]*dt(v,p) for i in range(3)]
    return (q[0]-q[1])*8,(q[0]+q[1])*4-q[2]*9.8
def land(w,h,az,el,D,at,k,ox,oy):      # dusty sky with far hills; the horizon sits where flat ground would end
    a,e=math.radians(az),math.radians(el); v=(math.cos(e)*math.cos(a),math.cos(e)*math.sin(a),math.sin(e)); d=(-math.cos(a),-math.sin(a),0); s=D/-sum(x*y for x,y in zip(d,v)); p=aim(tuple(at[i]+d[i]*s for i in range(3)),az,el,0); hy=oy+p[1]*k
    y,x=np.mgrid[0:h,0:w].astype(np.float32); t=np.clip((hy-y)/(h*.75),0,1)[...,None]; c=np.array([198,176,146.])*(1-t)**1.6+np.array([88,104,126.])*(1-(1-t)**1.6)
    n=fbm(x/w*1.0,y/w*2.6+3,21,6,3.0)[...,None]; c=c+(n-.5)*70*np.clip(t*3,0,1)
    for i,(amp,f,col) in enumerate(((.075,2.0,(170,150,126)),(.045,3.4,(146,128,106)),(.018,6.0,(128,112,92)))): r=fbm(x[:1]/w+i*3.1,x[:1]*0+i,31+i,6,f); m=(hy-y<h*amp*(.25+np.clip(r-.3,0,1)*2.0))[...,None]; c=np.where(m,np.array(col,float),c)
    return Image.fromarray(np.clip(c,0,255).astype(np.uint8))
def still(name,st,az,el,w=2400,h=1350,k=0,cx=0,cy=0,ss=3,fine=0,roll=0,bg='space',fill=.90,seed=5,at=None,tower='',cut='',part='',persp=0,**sk):
    f=f'{H}/out/{name}.bin'; os.makedirs(H+'/out',exist_ok=True)
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--',f'--st={st}',f'--az={az}',f'--el={el}',f'--roll={roll}',f'--fine={fine}',f'--tower={tower}',f'--cut={cut}',f'--part={part}',f'--persp={persp}',f'--at={",".join(map(str,at or (0,0,0)))}',f'--out={f}'],capture_output=True,text=True,timeout=900,stdin=subprocess.DEVNULL,env={**os.environ,'ANVIL':AN})
    t=r.stdout+r.stderr
    [print(l) for l in t.splitlines() if l.startswith('PARTS')]
    if 'OK faces' not in t or 'SCRIPT ERROR' in t: sys.exit(name+'\n'+'\n'.join(l for l in t.splitlines() if 'ERROR' in l or 'at:' in l)[:1500])
    J=json.load(open(f+'.json')); lo,hi=J['lo'],J['hi']; k=k or min(w*fill/(hi[0]-lo[0]),h*fill/(hi[1]-lo[1])); ox=w/2-(lo[0]+hi[0])/2*k+cx; oy=h/2-(lo[1]+hi[1])/2*k+cy
    if at: a,b=aim(at,az,el,roll); ox=w/2-a*k+cx; oy=h/2-b*k+cy
    json.dump(dict(k=k,ox=ox,oy=oy,az=az,el=el,roll=roll,w=w,h=h,persp=persp,at=at),open(f'{H}/out/{name}.cam.json','w'))
    r=subprocess.run([H+'/fast/target/release/bl.exe',f,f'{H}/out/{name}_a.png',f'{H}/out/{name}_g.png',str(w),str(h),str(k),str(ss),str(ox),str(oy)],capture_output=True,text=True)
    if r.returncode: sys.exit(r.stderr[-800:])
    a=Image.open(f'{H}/out/{name}_a.png'); g=Image.open(f'{H}/out/{name}_g.png').convert('RGB'); im=sky(w,h,seed,**sk) if bg=='space' else land(w,h,az,el,persp,at,k,ox,oy) if bg=='land' else Image.new('RGB',(w,h),(16,18,23))
    im.paste(a.convert('RGB'),(0,0),a.getchannel('A')); im=ImageChops.add(im,g) if False else ImageChops.screen(im,g)
    for rad,s in ((2.2,.55),(9,.50),(30,.34)): b=g.filter(ImageFilter.GaussianBlur(rad*w/2400)); im=ImageChops.screen(im,b.point(lambda v:int(min(255,v*s*(1.6 if rad>3 else 1)))))
    im.save(f'{H}/out/{name}.png'); [os.remove(f'{H}/out/{name}{e}') for e in ('_a.png','_g.png','.bin','.bin.json')]
    print('OK',name,'k=%.3f'%k,[l for l in t.splitlines() if 'OK faces' in l][0][:60]); return im
if __name__=='__main__':
    kw={}
    for a in sys.argv[5:]: x,y=a.split('='); kw[x]=tuple(map(float,y.split(','))) if x=='at' else y if x in('bg','tower','cut','part') else (int(y) if x in('w','h','ss','seed') else float(y))
    still(sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),**kw)
