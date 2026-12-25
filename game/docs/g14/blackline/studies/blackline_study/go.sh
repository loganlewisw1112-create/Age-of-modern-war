# usage: go.sh outname [render args]   (runs the game's renderer read-only, writes to out/)
W="$(cd "$(dirname "$0")" && pwd -W)"; G="$W/../G13_Dev/wt/game"
timeout ${TMO:-110} Godot_v4.7.2-stable_win64_console.exe --headless --quit-after 2 --path "$G" -s "$W/render.gd" -- "--out=$W/out/$1" "${@:2}" 2>&1 | grep -E "OK|SCRIPT ERROR|Parse|gd:[0-9]" | head -12
