# usage: a.sh clip row k ss outdir [more args]. Needs Godot 4.7.2: set GODOT if it is not on the path under this name.
W="$(cd "$(dirname "$0")" && (pwd -W 2>/dev/null || pwd))"
"${GODOT:-Godot_v4.7.2-stable_win64_console.exe}" --headless --path "${GAME:-$W/../../../../..}" -s "$W/anim.gd" -- --clip=$1 --row=$2 --k=$3 --ss=$4 "--out=$W/out/$5" "${@:6}" 2>&1 | tail -n +3 | head -20
