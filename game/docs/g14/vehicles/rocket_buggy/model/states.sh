# renders the state clips (damaged, destroyed, wreck, reload, turning, impacts), 8 jobs at a time
cd "$(dirname "$0")"
{ for i in $(seq 0 8 159); do echo "reload 0 7 1 reload_big $i $((i+8)) 2"; done
  for i in $(seq 0 5 79); do echo "death 0 6 1 death_big $i $((i+5)) 1"; done
  for i in $(seq 0 4 35); do echo "drivehit 0 9 1 drivehit_big $i $((i+4)) 1"; done
  echo "wreck 0 7 1 wreck_big 0 36 1"
  for i in $(seq 0 10 59); do echo "impact 0 7 1 impact_big $i $((i+10)) 1"; done
  for i in $(seq 0 20 99); do echo "salvo 0 3 1 salvo $i $((i+20)) 1"; done
  for i in $(seq 0 24 287); do echo "turn 0 2 3 turn $i $((i+24)) 2"; done
  for r in 0 1 2 3 4 5 6 7; do
    echo "wreck $r 2 3 wreck_$r 0 36 1"
    for c in "0 18" "18 36"; do echo "drivehit $r 2 3 drivehit_$r $c 1"; done
    for c in "0 20" "20 40" "40 60" "60 80"; do echo "death $r 2 3 death_$r $c 1"; done; done
} | xargs -P ${JOBS:-8} -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 --step=$7 | grep -iE "error" || true'
chk(){ for d in "${@:2}"; do [ $(ls out/$d/b_* | wc -l) = $1 ] || echo "MISSING frames in $d"; done; }
chk 80 reload_big death_big death_{0..7}; chk 36 drivehit_big wreck_big wreck_{0..7} drivehit_{0..7}; chk 60 impact_big; chk 100 salvo; chk 144 turn
echo "drivehit buggy_damaged_closeup.gif 1 20 out/drivehit_big
drivehit buggy_damaged_8_facings.gif 3 20 $(echo out/drivehit_{0..7})
death buggy_destroyed_closeup.gif 1 40 out/death_big
death buggy_destroyed_8_facings.gif 2 40 $(echo out/death_{0..7})
wreck buggy_wreck_closeup.gif 1 40 out/wreck_big
wreck buggy_wreck_8_facings.gif 2 40 $(echo out/wreck_{0..7})
reload buggy_reload_closeup.gif 1 80 out/reload_big
turn buggy_turning.gif 2 40 out/turn
impact rocket_impact_closeup.gif 1 40 out/impact_big
salvo rocket_salvo_impact.gif 2 40 out/salvo" | xargs -P 6 -L 1 python -I clip.py
