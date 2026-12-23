#!/bin/bash
# Rebuild one unit's death set (meshes + render) and refresh its sheets, previews, doc, shotlist, then re-check.
u=$1; cd /tmp/bk
rm -f /tmp/bk/hwork/$u/mesh/death_*.bin
(nice -n 5 python3 blight_handoff.py frames $u && nice -n 5 python3 blight_handoff.py render $u death && python3 blight_handoff.py sheets $u \
 && python3 blight_handoff.py previews $u && python3 blight_handoff.py doc $u && python3 blight_handoff.py shotlist $u) > hwork/${u}_fix.log 2>&1
echo "FIX $u exit $?"
cd handoff/run && python3 verify_unit.py $u | tail -1; python3 mask_check.py $u | grep -E " death |MASKCHECK"
