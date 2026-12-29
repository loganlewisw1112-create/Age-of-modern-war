#!/bin/bash
# play.sh <name> <flags...>: one practice match from the pack, started from a folder that holds only the engine and the pack's library
. "C:/Users/logan/Downloads/Age of Modern War/G13_Dev/wt/game/.plan/g13/run/tmp/end-fix3/env.sh"
AE="$(cygpath -m "$PWD/$E")"; AT="$(cygpath -m "$PWD/$T")"; P="$S/play"; mkdir -p "$P/bin" "$T/appdata_play"
[ -e "$P/game.exe" ] || cp "$W" "$P/game.exe"; [ -e "$P/bin/rts_core.dll" ] || { cp bin/rts_core.dll "$P/bin/"; cp bin/rts_core.dll "$P/"; }
export APPDATA="$(cygpath -w "$PWD/$T/appdata_play")"; name=$1; shift
cd "$P" && timeout 900 ./game.exe --main-pack "$S/pack/g13.pck" --resolution 1600x900 -s "$AT/drive.gd" -- "$@" --shots="$AE/$name" > "$AE/$name.log" 2>&1
echo "$name rc=$? errors=$(grep -cE 'ERROR|SCRIPT ERROR' "$AE/$name.log") $(grep -E 'DRIVE (DONE|FAIL)' "$AE/$name.log")"
