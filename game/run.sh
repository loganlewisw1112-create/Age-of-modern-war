#!/bin/bash
# Launch the game. A fresh checkout has no .godot/ and so no class list (SimWorld, Content, ... are unknown): the two
# small files kept in tools/first_run are copied in once. The art is read raw, no editor import is needed.  Extra args go after `--`.
#   bash run.sh            -> main menu
#   bash run.sh --autostart
cd "$(dirname "$0")"
G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64.exe}"
if [ ! -f .godot/global_script_class_cache.cfg ]; then
  mkdir -p .godot && cp tools/first_run/*.cfg .godot/
fi
exec "$G" --path . -- "$@"
