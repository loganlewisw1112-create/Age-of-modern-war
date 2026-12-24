import os,subprocess,json,sys
from PIL import Image,ImageDraw,ImageFont
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H); G=H+'/../G13_Dev/wt/game'; F=lambda s,b=1: ImageFont.truetype('segoeuib.ttf' if b else 'segoeui.ttf',s)
def shot(st,name,yaw,k=9):
    d=f'out/ship/{st}'; os.makedirs(d,exist_ok=True); f=d+'/d.bin'
    if not os.path.exists(f+'.json') or st not in seen:
        r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/dump.gd','--','--clip=zz_dropship','--step=0.1','--from=0','--to=1',f'--out={H}/{f}'],capture_output=True,text=True,timeout=110,stdin=subprocess.DEVNULL,env={**os.environ,'VSTAGE':st})
        if 'OK' not in r.stdout: sys.exit((r.stdout+r.stderr)[-900:])
        seen.add(st)
    I=json.load(open(f+'.json')); cw,ch,px,py=I['cw'],I['ch'],I.get('px',.5),I.get('py',.72)
    if st in('rope','cruise'): cw,ch,py=190,190,.75
    r=subprocess.run([H+'/fast/target/release/bl.exe',f,d,'3',f'{name}:{yaw}:{k}:2:{cw}:{ch}:{px}:{py}:1'],capture_output=True,text=True)
    if r.returncode: sys.exit(r.stderr)
    s=Image.open(f'{d}/{name}_000.png').convert('RGBA'); s=s.crop(s.getbbox()); return s
seen=set(); V=[('closed','front',0,'Closed, front three-quarter'),('open','rear',180,'Doors and ramp open, from behind'),('rope','rope',0,'Hovering, ropes out'),('cruise','side',315,'In flight, from the side')]
W,HH=1100,800; S=Image.new('RGB',(W*2+30,(HH+56)*2+70),(24,26,28)); q=ImageDraw.Draw(S); q.text((14,12),'BLACKLINE - stealth dropship, early look',font=F(34),fill=(238,236,230))
for i,(st,n,y,t) in enumerate(V):
    s=shot(st,n,y); x,yy=10+i%2*(W+10),66+i//2*(HH+60); m=min((W-40)/s.width,(HH-40)/s.height,1); s=s.resize((int(s.width*m),int(s.height*m)),Image.LANCZOS); p=Image.new('RGBA',(W,HH),(110,126,106,255)); p.alpha_composite(s,((W-s.width)//2,(HH-s.height)//2)); S.paste(p.convert('RGB'),(x,yy)); q.text((x+4,yy+HH+6),t,font=F(26),fill=(238,236,230))
S.save('out/designs/dropship_early.png'); print('OK',S.size)
