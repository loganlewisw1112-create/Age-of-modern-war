#!/usr/bin/env bash
# G12 speed baseline, all steps in order, one Godot at a time. Idle machine and charger only.
set -u
R="/c/Users/logan/Downloads/Age of Modern War/G13_Dev"; G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
O="$R/wt/game/.plan/g13/run/evidence/s1/speed_g12"; mkdir -p "$O"
bat(){ powershell.exe -NoProfile -Command '$b=Get-CimInstance Win32_Battery; $c=(Get-CimInstance Win32_Processor).LoadPercentage; "bat=$($b.BatteryStatus) pct=$($b.EstimatedChargeRemaining) cpu=$c"' | tr -d '\r'; }
log(){ echo "$(date -u +%FT%TZ) $* | $(bat)" | tee -a "$O/steps.log"; }
if tasklist | grep -qi godot; then echo "Godot running, refuse"; exit 3; fi
log "start base=$(git -C "$R/base" rev-parse --short HEAD) g6=$(git -C "$R/g6" rev-parse --short HEAD)"
for i in 1 2 3; do (cd "$R/base/game"; bash tests/run.sh --only=test_perf_g6 > "$O/perf_g6_alone_$i.log" 2>&1); log "perf_g6 run $i rc=$? $(grep -hE 'elevation overhead' "$O/perf_g6_alone_$i.log" | head -1)"; done
for i in 1 2 3 4 5; do for t in g6 base; do
 (cd "$R/$t/game"; "$G" --headless --path . -s tools/scale_bench.gd -- --sizes=2000 --scenario=fight --ticks=600 --native=on > "$O/2k_${t}_$i.log" 2>&1)
 log "2k $t $i $(grep -oE '"(avg|p95|max)": [0-9.]+' "$O/2k_${t}_$i.log" | tr '\n' ' ')"; done; done
(cd "$R/wt/game"; bash tools/perf/bench13.sh --a ../../base/game --aa --runs 5 --out .plan/g13/run/evidence/s1/perf-aa > "$O/bench13_aa.log" 2>&1); log "bench13 A/A rc=$?"
mkdir -p "$R/base/game/.plan/g13tmp"; cp "$R/wt/game/tools/perf/fps13.gd" "$R/base/game/.plan/g13tmp/"
(cd "$R/base/game"; "$G" --headless --path . -s res://.plan/g13tmp/fps13.gd -- --cases=2k,lp_peak --secs=30 --label=G12 > "$O/fps_g12.log" 2>&1); log "fps rc=$? $(grep -iE 'p10|avg' "$O/fps_g12.log" | head -3 | tr '\n' ' ')"
log end
