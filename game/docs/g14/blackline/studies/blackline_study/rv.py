# python -I rv.py <out.png> <n> <clip>... : contact strips from the finished videos (no new rendering)
import sys,subprocess,json,os
from PIL import Image,ImageDraw
from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.dirname(os.path.abspath(__file__))); n=int(sys.argv[2])
def strip(c):
    I=json.load(open(f'final/sprites/{c}.json')); L=I['length_s']; f=f'final/video/{c}_closeup.mp4'; fr=[]
    for i in range(n):
        t=min(L-.06,L*i/(n-1 if not I['loop'] else n)); r=subprocess.run(['ffmpeg','-v','error','-ss',f'{t:.3f}','-i',f,'-frames:v','1','-f','image2pipe','-c:v','png','-'],capture_output=True); fr.append(Image.open(__import__('io').BytesIO(r.stdout)).convert('RGB'))
    big=fr[0].height>fr[0].width; w=1900//n; out=[]
    for im in fr:
        if big: out.append(im.resize((w,int(im.height*w/im.width)),Image.LANCZOS)); continue
        h=im.width//2; q=Image.new('RGB',(h-h//5,im.height*2)); q.paste(im.crop((h//10,0,h-h//10,im.height)),(0,0)); q.paste(im.crop((h+h//10,0,2*h-h//10,im.height)),(0,im.height)); out.append(q.resize((w,int(q.height*w/q.width)),Image.LANCZOS))
    R=Image.new('RGB',(1900,out[0].height+4)); [R.paste(q,(i*w,0)) for i,q in enumerate(out)]; ImageDraw.Draw(R).text((4,2),c,fill=(255,255,0)); return R
with ThreadPoolExecutor(3) as e: S=list(e.map(strip,sys.argv[3:]))
M=Image.new('RGB',(1900,sum(s.height for s in S))); y=0
for s in S: M.paste(s,(0,y)); y+=s.height
M.save(sys.argv[1]); print('OK',M.size)
