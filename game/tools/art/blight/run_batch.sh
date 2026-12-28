#!/bin/bash
# Run a short list of units (each skipped if its run log already has a clean END), small enough to finish inside the
# 2-hour background limit. Appends "done <unit> <time>" to hwork/run_all.log like run_all.sh.
cd /tmp/bk
for u in "$@"; do
  L=/tmp/bk/hwork/${u}_run.log
  if [ -f $L ] && grep -q "^END $u" $L && ! grep -q STEP_FAIL $L; then continue; fi
  rm -f $L
  ./run_unit.sh $u
  echo "done $u $(date +%T)" >> /tmp/bk/hwork/run_all.log
done
echo "BATCH_DONE $*" >> /tmp/bk/hwork/run_all.log
