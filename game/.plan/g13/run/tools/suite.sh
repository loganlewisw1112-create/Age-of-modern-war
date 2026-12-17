#!/bin/bash
# Full or partial suite, one Godot process per test file. Same pass rule as tests/run.sh (exit code AND script errors).
# usage: suite.sh <game dir> <out dir> [lanes=4] [file list | -]
# out: <out>/logs/<test>.log, <out>/results.tsv (test rc script_errors pass fail ms), <out>/summary.txt
GAME="$(cd "$1" && pwd)"; mkdir -p "$2/logs"; OUT="$(cd "$2" && pwd)"; LANES="${3:-4}"; LIST="${4:--}"
export GAME OUT
export G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
cd "$GAME" || exit 2
if [ "$LIST" = "-" ]; then ls tests/test_*.gd | sed -E 's#tests/(.*)\.gd#\1#' | grep -v '^test_base$' | sort > "$OUT/files.txt"; else cp "$LIST" "$OUT/files.txt"; fi
echo "commit $(git rev-parse HEAD) dirty=$(git status --porcelain -uno | wc -l) start $(date -u +%FT%TZ) lanes=$LANES files=$(wc -l < "$OUT/files.txt")" > "$OUT/header.txt"
: > "$OUT/results.tsv"
one() { t="$1"; L="$OUT/logs/$t.log"; s=$(date +%s%3N)
  "$G" --headless --path . -s tests/run_tests.gd -- --only=$t > "$L" 2>&1; rc=$?
  e=$(grep -cE "SCRIPT ERROR|Parse Error|Compile Error" "$L"); p=$(grep -c '^  PASS' "$L"); f=$(grep -c '^  FAIL' "$L")
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$t" "$rc" "$e" "$p" "$f" "$(( $(date +%s%3N)-s ))" >> "$OUT/results.tsv"; }
export -f one
xargs -P "$LANES" -I{} bash -c 'one {}' < "$OUT/files.txt"
{ cat "$OUT/header.txt"; echo "end $(date -u +%FT%TZ)"
  awk -F'\t' '{n++;p+=$4;f+=$5;if($2!=0||$3!=0){b++;print "BAD " $1 " rc=" $2 " script_errors=" $3 " pass=" $4 " fail=" $5}} END{print "files=" n " pass=" p " fail=" f " bad_files=" b+0}' "$OUT/results.tsv"
  grep -h "^FAILURE" "$OUT"/logs/*.log | cut -c1-260 | sort | uniq -c | head -60
  if awk -F'\t' '$2!=0||$3!=0{x=1} END{exit x}' "$OUT/results.tsv"; then echo "TESTS OK"; else echo "TESTS FAILED"; fi; } > "$OUT/summary.txt"
cat "$OUT/summary.txt"
