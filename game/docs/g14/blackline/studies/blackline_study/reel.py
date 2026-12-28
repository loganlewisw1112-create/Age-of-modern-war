# python -I reel.py : final/Blackline_reel_singles.mp4 and final/Blackline_reel_squad.mp4
import re,json,subprocess,os
from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.dirname(os.path.abspath(__file__))); os.makedirs('out/reel',exist_ok=True)
G=re.findall(r"\('[^']+','([^']+)'\)",open('gallery.py').read()); cs=' '.join(G).split()
def one(a):
    c,W,H=a; t=json.load(open(f'final/sprites/{c}.json'))['title'].replace(':',' -').replace("'",''); o=f'out/reel/{c}.mp4'
    r=subprocess.run(['ffmpeg','-v','error','-y','-i',f'final/video/{c}_closeup.mp4','-vf',f"scale={W}:{H-50}:force_original_aspect_ratio=decrease:flags=lanczos,pad={W}:{H}:(ow-iw)/2:50+(oh-50-ih)/2:0x141517,drawtext=fontfile='C\\:/Windows/Fonts/segoeuib.ttf':text='{t}':x=16:y=12:fontsize=24:fontcolor=white,setsar=1",'-r','25','-c:v','libx264','-threads','2','-preset','veryfast','-crf','20','-pix_fmt','yuv420p',o],capture_output=True,text=True)
    if r.returncode: print(c,r.stderr[-300:])
    return o
for nm,sel,W,H in (('singles',[c for c in cs if not c.startswith('squad')],1280,500),('squad',[c for c in cs if c.startswith('squad')],1080,1330)):
    with ThreadPoolExecutor(3) as e: L=list(e.map(one,[(c,W,H) for c in sel]))
    open('out/reel/l.txt','w').write(''.join(f"file '{os.path.basename(p)}'\n" for p in L))
    subprocess.run(['ffmpeg','-v','error','-y','-f','concat','-i','out/reel/l.txt','-c','copy','-movflags','+faststart',f'final/Blackline_reel_{nm}.mp4'],check=True)
    print(nm,len(L),round(os.path.getsize(f'final/Blackline_reel_{nm}.mp4')/1e6,1),'MB')
