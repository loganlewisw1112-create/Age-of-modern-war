# py -3.13 -I film.py <story> <shot,shot|all> [w=1600 h=900 ss=2 every=1 fps=24 from=0 to=9999 threads=8 build=1]   -> out/film/<story>_<shot>/0000.png ...
import json,os,subprocess,sys,time
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); import still
G=H+'/../G13_Dev/wt/game'; O=H+'/out/film'
SKY={'launch':dict(a_open=dict(ph=.52,px=.68,pr=1.25),b_aisle=dict(ph=9),c_floor=dict(ph=9),d_lift=dict(ph=.99,px=.8,pr=1.4),e_wave=dict(ph=.36,px=.62,pr=1.15,day=.6),f_heavy=dict(ph=9),g_away=dict(ph=.50,px=.42,pr=1.3,day=.55)),
     'land':{},
     'drop':dict(a_belly=dict(ph=9),b_bay=dict(ph=-.25,px=.6,pr=1.5,day=.62),c_arms=dict(ph=.46,px=.35,pr=1.4,day=.6),d_fall=dict(ph=9),e_away=dict(ph=.66,px=.55,pr=1.3,day=.62),f_shut=dict(ph=9)),
     'home':dict(a_return=dict(ph=.70,px=.4,pr=1.3,day=.55),b_land=dict(ph=9),c_stow=dict(ph=9),d_floors=dict(ph=.36,px=.5,pr=1.2,day=.6),e_shut=dict(ph=.55,px=.35,pr=1.25))}
for n in 'a_descend b_touch c_ramp d_inside e_column f_wide'.split(): SKY['land'][n]=dict(land=1)
def landsky(w,h,f):      # daylight: dusty air, thin cloud, far hills on the horizon. f = how far the eye turns, and how high the horizon stands over the middle, in pixels of a 1600 wide picture
    import numpy as np; from PIL import Image; k=w/1600; a,b=[int(v*k)+8 for v in f[:2]]; W,H2=w+2*a,h+2*b; hy=b+h/2-f[2]*k; F=h*1.0
    y,x=np.mgrid[0:H2,0:W].astype(np.float32); t=np.clip((hy-y)/F,0,1.3)[...,None]; g=1-(1-np.clip(t/1.3,0,1))**2.1; c=np.array([190,170,142.])*(1-g)+np.array([84,112,146.])*g
    n=still.fbm(x/w*1.1,y/w*3.2+3,21,6,3.0)[...,None]; m=np.clip((n-.50)*4.2,0,1)*np.clip(t*4,0,1)*.42; c=c*(1-m)+np.array([214,204,190.])*m
    for i,(amp,q,col) in enumerate(((.060,1.6,(171,153,129)),(.036,2.8,(158,140,117)),(.015,5.0,(150,133,110)))): r=still.fbm(x[:1]/w+i*3.1,x[:1]*0+i,31+i,6,q); e=(hy-h*amp*np.clip(r-.32,0,1)*2.6)-y; c=np.where((e<0)[...,None],np.array(col,float),c)
    return Image.fromarray(np.clip(c,0,255).astype(np.uint8))
def sky(w,h,f,p):      # as much wider as the eye turns during the shot; plain stars simply repeat
    if p.get('land'): return landsky(w,h,f)
    if p.get('ph',.8)>5 and f[0]+f[1]>700: return still.sky(w,h,**p)
    a,b=[int(v*w/1600)+8 for v in f[:2]]; W,H2=w+2*a,h+2*b; q=dict(p); q['ph']=(p.get('ph',.8)*h+b)/H2; q['px']=(p.get('px',.7)*w+a)/W; q['pr']=p.get('pr',1.5)*w/W; return still.sky(W,H2,**q)
def main():
    story,shots=sys.argv[1:3]; o=dict(w=1600,h=900,ss=2,every=1,fps=24,threads=8,build=1); o['from']=0; o['to']=99999
    for a in sys.argv[3:]: k,v=a.split('='); o[k]=int(v)
    names=list(SKY[story]) if shots=='all' else shots.split(','); os.makedirs(O,exist_ok=True); t=time.time(); FJ=f'{O}/{story}_{names[0]}.json'; F={} if o['build'] else json.load(open(FJ))
    if o['build']:
        r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--path',G,'-s',H+'/film.gd','--',f'--story={story}',f'--shots={",".join(names)}',f'--fps={o["fps"]}',f'--out={O.replace(chr(92),"/")}'],capture_output=True,text=True,encoding='utf8',errors='replace',env=dict(os.environ,ANVIL=still.AN),timeout=540); L=(r.stdout+r.stderr).splitlines()
        [print(l) for l in L if l.startswith('SHOT') or 'ERROR' in l or ' at: ' in l][:12]
        if sum(l.startswith('SHOT') for l in L)<len(names): sys.exit('build failed')
        [F.__setitem__(l.split()[1],[int(x) for x in l.split()[3:6]]) for l in L if l.startswith('SHOT')]; json.dump(F,open(FJ,'w'))
        print('built %.0fs'%(time.time()-t),flush=True)
    for n in names:
        if n=='chk': continue
        s=f'{O}/{story}_{n}'; os.makedirs(s,exist_ok=True); sk=f'{O}/{story}_{n}_sky.png'
        sky(o['w'],o['h'],F[n],{'seed':5,**SKY[story][n]}).save(sk)
        r=subprocess.run([H+'/film/target/release/film.exe',s,sk,s]+[str(o[k]) for k in ('w','h','ss','threads','every','from','to')],capture_output=True,text=True); print(n,(r.stderr+r.stdout).strip().replace('\n',' | ')[-420:],flush=True)
if __name__=='__main__': main()
