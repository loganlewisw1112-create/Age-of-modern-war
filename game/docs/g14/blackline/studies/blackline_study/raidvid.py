# Big scenes: what stands still is drawn once per building state (bake), only what moves is drawn per frame (fast3), then ground, light and grade are added here.
# python -I raidvid.py <clip> bake [state ...]        draws the baked pictures (needed again after a change to the scenery)
# python -I raidvid.py <clip> at <t> <t> ... [view=side] [half]   single moments -> out/rk/<clip>/at_<view>.png (sheet) and full pictures at_<view>_<t>.png
# python -I raidvid.py <clip> video [fps] [t0 t1]      -> final/video/<clip>_{closeup,side,slow}.mp4
import os,sys,json,subprocess,math,glob,shutil,time; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ProcessPoolExecutor,ThreadPoolExecutor
from PIL import Image,ImageChops,ImageFilter
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=H+'/../G13_Dev/wt/game'; BL=H+'/fast3/target/release/bl.exe'
SUN={'dusk':'1.35,0.2','dawn':'1.0,0.1'}
def env(I): return {**os.environ,'SHIP_LAYERS':'1',**({'BL_SUN':SUN[I['grade']]} if I.get('grade') in SUN else {})}
def dump(clip,out,*a):
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump3.gd','--',f'--clip={clip}',f'--out={H}/{out}',*a],capture_output=True,text=True,timeout=900,stdin=subprocess.DEVNULL,env={**os.environ,'SHIP_LAYERS':'1'})
    L=(r.stdout+r.stderr).splitlines(); e=[l.strip() for i,l in enumerate(L) if 'ERROR' in l or ('.gd:' in l and 'dump3' not in l)]
    if 'OK3' not in r.stdout or e: raise SystemExit('dump failed\n'+'\n'.join(e[:14] or L[-8:]))
    return json.load(open(out+'.json'))
def bl(*a,e=None):
    r=subprocess.run([BL,*map(str,a)],capture_output=True,text=True,env=e)
    if r.returncode: raise SystemExit('draw failed '+r.stderr[-700:])
def info(clip): return dump(clip,f'out/rk/{clip}/i.bin','--from=0','--to=0')
def pool(I,st,v,day_wh):      # where the lamps reach in one state, as one mask per colour
    from siteshot import Paint
    L=(I.get('lamps') or {}).get(st) or []
    if not L: return {}
    from PIL import ImageDraw
    k,(W,H2)=v['k'],day_wh; P=Paint(W,H2,(v['bake'][2],v['bake'][3]),k,v.get('yaw',330),[]); pr=lambda q:(lambda u,w:(u,w-q[2]*9.8*k))(*P.at(q[0],q[1])); out={}
    for l in L:
        m=Image.new('L',(W,H2),0); d=ImageDraw.Draw(m)
        if 'room' in l:
            x0,x1,y0,y1,z,h=l['room']; d.polygon([pr(p) for p in((x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z))],fill=255); d.polygon([pr(p) for p in((x0,y0,z),(x1,y0,z),(x1,y0,z+h),(x0,y0,z+h))],fill=235); d.polygon([pr(p) for p in((x0,y1,z),(x0,y0,z),(x0,y0,z+h),(x0,y1,z+h if l.get('left') else z+1))],fill=215); d.polygon([pr(p) for p in((x0,y1-.6,z),(x1,y1-.6,z),(x1,y1-.6,z+1.9),(x0,y1-.6,z+1.9))],fill=235)
            c=pr(((x0+x1)/2,(y0+y1)/2,z+1)); r=max(x1-x0,y1-y0)*11*k; f=Image.radial_gradient('L').resize((int(2*r),int(1.5*r)),Image.BILINEAR).point([int(max(70,255-q)) for q in range(256)]); g=Image.new('L',(W,H2),70); g.paste(f,(int(c[0]-r),int(c[1]-.75*r))); m=ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(.5*k)),g)
        else:
            u,w=pr((l['x'],l['y'],0)); r=l['r']*11.3*k; f=Image.radial_gradient('L').point([int(max(0,255-q*1.42)**1.25/255**.25) for q in range(256)]).resize((int(2*r),int(r)),Image.BILINEAR); m.paste(f,(int(u-r),int(w-r/2)))
        a=l.get('a',.85); c=tuple(l.get('c',[1.0,.80,.52])); m=m.point([int(q*a) for q in range(256)]); out[c]=ImageChops.lighter(out[c],m) if c in out else m
    return out
def bake(clip,states=None):
    from siteshot import Paint
    d=f'out/rk/{clip}'; os.makedirs(d,exist_ok=True); I=info(clip); todo=states or I['states']
    def one(st):
        f=f'{d}/bake_{st}.bin'; dump(clip,f,f'--bake={st}')
        for v in I['views']:
            b=v['bake']; bl('bake',f,f'{d}/{v["name"]}_{st}',f"{v['k']}:{v.get('ss',2)}:{b[0]}:{b[1]}:{b[2]}:{b[3]}:{v.get('yaw',330)}",e=env(I))
            for j,(c,m) in enumerate(pool(I,st,v,(b[0],b[1])).items()): m.save(f'{d}/{v["name"]}_{st}_l{j}.png'); json.dump(c,open(f'{d}/{v["name"]}_{st}_l{j}.json','w'))
        os.remove(f); return st
    for v in I['views']:
        b=v['bake']; Paint(b[0],b[1],(b[2],b[3]),v['k'],v.get('yaw',330),I['paint']).draw().save(f'{d}/{v["name"]}_ground.png')
    with ThreadPoolExecutor(3) as x: print('baked',list(x.map(one,todo)))
_c={}
def pic(p,box):
    if (p,box) not in _c:
        if len(_c)>14: _c.clear()
        _c[(p,box)]=Image.open(p).crop(box); _c[(p,box)].load()
    return _c[(p,box)]
def finish(clip,I,v,look,ox,oy,f,gl=None):
    from siteshot import grade; from ship2_sheet import glow
    W,H2=v['w'],v['h']; d=f'out/rk/{clip}'; box=(ox,oy,ox+W,oy+H2); n=v['name']
    im=pic(f'{d}/{n}_ground.png',box).convert('RGBA')
    im.alpha_composite(Image.frombytes('RGBA',(W,H2),open(f+'.lo','rb').read())); im.alpha_composite(glow(Image.frombytes('RGBA',(W,H2),open(f+'.hi','rb').read()))); os.remove(f+'.lo'); os.remove(f+'.hi')
    day=im.convert('RGB'); g=I.get('grade','day'); im=grade(day,g)
    if g=='night':
        a,b,w=look; M={}
        for st,q in ((a,1-w),(b,w)):
            if q<=0: continue
            for p in glob.glob(f'{d}/{n}_{st}_l?.png'):
                c=tuple(json.load(open(p[:-4]+'.json'))); m=pic(p,box); m=m if q==1 else m.point([int(x*q) for x in range(256)]); M[c]=ImageChops.add(M[c],m) if c in M and 0<w<1 else ImageChops.lighter(M[c],m) if c in M else m
        if gl:      # searchlight, fire light on the ground
            b=v['bake']; k=v['k']; C0,S0=math.cos(math.radians(v.get('yaw',330))),math.sin(math.radians(v.get('yaw',330))); R0=Image.radial_gradient('L').point([int(max(0,255-q*1.42)**1.25/255**.25) for q in range(256)])
            for x,y,r,a,c in gl:
                if a<=.01: continue
                A,B2=x*C0-y*S0,x*S0+y*C0; u=b[2]+(A-B2)*8*k-ox; w=b[3]+(A+B2)*4*k-oy; r=r*11.3*k; m=Image.new('L',(W,H2),0); m.paste(R0.resize((max(2,int(2*r)),max(2,int(r))),Image.BILINEAR).point([int(q*min(1,a)) for q in range(256)]),(int(u-r),int(w-r/2))); c=tuple(c); M[c]=ImageChops.add(M[c],m) if c in M else m
        for c,m in M.items(): warm=Image.merge('RGB',[ch.point([min(255,int(x*q)) for x in range(256)]) for ch,q in zip(day.split(),c)]); im=Image.composite(ImageChops.lighter(warm,im),im,m)
    return im
def plan(clip,I,f,out,views):
    L=[]; P=[]; d=f'out/rk/{clip}'
    for v in I['views']:
        if v['name'] not in views: continue
        b=v['bake']; L.append('\t'.join(map(str,['V',v['name'],v.get('yaw',330),v['k'],v.get('ss',2),v['w'],v['h'],b[2],b[3]]))); c,s=math.cos(math.radians(v.get('yaw',330))),math.sin(math.radians(v.get('yaw',330)))
        for st in I['states']: L.append('\t'.join(['B',v['name'],st,f'{d}/{v["name"]}_{st}']))
        for q in I['cams']:
            x,y,z=q[v['name']]; A,B2=x*c-y*s,x*s+y*c; u=b[2]+(A-B2)*8*v['k']; w=b[3]+(A+B2)*4*v['k']-z*9.8*v['k']; ox=min(max(0,round(u-v['w']/2)),b[0]-v['w']); oy=min(max(0,round(w-v['h']/2)),b[1]-v['h']); a,e,m=q['look']; o=f'{out}/{v["name"]}_{q["i"]:05d}'
            L.append('\t'.join(map(str,['F',q['i'],v['name'],ox,oy,a,e,m,o]))); P.append((v,q['look'],ox,oy,o,q['i'],q.get('glow')))
    open(f,'w').write('\n'.join(L)); return P
def chunk(a):
    clip,i0,i1,step,shift,views,ext,scale=a; d=f'out/rk/{clip}/f{i0:05d}_{shift:.3f}'; os.makedirs(d,exist_ok=True); I=dump(clip,d+'/d.bin',f'--from={i0}',f'--to={i1}',f'--step={step}',f'--shift={shift}'); P=plan(clip,I,d+'/p.txt',d,views)
    bl('frames',d+'/d.bin',d+'/p.txt',1 if ext=='.tif' else 3,e=env(I)); os.remove(d+'/d.bin'); r=[]
    for v,look,ox,oy,o,i,gl in P:
        im=finish(clip,I,v,look,ox,oy,o,gl); im=im if scale==1 else im.resize((int(im.width*scale),int(im.height*scale)),Image.LANCZOS); im.save(o+ext,**({'compression':'tiff_lzw'} if ext=='.tif' else {})); r.append((v['name'],i,o+ext))
    return r
def at(clip,ts,view='side',scale=1.0):
    for q in glob.glob(f'out/rk/{clip}/f*_*'): shutil.rmtree(q)
    n=max(1,min(4,len(ts)))
    with ProcessPoolExecutor(n) as x: R=[r for q in x.map(chunk,[(clip,0,1,1.0,t,[view],'.png',scale) for t in ts]) for r in q]
    I=[Image.open(r[2]).convert('RGB') for r in R]
    for t,im in zip(ts,I): im.save(f'out/rk/{clip}/at_{view}_{t:.2f}.png')
    c=1 if len(I)==1 else 2 if len(I)<7 else 3; w,h=I[0].size; k=min(1,(1900 if c<3 else 2700)/c/w); w,h=int(w*k),int(h*k); S=Image.new('RGB',(c*(w+6),((len(I)+c-1)//c)*(h+6)))
    for i,im in enumerate(I): S.paste(im.resize((w,h),Image.LANCZOS),(i%c*(w+6),i//c*(h+6)))
    S.save(f'out/rk/{clip}/at_{view}.png'); print('sheet',S.size,f'out/rk/{clip}/at_{view}.png')
if __name__=='__main__':
    C,cmd,A=sys.argv[1],sys.argv[2],sys.argv[3:]; t0=time.time(); os.makedirs(f'out/rk/{C}',exist_ok=True)
    if cmd=='bake': bake(C,A or None)
    if cmd=='at':
        v=next((a[5:] for a in A if a.startswith('view=')),'side'); at(C,[float(a) for a in A if a.replace('.','').isdigit()],v,.5 if 'half' in A else 1.0)
    if cmd=='video': import raidmp4; raidmp4.go(C,A)
    print(round(time.time()-t0,1),'s')
