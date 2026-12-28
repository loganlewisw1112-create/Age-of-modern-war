# py -3.13 -I shot.py dump [yaw align wall]      |   py -3.13 -I shot.py <name> <k> <ss> <x0,x1,y0,y1 in k=1 screen units>
import os,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); a=sys.argv[1:]
if a[0]=='dump':
    y,al,w=(a[1:]+['15','0','-2.5'][len(a)-1:])[:3]
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',H+'/../G13_Dev/wt/game','-s',H+'/lineup.gd','--',f'--out={H}/out',f'--yaw={y}',f'--align={al}',f'--wall={w}'],capture_output=True,text=True,timeout=170,stdin=subprocess.DEVNULL)
    t=(r.stdout+r.stderr).splitlines(); print('\n'.join(l for l in t if 'ERROR' in l or '.gd:' in l or l.startswith('PUT'))[:4000]); sys.exit()
n,k,ss=a[0],float(a[1]),a[2]; x0,x1,y0,y1=map(float,a[3].split(','))
cw,ch=x1-x0,y1-y0; w=int(cw*k)+14; h=int(ch*k)+14
px=-x0*k/w; py=-y0*k/h
def go(m):
    r=subprocess.run([H+'/../blackline_study/fast/target/release/bl.exe',f'out/{m}.bin',f'out/{n}_{m}','1',f'v:0:{k}:{ss}:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
    if r.returncode: sys.exit('FAIL '+r.stderr[-500:])
    return Image.open(f'out/{n}_{m}/v_000.png').convert('RGBA')
with ThreadPoolExecutor(1 if k>6 else 2) as x: s,b=x.map(go,['line','wall'])
bb=s.getbbox(); bg=Image.new('RGB',b.size,(120,122,121)); bg.paste(b,mask=b.split()[3]); bg.paste(s,mask=s.split()[3]); bg.save(f'out/{n}.png')
print('OK',bg.size,'used at k=1:',[round(bb[0]/k+x0,1),round(bb[2]/k+x0,1),round(bb[1]/k+y0,1),round(bb[3]/k+y0,1)],'bg min alpha',b.split()[3].getextrema())
