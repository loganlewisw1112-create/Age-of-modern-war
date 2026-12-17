#!/bin/bash
# meter + guard for the G13 run; prints only lines ORCH must act on
cd "$(dirname "$0")/.."; B="$(cygpath -m "$PWD")/board.jsonl"
powershell -NoProfile -ExecutionPolicy Bypass -File tools/stop_old_watch.ps1 -Board "$B" > /dev/null 2>&1
node tools/meter.mjs --board "$B" --map "$(cygpath -m "$PWD")/meter-map.json" --dir "C:/Users/logan/.claude/projects/C--Users-logan-Downloads-Age-of-Modern-War/6f1c0d2a-c868-4874-b4a3-4cf94a5c774d/subagents" > tmp/meter.log 2>&1 &
M=$!; trap 'kill $M 2>/dev/null' EXIT
node C:/CODING/SKILLS/tools/agent-board-v2/guard.mjs --board "$B" 2>&1 | grep --line-buffered -vE '^\s*$'
