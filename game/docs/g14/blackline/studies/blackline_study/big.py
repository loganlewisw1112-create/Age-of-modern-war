# python -I big.py <clip> [from to] : quick video render for very large clips (25 frames a second, drawn in chunks side by side); no game sprites. from/to = frames, for a test
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import json,re,subprocess,glob,shutil,time,importlib.util
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); ROW=[0,65.63,90,135,180,245.63,270,315]; N=40
src=open('build.py',encoding='utf-8').read().split('for C in sys.argv[1:]:')[0]; ns={'__file__':H+'/build.py'}; exec(src,ns); Ground,video=ns['Ground'],ns['video']
from ship2_sheet import glow,noshadow
from night import grade
def chunk(a):
    C,i0,i1,K,V,E8=a; d=f'out/big/{C}{"_8" if E8 else ""}/{i0:04d}'; os.makedirs(d,exist_ok=True); lay=C.startswith('ship_'); step=0.08 if E8 else 0.04; win=(f'--step={step}',f'--from={i0}',f'--to={i1}')
    if lay: os.environ['SHIP_LAYERS']='1'      # shadows and scenery first, then ship and flames on their own, so flames stay hot and soft
    vw=[(f's{r}',y,2,2) for r,y in enumerate(ROW)] if E8 else [('side',V[0],1,K),('front',V[1],1,K)]
    I=ns['dump'](C,f'{d}/low.bin',*win,*(['--layers=1'] if lay else [])); cw,ch,px,py=(I.get(k,v) for k,v in(('cw',66),('ch',40),('px',.5),('py',.72))); T=f'{cw}:{ch}:{px}:{py}'
    for nm,f in [('low',f'{d}/low.bin')]+([('top',f'{d}/low.bin.top')] if lay else []): ns['bl'](f,f'{d}/{nm}',[f'{v}:{y}:{k}:{ss}:{T}:1' for v,y,ss,k in vw]); os.remove(f)
    NI=re.search(r'"night": *1',open(f'clips/{C}.gd',encoding='utf-8').read()); G=Ground(I); g=I['ground']
    for v,yaw,ss,k in vw:
        for j,f in enumerate(sorted(glob.glob(f'{d}/low/{v}_*.png'))):
            s=Image.open(f).convert('RGBA'); im=G.draw(s.width,s.height,(int(s.width*px),int(s.height*py)),k,yaw,g[min(j,len(g)-1)]); im.alpha_composite(s)
            if lay: q=f.replace('\\','/').replace('/low/','/top/'); im.alpha_composite(glow(noshadow(Image.open(q).convert('RGBA')))); os.remove(q)
            if NI: im=grade(im.convert('RGB'))
            im.convert('RGB').save(f'{d}/{v}_{j:03d}.tif',compression='tiff_lzw'); os.remove(f)
    return I
if __name__=='__main__':      # big.py <clip> [from to] | big.py <clip> eight = the 8-direction video on its own, later
    import re,math
    C=sys.argv[1]; E8='eight' in sys.argv; test=len(sys.argv)>3; t0=time.time(); W=3; O=f'out/big/{C}{"_8" if E8 else ""}'; shutil.rmtree(O,ignore_errors=True); tx=open(f'clips/{C}.gd').read()
    m=re.search(r'LEN\s*(?::=|:\s*float\s*=|=)\s*([\d.]+)',tx); L=float(m[1]); n=round(L/(.08 if E8 else .04))+1; a,b=(int(sys.argv[2]),int(sys.argv[3])) if test else (0,n)
    m=re.search(r'"K": *([\d.]+)',tx); K=float(m[1]) if m else 6; m=re.search(r'"views": *\[([^\]]+)\]',tx); V=[float(x) for x in m[1].split(',')] if m else [315,0]
    N=max(4,min(60,math.ceil((b-a)/W))); cs=list(range(a,b,N))
    with ProcessPoolExecutor(W) as e: R=list(e.map(chunk,[(C,i,min(b,i+N),K,V,E8) for i in cs]))
    F=lambda v: [f for i in cs for f in sorted(glob.glob(f'{O}/{i:04d}/{v}_*.tif'))]
    class S:   # frames read from disk one by one
        def __init__(s,make,m): s.make,s.m=make,m
        def __len__(s): return s.m
        def __getitem__(s,i):
            if i>=s.m: raise IndexError
            return s.make(i)
    op=lambda f: Image.open(f).convert('RGB'); ix=lambda i,m: min(i,m-1); p='out/big/test_' if test else 'final/video/'
    if E8:
        rows=[F(f's{r}') for r in range(8)]
        def eight(i):
            c=[op(r[ix(i,len(r))]) for r in rows]; w,h=c[0].size; o=Image.new('RGB',(w*4+9,h*2+3),(24,26,28)); [o.paste(c[r],(r%4*(w+3),r//4*(h+3))) for r in range(8)]; return o
        video(f'{p}{C}_8.mp4',S(eight,len(rows[0])+10),12.5)
    else:
        side,front=F('side'),F('front'); m=len(side)
        def two(i):
            q,r=op(side[ix(i,m)]),op(front[ix(i,m)]); o=Image.new('RGB',(q.width,q.height*2+4),(24,26,28)); o.paste(q,(0,0)); o.paste(r,(0,q.height+4)); return o
        video(f'{p}{C}_closeup.mp4',S(two,m+20),25); video(f'{p}{C}_slow.mp4',S(lambda i: op(side[ix(i,m)]),m+10),12.5); video(f'{p}{C}_side.mp4',S(lambda i: op(side[ix(i,m)]),m+25),25)
        if not test:
            I=R[0]; w,h=op(side[0]).size; json.dump({'clip':C,'title':I['title'],'loop':False,'length_s':L,'fps':25,'frames':m,'rows':8,'cell':[w,h],'pivot':[int(w*.5),int(h*.57)],'detail':3,'showcase':True},open(f'final/sprites/{C}.json','w'))
    if not test: shutil.rmtree(O,ignore_errors=True)
    print('OK',C,'frames',b-a,round(time.time()-t0),'s')
