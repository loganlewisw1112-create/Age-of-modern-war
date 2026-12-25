#!/bin/bash
# quiet.sh <command...> : takes every lane of slot.sh and slot_art.sh (longest-running first), waits until no other Godot works, then runs the command alone.
D="$(cd "$(dirname "$0")/.." && pwd)/tmp/slots"; mkdir -p "$D"; H=()
rel(){ for l in "${H[@]}"; do rm -f "$l/pid" "$l/what"; rmdir "$l" 2>/dev/null; done; }
trap rel EXIT; t0=$SECONDS
order=$(for l in head1 head2 head3 window1 art1 art2; do echo "$(cut -c1-8 "$D/$l/what" 2>/dev/null | grep . || echo 99:99:99) $l"; done | sort | awk '{print $NF}')
for l in $order; do L="$D/$l"
  until mkdir "$L" 2>/dev/null; do p=$(cat "$L/pid" 2>/dev/null); if [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null; then rm -f "$L/pid" "$L/what"; rmdir "$L" 2>/dev/null; fi; sleep 0.5; done
  echo $$ > "$L/pid"; echo "$(date -u +%T) QUIET RUN" > "$L/what"; H+=("$L"); echo "$(date -u +%T) got $l"
done
n=0; while tasklist //FI "IMAGENAME eq Godot_v4.7.2-stable_win64.exe" 2>/dev/null | grep -qi godot && [ $n -lt 60 ]; do sleep 5; n=$((n+1)); done
echo "$(date -u +%T) quiet after $((SECONDS-t0)) s, foreign Godot left: $(tasklist 2>/dev/null | grep -ci godot)"
"$@"
