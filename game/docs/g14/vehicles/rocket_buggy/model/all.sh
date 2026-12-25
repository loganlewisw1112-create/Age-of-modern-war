# renders every clip, 8 jobs at a time: hi-def (2x) all facings, then the close-ups of facing 0
cd "$(dirname "$0")"
{ for r in 0 1 2 3 4 5 6 7; do
    for c in "0 18" "18 36"; do echo "drive $r 2 3 drive_$r $c"; done
    for c in "0 23" "23 46" "46 69" "69 92"; do echo "fire $r 2 3 fire_$r $c"; done; done
  for i in $(seq 0 4 35); do echo "drive 0 9 1 drive_big $i $((i+4))"; done
  for i in $(seq 0 8 91); do echo "fire 0 9 1 fire_big $i $((i+8))"; done
} | xargs -P 8 -L 1 bash -c 'bash a.sh $0 $1 $2 $3 $4 --from=$5 --to=$6 | grep -iE "error" || true'
for c in drive fire; do n=$([ $c = drive ] && echo 36 || echo 92)
  for d in out/${c}_*; do [ $(ls $d/c_* | wc -l) = $n ] || echo "MISSING frames in $d"; done; done
ms=40
python -I clip.py drive buggy_drive_8_facings.gif 3 20 out/drive_0 out/drive_1 out/drive_2 out/drive_3 out/drive_4 out/drive_5 out/drive_6 out/drive_7 &
python -I clip.py fire buggy_fire_8_facings.gif 2 40 out/fire_0 out/fire_1 out/fire_2 out/fire_3 out/fire_4 out/fire_5 out/fire_6 out/fire_7 &
python -I clip.py drive buggy_drive_closeup.gif 1 20 out/drive_big &
python -I clip.py fire buggy_fire_closeup.gif 1 40 out/fire_big &
python -I clip.py fire buggy_fire_closeup_slow.gif 1 120 out/fire_big &
wait
