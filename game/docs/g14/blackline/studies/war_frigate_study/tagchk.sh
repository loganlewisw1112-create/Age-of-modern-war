# bash tagchk.sh <story> <parts>   (after film.py <story> chk fps=N)  prepares once, checks in parts, joins; numbers in names become #
cd "/c/Users/logan/Downloads/Age of Modern War/war_frigate_study"; py -3.13 -I tag_check.py $1 prep
for ((p=0;p<$2;p++)); do py -3.13 -I tag_check.py $1 $p $2 > out/k_$1_$p.txt 2>&1 & done; wait
py -3.13 -I - $1 $2 <<'P'
import re,sys,collections
D=collections.defaultdict(lambda:[9999,0,0,0,'']); n=0
for p in range(int(sys.argv[2])):
    for l in open(f'out/k_{sys.argv[1]}_{p}.txt'):
        m=re.match(r'(.*) \| (.*) \| frames (\d+)-(\d+) n (\d+) \| most (\d+) at (.*)',l)
        if l.startswith('CHECKED'): n+=int(l.split()[1]); continue
        if not m: print('?',l.strip()[-160:]); continue
        k=m[1]+' | '+m[2]; v=D[k]; a,b,c,e=map(int,m.groups()[2:6]); v[0]=min(v[0],a); v[1]=max(v[1],b); v[2]+=c
        if e>v[3]: v[3]=e; v[4]=m[7]
for k,v in sorted(D.items()): print(k,*v)
print('CHECKED',n,'moments')
P
