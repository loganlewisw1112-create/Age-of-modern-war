#!/bin/bash
# slot_art.sh art <command...> : queue for Godot runs of all helpers. art = 2 at a time, each start waits for 1500 MB free memory.
# Waits for a free slot, runs the command, frees the slot, returns the command's exit code. A slot whose owner is gone is freed.
K="$1"; shift; case "$K" in art) N=2;; *) echo "slot_art.sh art <command>"; exit 2;; esac
D="$(cd "$(dirname "$0")/.." && pwd)/tmp/slots"; mkdir -p "$D"; t0=$SECONDS; S=
free(){ powershell -NoProfile -c "[int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)" | tr -d "\r"; }
while [ "$(free)" -lt 1500 ]; do sleep 15; done
while [ -z "$S" ]; do
  for i in $(seq $N); do
    L="$D/$K$i"
    if mkdir "$L" 2>/dev/null; then echo $$ > "$L/pid"; echo "$(date -u +%T) $*" | cut -c1-200 > "$L/what"; S="$L"; break; fi
    p=$(cat "$L/pid" 2>/dev/null)
    if [ -n "$p" ] && ! kill -0 "$p" 2>/dev/null; then rm -f "$L/pid" "$L/what"; rmdir "$L" 2>/dev/null; fi
  done
  [ -z "$S" ] && sleep 3
done
trap 'rm -f "$S/pid" "$S/what"; rmdir "$S" 2>/dev/null' EXIT
echo "slot $K got after $((SECONDS-t0)) s" >&2
"$@"
