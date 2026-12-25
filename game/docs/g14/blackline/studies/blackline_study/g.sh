# g.sh <dump.gd args>: runs the pose tool with the game's kit, read-only
W="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -W)"; G="$W/../G13_Dev/wt/game"
timeout ${TMO:-110} Godot_v4.7.2-stable_win64_console.exe --headless --quit-after 2 --path "$G" -s "$W/dump.gd" -- "$@" </dev/null 2>&1 | grep -E "OK|ERROR|Parse|gd:[0-9]" | head -20
