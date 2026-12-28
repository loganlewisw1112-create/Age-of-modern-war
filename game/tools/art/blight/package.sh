#!/bin/bash
# Refresh the kit copy inside the handoff, regenerate the README table, and zip the package:
# one full zip plus one zip per family (each carries run/, README.md and the kit so it stands alone).
set -e
cd /tmp/bk
K=/tmp/bk/handoff/game/tools/art/blight
rm -rf $K && mkdir -p $K
for f in blight_*.py; do
  case $f in
    *backup*|blight_t_*|blight_s_*|blight_r_*|blight_structs.py|blight_struct_sheet.py|blight_rot.py|blight_rot_sheet.py|blight_turned.py|blight_overviews.py) ;;
    *) cp $f $K/ ;;
  esac
done
cp blight_render.gd fog.gdshader peek_anim.py review.py family_board.py run_unit.sh run_all.sh run_batch.sh shroud_chunk.sh death_fix.sh \
   make_readme.py package.sh $K/ 2>/dev/null || true
python3 make_readme.py
cd /tmp/bk/handoff
rm -f /tmp/bk/Blight_Units_Handoff*.zip
zip -qr /tmp/bk/Blight_Units_Handoff.zip .
declare -A FAM
FAM[1_Fungal_Horrors]="gnasher shelfback blister melter broodcap howler dragger mawroot strangler gnawroot"
FAM[2_War-bugs]="stinghound retcher rupture flenser stinger mourner pitlurker sunderer weaver cleaver quiller gorer lobber flakmaw delver crusher sower brooder"
FAM[3_Lashers]="lasher alpha thresher vaulter hatchripper hush"
FAM[4_Flyers]="swarmer snatcher broodwing drifter dangler"
FAM[5_Titans]="shroudwalker behemoth maelstrom"
for k in "${!FAM[@]}"; do
  args="README.md run game/tools"
  for u in ${FAM[$k]}; do args="$args game/docs/blight/$u game/docs/blight/$u.md"; done
  zip -qr /tmp/bk/Blight_Units_Handoff_$k.zip $args
done
ls -la /tmp/bk/Blight_Units_Handoff*.zip
