# python -I lifeprev.py <clip> [n=12] [from=0] [to=LEN] [k=5] [yaw=135,45] [cols=4] : contact sheet of a Lifeline clip, 5 dumps at a time -> out/sheets/<clip>.png
import sys,os,re,json,subprocess,shutil
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFont
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); C=sys.argv[1]; o=dict(a.split('=') for a in sys.argv[2:])
L=float(re.search(r'LEN\s*:=\s*([\d.]+)',open(f'clips/{C}.gd',encoding='utf8').read())[1]); N=int(o.get('n',12)); a=float(o.get('from',0)); b=float(o.get('to',L)); K=float(o.get('k',5)); Y=[float(v) for v in o.get('yaw','135,45').split(',')]; W=min(N,5)
st=(b-a)/max(1,N-1); D=f'out/tmp/{C}_p{os.getpid()}'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D); os.makedirs('out/sheets',exist_ok=True)
src=open('build.py',encoding='utf-8').read().split('for C in sys.argv[1:]:')[0]; ns={'__file__':H+'/build.py'}; exec(src,ns)
def job(w):
    i0,i1=w*N//W,(w+1)*N//W; f=f'{D}/{w}.bin'
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',H+'/../G13_Dev/wt/game','-s',H+'/dump.gd','--',f'--clip={C}',f'--out={H}/{f}',f'--step={st}',f'--shift={a}',f'--from={i0}',f'--to={i1}'],capture_output=True,text=True,timeout=300,stdin=subprocess.DEVNULL)
    t=(r.stdout+r.stderr).splitlines(); e=[l for l in t if 'ERROR' in l or '.gd:' in l]; inf=[l for l in t if l.startswith('CHK')]
    if not any(l.startswith('OK') for l in t): return e[:12] or t[-8:],[],inf
    I=json.load(open(f+'.json')); T=f"{I['cw']}:{I['ch']}:{I['px']}:{I['py']}"; G=ns['Ground'](I)
    ns['bl'](f,f'{D}/{w}',[f'v{n}:{y}:{K}:1:{T}:1' for n,y in enumerate(Y)]); os.remove(f); out=[]
    for j in range(i1-i0):
        row=[]
        for n,y in enumerate(Y):
            s=Image.open(f'{D}/{w}/v{n}_{i0+j:03d}.png').convert('RGBA'); bb=s.getbbox(); im=G.draw(s.width,s.height,(int(s.width*I['px']),int(s.height*I['py'])),K,y,I['ground'][j]); im.alpha_composite(s); im=im.convert('RGB'); row.append(im.crop([int(v*q) for v,q in zip(map(float,o['crop'].split(',')),(im.width,im.height)*2)]) if 'crop' in o else im)
            if bb and (bb[0]<=0 or bb[1]<=0 or bb[2]>=s.width or bb[3]>=s.height): inf.append(f'CUT t={a+(i0+j)*st:.2f} view {y} {bb} of {s.size}')
        out.append((a+(i0+j)*st,row))
    return e[:6],out,inf
with ThreadPoolExecutor(W) as x: R=list(x.map(job,range(W)))
F=ImageFont.truetype('arialbd.ttf',15); cells=[c for r in R for c in r[1]]
for l in dict.fromkeys(sum((r[0]+r[2] for r in R),[])): print(l)
if not cells: sys.exit(1)
w,h=cells[0][1][0].size; cols=int(o.get('cols',4)); rows=(len(cells)+cols-1)//cols; hh=h*len(Y)+2; S=Image.new('RGB',(cols*(w+2),rows*(hh+2)))
for i,(t,row) in enumerate(cells):
    for n,im in enumerate(row):
        if n==0: ImageDraw.Draw(im).text((5,4),f't={t:.2f}',font=F,fill='white')
        S.paste(im,(i%cols*(w+2),i//cols*(hh+2)+n*h))
S.save(o.get('out',f'out/sheets/{C}.png')); print('OK',S.size); shutil.rmtree(D,ignore_errors=True)
