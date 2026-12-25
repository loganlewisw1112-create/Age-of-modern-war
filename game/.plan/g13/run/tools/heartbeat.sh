#!/bin/bash
# usage: bash tools/heartbeat.sh <agent> <calls_used> <tokens_used_est> "<what is running>" <watch-file-that-appears-when-done> [max_minutes]
# Posts a status every 4 minutes until the watch file exists or max_minutes pass, so the guard does not mark a waiting agent STALE.
D="$(cd "$(dirname "$0")/.." && pwd)"; A=$1; C=$2; T=$3; W=$4; F=$5; MAX=${6:-120}
for i in $(seq 1 $((MAX/4))); do
  [ -e "$F" ] && exit 0
  bash "$D/tools/b.sh" post "$A" orch status progress "{\"calls_used\":$C,\"tokens_used_est\":$T,\"next_action\":\"waiting (heartbeat): $W\"}" >/dev/null 2>&1
  sleep 240
done
