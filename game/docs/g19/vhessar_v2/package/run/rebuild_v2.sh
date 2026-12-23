#!/bin/bash
# ORCH M6 pass: re-render units with the current kit, palette guard, previews, verify.
cd /home/claude/loganlewisw1112-create/age-of-modern-war/game
G=/home/claude/godot/Godot_v4.7.2-stable_linux.x86_64
W=/home/claude/vh18/v2
mkdir -p $W/evidence/m6
UNITS=${UNITS:-$(python3 -c "import json;print(' '.join(k for k in json.load(open('$W/shotlists_v2.json')) if not k.startswith('_')))")}
for u in $UNITS; do
  t0=$(date +%s)
  timeout 3000 $G --headless --path . -s tools/art/g18_vh2_sheet.gd -- --unit=$u > $W/evidence/m6/$u-build.log 2>&1
  python3 tools/art/g18_vh2_palette_guard.py $u > $W/evidence/m6/$u-guard.log 2>&1
  python3 tools/art/g18_vh2_preview.py $u > $W/evidence/m6/$u-preview.log 2>&1
  python3 $W/verify_v2.py $u > $W/evidence/m6/$u-verify.log 2>&1
  echo "$u $(tail -1 $W/evidence/m6/$u-build.log | cut -c1-60) | $(tail -1 $W/evidence/m6/$u-guard.log) | $(tail -1 $W/evidence/m6/$u-verify.log) | $(( $(date +%s)-t0 ))s"
done
