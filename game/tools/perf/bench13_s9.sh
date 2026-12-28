#!/bin/bash
# Driver of tools/perf/bench13_s9.gd: the slice 9 scenes on this tree, and the plain 2000-unit fight beside it on the G6 and the G12 tree, in turn (G6 G12 this, G6 G12 this ...),
# then medians and spread, the split per system and the 1.7 bar of NET-06. Nothing is written into any tree.
#   bench13_s9.sh [--runs 5] [--scenes 2k,civil10,maglev2,maglev5,maglev10,grid10,all10] [--ticks 600] [--units 2000] [--b DIR] [--g6 DIR|none] [--g12 DIR|none] [--out DIR] [--busy-ok] [--check]
# Refuses on battery, while another game works (one that is suspended by freeze.ps1 does not count) or while the processor is over 25 percent busy.
# --busy-ok goes on all the same: the report then says on every table that its numbers are not to be quoted. --check: only says whether the machine is quiet.
# A scene whose rules the tree lacks says SKIPPED with their names. Exit code 0: all scenes ran or were skipped; 1: one failed; 3: refused.
HERE="$(cd "$(dirname "$0")" && pwd)"; T="$(cd "$HERE/../.." && pwd)"
B="$T"; G6="$T/../../g6/game"; G12="$T/../../base/game"; RUNS=5; SCENES=2k,civil10,maglev2,maglev5,maglev10,grid10,all10; TICKS=600; UNITS=2000; OUT=""; BUSY=0; CHECK=0
while [ $# -gt 0 ]; do
  case "$1" in
    --runs) RUNS="$2"; shift 2;; --scenes) SCENES="$2"; shift 2;; --ticks) TICKS="$2"; shift 2;; --units) UNITS="$2"; shift 2;; --b) B="$2"; shift 2;; --g6) G6="$2"; shift 2;;
    --g12) G12="$2"; shift 2;; --out) OUT="$2"; shift 2;; --busy-ok) BUSY=1; shift;; --check) CHECK=1; shift;; *) echo "unknown argument $1" >&2; exit 2;;
  esac
done
G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
# "" or why this machine gives no good numbers. BENCH13_FAKE="<battery status> <working games> <cpu percent>" puts values in their place, to try the refusal.
noisy() {
  local r="$BENCH13_FAKE"
  [ -n "$r" ] || r="$(powershell -NoProfile -Command '$b=(Get-CimInstance Win32_Battery | Select-Object -First 1).BatteryStatus; if ($null -eq $b) { $b=2 }
    $g=@(Get-Process -Name "Godot*" -ErrorAction SilentlyContinue | Where-Object { @($_.Threads | Where-Object { -not ($_.ThreadState -eq "Wait" -and $_.WaitReason -eq "Suspended") }).Count -gt 0 }).Count
    $c=[int]((1..3 | ForEach-Object { (Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average; Start-Sleep -Milliseconds 700 }) | Measure-Object -Average).Average
    "$b $g $c"' 2>/dev/null | tr -d '\r')"
  set -- $r
  [ $# = 3 ] || { echo "the state of the machine could not be read"; return; }
  [ "$1" = 1 ] && printf 'on battery; '
  [ "$2" -gt 0 ] && printf '%s other game process(es) at work; ' "$2"
  [ "$3" -gt 25 ] && printf 'processor %s percent busy; ' "$3"
}
WHY="$(noisy)"
if [ -n "$WHY" ]; then
  if [ $BUSY = 0 ]; then echo "REFUSED: ${WHY}timings would mean nothing. Wait, or pass --busy-ok." >&2; exit 3; fi
  echo "WARNING: ${WHY}THESE NUMBERS ARE NOT TO BE QUOTED."
elif [ $CHECK = 1 ]; then echo "quiet"; fi
[ $CHECK = 1 ] && exit 0
[ -n "$OUT" ] || OUT="${TMPDIR:-/tmp}/bench13_s9_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"; S="$(cygpath -m "$HERE/bench13_s9.gd")"; rm -f "$OUT"/{G6,G12,B}_*.log
one() { "$G" --headless --path "$(cygpath -m "$2")" -s "$S" -- --scenes="$3" --ticks="$TICKS" --units="$UNITS" --label="$1" > "$OUT/$1.log" 2>&1; echo "$1 rc $? $(date +%H:%M:%S)"; }
for i in $(seq 1 "$RUNS"); do
  [ "$G6" = none ] || one "G6_$i" "$G6" 2k
  [ "$G12" = none ] || one "G12_$i" "$G12" 2k
  one "B_$i" "$B" "$SCENES"
  if [ $BUSY = 0 ]; then W="$(noisy)"; [ -n "$W" ] && { WHY="${WHY}run $i: $W"; echo "WARNING: after run $i: $W"; }; fi
done
cat > "$OUT/agg.mjs" <<'JS'
import fs from 'fs';
const [out, runs, noisy, g6, g12] = [process.argv[2], +process.argv[3], process.argv[4], process.argv[5] !== 'none', process.argv[6] !== 'none'];
const med = a => { const s = [...a].sort((x, y) => x - y), n = s.length; return n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2; };
const spread = a => (Math.max(...a) - Math.min(...a)) / med(a) * 100;
let bad = 0; const lines = [];
const rows = {};
for (const side of ['G6', 'G12', 'B']) {
  rows[side] = {};
  if (side === 'G6' && !g6 || side === 'G12' && !g12) continue;
  for (let i = 1; i <= runs; i++) {
    const txt = fs.readFileSync(`${out}/${side}_${i}.log`, 'utf8'), got = txt.split('\n').filter(l => l.startsWith('BENCH13S9_JSON ')).map(l => JSON.parse(l.slice(15)));
    if (!txt.includes('BENCH13S9_DONE') || /SCRIPT ERROR|Parse Error/.test(txt)) { bad++; lines.push(`FAILED: ${side} run ${i} broke off or has script errors, see ${side}_${i}.log`); }
    for (const r of got) (rows[side][r.scene] ??= []).push(r);
  }
}
if (noisy) lines.push(`NOT TO BE QUOTED: ${noisy}`);
lines.push('| tree | scene | mean ms (spread) | p95 | worst | hash |', '|---|---|---|---|---|---|');
const mean = {};
for (const side in rows) for (const sc in rows[side]) {
  const a = rows[side][sc], sk = a.find(r => r.skipped), f = a.find(r => r.failed);
  if (sk) { lines.push(`| ${side} | ${sc} | SKIPPED: no rule ${sk.skipped.join(', ')} | | | |`); continue; }
  if (f) { bad++; lines.push(`| ${side} | ${sc} | FAILED: ${f.failed} | | | |`); continue; }
  const h = [...new Set(a.map(r => r.hash16))]; if (h.length > 1) bad++;
  const m = a.map(r => r.mean); mean[`${side} ${sc}`] = med(m);
  lines.push(`| ${side} | ${sc} | ${med(m).toFixed(2)} (${spread(m).toFixed(1)}%) | ${med(a.map(r => r.p95)).toFixed(2)} | ${med(a.map(r => r.max)).toFixed(2)} | ${h.join(' ')}${h.length > 1 ? ' THE RUNS DIFFER' : ''} |`);
}
for (const base of ['G6', 'G12']) if (mean[`${base} 2k`]) for (const k in mean) if (k.startsWith('B ')) {
  const x = mean[k] / mean[`${base} 2k`];
  lines.push(`${k.slice(2)} on this tree against 2k on ${base}: ${x.toFixed(3)} x${base === 'G6' && k === 'B all10' ? ` (bar of NET-06: 1.7, ${noisy ? 'no verdict on a busy machine' : x <= 1.7 ? 'under it' : 'OVER IT'})` : ''}`);
}
for (const sc in rows.B) { const a = rows.B[sc].filter(r => r.split); if (!a.length) continue;
  const t = {}; for (const k in a[0].split) t[k] = [med(a.map(r => r.split[k] ?? 0)), med(a.map(r => r.split_worst[k] ?? 0))];
  const sum = med(a.map(r => r.split_mean)), m = mean[`B ${sc}`];
  lines.push('', `${sc}, split, median mean / worst ms; sum ${sum.toFixed(2)} against ${m.toFixed(2)} for the game's own step${Math.abs(sum / m - 1) > 0.15 ? ': MORE THAN 15% APART, the machine was not quiet' : ''}; scene ${JSON.stringify(a[0].built)} seen ${JSON.stringify(a[0].seen)}`);
  if (a[0].only_on.length) lines.push(`  on, but nothing in the scene uses them: ${a[0].only_on.join(', ')}`);
  Object.keys(t).sort((x, y) => t[y][0] - t[x][0]).filter((k, i) => i < 14 || k.includes('13')).forEach(k => lines.push(`  ${k.padEnd(34)} ${t[k][0].toFixed(3).padStart(9)} ${t[k][1].toFixed(2).padStart(9)}`)); }
lines.push('', bad ? `BENCH13S9 FAILED (${bad})` : 'BENCH13S9 OK');
fs.writeFileSync(`${out}/report.txt`, lines.join('\n') + '\n'); console.log(lines.join('\n')); process.exit(bad ? 1 : 0);
JS
node "$(cygpath -m "$OUT")/agg.mjs" "$(cygpath -m "$OUT")" "$RUNS" "$WHY" "$G6" "$G12"
