Godot_v4.7.2-stable_win64_console.exe --headless --quit-after 2 --path "$(pwd -W)/../G13_Dev/wt/game" -s "$(pwd -W)/nightdbg.gd" -- --clip=$1 2>&1 | grep -v "^Godot\|^$\|INFO\|Initialize"
