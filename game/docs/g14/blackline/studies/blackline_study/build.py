# python -I build.py <clip>... : final frames, videos (final/video/<clip>_{closeup,slow,8}.mp4) and packed sprite sheets (final/sprites/<clip>.png + .json)
import sys,os,subprocess,json,random,math
from PIL import Image,ImageDraw
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=os.path.join(H,'..','G13_Dev','wt','game')
ROW=[0,65.63,90,135,180,245.63,270,315]
def dump(C,out,*a):
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--',f'--clip={C}',f'--out={H}/{out}',*a],capture_output=True,text=True,timeout=1800,stdin=subprocess.DEVNULL)
    t=r.stdout+r.stderr
    if 'OK' not in t or 'SCRIPT ERROR' in t: raise SystemExit(C+': '+t[-1500:])
    return json.load(open(out+'.json'))
def bl(b,d,views):
    r=subprocess.run([H+'/fast/target/release/bl.exe',b,d,'3']+views,capture_output=True,text=True)
    if r.returncode: raise SystemExit(r.stderr)
class Ground:
    def __init__(s,I):
        g=I['gloop']; f=lambda v: abs(v)/max(1,round(abs(v)/5)) if I['loop'] and abs(v)>.5 else 5.0
        s.P=(f(g[0]),f(g[1])); R=random.Random(5); s.d=[(R.uniform(0,s.P[0]),R.uniform(0,s.P[1]),R.choice([.03,.05,.09]),R.choice([(98,114,95),(120,135,114),(92,104,88)])) for _ in range(int(1.7*s.P[0]*s.P[1]))]
    def draw(s,w,h,pv,k,yaw,g):
        im=Image.new('RGBA',(w,h),(110,126,106,255)); q=ImageDraw.Draw(im); c,n=math.cos(math.radians(yaw)),math.sin(math.radians(yaw)); X0=(w+h*2)/(16*k)+1
        for x0,y0,r,col in s.d:
            x=(x0-g[0]+X0)%s.P[0]-X0
            while x<X0:
                y=(y0-g[1]+X0)%s.P[1]-X0
                while y<X0:
                    a=x*c-y*n; b=x*n+y*c; u=pv[0]+(a-b)*8*k; v=pv[1]+(a+b)*4*k
                    if -9<u<w+9 and -9<v<h+9: q.ellipse((u-r*11*k,v-r*5.5*k,u+r*11*k,v+r*5.5*k),fill=col)
                    y+=s.P[1]
                x+=s.P[0]
        return im
def video(path,frames,fps,scale=1,reps=1):
    w,h=frames[0].size; W,H2=w*scale//2*2,h*scale//2*2
    p=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-r',str(fps),'-i','-','-vf',f'scale={W}:{H2}:flags=neighbor','-c:v','libx264','-preset','veryfast','-threads','2','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',path],stdin=subprocess.PIPE)
    for _ in range(reps):
        for f in frames: p.stdin.write(f.tobytes())
    p.stdin.close()
    if p.wait(): raise SystemExit('ffmpeg failed '+path)
for C in sys.argv[1:]:
    d=f'out/final/{C}'; os.makedirs(d,exist_ok=True); os.makedirs('final/video',exist_ok=True); os.makedirs('final/sprites',exist_ok=True)
    I=dump(C,d+'/d.bin','--step=0.02'); cw,ch,px,py=(I.get(k,v) for k,v in(('cw',66),('ch',40),('px',.5),('py',.72))); tail=f'{cw}:{ch}:{px}:{py}'; big=cw>110; K=6 if big else 9
    spr=[f's{r}:{y}:3:6:{tail}:2' for r,y in enumerate(ROW)]
    bl(d+'/d.bin',d,[f'side:315:{K}:1:{tail}:1',f'front:0:{K}:1:{tail}:2']+spr); n=I['frames']; m=(n+1)//2; gr=Ground(I)
    def comp(v,i,k,yaw,g):
        s=Image.open(f'{d}/{v}_{i:03d}.png'); im=gr.draw(s.width,s.height,(int(s.width*px),int(s.height*py)),k,yaw,g); im.alpha_composite(s); return im.convert('RGB')
    hold=[] if I['loop'] else [-1]*12
    side=[comp('side',i,K,315,I['ground'][i]) for i in range(n)]; close=[]; eight=[]
    for i in range(m):
        a,b=side[2*i],comp('front',i,K,0,I['ground'][2*i]); q=Image.new('RGB',(a.width,a.height*2+4) if big else (a.width*2+4,a.height),(24,26,28)); q.paste(a,(0,0)); q.paste(b,(0,a.height+4) if big else (a.width+4,0)); close.append(q)
        c=[comp(f's{r}',i,3,ROW[r],I['ground'][2*i]) for r in range(8)]; w,h=c[0].size; q=Image.new('RGB',(w*4+9,h*2+3),(24,26,28))
        for r in range(8): q.paste(c[r],(r%4*(w+3),r//4*(h+3)))
        eight.append(q)
    rep=max(1,round(2.4/(n*.02))) if I['loop'] else 1
    video(f'final/video/{C}_closeup.mp4',close+[close[j] for j in hold],25,1,rep); video(f'final/video/{C}_slow.mp4',side+[side[j] for j in hold],12.5); video(f'final/video/{C}_8.mp4',eight+[eight[j] for j in hold],25,1 if big else 2,rep)
    if I['props']:   # game sprites never contain the preview scenery
        dump(C,d+'/n.bin','--step=0.02','--noprops=1'); bl(d+'/n.bin',d+'/np',spr)
    e=d+('/np' if I['props'] else ''); w,h=Image.open(f'{e}/s0_000.png').size; S=Image.new('RGBA',(w*m,h*8))
    for r in range(8):
        for i in range(m): S.paste(Image.open(f'{e}/s{r}_{i:03d}.png'),(w*i,h*r))
    S.save(f'final/sprites/{C}.png',optimize=False)
    json.dump({'clip':C,'title':I['title'],'loop':I['loop'],'length_s':I['len'],'fps':25,'frames':m,'rows':8,'cell':[w,h],'pivot':[int(w*px),int(h*py)],'detail':3,'ground_m':[[round(q,4) for q in I['ground'][2*i]] for i in range(m)]},open(f'final/sprites/{C}.json','w'))
    for f in ('d.bin','n.bin'):
        if os.path.exists(d+'/'+f): os.remove(d+'/'+f)
    print('OK',C,'frames',m,'cell',w,h)
