# renders the idle, EMP and repair clips (JOBS at a time) and builds their GIFs
cd "$(dirname "$0")"
{ for i in $(seq 0 20 199); do echo "repair 0 6 1 repair_big $i $((i+20)) 1"; done
  for i in $(seq 0 20 119); do echo "idle 0 7 1 idle_big $i $((i+20)) 1"; done
  for i in $(seq 0 22 109); do echo "emp 0 7 1 emp_big $i $((i+22)) 1"; done
  for r in 0 1 2 3 4 5 6 7; do
    for i in 0 40 80; do echo "idle $r 2 3 idle_$r $i $((i+40)) 1"; done
    for i in 0 37 74; do echo "emp $r 2 3 emp_$r $i $((i+37)) 1"; done
    for i in 0 50 100 150; do echo "repair $r 2 3 repair_$r $i $((i+50)) 2"; done; done
} | xargs -P ${JOBS:-4} -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 --step=$7 | grep -iE "error" || true'
chk(){ for d in "${@:2}"; do for t in c b f; do [ $(ls out/$d/${t}_* | wc -l) = $1 ] || echo "MISSING $t frames in $d"; done; done; }
chk 200 repair_big; chk 120 idle_big idle_{0..7}; chk 110 emp_big emp_{0..7}; chk 100 repair_{0..7}
echo "idle buggy_idle_closeup.gif 1 40 out/idle_big
idle buggy_idle_8_facings.gif 2 40 $(echo out/idle_{0..7})
emp buggy_emp_closeup.gif 1 40 out/emp_big
emp buggy_emp_8_facings.gif 2 40 $(echo out/emp_{0..7})
repair buggy_repair_closeup.gif 1 40 out/repair_big
repair buggy_repair_8_facings.gif 2 80 $(echo out/repair_{0..7})" | xargs -P 4 -L 1 python -I clip.py
