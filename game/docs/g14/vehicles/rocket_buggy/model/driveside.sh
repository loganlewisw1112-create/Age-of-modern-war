# renders firing to the side on the move (JOBS at a time): 8 facings at hi-def game size and the close-up, then builds the clips
cd "$(dirname "$0")"
{ for i in $(seq 0 18 215); do echo "driveside 0 7 1 driveside_big $i $((i+18))"; done
  for r in 0 1 2 3 4 5 6 7; do for i in 0 54 108 162; do echo "driveside $r 2 3 driveside_$r $i $((i+54))"; done; done
} | xargs -P ${JOBS:-4} -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 | grep -iE "error" || true'
for d in big 0 1 2 3 4 5 6 7; do for t in c b f; do [ $(ls out/driveside_$d/${t}_* | wc -l) = 216 ] || echo "MISSING $t frames in driveside_$d"; done; done
python -I clip.py driveside buggy_drive_fire_side_closeup.gif 1 20 out/driveside_big &
python -I clip.py driveside buggy_drive_fire_side_8_facings.gif 2 20 out/driveside_{0..7} &
wait
