#!/bin/bash
# ORCH: run the given test files at HEAD fda25f9 (C:/CODING/g71_head), $1 lanes, rest = test names. Logs /c/CODING/orch71_check/head71/
G=/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe
cd /c/CODING/g71_head/game || exit 1
L=$1; shift; D=/c/CODING/orch71_check/head71; mkdir -p $D
printf "%s\n" "$@" > $D/list_$$.txt
lane() { i=0; while read t; do if [ $((i % L)) -eq $1 ]; then timeout --kill-after=30 2400 "$G" --headless --path . -s tests/run_tests.gd -- --only=$t > $D/$t.log 2>&1; echo "$t | $(grep -E '^RESULT' $D/$t.log | tail -1) | errs=$(grep -cE 'SCRIPT ERROR|Parse Error' $D/$t.log)" >> $D/RESULTS.txt; fi; i=$((i+1)); done < $D/list_$$.txt; }
for k in $(seq 0 $((L-1))); do lane $k & done; wait
echo "HEAD71_DONE $(date -u +%H:%M) $*" >> $D/RESULTS.txt
