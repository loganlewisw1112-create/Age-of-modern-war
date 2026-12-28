# python -I still.py <stage>:<yaw>:<k>:<cw>:<ch>[:px:py[:fx,fy,fz]] ... : renders stills of clips/zz_boxtrailer.gd to out/<stage>_<yaw>.png (4 at a time)
import os,subprocess,sys
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
O=os.path.dirname(os.path.abspath(__file__)).replace('\\','/'); H=O+'/../blackline_study'; os.chdir(O); G=O+'/../G13_Dev/wt/game'
def shot(a):
    q=a.split(':'); st,yaw,k,cw,ch=q[0],float(q[1]),q[2],q[3],q[4]; px,py=(q[5],q[6]) if len(q)>6 else ('.5','.5')
    n=f'{st}_{q[1]}'; d=f'out/work/{n}'; os.makedirs(d,exist_ok=True); f=f'{O}/{d}/d.bin'
    if os.path.exists(f'out/{n}.png'): os.remove(f'out/{n}.png')
    env={**os.environ,'VSTAGE':st.split('-')[0]}
    if len(q)>7: env['VFOC']=q[7]
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--','--clip=zz_boxtrailer','--step=0.1','--from=0','--to=1','--out='+f],capture_output=True,text=True,timeout=110,stdin=subprocess.DEVNULL,env=env)
    e=[l for l in (r.stdout+r.stderr).splitlines() if 'ERROR' in l or '.gd:' in l or l.startswith('INFO')]
    if 'OK zz_boxtrailer' not in r.stdout or any('ERROR' in l for l in e): return f'FAIL {n}\n'+'\n'.join(e[:14] or [(r.stdout+r.stderr)[-900:]])
    r=subprocess.run([H+'/fast/target/release/bl.exe',f,d,'3',f'v:{yaw}:{k}:2:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
    if r.returncode: return f'FAIL {n} '+r.stderr[-500:]
    s=Image.open(f'{d}/v_000.png').convert('RGBA'); b=s.getbbox(); s.save(f'out/{n}.png'); os.remove(f)
    c=s.crop(b); g=Image.new('RGB',c.size,(110,126,106)); g.paste(c,mask=c.split()[3]); g.save(f'out/work/_{n}.png')
    return f'OK {n} canvas={s.size} used={b}'+('\n  '+'\n  '.join(e[:10]) if e else '')
if __name__=='__main__':
    with ThreadPoolExecutor(5) as x: print('\n'.join(x.map(shot,sys.argv[1:])))
