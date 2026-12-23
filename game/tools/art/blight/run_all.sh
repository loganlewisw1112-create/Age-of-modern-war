#!/bin/bash
# Resumable runner: runs every unit in ORDER whose run log has no clean END yet. Safe to relaunch after a timeout.
cd /tmp/bk
ORDER="broodcap howler dragger gnasher mawroot strangler gnawroot stinghound retcher rupture flenser stinger mourner pitlurker sunderer weaver cleaver quiller gorer lobber flakmaw delver crusher sower brooder lasher alpha thresher vaulter hatchripper hush swarmer snatcher broodwing drifter dangler behemoth maelstrom shroudwalker"
for u in $ORDER; do
  L=/tmp/bk/hwork/${u}_run.log
  if [ -f $L ] && grep -q "^END $u" $L && ! grep -q STEP_FAIL $L; then continue; fi
  pgrep -f "run_unit.sh $u" > /dev/null && { echo "busy $u"; exit 0; }
  rm -f $L
  ./run_unit.sh $u
  echo "done $u $(date +%T)"
done
echo ALL_DONE
