# python -I siteshot.py <site>:<state>:<yaw>:<k>:<cw>:<ch>:<px>:<py>[:grade] ... -> out/site/<site>_<state>_<yaw>.png   grade: day, dawn, dusk, night
import os,sys,subprocess,json,math,random; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageEnhance
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=H+'/../G13_Dev/wt/game'; BL=H+'/fast/target_sun/release/bl.exe'
class Paint:      # ground of a place, drawn flat in the game's projection
    def __init__(s,w,h,pv,k,yaw,items,g=(0,0)):
        s.w,s.h,s.k,s.pv=w,h,k,pv; s.c,s.n=math.cos(math.radians(yaw)),math.sin(math.radians(yaw)); s.g=g; s.items=items
    def at(s,x,y):
        x-=s.g[0]; y-=s.g[1]; a=x*s.c-y*s.n; b=x*s.n+y*s.c; return s.pv[0]+(a-b)*8*s.k,s.pv[1]+(a+b)*4*s.k
    def inv(s,u,v):
        p=(u-s.pv[0])/(8*s.k); q=(v-s.pv[1])/(4*s.k); a=(p+q)/2; b=(q-p)/2; return a*s.c+b*s.n+s.g[0],-a*s.n+b*s.c+s.g[1]
    def lay(s,fn,c,soft):
        m=Image.new('L',(s.w,s.h),0); fn(ImageDraw.Draw(m)); 
        if soft>0: m=m.filter(ImageFilter.GaussianBlur(soft*4*s.k))
        if s.rough: m=ImageChops.multiply(m,s.noise)
        a=c[3]/255 if len(c)>3 else 1.; s.im.paste(tuple(c[:3]),(0,0),m.point([int(v*a) for v in range(256)]))
    def curve(s,p,w):      # world polyline -> smooth ribbon of width w
        q=[]
        for i in range(len(p)-1):
            p0,p1,p2,p3=p[max(0,i-1)],p[i],p[i+1],p[min(len(p)-1,i+2)]
            for j in range(14):
                t=j/14; q.append([.5*((2*p1[z])+(-p0[z]+p2[z])*t+(2*p0[z]-5*p1[z]+4*p2[z]-p3[z])*t*t+(-p0[z]+3*p1[z]-3*p2[z]+p3[z])*t**3) for z in (0,1)])
        q.append(p[-1]); L,R=[],[]
        for i in range(len(q)):
            a,b=q[max(0,i-1)],q[min(len(q)-1,i+1)]; dx,dy=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dy) or 1; L.append((q[i][0]-dy/l*w/2,q[i][1]+dx/l*w/2)); R.append((q[i][0]+dy/l*w/2,q[i][1]-dx/l*w/2))
        return L,R
    def draw(s):
        rn=random.Random(3); b=next((i for i in s.items if i['k']=='base'),{'c':[110,126,106],'d':[98,114,95],'l':[122,137,116],'grass':.5}); k=s.k
        s.im=Image.new('RGB',(s.w,s.h),tuple(b['c'])); s.rough=False
        n=Image.effect_noise((max(8,s.w//int(6*k+1)),max(8,s.h//int(3*k+1))),90).resize((s.w,s.h),Image.BICUBIC).filter(ImageFilter.GaussianBlur(2)); s.noise=n.point([min(255,max(0,150+int(v*.8))) for v in range(256)])
        for sc,am in ((60,60),(22,45),(8,26)):      # broad tone changes
            q=Image.effect_noise((max(4,int(s.w/(sc*k*1.4))),max(4,int(s.h/(sc*k*.7)))),128).resize((s.w,s.h),Image.BICUBIC)
            s.im.paste(tuple(b['d']),(0,0),q.point([int(max(0,128-v)*am/64) for v in range(256)])); s.im.paste(tuple(b['l']),(0,0),q.point([int(max(0,v-128)*am/64) for v in range(256)]))
        for i in s.items:
            t=i['k']; c=i.get('c')
            if t=='poly': s.rough=i.get('rough',True); s.lay(lambda d:d.polygon([s.at(*p) for p in i['p']],fill=255),c,i.get('soft',.5)); s.rough=False
            elif t=='line':
                L,R=s.curve(i['p'],i['w']); s.rough=i.get('rough',True); s.lay(lambda d:d.polygon([s.at(*p) for p in L+R[::-1]],fill=255),c,i.get('soft',.5)); s.rough=False
            elif t=='tracks':
                for side in s.curve(i['p'],i['w']):
                    L,R=s.curve(side[::3]+[side[-1]],.34); s.lay(lambda d:d.polygon([s.at(*p) for p in L+R[::-1]],fill=255),i.get('c',[70,60,46,105]),.10)
                    def tread(d):
                        for a,e in zip(L[::1],R[::1]): d.line([s.at(*a),s.at(*e)],fill=255,width=max(1,int(k*.35)))
                    s.lay(tread,[44,37,28,90],0)
            elif t in('spot','crater'):
                x,y,r=i['x'],i['y'],i['r']; ring=lambda q,j=.18:[s.at(x+math.cos(a/18*math.pi)*r*q*(1+j*(rn.random()-.5)),y+math.sin(a/18*math.pi)*r*q*(1+j*(rn.random()-.5))) for a in range(36)]
                if t=='spot': s.lay(lambda d:d.polygon(ring(1,.5),fill=255),c,.25)
                else:
                    s.lay(lambda d:d.polygon(ring(2.0,.5),fill=255),[58,50,40,130],.5)
                    def rays(d):
                        for _ in range(26):
                            a=rn.random()*6.283; l=r*(1.5+1.6*rn.random()); w=.06*r; d.polygon([s.at(x+math.cos(a)*r-math.sin(a)*w,y+math.sin(a)*r+math.cos(a)*w),s.at(x+math.cos(a)*r+math.sin(a)*w,y+math.sin(a)*r-math.cos(a)*w),s.at(x+math.cos(a)*l,y+math.sin(a)*l)],fill=255)
                    s.lay(rays,[66,56,44,140],.05); s.lay(lambda d:d.polygon(ring(1.14),fill=255),[168,150,118,235],.05); s.lay(lambda d:d.polygon(ring(.95),fill=255),[74,62,47,255],.05); s.lay(lambda d:d.polygon([(u,v+r*k*1.2) for u,v in ring(.78)],fill=255),[48,40,31,255],.12)
            elif t=='ring':
                def f(d):
                    for q in (1,): d.line([s.at(i['x']+math.cos(a/36*math.pi)*i['r'],i['y']+math.sin(a/36*math.pi)*i['r']) for a in range(73)],fill=255,width=max(2,int(i['w']*8*k)))
                s.rough=True; s.lay(f,c,.03); s.rough=False
        R=random.Random(9); D=ImageDraw.Draw(s.im,'RGBA')      # stones, tufts, grit
        for _ in range(int(s.w*s.h/(k*k*95))):
            u,v=R.randrange(s.w),R.randrange(s.h); r=R.choice([.25,.35,.5,.8])*k; q=R.random()
            if q<b.get('grass',.3)*.55:
                g=R.choice([(84,94,58),(98,104,66),(74,84,52)]); 
                if any(i['k']in('poly','line') and i.get('soft',0)>=.35 for i in s.items) and sum(s.im.getpixel((u,v)))>sum(b['c'])+30: continue
                for j in range(4): a=(j-1.5)*.5*k; D.line([(u+a*.6,v),(u+a*1.3,v-R.uniform(1,2.4)*k)],fill=g+(210,),width=max(1,int(k*.32)))
            else:
                x=s.im.getpixel((u,v)); m=R.choice([.78,.86,1.12]); D.ellipse((u-r,v-r*.5,u+r,v+r*.5),fill=tuple(min(255,int(z*m)) for z in x)+(230,))
        return s.im
def grade(im,g):
    if g=='night':      # as night.py, but painted wood, sand and tan cars do not count as lamps
        import night as n; n.WARM,n.CORE,n.BRIGHT=n._ramp(104,142),n._ramp(240,252),n._ramp(130,190); return ImageEnhance.Brightness(n.grade(im)).enhance(1.14)
    if g in('dawn','dusk'):
        w,h=im.size; dk=g=='dusk'; q=(1.05,.90,.74) if dk else (.97,.95,1.02); ad=(5,3,9) if dk else (5,5,14)
        def curve(m,ad): return [min(255,int(255*m*((v/255)**1.16*(1-.16*(v/255)**2))+ad)) for v in range(256)]
        im=Image.merge('RGB',[c.point(curve(m,z)) for c,m,z in zip(im.split(),q,ad)])
        gl=Image.linear_gradient('L').resize((600,600),Image.BICUBIC).rotate(90 if dk else 70,Image.BICUBIC).crop((130,130,470,470)).resize((w,h),Image.BICUBIC)      # low sun from the left
        sun=(255,140,58) if dk else (255,178,120); return ImageChops.screen(im,ImageChops.multiply(Image.new('RGB',(w,h),tuple(int(v*(.17 if dk else .20)) for v in sun)),Image.merge('RGB',[gl]*3)))
    return im
def lights(im,day,L,pv,k,yaw):      # lamps: rooms (floor + walls, lit from inside) and pools on the ground. Only what they reach shows its true colour
    P=Paint(im.width,im.height,pv,k,yaw,[]); W,H2=im.size
    pr=lambda q: (lambda u,v:(u,v-q[2]*9.8*k))(*P.at(q[0],q[1]))
    for l in L:
        m=Image.new('L',(W,H2),0); d=ImageDraw.Draw(m)
        if 'room' in l:
            x0,x1,y0,y1,z,h=l['room']; d.polygon([pr(p) for p in((x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z))],fill=255); d.polygon([pr(p) for p in((x0,y0,z),(x1,y0,z),(x1,y0,z+h),(x0,y0,z+h))],fill=235); d.polygon([pr(p) for p in((x0,y1,z),(x0,y0,z),(x0,y0,z+h),(x0,y1,z+h if l.get('left') else z+1))],fill=215); d.polygon([pr(p) for p in((x0,y1-.6,z),(x1,y1-.6,z),(x1,y1-.6,z+1.9),(x0,y1-.6,z+1.9))],fill=235)
            c=pr(((x0+x1)/2,(y0+y1)/2,z+1)); r=max(x1-x0,y1-y0)*11*k; f=Image.radial_gradient('L').resize((int(2*r),int(1.5*r)),Image.BILINEAR).point([int(max(70,255-v*1.0)) for v in range(256)]); g=Image.new('L',(W,H2),70); g.paste(f,(int(c[0]-r),int(c[1]-.75*r))); m=ImageChops.multiply(m.filter(ImageFilter.GaussianBlur(.5*k)),g)
        else:
            u,v=pr((l['x'],l['y'],0)); r=l['r']*11.3*k; f=Image.radial_gradient('L').point([int(max(0,255-v*1.42)**1.25/255**.25) for v in range(256)]).resize((int(2*r),int(r)),Image.BILINEAR); m.paste(f,(int(u-r),int(v-r/2)))
        a=l.get('a',.85); c=l.get('c',[1.0,.80,.52]); warm=Image.merge('RGB',[ch.point([min(255,int(v*q)) for v in range(256)]) for ch,q in zip(day.split(),c)]); im=Image.composite(ImageChops.lighter(warm,im),im,m.point([int(v*a) for v in range(256)]))
    return im
def shot(a):
    q=a.split(':'); n=f'{q[0]}_{q[1]}'; yaw,k=float(q[2]),float(q[3]); d=f'out/site/{n}_{q[2]}'; os.makedirs(d,exist_ok=True); f=d+'/d.bin'; g=q[8] if len(q)>8 else 'day'
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--','--clip=zz_sites','--step=0.1','--from=0','--to=1','--layers=1',f'--out={H}/{f}'],capture_output=True,text=True,timeout=600,stdin=subprocess.DEVNULL,env={**os.environ,'VSTAGE':n.replace('_',':',1),'SHIP_LAYERS':'1'})
    e=[l for l in (r.stdout+r.stderr).splitlines() if 'ERROR' in l or '.gd:' in l]
    if 'OK zz_sites' not in r.stdout or e: return f'FAIL {n}\n'+'\n'.join(e[:8] or [(r.stdout+r.stderr)[-900:]])
    sun={**os.environ,**({'BL_SUN':'1.35,0.2'} if g=='dusk' else {'BL_SUN':'1.0,0.1'} if g=='dawn' else {})}; ps=[]
    for nm,ff in (('low',f),('top',f+'.top')):
        os.makedirs(f'{d}/{nm}',exist_ok=True); ps.append(subprocess.Popen([BL,ff,f'{d}/{nm}','3',f'v:{yaw}:{q[3]}:2:{q[4]}:{q[5]}:{q[6]}:{q[7]}:1'],stderr=subprocess.PIPE,text=True,env=sun))
    for p in ps:
        er=p.communicate()[1]
        if p.returncode: return f'FAIL {n} '+er[-500:]
    from ship2_sheet import glow,noshadow
    s=Image.open(f'{d}/low/v_000.png').convert('RGBA'); I=json.load(open(f+'.json')); im=Paint(s.width,s.height,(int(s.width*float(q[6])),int(s.height*float(q[7]))),k,yaw,I['paint']).draw().convert('RGBA'); im.alpha_composite(s)
    if I.get('fx'): im.alpha_composite(glow(noshadow(Image.open(f'{d}/top/v_000.png').convert('RGBA'))))
    day=im.convert('RGB'); im=grade(day,g); im=lights(im,day,I.get('lamps',[]),(int(s.width*float(q[6])),int(s.height*float(q[7]))),k,yaw) if g=='night' else im; im.save(f'out/site/{n}_{q[2]}.png'); z=(os.path.getsize(f)+os.path.getsize(f+'.top'))//1000000; os.remove(f); os.remove(f+'.top'); return f'OK {n} {im.size} dump {z} MB'
if __name__=='__main__':
    with ThreadPoolExecutor(3) as x: print('\n'.join(x.map(shot,sys.argv[1:])))
