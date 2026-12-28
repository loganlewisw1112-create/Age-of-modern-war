# py -3.13 -I army.py <name> [fw=1920 fh=1080 nx=1 ny=1 ss=2 threads=6 pad=0 build=1 w= cx= cy= az= sun= only= ...]  -> out/<name>.png
import os,sys,subprocess,time
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS=None
H=os.path.dirname(os.path.abspath(__file__)).replace('\\','/'); sys.path.insert(0,H+'/../war_frigate_study'); import still
o=dict(fw=1920,fh=1080,nx=1,ny=1,ss=2,threads=6,pad=0,build=1); n=sys.argv[1]
for a in sys.argv[2:]: k,v=a.split('=',1); o[k]=v
I=lambda k:int(o[k]); t=time.time(); stem=f'{H}/out/{n}'
if I('build'):
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--path',H+'/../G13_Dev/wt/game','-s',H+'/army.gd','--',f'--out={stem}']+[f'--{k}={v}' for k,v in o.items() if k not in('ss','threads','build')],capture_output=True,text=True,encoding='utf8',errors='replace',env=dict(os.environ,ANVIL=still.AN),timeout=540)
    L=(r.stdout+r.stderr).splitlines(); print('\n'.join([l for l in L if l.startswith('ARMY') or 'ERROR' in l or ' at: ' in l or '.gd:' in l][:16]),'%.0fs'%(time.time()-t),flush=True)
    if not any(l.startswith('ARMY') for l in L): sys.exit('build failed')
p=I('pad'); tw=I('fw')//I('nx')+2*p; th=I('fh')//I('ny')+2*p; os.makedirs(stem,exist_ok=True)
Image.new('RGB',(tw,th),(170,146,112)).save(stem+'_sky.png')
r=subprocess.run([H+'/../war_frigate_study/film/target/release/film.exe',stem,stem+'_sky.png',stem,str(tw),str(th),str(o['ss']),str(o['threads'])],capture_output=True,text=True); print((r.stderr+r.stdout).strip()[-400:],'%.0fs'%(time.time()-t),flush=True)
if r.returncode: sys.exit('draw failed')
im=Image.new('RGB',(I('fw'),I('fh')))
for j in range(I('ny')):
    for i in range(I('nx')):
        q=Image.open(f'{stem}/{j*I("nx")+i:04d}.png'); im.paste(q.crop((p,p,tw-p,th-p)),(i*(tw-2*p),j*(th-2*p)))
im.save(stem+'_raw.png')
def grade(im):      # evening light: brighter, warm where the sun falls, cooler in the shade. In strips, to stay small in memory
    a=np.asarray(im); out=np.empty_like(a)
    for y in range(0,a.shape[0],256):
        c=a[y:y+256].astype(np.float32)/255; l=(c@np.array([.30,.59,.11],np.float32))[...,None]; w=np.clip((l-.10)/.45,0,1); w=w*w*(3-2*w)
        c=c*(np.array([.96,1.0,1.10],np.float32)*(1-w)+np.array([1.10,1.0,.86],np.float32)*w); c=1-(1-np.clip(c,0,1))**1.28; c=c+(c-.5)*.10*(1-np.abs(2*c-1)); out[y:y+256]=np.clip(c*255+.5,0,255)
    return Image.fromarray(out)
grade(im).save(stem+'.png')
