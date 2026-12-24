# python -I queue.py [clip ...] : shows what still has to be rendered, in order. Clips named are moved to the END of the queue, in the order given.
import json,os,sys,datetime,subprocess
B=os.path.abspath('.plan/board/board.jsonl')
for c in sys.argv[1:]:
    subprocess.run(['node','C:/CODING/SKILLS/tools/agent-board-v2/post.mjs','orch','orch','fact','ship.clip.done',json.dumps({'clip':c,'note':'same clip, only its place in the queue changed'})],env={**os.environ,'AGENT_BOARD':B},capture_output=True,check=True)
w={}
for l in open(B,encoding='utf-8'):
    if '"ship.clip.done"' in l:
        d=json.loads(l); w[d['data']['clip'].replace('.gd','')]=datetime.datetime.fromisoformat(d['ts'].replace('Z','+00:00')).timestamp()
f=lambda c: f'final/sprites/{c}.json'
print('QUEUE',' > '.join(c for c,t in sorted(w.items(),key=lambda x:x[1]) if not(os.path.exists(f(c)) and os.path.getmtime(f(c))>t)))
