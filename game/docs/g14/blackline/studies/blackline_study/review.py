# python -I review.py <out.png> <n> <clip[:crop metres]>... : compact side + front strips, one row pair per clip
import sys,os,subprocess
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); n=int(sys.argv[2]); rows=[]
from concurrent.futures import ThreadPoolExecutor
def go(a):
    c=a.split(':')[0]; r=subprocess.run([sys.executable,'-I','sheet.py',c,f'n={n}','k=8','views=side,front'],capture_output=True,text=True); 
    if 'OK' not in r.stdout: print(c,r.stdout,r.stderr[-400:])
with ThreadPoolExecutor(2) as e: list(e.map(go,sys.argv[3:]))
for a in sys.argv[3:]:
    c=a.split(':')[0]; cells=[]
    fs=sorted(os.listdir(f'out/tmp/{c}')); 
    for i in range(n):
        q=Image.new('RGB',(1880//n,2*int(1880/n*.98)),(110,126,106))
        for j,v in enumerate(('side','front')):
            s=Image.open(f'out/tmp/{c}/{v}_{i:03d}.png').convert('RGBA'); w,h=s.size; m=float(a.split(':')[1]) if ':' in a else 2.6; r=int(m*8*9.8/2); x=w//2; y=int(h*.72)-int(r*.62)
            t=s.crop((x-r,y-r,x+r,y+int(r*.96))); t=t.resize((1880//n,int(1880/n*.98)),Image.LANCZOS); q.paste(t,(0,j*t.height),t)
        cells.append(q)
    R=Image.new('RGB',(1880,cells[0].height)); [R.paste(q,(k*(1880//n),0)) for k,q in enumerate(cells)]; rows.append(R)
M=Image.new('RGB',(1880,sum(r.height+4 for r in rows))); y=0
for r in rows: M.paste(r,(0,y)); y+=r.height+4
M.save(sys.argv[1]); print('OK',M.size)
