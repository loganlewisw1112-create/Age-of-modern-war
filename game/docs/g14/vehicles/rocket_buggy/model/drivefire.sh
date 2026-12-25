# renders firing on the move (JOBS at a time): 8 facings at hi-def game size and the close-up, then builds the clips
cd "$(dirname "$0")"
{ for i in $(seq 0 12 143); do echo "drivefire 0 7 1 drivefire_big $i $((i+12))"; done
  for r in 0 1 2 3 4 5 6 7; do for i in 0 36 72 108; do echo "drivefire $r 2 3 drivefire_$r $i $((i+36))"; done; done
} | xargs -P ${JOBS:-4} -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 | grep -iE "error" || true'
for d in big 0 1 2 3 4 5 6 7; do for t in c b f; do [ $(ls out/drivefire_$d/${t}_* | wc -l) = 144 ] || echo "MISSING $t frames in drivefire_$d"; done; done
python -I clip.py drivefire buggy_drive_fire_closeup.gif 1 20 out/drivefire_big &
python -I clip.py drivefire buggy_drive_fire_8_facings.gif 2 20 out/drivefire_{0..7} &
wait
