# python -I ship2_sheet.py shot <stage>:<yaw>[:k] ...  -> out/ship2/<stage>_<yaw>.png (trimmed)   |  python -I ship2_sheet.py sheet -> out/designs/dropship2.png
import os,subprocess,json,sys
from PIL import Image,ImageFilter,ImageDraw,ImageFont,ImageMath
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=H+'/../G13_Dev/wt/game'; done=set()
def _mx(f,**k):      # per-pixel arithmetic, whichever Pillow API is installed
    return ImageMath.lambda_eval(f,**k) if hasattr(ImageMath,'lambda_eval') else f({**k,'float':lambda i:i,'min':min,'max':max})
def glow(im):      # flames: the renderer caps see-through pixels at 55 %, so bring the heat back and add a soft bloom
    R,G,B,A=im.split()
    def mask(a):
        r,g,al=a['float'](a['R']),a['float'](a['G']),a['float'](a['A']); return a['convert']((al>5)*(al<153)*(r>g*1.08)*(r>115)*255,'L')
    m=_mx(mask,R=R,G=G,A=A)
    heat=Image.composite(A,Image.new('L',im.size,0),m)
    w=heat.point(lambda v:int(255*min(1,max(0,(v/255-.30)/.25))))      # 1 in the hot core
    A2=Image.composite(A.point(lambda v:min(247,int(v*1.75))),A,m)
    hot=Image.new('RGB',im.size,(255,232,190)); rgb=Image.composite(Image.blend(im.convert('RGB'),hot,.45),im.convert('RGB'),w)
    o=rgb.convert('RGBA'); o.putalpha(A2)
    f=heat.point(lambda v:min(255,int(v*1.5))).filter(ImageFilter.GaussianBlur(max(2,im.width/170)))
    b=Image.new('RGBA',im.size,(255,96,30,0)); b.putalpha(f.point(lambda v:int(v*.42))); return Image.alpha_composite(b,o)
def noshadow(im):      # the robots' own ground shadows come with both layers: keep only the ones in the shadow layer
    R,G,B,A=im.split()
    def mask(a):
        r,g,b,al=(a['float'](a[c]) for c in 'RGBA'); return a['convert']((al<153)*(r<48)*(g<48)*(b<48)*255,'L')
    A.paste(0,mask=_mx(mask,R=R,G=G,B=B,A=A)); im.putalpha(A); return im
def shot(st,yaw,k=5.0,ss=2,trim=True,box=None):      # two layers: ground shadow, then ship and flames, so that a flame over the shadow keeps its soft edge
    d=f'out/ship2/{st}'; os.makedirs(d,exist_ok=True)
    if st not in done:
        for part,flag in (('low','--nofx=1'),('top','--noprops=1')):
            r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--','--clip=zz_dropship2','--step=0.1','--from=0','--to=1',f'--out={H}/{d}/{part}.bin',flag],capture_output=True,text=True,timeout=170,stdin=subprocess.DEVNULL,env={**os.environ,'VSTAGE':st})
            L=(r.stdout+r.stderr).splitlines(); E=[l+' '+L[i+1].strip()[-60:] for i,l in enumerate(L[:-1]) if 'ERROR' in l]
            if E: print('\n'.join(E[:12])); sys.exit(1)
        done.add(st); print(st,'dump MB',round(os.path.getsize(d+'/top.bin')/1e6,1))
    im=None
    for part in ('low','top'):
        f=f'{d}/{part}.bin'; I=json.load(open(f+'.json')); cw,ch,px,py=I['cw'],I['ch'],I.get('px',.5),I.get('py',.72)
        r=subprocess.run([H+'/fast/target/release/bl.exe',f,d,'3',f'v:{yaw}:{k}:{ss}:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
        if r.returncode: sys.exit(r.stderr)
        s=Image.open(f'{d}/v_000.png').convert('RGBA'); s.load(); s=glow(noshadow(s)) if part=='top' else s; im=(s if part=='top' or st not in ('under','inside') else Image.new('RGBA',s.size)) if im is None else Image.alpha_composite(im,s)
    os.remove(f'{d}/v_000.png'); w,h=im.size; piv=(int(w*px),int(h*py)); b=im.getbbox()
    if trim: im=im.crop(b); piv=(piv[0]-b[0],piv[1]-b[1])
    return im,piv
if __name__=='__main__' and sys.argv[1]=='shot':
    for a in sys.argv[2:]:
        q=a.split(':'); s,_=shot(q[0],q[1],float(q[2]) if len(q)>2 else 4.0); p=Image.new('RGBA',s.size,(110,126,106,255)); p.alpha_composite(s); p.convert('RGB').save(f'out/ship2/{q[0]}_{q[1]}.png'); print(a,s.size)
if __name__=='__main__' and sys.argv[1]=='quad':      # contact sheet of the given shots
    I=[]
    for a in sys.argv[2:]:
        q=a.split(':'); s,_=shot(q[0],q[1],float(q[2]) if len(q)>2 else 4.0); p=Image.new('RGBA',s.size,(110,126,106,255)); p.alpha_composite(s); p.thumbnail((1000,780)); I.append(p.convert('RGB'))
    W=Image.new('RGB',(2000,784*((len(I)+1)//2)))
    for i,m in enumerate(I): W.paste(m,(i%2*1002,i//2*784))
    W.save('out/ship2/q.png')
if __name__=='__main__' and sys.argv[1]=='sheet':
    import random
    W,M,GAP=2400,36,24; reg=lambda s: ImageFont.truetype('arial.ttf',s); bold=lambda s: ImageFont.truetype('arialbd.ttf',s)
    page=Image.new('RGB',(W,12000),(26,27,29)); dr=ImageDraw.Draw(page); y=M-4
    dr.text((M,y),'Blackline dropship',font=bold(60),fill=(242,242,244)); y+=76
    dr.text((M,y),'The Anvil rebuilt by the Machine: bigger, black, no pilot. Carries 24 robots: 12 in the bay, 12 in the six drop pods. Robots are 2.1 m tall.',font=reg(27),fill=(178,180,184)); y+=56
    def ground(w,h,seed,k=1.0):
        g=Image.new('RGB',(w,h),(110,126,106)); d=ImageDraw.Draw(g); r=random.Random(seed)
        for _ in range(int(w*h/9000/k/k)):
            x,yy,a=r.randrange(w),r.randrange(h),r.uniform(5,13)*k; d.ellipse((x-a,yy-a*.5,x+a,yy+a*.5),fill=r.choice([(98,113,95),(121,137,116),(93,107,90)]))
        return g
    def panel(x,y,w,h,st,yaw,k,label,dx=0,dy=0,extra=None,near=0,sk=1.0,seed=[0]):
        seed[0]+=1; g=ground(w,h,seed[0],sk); L=st if isinstance(st,list) else [(st,yaw,k,dx,dy)]
        for s,yw,kk,ox,oy in L:
            im,_=shot(s,yw,kk)
            if near: im=im.resize((im.width*near,im.height*near),Image.NEAREST)
            print(label[:30],s,'fits' if im.width<=w and im.height<=h else 'CLIPPED',im.size,(w,h)); g.paste(im,((w-im.width)//2+ox,(h-im.height)//2+oy),im)
        if extra: extra(g)
        page.paste(g,(x,y)); dr.text((x,y+h+10),label,font=bold(27),fill=(236,236,238))
    FW=W-2*M; HALF=(FW-GAP)//2; X2=M+HALF+GAP
    panel(M,y,FW,1720,'flight',0,5.95,'In flight, from the front'); y+=1720+62
    def tags(g):
        d=ImageDraw.Draw(g)
        for x,t in ((686,'Blackline dropship: 30.0 m long, 17.6 m wide'),(1843,'Human A Anvil: 21.3 m long, 12.2 m wide')):
            f=bold(26); w=d.textlength(t,font=f); d.rectangle((x-w/2-12,18,x+w/2+12,60),fill=(26,27,29)); d.text((x-w/2,24),t,font=f,fill=(240,240,242))
    panel(M,y,FW,1190,[('flight',0,3.9,-478,30),('anvil',0,3.9,679,60)],0,0,'Next to the Anvil, same angle and same scale',extra=tags); y+=1190+62
    panel(M,y,FW,1260,'under',0,6.1,'From below: six drop pods in two rows of three, missile launchers in front of them'); y+=1260+62
    panel(M,y,HALF,920,'launch',0,2.95,'One drop pod released, two robots inside'); panel(X2,y,HALF,920,'salvo',315,2.95,'Salvo: the pods drop one after another'); y+=920+62
    def bar(g):
        im,p=shot('closed',315,6.4); ox=(g.width-im.width)//2+p[0]; q=11.314*6.4; a,b=ox-15.62*q,ox+14.41*q; yy=g.height-44; d=ImageDraw.Draw(g); c=(240,240,242)
        d.line((a,yy,b,yy),fill=c,width=3); [d.line((v,yy-10,v,yy+10),fill=c,width=3) for v in (a,b)]
        f=bold(28); w=d.textlength('30.0 m',font=f); m=(a+b)/2; d.rectangle((m-w/2-10,yy-20,m+w/2+10,yy+20),fill=(26,27,29)); d.text((m-w/2,yy-16),'30.0 m',font=f,fill=c)
    panel(M,y,FW,1210,'closed',315,6.4,'Side view, landed, robots alongside',dy=-34,extra=bar); y+=1210+62
    panel(M,y,HALF,800,'landed',180,3.38,'Landed, rear door down: the robots storm out'); panel(X2,y,HALF,800,'inside',205,4.3,'Looking in through the rear door: 12 robots in standing racks'); y+=800+62
    panel(M,y,HALF,920,'cut',0,3.5,'Roof lifted off: robot bay, power cells, ammunition drums'); panel(X2,y,HALF,920,'door',180,3.25,'Hovering, door level: they jetpack down one at a time'); y+=920+62
    panel(M,y,HALF,1000,'arms',0,3.3,'Missile launchers swung out, roof launcher up'); panel(X2,y,HALF,1000,'flight',180,3.2,'In flight, from behind'); y+=1000+62
    panel(M,y,800,1040,'flight',45,3.3,'Straight from the front'); panel(M+800+GAP,y,FW-800-GAP,1040,'small',0,1.0,'Size in the game, enlarged 3 times',near=3,sk=1.0); y+=1040+70
    for i,(h,t) in enumerate([('What came from the Anvil',['Long spine and heavy forward body.','Four big round corner thrusters with dark grilles.','V tail, rear gun turrets, missile pods, roof launcher.','Same riveted plates, same folding landing legs.']),
        ('What the Machine changed',['A sensor head where the cockpit was. No glass, no crew.','30.0 m long, 17.6 m wide, 9.1 m tall on its legs.','Black armour, red lights, owner colour on the roof.','No ropes. Six drop pods held in claws under the belly.']),
        ('Three ways out',['Hover: rear door level, 12 jetpack down one by one.','Drop pods: six pods fired down, two robots in each.','Landing: the door unfolds to a ramp and all run out.','The pods shown are stand-ins for the real pod design.'])]):
        x=M+i*(FW+GAP)//3; dr.text((x,y),h,font=bold(30),fill=(232,88,74))
        for j,l in enumerate(t):
            if dr.textlength(l,font=reg(26))>(FW-2*GAP)//3: print('LONG',l)
            dr.text((x,y+44+j*34),l,font=reg(26),fill=(222,223,226))
    y+=44+4*34+30; assert y<=12000; page=page.crop((0,0,W,y)); tmp='out/ship2/sheet_tmp.png'; page.save(tmp,optimize=True); chk=Image.open(tmp); chk.load(); assert chk.size==(W,y) and chk.getpixel((60,y-600))!=(0,0,0); os.replace(tmp,'out/designs/dropship2.png'); print(page.size,round(os.path.getsize('out/designs/dropship2.png')/1e6,1),'MB')
