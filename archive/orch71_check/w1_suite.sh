#!/bin/bash
cd /c/CODING/g71_clean/game || exit 1
G=/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe
O=/c/CODING/orch71_check
echo "start $(date -u +%H:%M)" > $O/w1_status.txt
timeout 900 "$G" --headless --path . --import > $O/w1_import.log 2>&1
echo "import rc=$? $(date -u +%H:%M)" >> $O/w1_status.txt
bash tests/run.sh > $O/w1_full_suite.log 2>&1
echo "suite rc=$? $(date -u +%H:%M)" >> $O/w1_status.txt
echo W1_DONE >> $O/w1_status.txt
