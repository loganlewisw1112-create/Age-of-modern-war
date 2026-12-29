# clean.py list|delete : untracked .import/.uid files in wt3/game written by the exports
import subprocess,sys,os,datetime,collections
root=os.getcwd()
top=subprocess.run(["git","rev-parse","--show-toplevel"],capture_output=True,text=True).stdout.strip()
out=subprocess.run(["git","status","--porcelain","-z","-uall"],capture_output=True).stdout.decode("utf8").split("\0")
before=open(sys.argv[2],encoding="utf8").read()
c=[]
for l in out:
    if l.startswith("?? ") and l.endswith((".import",".uid")):
        p=l[3:]
        if p in before: print("in before, kept",p); continue
        c.append(p)
days=collections.Counter(); orphan=0; old=[]
for p in c:
    f=os.path.join(top,p); st=os.stat(f); d=datetime.datetime.fromtimestamp(st.st_mtime); days[d.strftime("%m-%d %H")]+=1
    if d<datetime.datetime(2026,12,28,18): old.append((p,str(d)))
    if not os.path.exists(f.rsplit(".",1)[0]): orphan+=1
print(len(c),"files",dict(days),"without a source file:",orphan,"older than the exports:",old[:20],len(old))
links=[p for p in c if os.path.realpath(os.path.join(top,p)).lower().replace("\\","/")!=(top+"/"+p).lower()]
print("behind a link:",links[:5],len(links))
if sys.argv[1]=="delete":
    n=0
    for p in c:
        if p in [o[0] for o in old] or p in links: continue
        os.remove(os.path.join(top,p)); n+=1
    print("deleted",n)
