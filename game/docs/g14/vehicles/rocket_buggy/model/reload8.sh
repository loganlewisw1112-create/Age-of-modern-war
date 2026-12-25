# renders the reload in all 8 facings (JOBS at a time) and builds its clip
cd "$(dirname "$0")"
for r in 0 1 2 3 4 5 6 7; do for i in 0 40 80 120; do echo "reload $r 2 3 reload_$r $i $((i+40)) 2"; done; done |
  xargs -P ${JOBS:-4} -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 --step=$7 | grep -iE "error" || true'
for r in 0 1 2 3 4 5 6 7; do [ $(ls out/reload_$r/b_* | wc -l) = 80 ] || echo "MISSING frames in reload_$r"; done
python -I clip.py reload buggy_reload_8_facings.gif 2 80 out/reload_{0..7}
