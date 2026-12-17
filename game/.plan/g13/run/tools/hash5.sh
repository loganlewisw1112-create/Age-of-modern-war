#!/bin/bash
# G13-off five-seed hash check. Usage: hash5.sh <game dir> <out log>
# Runs .plan/g13/run/tools/hash_g12.gd (the G12 ai12 probe) against <game dir>, one Godot process at a time:
#   seeds 1,2,3  --cfgs=base --ticks=14000  (human_a v human_b)  -> 6ee9c0407535 9e73727e09b4 6520b431c8fe
#   seeds 4,5    --cfgs=base --ticks=14000 --fa=human_b --fb=machine -> 9dfd6f4aef29 08f5ed47fe37
# (docs/g12/close12/scen12b.md, aiair12.md). Map is the probe default river_crossing_s. Exit 0 only when all five match.
# The probe is run from this tree's copy by absolute path, so the same probe is used for any <game dir>.
GAME="${1:?usage: hash5.sh <game dir> <out log>}"
OUT="${2:?usage: hash5.sh <game dir> <out log>}"
HERE="$(cd "$(dirname "$0")" && pwd)"
PROBE="$(cygpath -m "$HERE/hash_g12.gd")"
G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
GAMEW="$(cygpath -m "$(cd "$GAME" && pwd)")"
TICKS="${TICKS:-14000}"
EXP=(6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37)
mkdir -p "$(dirname "$OUT")"; : > "$OUT"
got=()
run() { # <label> <seed> <extra args...>
  local label="$1" seed="$2"; shift 2
  echo "== $label seed=$seed ticks=$TICKS $(date +%H:%M:%S)" >> "$OUT"
  "$G" --headless --path "$GAMEW" -s "$PROBE" -- --seeds="$seed" --ticks="$TICKS" --cfgs=base "$@" > "$OUT.cur" 2>&1; cat "$OUT.cur" >> "$OUT"
  local h; h="$(grep -a '^RUN ' "$OUT.cur" | tail -1 | sed -n 's/.*hash=\([0-9a-f]*\).*/\1/p')"
  got+=("${h:-MISSING}")
}
for s in 1 2 3; do run ab "$s"; done
for s in 4 5; do run bm "$s" --fa=human_b --fb=machine; done
rm -f "$OUT.cur"
rc=0
echo "== SUMMARY" | tee -a "$OUT"
for i in 0 1 2 3 4; do
  if [ "${got[$i]}" = "${EXP[$i]}" ]; then st=MATCH; else st=DIFFERENT; rc=1; fi
  echo "seed $((i+1)) expected ${EXP[$i]} got ${got[$i]} $st" | tee -a "$OUT"
done
[ $rc = 0 ] && echo "HASH5 PASS (5/5)" | tee -a "$OUT" || echo "HASH5 FAIL" | tee -a "$OUT"
exit $rc
