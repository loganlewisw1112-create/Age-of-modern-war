# python -I worker.py : renders clips as they become ready and refreshes the page; run once, in the background. Log: out/worker.log
# Sources: out/queue.txt lines "name unixtime" and board facts clip.ready {"clip": name}. A clip is due when its request is newer than its sprites. "STOP" in out/queue.txt ends it.
import subprocess,sys,time,os,json,glob,datetime
os.chdir(os.path.dirname(os.path.abspath(__file__))); B='.plan/board/board.jsonl'; run={}; tried={}; last=0; FIRST=('hack_guard','battle_18')
log=lambda s: open('out/worker.log','a').write(time.strftime('%H:%M:%S ')+s+'\n')
while 1:
    want={}; stop=False
    for l in (open('out/queue.txt').read().splitlines() if os.path.exists('out/queue.txt') else []):
        p=l.split()
        if p==['STOP']: stop=True
        elif len(p)==2: want[p[0]]=max(want.get(p[0],0),float(p[1]))
    for l in open(B,encoding='utf-8'):
        if '"clip.ready"' in l:
            try: d=json.loads(l); c=os.path.basename(str(d['data']['clip'])).replace('.gd',''); want[c]=max(want.get(c,0),datetime.datetime.fromisoformat(d['ts'].replace('Z','+00:00')).timestamp())
            except Exception: pass
    for c in list(run):
        if run[c].poll() is not None: log(('OK ' if run[c].returncode==0 else 'FAILED ')+c); del run[c]
    due=[]
    for c,t in want.items():
        f=f'final/sprites/{c}.json'
        if c not in run and tried.get(c,0)<t and os.path.exists(f'clips/{c}.gd') and not (os.path.exists(f) and os.path.getmtime(f)>t+20): due.append((0 if c in FIRST else 2 if c.startswith('squad') or c=='rack_wake' else 1,t,c))
    for _,t,c in sorted(due):
        if len(run)<2: tried[c]=time.time(); log('start '+c); run[c]=subprocess.Popen([sys.executable,'-I','build.py',c],stdout=subprocess.DEVNULL,stderr=open(f'out/err_{c}.txt','w'))
    m=max(map(os.path.getmtime,glob.glob('final/sprites/*.json')))
    if m!=last: last=m; subprocess.run([sys.executable,'-I','gallery.py'],capture_output=True)
    if stop and not run and not due: break
    time.sleep(3)
