# finish.py : last run of the ship clips, each one start to end (both passes), in the order of out/finish.txt; then clips named in out/finish_squad.txt with build.py; then the 8-direction videos.
# Runs on its own, outside the app. Log: out/shipworker.log   Stop: create out/finish_stop (it stops after the clip it is on)
import subprocess,sys,time,os
os.chdir(os.path.dirname(os.path.abspath(__file__))); open('out/finish.pid','w').write(str(os.getpid())); NW=0x08000000
def say(*a): open('out/shipworker.log','a',encoding='utf-8').write(time.strftime('%H:%M:%S ')+' '.join(map(str,a))+'\n')
def go(*a): return subprocess.run([sys.executable,'-I',*a],capture_output=True,text=True,creationflags=NW,stdin=subprocess.DEVNULL)
rd=lambda f: open(f).read().split() if os.path.exists(f) else []
def bad(c,r): say('FAILED',c,r.stderr[-300:].replace('\n',' ')); tried.add(c)
tried=set(); say('final run started')
while not os.path.exists('out/finish_stop'):
    b=[c for c in rd('out/finish_squad.txt') if not os.path.exists(f'final/sprites/{c}.json') and c not in tried]
    if b: say('RENDERING NEW',b[0]); r=go('build.py',b[0]); bad(b[0],r) if r.returncode else (say('RENDERED SQUAD',b[0]),go('gallery.py')); continue
    a=[c for c in rd('out/finish.txt') if not os.path.exists(f'out/half/{c}.final') and c not in tried]
    if a:
        c=a[0]
        for p in '01':
            say('RENDERING',c,'pass',int(p)+1,'of 2'); r=go('big2.py',c,p)
            if r.returncode: bad(c,r); break
        else: open(f'out/half/{c}.final','w').write(''); say('RENDERED FINAL',r.stdout[-110:].replace('\n',' ')); go('gallery.py')
        continue
    e=[c for c in rd('out/finish_eight.txt') if not os.path.exists(f'final/video/{c}_8.mp4') and c+'8' not in tried]
    if e: say('RENDERING',e[0],'8 directions'); r=go('big.py',e[0],'eight'); (bad(e[0]+'8',r) if r.returncode else say('EIGHT',e[0])); go('gallery.py'); tried.add(e[0]+'8'); continue
    break
say('ALL DONE')
