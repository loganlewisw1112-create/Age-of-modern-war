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
    C,i0,i1,K,V,P=a; E8=False; d=f'out/half/{C}/{P}{i0:04d}'; os.makedirs(d,exist_ok=True); lay=C.startswith('ship_'); win=('--step=0.08',f'--shift={0.04*P}',f'--from={i0}',f'--to={i1}')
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
if __name__=='__main__':      # big2.py <clip> 0 = every second frame, a 12.5 fps video at real speed; then big2.py <clip> 1 = the frames between, 25 fps
    import math
    from concurrent.futures import ThreadPoolExecutor
    C,P=sys.argv[1],int(sys.argv[2]); t0=time.time(); W=int(open('out/w.txt').read()); O=f'out/half/{C}'; tx=open(f'clips/{C}.gd',encoding='utf-8').read()
    if P==0: shutil.rmtree(O,ignore_errors=True)
    for q in glob.glob(f'{O}/{P}*'): shutil.rmtree(q)
    L=float(re.search(r'LEN\s*(?::=|:\s*float\s*=|=)\s*([\d.]+)',tx)[1]); n=round(L/.04)+1; n=(n+1)//2 if P==0 else n//2
    m=re.search(r'"K": *([\d.]+)',tx); K=float(m[1]) if m else 6; m=re.search(r'"views": *\[([^\]]+)\]',tx); V=[float(x) for x in m[1].split(',')] if m else [315,0]
    N=max(4,min(60,math.ceil(n/W)))
    with ProcessPoolExecutor(W) as e: R=list(e.map(chunk,[(C,i,min(n,i+N),K,V,P) for i in range(0,n,N)]))
    t1=time.time(); F=lambda p,v: [f for d in sorted(glob.glob(f'{O}/{p}[0-9]*')) for f in sorted(glob.glob(f'{d}/{v}_*.tif'))]
    def seq(v):
        a=F(0,v)
        if P==0: return a
        b=F(1,v); assert len(a)-len(b) in (0,1),(len(a),len(b)); return [x for q in zip(a,b) for x in q]+a[len(b):]
    side,front=seq('side'),seq('front'); m=len(side); assert m==len(front) and m>=n; fps=25 if P else 12.5
    class S:
        def __init__(s,make,m): s.make,s.m=make,m
        def __len__(s): return s.m
        def __getitem__(s,i):
            if i>=s.m: raise IndexError
            return s.make(i)
    op=lambda f: Image.open(f).convert('RGB'); ix=lambda i: min(i,m-1); p='final/video/'
    def two(i):
        q,r=op(side[ix(i)]),op(front[ix(i)]); o=Image.new('RGB',(q.width,q.height*2+4),(24,26,28)); o.paste(q,(0,0)); o.paste(r,(0,q.height+4)); return o
    one=lambda i: op(side[ix(i)]); h=int(fps*.8)
    if re.search(r'"cyc": *1',tx): m-=1; h=0      # seamless loop: the last picture is the first one again
    with ThreadPoolExecutor(3) as e:
        for x in [e.submit(video,f'{p}{C}_closeup.mp4',S(two,m+h),fps),e.submit(video,f'{p}{C}_side.mp4',S(one,m+h),fps),e.submit(video,f'{p}{C}_slow.mp4',S(one,m+h//2),fps/2)]: x.result()
    I=R[0]; w,hh=op(side[0]).size; json.dump({'clip':C,'title':I['title'],'loop':False,'length_s':L,'fps':fps,'frames':m,'rows':8,'cell':[w,hh],'pivot':[int(w*.5),int(hh*.57)],'detail':3,'showcase':True},open(f'final/sprites/{C}.json','w'))
    open(f'out/half/{C}.{"fin" if P else "ok"}','w').write('')
    if P: shutil.rmtree(O,ignore_errors=True)
    print('OK',C,'pass',P+1,'frames',m,'pictures',round(t1-t0),'video',round(time.time()-t1),'s')
