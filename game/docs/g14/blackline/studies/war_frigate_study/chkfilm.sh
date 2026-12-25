# bash chkfilm.sh <story> : film_check.py in four parts, joined
cd "/c/Users/logan/Downloads/Age of Modern War/war_frigate_study"
for p in 0 1 2 3; do py -3.13 -I film_check.py $1 $p 4 > out/k_$1_$p.txt 2>&1 & done; wait
py -3.13 -I - $1 <<'P'
import collections,re,sys
d=collections.defaultdict(lambda:[999,0,0,0])
for p in range(4):
    for l in open(f'out/k_{sys.argv[1]}_{p}.txt'):
        m=re.match(r'(.*) \| (.*) \| frames (\d+)-(\d+) \((\d+)\) \| most cells (\d+)',l)
        if not m: print(l.strip()[-200:]); continue
        k=tuple(re.sub(r'\d+','#',x) if x[:4] in('door',) else x for x in m.groups()[:2]); v=d[k]; a,b,c,e=map(int,m.groups()[2:]); v[0]=min(v[0],a);v[1]=max(v[1],b);v[2]+=c;v[3]=max(v[3],e)
for k,v in sorted(d.items()): print(*k,'t',v[0]/4,'-',v[1]/4,'n',v[2],'max',v[3])
P
