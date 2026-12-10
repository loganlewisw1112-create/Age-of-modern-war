#!/bin/bash
G=/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe
D=/c/CODING/orch71_check/wire71
cd "/c/CODING/PROJECTS - CURRENTLY WORKING ON/RTS Age of Modern Warfare/game" || exit 1
one(){ timeout --kill-after=30 2400 "$G" --headless --path . -s tests/run_tests.gd -- --only=$1 > $D/$1.log 2>&1; r=$(grep -E "RESULT pass" $D/$1.log | tail -1); e=$(grep -cE "SCRIPT ERROR|Parse Error" $D/$1.log); echo "$1 | ${r:-NO RESULT} | script_errors=$e"; }
bash .plan/speedcn71/hash2.sh > $D/hash.out 2>&1; echo "hashes: $(grep -oE 'hash=[0-9a-f]{8}' $D/hash.out | tr '\n' ' ') (ref 8fd794b3 a1e5af17 41b5f765) errs=$(grep -c 'SCRIPT ERROR' $D/hash.out)"
LP=$(ls tests | grep -E '^test_(lp|last)' | sed 's/\.gd$//' | grep -v '\.uid')
W2=$(ls tests | grep -E '^test_(damage71|bastion71|fires71|gas71|army71|swarmnat71)\.gd$' | sed 's/\.gd$//')
( one test_hot_state ) &
( for t in $LP; do one $t; done ) &
( for t in $W2 test_content_g6 test_perfsim71 test_mil; do one $t; done ) &
wait
