#!/bin/bash
# ORCH wave-1 gate: full suite on the frozen copy, one test file per Godot process, $1 lanes (default 6).
# Same method as G7's .plan/suite_g7.sh. Logs /c/CODING/orch71_check/suite71/<test>.log; summary SUMMARY.txt
G=/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe
cd /c/CODING/g71_clean/game || exit 1
L=${1:-6}; D=/c/CODING/orch71_check/suite71; rm -rf $D; mkdir -p $D
echo "start $(date -u +%H:%M)" > $D/STATUS
ls tests/test_*.gd | sed 's#tests/##; s#\.gd##' | grep -v '^test_base$' > $D/list.txt
lane() { i=0; while read t; do if [ $((i % L)) -eq $1 ]; then timeout --kill-after=30 2400 "$G" --headless --path . -s tests/run_tests.gd -- --only=$t > $D/$t.log 2>&1; echo "$t rc=$? $(date -u +%H:%M)" >> $D/done.txt; fi; i=$((i+1)); done < $D/list.txt; }
for k in $(seq 0 $((L-1))); do lane $k & done; wait
{ for t in $(cat $D/list.txt); do r=$(grep -E "^RESULT|RESULT pass" $D/$t.log | tail -1); e=$(grep -cE "SCRIPT ERROR|Parse Error" $D/$t.log); echo "$t | ${r:-NO RESULT} | script_errors=$e"; done; } > $D/SUMMARY.txt
echo "files=$(wc -l < $D/list.txt) fail_files=$(grep -vc 'fail=0' $D/SUMMARY.txt) err_files=$(grep -vc 'script_errors=0' $D/SUMMARY.txt)" >> $D/STATUS
echo "end $(date -u +%H:%M)" >> $D/STATUS
echo SUITE71_DONE >> $D/STATUS
