#!/bin/bash
G=/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe
D=/c/CODING/orch71_check/resume71
cd "/c/CODING/PROJECTS - CURRENTLY WORKING ON/RTS Age of Modern Warfare/game" || exit 1
one(){ timeout --kill-after=30 3600 "$G" --headless --path . -s tests/run_tests.gd -- --only=$1 > $D/$1.log 2>&1; r=$(grep -E "RESULT pass" $D/$1.log | tail -1); e=$(grep -cE "SCRIPT ERROR|Parse Error" $D/$1.log); echo "$1 | ${r:-NO RESULT} | script_errors=$e | lp_home_errors=$(grep -c lp_home $D/$1.log)"; }
bash .plan/speedcn71/hash2.sh > $D/hash.out 2>&1; echo "hashes: $(grep -oE 'hash=[0-9a-f]{8}' $D/hash.out | tr '\n' ' ') (ref 8fd794b3 a1e5af17 41b5f765) errs=$(grep -c 'SCRIPT ERROR' $D/hash.out)"
( one test_hot_state ) &
( one test_lpmode7; one test_lpreserve7 ) &
( one test_ui_panels; one test_ui6b; one test_lpmap7; one test_lpperf7; one test_perfsim71 ) &
wait
echo HEALTH_DONE
