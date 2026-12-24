# python -I sheet.py <clip> [n=12] [from=0] [to=len] [k=6] [views=side,front]  -> out/sheets/<clip>.png : frames in reading order, time on each
# views: side (faces right), front (3/4 from its right front), left (3/4 from its left front), back (3/4 from behind), away
import sys,os,subprocess,json,random,math
from PIL import Image,ImageDraw,ImageFont
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H)
C=sys.argv[1]; o=dict(a.split('=') for a in sys.argv[2:]); N=int(o.get('n',12)); K=float(o.get('k',6)); V=o.get('views','side,front').split(',')
YAW={'side':315,'front':0,'left':90,'back':180,'away':245.63}
G=os.path.join(H,'..','G13_Dev','wt','game'); d=f'out/tmp/{C}'; os.makedirs(d,exist_ok=True); os.makedirs('out/sheets',exist_ok=True)
def gd(*a):
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--',f'--clip={C}',*a],capture_output=True,text=True,timeout=100,stdin=subprocess.DEVNULL)
    out=[l for l in (r.stdout+r.stderr).splitlines() if any(q in l for q in('OK','ERROR','Parse','.gd:'))]
    if not any('OK' in l for l in out): print('\n'.join(out[:14])); sys.exit(1)
    return out
a=float(o.get('from',0)); 
if 'to' in o: b=float(o['to'])
else: b=float(next(l for l in gd('--check=1') if 'len=' in l).split('len=')[1].split()[0])
st=(b-a)/N; i0=round(a/st) if st else 0
gd(f'--step={st}',f'--from={i0}',f'--to={i0+N}',f'--out={H}/{d}/d.bin')
I=json.load(open(d+'/d.bin.json')); cw,ch,px,py=I.get('cw',66),I.get('ch',40),I.get('px',.5),I.get('py',.72)
r=subprocess.run([H+'/fast/target/release/bl.exe',d+'/d.bin',d,'3']+[f'{v}:{YAW[v]}:{K}:1:{cw}:{ch}:{px}:{py}:1' for v in V],capture_output=True,text=True)
if r.returncode: print(r.stderr); sys.exit(1)
F=ImageFont.truetype('arialbd.ttf',14)
def ground(w,h,pv,k,yaw,gx,gy):
    im=Image.new('RGBA',(w,h),(110,126,106,255)); q=ImageDraw.Draw(im); R=random.Random(5); c,s=math.cos(math.radians(yaw)),math.sin(math.radians(yaw)); P=6
    for _ in range(60):
        x0,y0,r=R.uniform(0,P),R.uniform(0,P),R.choice([.03,.05,.09]); col=R.choice([(98,114,95,255),(120,135,114,255),(92,104,88,255)])
        for n in range(-2,3):
            for m in range(-2,3):
                x=(x0-gx)%P+n*P; y=(y0-gy)%P+m*P; X=x*c-y*s; Y=x*s+y*c; u=pv[0]+(X-Y)*8*k; v=pv[1]+(X+Y)*4*k
                if -20<u<w+20 and -20<v<h+20: q.ellipse((u-r*11*k,v-r*5.5*k,u+r*11*k,v+r*5.5*k),fill=col)
    return im
cells=[]
for n in range(N):
    col=[]
    for v in V:
        s=Image.open(f'{d}/{v}_{i0+n:03d}.png').convert('RGBA'); g=ground(s.width,s.height,(int(s.width*px),int(s.height*py)),K,YAW[v],*I['ground'][n]); g.alpha_composite(s); col.append(g)
    m=Image.new('RGB',(col[0].width,sum(c.height for c in col))); y=0
    for c in col: m.paste(c.convert('RGB'),(0,y)); y+=c.height
    ImageDraw.Draw(m).text((5,3),f't={(i0+n)*st:.2f}',font=F,fill=(255,255,255)); cells.append(m)
W=min(N,max(1,1900//cells[0].width)); w,h=cells[0].size; S=Image.new('RGB',(W*(w+2),((N+W-1)//W)*(h+2)))
for n,c in enumerate(cells): S.paste(c,(n%W*(w+2),n//W*(h+2)))
S.save(f'out/sheets/{C}.png'); print('OK',f'{H}/out/sheets/{C}.png'.replace('\\','/'),S.size)
