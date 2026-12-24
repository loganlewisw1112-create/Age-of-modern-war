# boxchk.sh <clip> [parts=8]: runs a trailer clip's own dbg() in several processes at once and keeps the worst value of each check
C=$1; N=${2:-8}; cd "$(dirname "$0")"
for k in $(seq 0 $((N-1))); do PART=$k,$N bash nightdbg.sh $C > out/chk_$C.$k 2>&1 & done; wait
cat out/chk_$C.* | sort | uniq | python -I -c "
import sys,re
b={}
for l in sys.stdin:
    m=re.match(r'CHK (pass|FAIL) (.+?) (-?[\d.]+) at (.*)',l)
    if not m: print(l.strip()[:300]); continue
    v=float(m[3])
    if m[2] not in b or v>b[m[2]][0]: b[m[2]]=(v,l.strip())
for k in b: print(b[k][1])
print('DONE')"
rm -f out/chk_$C.*
