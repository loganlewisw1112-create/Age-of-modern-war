#!/bin/bash
# Shroudwalker in chunks that each fit the 2-hour background limit: build its meshes, then render only the named sets.
# The last chunk ("finish") runs the full run_unit.sh, which skips sets already rendered.
cd /tmp/bk
L=/tmp/bk/hwork/shroudwalker_chunks.log
if [ "$1" = "finish" ]; then
  rm -f /tmp/bk/hwork/shroudwalker_run.log
  ./run_unit.sh shroudwalker
  echo "done shroudwalker $(date +%T)" >> /tmp/bk/hwork/run_all.log
  echo "CHUNK_DONE finish $(date +%T)" >> $L
  exit 0
fi
echo "CHUNK_START $* $(date +%T)" >> $L
python3 blight_handoff.py frames shroudwalker >> $L 2>&1 || { echo "CHUNK_FAIL frames" >> $L; exit 1; }
python3 blight_handoff.py render shroudwalker "$@" >> $L 2>&1 || { echo "CHUNK_FAIL render $*" >> $L; exit 1; }
echo "CHUNK_DONE $* $(date +%T)" >> $L
