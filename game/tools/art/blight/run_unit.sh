#!/bin/bash
# Full handoff run for one unit: frames -> render -> sheets -> previews -> doc -> shotlist -> verify -> mask check.
u=$1
cd /tmp/bk
L=/tmp/bk/hwork/${u}_run.log
mkdir -p /tmp/bk/hwork
echo "START $u $(date +%T)" >> $L
for step in frames render sheets previews doc shotlist; do
  python3 blight_handoff.py $step $u >> $L 2>&1 || { echo "STEP_FAIL $step $u" >> $L; exit 1; }
  echo "STEP_OK $step $(date +%T)" >> $L
done
c=$(ls /mnt/user-data/outputs/blight_${u}_concept_v*.png 2>/dev/null | sort -V | tail -1)
[ -z "$c" ] && c=/mnt/user-data/outputs/blight_${u}_concept.png
cp "$c" /tmp/bk/handoff/game/docs/blight/$u/${u}_concept.png && echo "concept $c" >> $L
cd /tmp/bk/handoff/run
python3 verify_unit.py $u >> $L 2>&1
python3 mask_check.py $u >> $L 2>&1
echo "END $u $(date +%T)" >> $L
