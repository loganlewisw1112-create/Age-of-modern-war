# quick.py : the ship clips in two passes. First every clip with every second frame, in the order of out/order.txt, then the frames between. Log: out/shipworker.log
import subprocess,sys,time,os,json,datetime
B='.plan/board/board.jsonl'; tried={}
def say(*a): open('out/shipworker.log','a',encoding='utf-8').write(time.strftime('%H:%M:%S ')+' '.join(map(str,a))+'\n')
mt=lambda f: os.path.getmtime(f) if os.path.exists(f) else 0
old=int(sys.argv[1]) if len(sys.argv)>1 else 0
if old:
    while 1:      # let the old renderer finish the clip it is on, then take over
        l=open('out/shipworker.log',encoding='utf-8').read().splitlines()[-1]
        if 'RENDERING' not in l: subprocess.run(['taskkill','/PID',str(old),'/F'],capture_output=True); break
        time.sleep(.5)
say('two-pass renderer ready')
def run(c,p):
    tried[c,p]=time.time(); say('RENDERING',c,'pass',p+1); r=subprocess.run([sys.executable,'-I','big2.py',c,str(p)],capture_output=True,text=True)
    say(('RENDERED ' if r.returncode==0 else 'FAILED ')+(r.stdout[-120:] if r.returncode==0 else c+' '+r.stderr[-300:]).replace('\n',' '))
while 1:
    w={}
    for l in open(B,encoding='utf-8'):
        if '"ship.clip.done"' in l:
            try: d=json.loads(l); w[d['data']['clip'].replace('.gd','')]=datetime.datetime.fromisoformat(d['ts'].replace('Z','+00:00')).timestamp()
            except Exception: pass
    O=open('out/order.txt').read().split() if os.path.exists('out/order.txt') else []; key=lambda c:(O.index(c) if c in O else 99,w[c]); cs=sorted(w,key=key)
    a=[c for c in cs if mt(f'final/sprites/{c}.json')<w[c] and tried.get((c,0),0)<w[c]]
    if a: run(a[0],0); continue
    b=[c for c in cs if mt(f'out/half/{c}.ok')>mt(f'out/half/{c}.fin') and tried.get((c,1),0)<mt(f'out/half/{c}.ok')]
    if b: run(b[0],1); continue
    time.sleep(4)
