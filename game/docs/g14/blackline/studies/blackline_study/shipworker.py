# python -I shipworker.py : renders each dropship clip with big.py as soon as the board says ship.clip.done, one at a time, and prints one line per result. Also reports new pictures in out/designs. "STOP" in out/shipqueue.txt ends it
import subprocess,sys,time,os,json,datetime,glob
os.chdir(os.path.dirname(os.path.abspath(__file__))); B='.plan/board/board.jsonl'; tried={}; seen={f:os.path.getmtime(f) for f in glob.glob('out/designs/*.png')}
say=lambda s: print(time.strftime('%H:%M:%S ')+s,flush=True)
say('ship renderer ready')
while 1:
    want={}
    for l in open(B,encoding='utf-8'):
        if '"ship.clip.done"' in l:
            try: d=json.loads(l); c=os.path.basename(str(d['data']['clip'])).replace('.gd',''); want[c]=datetime.datetime.fromisoformat(d['ts'].replace('Z','+00:00')).timestamp()
            except Exception: pass
    for c,t in sorted(want.items(),key=lambda x:x[1]):
        f=f'final/sprites/{c}.json'
        if tried.get(c,0)<t and not (os.path.exists(f) and os.path.getmtime(f)>t) and os.path.exists(f'clips/{c}.gd'):
            tried[c]=time.time(); say('RENDERING '+c); r=subprocess.run([sys.executable,'-I','big.py',c],capture_output=True,text=True)
            say(('RENDERED ' if r.returncode==0 else 'FAILED ')+c+' '+(r.stdout[-120:] if r.returncode==0 else r.stderr[-300:]).replace('\n',' ')); break
    else:
        if os.path.exists('out/eight_ok'):      # quiet time: the 8-direction videos
            for c in want:
                if os.path.exists(f'final/sprites/{c}.json') and not (os.path.exists(f'final/video/{c}_8.mp4') and os.path.getmtime(f'final/video/{c}_8.mp4')>want[c]) and tried.get(c+'_8',0)<want[c]:
                    tried[c+'_8']=time.time(); r=subprocess.run([sys.executable,'-I','big.py',c,'eight'],capture_output=True,text=True); say(('EIGHT ' if r.returncode==0 else 'FAILED 8 ')+c+' '+r.stderr[-200:]); break
    for f in glob.glob('out/designs/*.png'):
        m=os.path.getmtime(f)
        if seen.get(f)!=m and time.time()-m>20: seen[f]=m; say('PICTURE '+f)
    if len(sys.argv)<2 and os.path.exists('out/shipqueue.txt') and 'STOP' in open('out/shipqueue.txt').read(): break
    time.sleep(5)
