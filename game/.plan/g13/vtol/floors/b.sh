#!/bin/bash
# G13 air-wing floors board wrapper: sets AGENT_BOARD, then posts or reads.
export AGENT_BOARD="$(cygpath -m "$(cd "$(dirname "$0")" && pwd)")/board.jsonl"
cmd="$1"; shift
case "$cmd" in
  post) node C:/CODING/SKILLS/tools/agent-board-v2/post.mjs "$@" ;;
  read) node C:/CODING/SKILLS/tools/agent-board-v2/read.mjs "$@" ;;
  *) echo "usage: b.sh post|read ..." >&2; exit 2 ;;
esac
