# python -I nightrow.py <stage> <yaw:k:cw:ch:px:py> ... : one dump of clips/zz_nightrow.gd, then every view of it to out/night/<stage>_<yaw>_<k>.png
import os,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); st=sys.argv[1]; d=f'out/night/{st}'; os.makedirs(d,exist_ok=True); f=d+'/d.bin'
r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',H+'/../G13_Dev/wt/game','-s',H+'/dump.gd','--','--clip=zz_nightrow','--step=0.1','--from=0','--to=1',f'--out={H}/{f}'],capture_output=True,text=True,timeout=170,stdin=subprocess.DEVNULL,env={**os.environ,'VSTAGE':st})
t=(r.stdout+r.stderr).splitlines(); print('\n'.join(l for l in t if 'ERROR' in l or '.gd:' in l or l.startswith('INFO van'))[:2500])
if 'OK zz_nightrow' not in r.stdout: sys.exit('FAIL dump '+'\n'.join(t)[-600:])
def view(a):
    y,k,cw,ch,px,py=a.split(':'); o=f'{d}/{y}_{k}'; os.makedirs(o,exist_ok=True)
    r=subprocess.run([H+'/fast/target/release/bl.exe',f,o,'3',f'v:{y}:{k}:2:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
    if r.returncode: return f'FAIL {a} '+r.stderr[-400:]
    s=Image.open(o+'/v_000.png').convert('RGBA'); b=s.getbbox(); s.save(f'out/night/{st}_{y}_{k}.png')
    c=s.crop(b); g=Image.new('RGB',c.size,(110,126,106)); g.paste(c,mask=c.split()[3]); g.save(f'out/night/_{st}_{y}_{k}.png')
    return f'OK {a} canvas={s.size} used={b}'+(' CUT' if b[0]<=1 or b[1]<=1 or b[2]>=s.width-1 or b[3]>=s.height-1 else '')
with ThreadPoolExecutor(2) as x: print('\n'.join(x.map(view,sys.argv[2:])))
