# Video step of raidvid.py: python -I raidvid.py <clip> video [fps] [t0 t1] [w=4].  Frames are piped to ffmpeg in order, chunk by chunk, so little disk is used.
import os,json,shutil,subprocess,glob
from collections import deque
from concurrent.futures import ProcessPoolExecutor
from PIL import Image
def pipe(path,w,h,fps,scale=None):
    return subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-r',str(fps),'-i','-',*(['-vf',f'scale={scale}:-2:flags=lanczos'] if scale else []),'-c:v','libx264','-preset','veryfast','-threads','3','-crf','20','-pix_fmt','yuv420p','-movflags','+faststart',path],stdin=subprocess.PIPE)
def go(C,A):
    from raidvid import chunk,info
    N=[float(a) for a in A if a.replace('.','').isdigit()]; W=next((int(a[2:]) for a in A if a.startswith('w=')),4); I=info(C); fps=int(N[0]) if N else 25; t0,t1=(N[1],N[2]) if len(N)>2 else (0.0,I['len']); part=len(N)>2
    for q in glob.glob(f'out/rk/{C}/f*_*'): shutil.rmtree(q)
    V=[v['name'] for v in I['views']]; n=int(round((t1-t0)*fps)); S=1/fps; Z=12
    jobs=[(C,i,min(n,i+Z),S,t0,V,'.tif',1) for i in range(0,n,Z)]; s=I['views'][0]; w,h=s['w'],s['h']; p=f'out/rk/{C}/part_' if part else f'final/video/{C}_'
    out={'side':pipe(p+'side.mp4',w,h,fps),'slow':pipe(p+'slow.mp4',w,h,fps/2,1280),'closeup':pipe(p+'closeup.mp4',w,h,fps)}
    if len(V)>1: v=I['views'][1]; out['close']=pipe(p+'close.mp4',v['w'],v['h'],fps)
    last={}
    def put(r):
        for nm,i,f in r:
            b=Image.open(f).convert('RGB').tobytes(); last[nm]=b
            for k in (('side','slow','closeup') if nm==V[0] else ('close',)): out[k].stdin.write(b)
            os.remove(f)
        shutil.rmtree(os.path.dirname(r[0][2]),ignore_errors=True)
    with ProcessPoolExecutor(W) as x:
        q=deque(); it=iter(jobs)
        for j in it:
            q.append(x.submit(chunk,j))
            if len(q)>=W+2: put(q.popleft().result())
        while q: put(q.popleft().result())
    for k,o in out.items():
        for _ in range(int(fps*.8)): o.stdin.write(last[V[1] if k=='close' else V[0]])
        o.stdin.close()
        if o.wait(): raise SystemExit('ffmpeg failed '+k)
    if not part: json.dump({'clip':C,'title':I['title'],'loop':False,'length_s':I['len'],'fps':fps,'frames':n,'rows':8,'cell':[w,h],'pivot':[w//2,int(h*.57)],'detail':3,'showcase':True},open(f'final/sprites/{C}.json','w'))
    print('OK',C,n,'frames',list(out))
