# python layout.py <stem> <W> <H> <spp> [threads=6]   places the units left to right by size, draws with ray/, finishes the picture. -> out/<stem>.png
import json,math,os,struct,subprocess,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H0=os.path.dirname(os.path.abspath(__file__)); O=H0+'/out'; J=json.load(open(O+'/units.json')); N=J['names']
# unit: depth of its middle from the eye, yaw (180 = nose at the eye, more = nose to the left), height, gap to the one before (share of the picture)
P=dict(wisp=(14.4,150,.62,0),seeker=(14.5,150,0,.006),picker=(14.9,150,0,.007),mechanic=(15.6,155,.95,.005),blackline=(16.6,160,0,.005),sightline=(17.0,160,0,.005),pod=(17.4,160,0,.005),deadline=(18.0,150,0,.005),
       transport=(27,143,0,-.007),lifeline=(30.5,143,0,-.034),nightline=(35,143,0,-.036),mastodon=(40,143,0,-.040),truck=(52,140,0,-.085),dropship=(47,146,5.4,-.352))
EYE=4.7; HFOV=84.; LEFT=.018; HOR=.42; WALL=88.
def points():
    raw=open(O+'/units.mesh','rb').read(); n=struct.unpack_from('<I',raw)[0]; o=4; R={}
    for i in range(n):
        nf,nd,nb=struct.unpack_from('<III',raw,o); o+=12; b=np.frombuffer(raw,'<f4',nb,o); o+=nb*4; k=0; q=[]
        for _ in range(nf): m=int(b[k+6]); q.append(b[k+7:k+7+3*m]); k+=7+3*m
        R[N[i]]=np.concatenate(q).reshape(-1,3)
    return R
def puffs(out):      # engine flames: soft round lights, kept as numbers and laid over the finished light
    raw=open(O+'/units.mesh','rb').read(); n=struct.unpack_from('<I',raw)[0]; o=4; R=[]
    for i in range(n):
        nf,nd,nb=struct.unpack_from('<III',raw,o); o+=12; b=np.frombuffer(raw,'<f4',nb,o); o+=nb*4; k=0
        if N[i]!='dropship': continue
        for _ in range(nf): k+=7+3*int(b[k+6])
        x,y,z,yaw=out[N[i]][:4]; a=math.radians(yaw)
        for _ in range(nd):
            m=int(b[k+10])
            if b[k]==3: p=b[k+11:k+14]; R.append((p[0]*math.cos(a)-p[1]*math.sin(a)+x,p[0]*math.sin(a)+p[1]*math.cos(a)+y,p[2]+z,b[k+9],*b[k+2:k+6]))
            k+=11+3*m
    return R
def flames(c,G,R,f,cx,hy):
    h,w=c.shape[:2]
    for d,y,z,r,cr,cg,cb,al in R:
        X=y/d*f+cx; Y=(EYE-z)/d*f+hy; q=r/d*f*1.25; x0,x1,y0,y1=max(0,int(X-q)),min(w,int(X+q)+2),max(0,int(Y-q)),min(h,int(Y+q)+2)
        if x0>=x1 or y0>=y1: continue
        yy,xx=np.mgrid[y0:y1,x0:x1]; k=np.clip(1-((xx+.5-X)**2+(yy+.5-Y)**2)/q**2,0,1)**1.5*al*(G[y0:y1,x0:x1,6]>d); c[y0:y1,x0:x1]+=k[...,None]*np.array([cr,cg,cb],'f4')**2.2*.9
def place(W,H):
    f=W/2/math.tan(math.radians(HFOV/2)); R=points(); x=LEFT*W; out={}; box={}
    for n in P:
        d,yaw,z,gap=P[n]; a=math.radians(yaw); p=R[n]; c=(p.min(0)+p.max(0))/2; q=p-[c[0],c[1],0]; q=np.stack([q[:,0]*math.cos(a)-q[:,1]*math.sin(a)+d,q[:,0]*math.sin(a)+q[:,1]*math.cos(a),q[:,2]+z],1)
        want=x+gap*W; lo,hi=-200.,200.
        for _ in range(50):
            m=(lo+hi)/2; s=((q[:,1]+m)/q[:,0]*f+W/2).min(); lo,hi=(m,hi) if s<want else (lo,m)
        q[:,1]+=lo; sx=q[:,1]/q[:,0]*f+W/2; sy=HOR*H+(EYE-q[:,2])/q[:,0]*f; box[n]=[float(v) for v in (sx.min(),sy.min(),sx.max(),sy.max())]; x=sx.max(); cc=np.array([c[0]*math.cos(a)-c[1]*math.sin(a),c[0]*math.sin(a)+c[1]*math.cos(a)]); out[n]=(d-cc[0],lo-cc[1],z,yaw,q)
    return f,out,box
def blur(a,s):      # three box passes, on numbers without a top limit
    r=max(1,round((math.sqrt(4*s*s+1)-1)/2))
    for _ in range(3):
        for ax in (0,1): p=np.cumsum(np.pad(a,[(r+1,r) if i==ax else (0,0) for i in (0,1)],mode='edge'),axis=ax,dtype='f8'); n=a.shape[ax]; a=(np.take(p,range(2*r+1,2*r+1+n),ax)-np.take(p,range(0,n),ax))/(2*r+1)
    return a.astype('f4')
def clean(c,G):      # smooths grain only where colour, direction and distance agree with the neighbour
    al=np.maximum(G[...,:3],.004); x=c/(al+.03); n=G[...,3:6]; d=G[...,6]; al=al/(al.max(-1,keepdims=True)+.02)
    for st in (1,2,4,8):
        s=x.copy(); w=np.ones(d.shape,'f4'); l=x.mean(-1); l=np.stack([np.roll(l,(i*st,j*st),(0,1)) for i in (-1,0,1) for j in (-1,0,1)]).mean(0)
        for dy,dx in ((0,1),(1,0),(0,-1),(-1,0),(1,1),(1,-1),(-1,1),(-1,-1)):
            r=lambda a: np.roll(a,(dy*st,dx*st),(0,1)); k=(.6 if dy and dx else 1)*np.maximum((n*r(n)).sum(-1),0)**64*np.exp(-np.abs(r(d)-d)/(.012*d*st)-np.abs(r(al)-al).sum(-1)*12-np.abs(r(l)-l)/(.30/st**.5*np.maximum(l,r(l))+.02)); s+=r(x)*k[...,None]; w+=k
        x=s/w[...,None]
    return x*(np.maximum(G[...,:3],.004)+.03)
def finish(stem,W,H,expo=1.0,full=None,fl=None):
    a=np.fromfile(f'{O}/{stem}.f32','<f4').reshape(H,W,6); G=np.fromfile(f'{O}/{stem}.gd','<f4').reshape(H,W,7); g=a[...,3:]; e=np.minimum(g,6); c=np.nan_to_num(clean(np.maximum(a[...,:3]-e,0),G))*expo+e
    s=(full or W)/2400
    for r,k in ((2.0*s,.16),(8*s,.07),(28*s,.03)): c=c+np.stack([blur(g[...,i],r) for i in range(3)],-1)*k
    if fl: flames(c,G,*fl)
    x=np.maximum(c,0)*.80; x=np.clip((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0,1); y=np.where(x<=.0031308,12.92*x,1.055*x**(1/2.4)-.055)
    n=np.random.default_rng(1).normal(0,.0022,y.shape[:2])[...,None]; return Image.fromarray((np.clip(y+n,0,1)*255+.5).astype(np.uint8))
if __name__=='__main__':
    stem,W,H,spp=sys.argv[1],*map(int,sys.argv[2:5]); th=int(sys.argv[5]) if len(sys.argv)>5 else 6; win=[float(v) for v in sys.argv[6].split(',')] if len(sys.argv)>6 else [0,0,1,1]      # win = x,y,w,h: part of the picture only
    f,out,box=place(W,H); w,h=int(win[2]*W),int(win[3]*H); L=[f'cam 0 0 {EYE} {f} {w} {h} {(HOR-win[1])*H} 0 {(.5-win[0])*W}',f'cyc {WALL} 3.5 .185 .189 .197 .30 .306 .318',f'spp {spp}',f'threads {th}','env .62 .64 .68','tone 3.1']
    L+=['light 14 -34 34  12 0 0  0 14 0  7.5 7.3 7.0  30 6 0','light 44 30 40  16 0 0  0 22 0  5.2 5.3 5.6  44 22 0','light -8 34 16  0 10 0  0 0 8  3.2 3.4 3.8  30 14 2']
    for n in N: x,y,z,yaw,_=out[n]; L.append(f'put {N.index(n)} {x} {y} {z} {yaw}')
    px,py=out['pod'][4][:,0],out['pod'][4][:,1]; L.append(f'ped {(px.min()+px.max())/2} {(py.min()+py.max())/2} .50 .80 .42')
    open(f'{O}/{stem}.txt','w').write('\n'.join(L)); names=list(P)
    for i,n in enumerate(names): b=box[n]; q=out[n][4]; print(f'{n:10} screen {b[0]/W:.3f}-{b[2]/W:.3f} rows {b[1]/H:.2f}-{b[3]/H:.2f} depth {q[:,0].min():.1f}-{q[:,0].max():.1f} y {q[:,1].min():.1f}-{q[:,1].max():.1f}')
    r=subprocess.run([H0+'/ray/target/release/ray.exe',O,f'{O}/{stem}.txt',f'{O}/{stem}'],capture_output=True,text=True); print(r.stdout[-300:],r.stderr[-700:] if r.returncode else r.stderr.splitlines()[0]); json.dump(box,open(f'{O}/{stem}.box.json','w'))
    finish(stem,w,h,full=W,fl=(puffs(out),f,(.5-win[0])*W,(HOR-win[1])*H)).save(f'{O}/{stem}.png')
