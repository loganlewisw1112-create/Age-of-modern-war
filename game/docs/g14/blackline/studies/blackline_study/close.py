# python -I close.py <clip>... : close camera video that follows focus(t): final/video/<clip>_close.mp4 (3x the normal zoom, side view over front view beside each other)
import sys,os,json,math,subprocess
H=os.path.dirname(os.path.abspath(__file__)); os.chdir(H)
src=open('build.py',encoding='utf-8').read(); exec(src[:src.index('for C in sys.argv[1:]:')].replace("os.path.abspath(__file__)","'"+H.replace('\\','/')+"/x'"))
K=27; ZK=9.8; W,HH=620,440
for C in sys.argv[1:]:
    d=f'out/close/{C}'; os.makedirs(d,exist_ok=True); I=dump(C,d+'/d.bin','--step=0.04')
    r=subprocess.run(['Godot_v4.7.2-stable_win64_console.exe','--headless','--quit-after','2','--path',G,'-s',H+'/focus.gd','--',C,H+'/'+d+'/f.json'],capture_output=True,text=True,timeout=120,stdin=subprocess.DEVNULL)
    if 'OK focus' not in r.stdout: raise SystemExit(r.stdout+r.stderr)
    F=json.load(open(d+'/f.json')); cw,ch,px,py=(I.get(k,v) for k,v in(('cw',66),('ch',40),('px',.5),('py',.72))); tail=f'{cw}:{ch}:{px}:{py}'
    bl(d+'/d.bin',d,[f'side:315:{K}:1:{tail}:1',f'front:0:{K}:1:{tail}:1']); gr=Ground(I); out=[]
    for i in range(I['frames']):
        x,y,z=F[min(i,len(F)-1)]; q=Image.new('RGB',(W*2+4,HH),(24,26,28))
        for j,(v,yaw) in enumerate((('side',315),('front',0))):
            s=Image.open(f'{d}/{v}_{i:03d}.png'); c,n=math.cos(math.radians(yaw)),math.sin(math.radians(yaw)); a,b=x*c-y*n,x*n+y*c; pv=(int(s.width*px),int(s.height*py))
            u=pv[0]+(a-b)*8*K; w=pv[1]+(a+b)*4*K-z*ZK*K; L,T=round(u-W/2),round(w-HH*.56)
            im=gr.draw(W,HH,(pv[0]-L,pv[1]-T),K,yaw,I['ground'][i]); im.alpha_composite(s.crop((L,T,L+W,T+HH))); q.paste(im.convert('RGB'),(j*(W+4),0))
        out.append(q)
    video(f'final/video/{C}_close.mp4',out+[out[-1]]*12,25); print('OK close',C,len(out))
    import shutil; shutil.rmtree(d)
