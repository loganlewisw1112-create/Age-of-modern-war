#!/bin/bash
# PERF-01 A/B driver for tools/perf/bench13.gd. Runs the SAME script (tools/perf/bench13.gd by absolute path, nothing copied into either tree), on tree A and
# tree B alternately (A B A B ...), N repeats, then reports median and spread per scene and per system and a PASS/FAIL.
#   bench13.sh --a <dir> --b <dir> [--runs 5] [--scenes 2k,10k,lp_peak,bunkers2,bunkers10] [--ticks N]
#              [--bonly freight2,freight10,raids10] [--s2]
#              [--band PCT] [--same-hash] [--no-persys] [--native on|off] [--sub] [--b-args "--g13-key=NAME"] [--out DIR] [--busy-ok] [--aa]
#   --aa        B := A: an A-versus-A run; it must PASS and its spread is the noise you quote.
#   --band PCT  allowed slowdown of B over A (median mean ms). Default: the noise band = max(2, spread of A's own runs) %,
#               spread = (max-min)/median of A's per-run mean ms, per scene.
#   --same-hash a hash difference between trees (or between repeats of one tree) fails the scene. Repeats of one tree always
#               must agree; that is checked regardless and printed as HASH-REPEAT-DIFF.
#   --bonly L   scenes that exist only on tree B (G13 slice 2: freight2, freight10, raids10): run on B only, reported with their
#               Network13 per-part split (n13.*), no verdict (INFO). A runs them never.
#   --s2        the slice 2 speed run (WP-P / U3-09): A = ../../base/game (frozen G12) unless --a is given, B = this tree. Two passes,
#               each a full A B A B ... run: (1) G13 OFF vs G12: 2k,10k,lp_peak,bunkers2,bunkers10; (2) G13 ON (--g13-key=network13) vs G12:
#               2k,bunkers2,bunkers10 (--scenes-on) plus the B-only scenes freight2,freight10,raids10 (--bonly). Reports in <out>/s2_off and <out>/s2_on.
#               A scene whose replica step diverges (PERSYS_DIVERGED) fails the run.
# Refuses to run while any other Godot process is alive unless --busy-ok. Tiny settings for a smoke test:
#   bench13.sh --a . --b ../../base/game --runs 2 --scenes 2k,bunkers2 --ticks 20 --busy-ok
HERE="$(cd "$(dirname "$0")" && pwd)"
A=""; B=""; RUNS=5; SCENES="2k,10k,lp_peak,bunkers2,bunkers10"; TICKS=""; BAND=""; SAMEHASH=0; NATIVE=on; SUB=0; BARGS=""
OUT=""; BUSY=0; AA=0; NOPS=0; BONLY=""; S2=0; SCENES_ON="2k,bunkers2,bunkers10"
while [ $# -gt 0 ]; do
  case "$1" in
    --a) A="$2"; shift 2;; --b) B="$2"; shift 2;; --runs) RUNS="$2"; shift 2;; --scenes) SCENES="$2"; shift 2;;
    --ticks) TICKS="$2"; shift 2;; --band) BAND="$2"; shift 2;; --same-hash) SAMEHASH=1; shift;; --native) NATIVE="$2"; shift 2;;
    --sub) SUB=1; shift;; --no-persys) NOPS=1; shift;; --b-args) BARGS="$2"; shift 2;; --out) OUT="$2"; shift 2;; --busy-ok) BUSY=1; shift;; --aa) AA=1; shift;; --bonly) BONLY="$2"; shift 2;; --s2) S2=1; shift;; --scenes-on) SCENES_ON="$2"; shift 2;;
    *) echo "unknown arg $1" >&2; exit 2;;
  esac
done
if [ $S2 = 1 ]; then
  [ -n "$A" ] || A="$HERE/../../../../base/game"
  [ -n "$B" ] || B="$HERE/../.."
  [ -n "$OUT" ] || OUT="$HERE/../../.plan/g13/run/tmp/bench13_s2_$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
  COMMON=(--a "$A" --b "$B" --runs "$RUNS" --native "$NATIVE"); [ -n "$TICKS" ] && COMMON+=(--ticks "$TICKS"); [ $BUSY = 1 ] && COMMON+=(--busy-ok)
  [ -n "$BAND" ] && COMMON+=(--band "$BAND")
  echo "bench13 --s2: pass 1 of 2, G13 OFF vs G12"
  bash "$0" "${COMMON[@]}" --scenes "$SCENES" --out "$OUT/s2_off"; R1=$?
  echo "bench13 --s2: pass 2 of 2, G13 ON vs G12 (+ B-only freight2, freight10, raids10)"
  bash "$0" "${COMMON[@]}" --scenes "$SCENES_ON" --bonly "${BONLY:-freight2,freight10,raids10}" --b-args "--g13-key=network13" --out "$OUT/s2_on"; R2=$?
  echo "bench13 --s2 done: off=$R1 on=$R2 (0 = PASS) reports: $OUT/s2_off/report.txt $OUT/s2_on/report.txt"
  [ $R1 = 0 ] && [ $R2 = 0 ] && exit 0
  exit 1
fi
[ -n "$A" ] || { echo "need --a <game dir>" >&2; exit 2; }
[ $AA = 1 ] && B="$A"
[ -n "$B" ] || { echo "need --b <game dir> (or --aa)" >&2; exit 2; }
G="${GODOT:-/c/Users/logan/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe}"
if [ $BUSY = 0 ]; then
  n="$(tasklist 2>/dev/null | grep -aci '^godot')"
  if [ "${n:-0}" -gt 0 ]; then echo "REFUSED: $n Godot process(es) alive. Timings on a busy machine are meaningless. Stop them or pass --busy-ok." >&2; exit 3; fi
fi
AW="$(cygpath -m "$(cd "$A" && pwd)")"; BW="$(cygpath -m "$(cd "$B" && pwd)")"
[ -n "$OUT" ] || OUT="$HERE/../../.plan/g13/run/tmp/bench13_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUT"; OUT="$(cd "$OUT" && pwd)"
BENCH="$(cygpath -m "$HERE/bench13.gd")"   # the one script, run from its own place on both trees: nothing is written into either tree
EXTRA=""; [ -n "$TICKS" ] && EXTRA="$EXTRA --ticks=$TICKS"; [ $SUB = 1 ] && EXTRA="$EXTRA --sub=1"; [ $NOPS = 1 ] && EXTRA="$EXTRA --persys=0"
run1() { # <tree win path> <label> <extra> <outfile> <scenes>
  "$G" --headless --path "$1" -s "$BENCH" -- --scenes="$5" --native="$NATIVE" --label="$2" $EXTRA $3 > "$4" 2>&1
}
SCENES_B="$SCENES"; [ -n "$BONLY" ] && SCENES_B="$SCENES,$BONLY"
echo "bench13: A=$AW B=$BW runs=$RUNS scenes=$SCENES ticks=${TICKS:-default} out=$OUT"
for i in $(seq 1 "$RUNS"); do
  echo "run $i/$RUNS A $(date +%H:%M:%S)"; run1 "$AW" "A$i" "" "$OUT/A_$i.log" "$SCENES"
  echo "run $i/$RUNS B $(date +%H:%M:%S)"; run1 "$BW" "B$i" "$BARGS" "$OUT/B_$i.log" "$SCENES_B"
done
cat > "$OUT/agg.mjs" <<'JS'
import fs from 'fs';
const [out, runs, bandArg, sameHash] = [process.argv[2], +process.argv[3], process.argv[4], process.argv[5] === '1'];
const bonly = (process.argv[6] || '').split(',').filter(Boolean);
const rd = (side, i) => fs.readFileSync(`${out}/${side}_${i}.log`, 'latin1').split('\n').filter(l => l.startsWith('BENCH13_JSON ')).map(l => JSON.parse(l.slice(13)));
const med = a => { const s = [...a].sort((x, y) => x - y), n = s.length; return n ? (n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2) : NaN; };
const spread = a => { const m = med(a); return m ? (Math.max(...a) - Math.min(...a)) / m * 100 : NaN; };
const data = { A: [], B: [] };
for (const side of ['A', 'B']) for (let i = 1; i <= runs; i++) data[side].push(rd(side, i));
const scenes = [...new Set(data.A.flat().concat(data.B.flat()).map(r => r.scene))];
let allPass = true; const lines = []; const summary = [];
const f = (x, d = 2) => Number.isFinite(x) ? x.toFixed(d) : '-';
for (const sc of scenes) {
  const pick = side => data[side].map(r => r.find(x => x.scene === sc)).filter(Boolean);
  const a = pick('A'), b = pick('B');
  if (bonly.includes(sc)) {   // B-only G13 scene: no A, no verdict; the Network13 split is the result
    if (!b.length) { lines.push(`${sc}: NO DATA on B (G13 scene did not run)`); allPass = false; continue; }
    const mb1 = med(b.map(r => r.mean)), repeat = [...new Set(b.map(r => r.hash16))].length > 1;
    const okp = b.every(r => r.persys_ok !== false);
    if (repeat || !okp) allPass = false;
    const sumN = r => Object.entries(r.persys || {}).filter(([k]) => k.startsWith('n13.')).reduce((x, [, v]) => x + v, 0);
    lines.push(`| ${sc} | ${b[0].ticks} | (B only) | ${f(mb1)} (${f(spread(b.map(r => r.mean)), 1)}%) | - | - | - / ${f(med(b.map(r => r.p95)))} | - / ${f(med(b.map(r => r.max)))} | ${[...new Set(b.map(r => r.hash16))].join(',')}${repeat ? ' HASH-REPEAT-DIFF' : ''}${okp ? '' : ' PERSYS_DIVERGED'} | INFO |`);
    lines.push(`  Network13.tick parts (median ms/tick over ${b.length} runs [spread%]; n13.reconcile_end is the end-of-step reconcile outside Network13.tick), scene built: ${JSON.stringify(b[0].g13_scene || {})}, events: ${JSON.stringify(b[0].activity || {})}`);
    const keys = [...new Set(b.flatMap(r => Object.keys(r.persys || {}).filter(k => k.startsWith('n13.'))))].sort();
    for (const k of keys) { const v = b.map(r => (r.persys || {})[k]).filter(x => x !== undefined); lines.push(`    ${k.padEnd(20)} ${f(med(v), 4)} [${f(spread(v), 0)}%]`); }
    const sv = b.map(sumN); lines.push(`    ${'n13.* SUM'.padEnd(20)} ${f(med(sv), 4)} [${f(spread(sv), 0)}%]   (PROPOSED budget: Network13.tick mean <= 0.5 ms at 10 bunkers; n13.reconcile_end is part of the sum here)`);
    summary.push({ scene: sc, ticks: b[0].ticks, runs: b.length, B_mean_median: mb1, B_spread_pct: spread(b.map(r => r.mean)), n13_sum_median: med(sv), g13_scene: b[0].g13_scene, activity: b[0].activity });
    continue;
  }
  if (!a.length || !b.length) { lines.push(`${sc}: NO DATA (A ${a.length} runs, B ${b.length} runs)`); allPass = false; continue; }
  const stat = (arr, k) => arr.map(r => r[k]);
  const ma = med(stat(a, 'mean')), mb = med(stat(b, 'mean'));
  const noise = Math.max(2, spread(stat(a, 'mean')));
  const band = bandArg !== '' ? +bandArg : noise;
  const ratio = mb / ma;
  const hashA = [...new Set(a.map(r => r.hash16))], hashB = [...new Set(b.map(r => r.hash16))];
  const repeatDiff = hashA.length > 1 || hashB.length > 1;
  const crossDiff = hashA[0] !== hashB[0];
  const persysBad = [...a, ...b].some(r => r.persys_ok === false);
  const pass = ratio <= 1 + band / 100 && !repeatDiff && !persysBad && (!sameHash || !crossDiff);
  if (!pass) allPass = false;
  lines.push(`| ${sc} | ${a[0].ticks} | ${f(ma)} (${f(spread(stat(a, 'mean')), 1)}%) | ${f(mb)} (${f(spread(stat(b, 'mean')), 1)}%) | ${f(ratio, 3)} | ${f(band, 1)}% | ${f(med(stat(a, 'p95')))} / ${f(med(stat(b, 'p95')))} | ${f(med(stat(a, 'max')))} / ${f(med(stat(b, 'max')))} | ${hashA.join(',')} / ${hashB.join(',')}${repeatDiff ? ' HASH-REPEAT-DIFF' : ''}${persysBad ? ' PERSYS_DIVERGED' : ''}${crossDiff ? ' hash-differs-A-vs-B' : ''} | ${pass ? 'PASS' : 'FAIL'} |`);
  summary.push({ scene: sc, ticks: a[0].ticks, runs: a.length, A_mean_median: ma, B_mean_median: mb, ratio, band_pct: band, A_spread_pct: spread(stat(a, 'mean')), B_spread_pct: spread(stat(b, 'mean')), A_p50: med(stat(a, 'p50')), B_p50: med(stat(b, 'p50')), A_p95: med(stat(a, 'p95')), B_p95: med(stat(b, 'p95')), A_max: med(stat(a, 'max')), B_max: med(stat(b, 'max')), hashA, hashB, pass });
  const keys = new Set(a.flatMap(r => Object.keys(r.persys || {})));
  const rows = [...keys].map(k => { const va = a.map(r => (r.persys || {})[k]).filter(v => v !== undefined), vb = b.map(r => (r.persys || {})[k]).filter(v => v !== undefined); return [k, med(va), spread(va), med(vb), spread(vb)]; }).sort((x, y) => y[1] - x[1]).slice(0, 12);
  lines.push(`  per system (median ms/tick A [spread%] -> B [spread%], top 12 by A) for ${sc}:`);
  for (const r of rows) lines.push(`    ${r[0].padEnd(24)} ${f(r[1], 3)} [${f(r[2], 0)}%] -> ${f(r[3], 3)} [${f(r[4], 0)}%]  x${f(r[3] / r[1], 2)}`);
  if (!a.every(r => r.persys_ok !== false)) lines.push('  NOTE: PERSYS_DIVERGED on A: per-system table not trustworthy');
}
const hdr = '| scene | ticks | A mean ms (spread) | B mean ms (spread) | B/A | band | p95 A / B | max A / B | hash16 A / B | verdict |\n|---|---|---|---|---|---|---|---|---|---|';
const text = `${hdr}\n${lines.join('\n')}\nOVERALL ${allPass ? 'PASS' : 'FAIL'}\n`;
fs.writeFileSync(`${out}/report.txt`, text); fs.writeFileSync(`${out}/summary.json`, JSON.stringify({ allPass, summary }, null, 1));
console.log(text); process.exit(allPass ? 0 : 1);
JS
node "$OUT/agg.mjs" "$OUT" "$RUNS" "$BAND" "$SAMEHASH" "$BONLY"
