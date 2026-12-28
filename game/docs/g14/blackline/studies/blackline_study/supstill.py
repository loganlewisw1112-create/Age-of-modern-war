# python -I supstill.py <stage>:<yaw>:<k>:<cw>:<ch>[:px:py] ... : renders study stills of clips/zz_support.gd to out/support/<stage>_<yaw>.png (3 at a time)
import os,subprocess,json,sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=H+'/../G13_Dev/wt/game'
def shot(a):
    q=a.split(':'); st,yaw,k,cw,ch=q[0],float(q[1]),q[2],q[3],q[4]; px,py=(q[5],q[6]) if len(q)>6 else ('.5','.5')
    n=f'{st}_{q[1]}'; d=f'out/support/{n}'; os.makedirs(d,exist_ok=True); f=d+'/d.bin'
    if os.path.exists(f'out/support/{n}.png'): os.remove(f'out/support/{n}.png')
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--','--clip=zz_support','--step=0.1','--from=0','--to=1',f'--out={H}/{f}'],capture_output=True,text=True,timeout=110,stdin=subprocess.DEVNULL,env={**os.environ,'VSTAGE':st})
    e=[l for l in (r.stdout+r.stderr).splitlines() if 'ERROR' in l or '.gd:' in l or l.startswith('INFO')]
    if 'OK zz_support' not in r.stdout or any('ERROR' in l for l in e): return f'FAIL {n}\n'+'\n'.join(e[:4] or [(r.stdout+r.stderr)[-900:]])
    r=subprocess.run([H+'/fast/target/release/bl.exe',f,d,'3',f'v:{yaw}:{k}:2:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
    if r.returncode: return f'FAIL {n} '+r.stderr[-500:]
    s=Image.open(f'{d}/v_000.png').convert('RGBA'); b=s.getbbox(); o=f'out/support/{n}.png'; s.save(o)
    return f'OK {n} canvas={s.size} used={b}'+(' CUT' if b and (b[0]<=1 or b[1]<=1 or b[2]>=s.width-1 or b[3]>=s.height-1) else '')+('\n  '+'\n  '.join(e[:8]) if e else '')
with ThreadPoolExecutor(3) as x: print('\n'.join(x.map(shot,sys.argv[1:])))
