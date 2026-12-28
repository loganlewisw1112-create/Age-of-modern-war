# usage: go.sh outname k yaws. Still renders; see a.sh for GODOT and GAME.
W="$(cd "$(dirname "$0")" && (pwd -W 2>/dev/null || pwd))"
timeout 100 "${GODOT:-Godot_v4.7.2-stable_win64_console.exe}" --headless --path "${GAME:-$W/../../../../..}" -s "$W/render.gd" -- "--out=$W/out/$1" --k=$2 --yaws=$3 "${@:4}" 2>&1 | tail -n +3 | head -30
