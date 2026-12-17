# PERF13: the one shared bench (PERF-01)

Built once (decision 18). G13.1's M1 adopts the same files. Nothing here is a result: every number table below is
**NOT MEASURED** until ORCH runs it on an idle machine.

## What was found about the old bench (PERF-01 step 1)
- `.plan/perfsim71/` is not in git history on any ref. `git log --all` shows it only as paths named inside handoff notes and
  `docs/NATIVE_COMBAT71.md` (`n6p_pairs.txt`, `base4_pairs.txt`, `na_probe.gd`, `perf71_prof.gd`); the scripts themselves are gone.
  The surviving pieces are `tools/scale_bench.gd` (scene builders, AB hash scenes), `tools/bench.gd --fps`,
  `tools/perf71_draw_lp.gd`, `tools/perf71_prof.gd`, `tests/test_perfsim71.gd`.
- How the standing gates were measured (`docs/NATIVE_COMBAT71.md`, `DECISIONS.md:16`, `DECISIONS.md:28`, `perf/FPS_G6_2026-10-28.md`):
  - Sim gate: the **2k fight** (`river_crossing_s`, 2000 units, 600 ticks, native on), unprofiled ms/tick, **median of alternating pairs**
    (G6 worktree 979a6d8 against the build under test, same PC, same hour). Recorded G6 reference: **15.95 ms/tick** (runs 15.95 / 15.98 /
    15.73, `NATIVE_COMBAT71.md:238`). That was a quiet-PC figure; a loaded PC gave 34.0 ms for the same tree (`:10`), so the absolute
    figure is not portable. The owner's bar is a **ratio**: final build <= 1.7x G6 on the 2k (`DECISIONS.md:16`); G7.1 stood at 1.67x.
  - Frame gate: `godot --headless -s tools/bench.gd -- --fps --fps-secs=30`, windowed children, vsync off, p10 fps >= 60 for 2k
    (G6: avg 101.5, p10 74.3; G7.1 remeasure p10 69.9, `.plan/fps_2k_gate_note.txt`).
- **The G6 number cannot be reproduced here.** No G6 tree is on disk (only `../../base/game` = G12 and this tree). The G6 commit
  exists in git but building it is a git write and a second install, which this run does not do.
- **No recorded G12 2k tick time was found** (grepped `docs/`, `perf/`, `docs/g12/close12/`, `DECISIONS.md`). The G12 figure is therefore
  measured now, by this bench, on tree A = `../../base/game`.
- **What the gate can honestly be.** Measured here: G12 (A) and G13 (B), same machine, alternating, median. Inherited, not measured:
  "G12 was inside the 1.7x G6 bar at its close-out" (the owner moved on from that gate on 2026-11-09 and nothing since recorded a breach).
  So the bench can prove **B/A** on this machine; it cannot turn B/A into "x G6" without a G6 run here. The pass rule used is
  stricter than the inherited one: **G13-on 10 bunkers (2k scene + 10 bunkers) must be inside the A-vs-A noise band of G12's 2k**, or the
  slowdown is named and goes to the owner (U3-09). If B/A exceeds the band, to claim the 1.7x gate someone must also run the same
  `2k` scene on a G6 tree on this machine (`git worktree add` of 979a6d8, an ORCH job).

## Files
| File | What |
|---|---|
| `tools/perf/bench13.gd` | Headless sim bench. Same script on every tree (copied to `<tree>/.plan/g13tmp/bench13.gd`; nothing tracked is edited). |
| `tools/perf/bench13.sh` | A/B driver: N alternating runs, median and spread per scene and per system, PASS/FAIL against a noise band. |
| `tools/perf/fps13.gd` | Windowed frame rate for `2k` (gate p10 >= 60) and `lp_peak` (recorded only). |
| `.plan/g13/run/tools/hash5.sh` | G13-off five-seed hash check with `hash_g12.gd`. |

## Scenes (`--scenes=`; fixed seeds, fixed ticks, no AI, endless victory)
| Scene | Build | Ticks |
|---|---|---|
| `2k` | `river_crossing_s`, Human A v Human B, 2000 units, "fight". Identical to `scale_bench.gd` AB `2k_fight`: the 20-tick state hash from bench13 equals `ab_hash("2k_fight", true, false, 20)` (`cb44ce879a2f7e97...`, checked). | 600 |
| `10k` | `valley_conquest_l`, 10000 units, "fight" (AB `10k_fight`). | 160 |
| `lp_peak` | Last Protocol match, seed 7, 1000 Machine units + 150 robot stand-ins round the player base (`build_lp_peak`). | 600 |
| `bunkers<N>` (`bunkers2`, `bunkers5`, `bunkers10`) | The `2k` scene plus N ordinary G12 Understrike entrances round the player HQ (built straight in the sim), each with 5 floors (rooms: barracks, workshop x2, storage, power), 4 vehicles parked on the workshop floors, 8 riflemen stationed, and one deepen order. `--floors=15` for a tall bunker, `--vehicles=`, `--infantry=` to change. Comparing `bunkers10` with `2k` isolates the bunker cost; both include the same fight. | 600 |

`--ticks=N` overrides every scene (for smoke runs). `--native=off` uses the GDScript path.

## Passes per scene (each on a fresh world; the three hashes must agree)
1. **timed**: real `w.step()` per tick: mean, p50, p95, max ms, final state hash. These are the numbers to quote.
2. **persys** (default on, `--persys=0` off): a bench-local copy of `SimWorld.step()` timing every system in `SYSTEM_ORDER` plus
   `cmd.apply`, the two Understrike ticks, AI, commanders. `world.gd` does not call `SimIndex.pt`, so this copy is the only way to
   get whole-system time. It is only trusted when its end hash equals pass 1 (`persys_ok`); otherwise the bench prints
   `PERSYS_DIVERGED`. **A G13 tree whose `step()` gained calls will diverge until `_step_timed` is updated** (or ARCH wraps the systems in
   `SimIndex.pt` in `world.gd` behind `SimIndex.profiling`; then use `--sub=1`).
3. **sub** (`--sub=1`): `SimIndex.pt` sub-phase labels (`cmb.*`, `fog.*`, `eco.*` ...) with profiling on; adds overhead, hash checked too.

Output per scene: `BENCH13_JSON {...}` (scene, ticks, seed, mean, p50, p95, max, hash, units, bunkers, parked_vehicles, persys, sub,
cpu), then a table and `BENCH13_DONE`. Two runs did the same work if `hash` matches.

## Hook for the G13 network (off by default)
`--g13-key=<cfg key>` sets that key true in the match config before `new_match` (surface and bunker scenes, and LP). The JSON then carries
`g13_hook` (`cfg_has_key`, `sys_state_keys`) so a key the tree ignores shows up as `cfg_has_key=true` with no new state. The key name
is whatever `.plan/g13/run/CONTRACTS.md` names; at the time of writing CONTRACTS.md held no key, so none is hard-coded. Pass it to B only:
`bench13.sh ... --b-args "--g13-key=NAME"`. G12 trees simply never see it. In G13 trees the `bunkersN` scenes should switch to bunkers
joined by bored links when the network exists; that is a later edit to `_add_bunkers`, marked there.

## Commands for ORCH (idle machine, nothing else running)
G="...Godot_v4.7.2-stable_win64_console.exe" is read from `$GODOT` or the default WinGet path. Run from the G13 tree root.
1. Noise first (A versus A, about the same cost as one A/B):
   `bash tools/perf/bench13.sh --a ../../base/game --aa --runs 5 --out .plan/g13/run/evidence/<slice>/perf-aa`
   Must print `OVERALL PASS`; the printed spreads are the noise.
2. G12 against the G13 tree, G13 off (same hash expected, same speed within the band):
   `bash tools/perf/bench13.sh --a ../../base/game --b . --runs 5 --same-hash --out .plan/g13/run/evidence/<slice>/perf-ab`
3. G13 on (after NET lands): add `--b-args "--g13-key=<key>"` and read `bunkers2`, `bunkers10`.
4. Frame rate, idle machine, a real window (about 40 s per case plus start-up):
   `"$G" --headless --path . -s res://tools/perf/fps13.gd -- --cases=2k,lp_peak --secs=30 --label=<tree>`
   Run it once on `../../base/game` (`--path ../../base/game`, script copied to `.plan/g13tmp/` and loaded by `res://.plan/g13tmp/fps13.gd`).
5. Hash check, G13 off: `bash .plan/g13/run/tools/hash5.sh . .plan/g13/run/evidence/<slice>/hash5.log` (five 14000-tick matches, about 5 to 6 minutes).

`bench13.sh` refuses to start while any Godot process is alive (exit 3) unless `--busy-ok`. Exit 0 = PASS, 1 = FAIL. Default band =
max(2, spread of A's own runs) percent per scene; `--band PCT` overrides. A hash difference between repeats of one tree always fails;
between trees it fails only with `--same-hash`.

## Results: G12 baseline (2026-12-15, commit 979f0fbd, before any G13 game code)
Ryzen 5 8640HS, on charger, no agents running; Zoom and MuseHub were open. Evidence: `.plan/g13/run/evidence/s1/speed_g12/` and `perf-aa/`.

**G12 against itself (A/A, 5 runs a side; ticks, mean ms A and B with run spread, ratio, band, p95, max, hash)**

| scene | ticks | A mean (spread) | B mean (spread) | B/A | band | p95 A / B | max A / B | hash A / B | result |
|---|---|---|---|---|---|---|---|---|---|
| 2k | 600 | 32.16 (30.1%) | 34.16 (38.5%) | 1.062 | 30.1% | 58.59 / 59.27 | 273.75 / 279.57 | 7c1f48cd7949b196 / 7c1f48cd7949b196 | PASS |
| 10k | 160 | 154.98 (29.4%) | 154.68 (17.2%) | 0.998 | 29.4% | 213.54 / 212.38 | 1302.23 / 1492.16 | 217c0a7f761cbe2c / 217c0a7f761cbe2c | PASS |
| lp_peak | 600 | 95.34 (56.5%) | 93.59 (12.4%) | 0.982 | 56.5% | 156.85 / 154.07 | 1044.62 / 898.91 | a6aa94fa86f91437 / a6aa94fa86f91437 | PASS |
| bunkers2 | 600 | 32.29 (33.6%) | 30.77 (33.1%) | 0.953 | 33.6% | 55.08 / 51.91 | 254.33 / 235.94 | 31f8591a5f86d16f / 31f8591a5f86d16f | PASS |
| bunkers10 | 600 | 32.59 (38.4%) | 31.50 (32.0%) | 0.966 | 38.4% | 52.98 / 48.00 | 234.07 / 229.44 | 54d81df81b6866a2 / 54d81df81b6866a2 | PASS |

**G6 (979a6d82) against G12 on the 2k fight, 5 alternating pairs, `scale_bench.gd`, native on, ms/tick**
G6: 19.02 20.18 18.35 18.98 15.74 (median 18.98). G12: 31.54 39.04 31.23 36.43 30.31 (median 31.54). **G12 / G6 = 1.66x; the gate is 1.7x.**

**Frame rate, G12, 30 s:** 2k avg 93.2, p10 75.7 (gate 60, PASS). lp_peak avg 34.1, p10 22.7 (recorded only).

**How to read later runs.** Single runs on this laptop spread by 30-56%, so the tool's default band (A's own spread) is far too wide to
prove "no slowdown": a PASS inside that band proves little. The A/A medians still differed by up to 6.2% (2k) with identical code, so slices are judged on: (1) median B/A,
with anything above 1.06 treated as a suspected slowdown and rerun with more pairs or explained, (2) the G13 systems' own ms per tick from the
per-system table, (3) the 1.7x G6 gate, (4) equal hashes with G13 off.

## Slice 1 final gates (4a9440b1, 2026-12-17, all agents idle, one Godot at a time)

**G13 off against G12 (`bench13.sh --same-hash`, 5 runs, ms/tick, B/A of means)**: 2k 0.999, 10k 1.032, lp_peak 1.125, bunkers2 1.022,
bunkers10 0.997; equal hash16 in every scene; OVERALL PASS (`.plan/g13/run/evidence/s1/final-perf-ab-off.out`). lp_peak was above the 1.06
"suspected slowdown" line, so it was rerun with 9 runs: 100.90 -> 98.37, B/A **0.975**, PASS (`final-g6/lp9.out`). G13 off runs at G12 speed.

**G13 on against G12 (`--b-args --g13-key=network13`, 5 runs)**: 2k 0.965, 10k 1.011, lp_peak 0.997, bunkers2 1.000, bunkers10 0.966; OVERALL
PASS (`final-perf-ab-on.out`; hashes differ by design with the network on).

**Frame rate, wt, 30 s (`fps13.gd`)**: 2k avg 101.1, p10 **85.5** (gate 60, PASS); lp_peak avg 35.6, p10 24.5 (recorded only) (`final-fps-wt.out`).

**The 1.7x G6 bar, measured this session (`scale_bench.gd --sizes=2000 --scenario=fight --ticks=600 --native=on`, alternating, `final-g6/`)**:
- G6 vs this build: G6 16.44 16.14 16.44 16.09 15.36 (median 16.14); wt 32.18 31.40 30.24 31.02 31.73 (median 31.40): **1.95x**.
- G6 vs G12 (base 979f0fbd), right after: G6 16.37 15.14 15.33 15.93 15.05 (median 15.33); G12 31.38 31.11 33.34 30.20 30.74 (median 31.11): **2.03x**.
- So this slice adds nothing (wt / G12 = 1.01), but **G12 itself measures about 2.0x G6 here today**, against 1.66x at PERF-01 (when G6 ran 18.98).
  The G6 runs got faster, not G12 slower. The bar formally applies with G13 on at 10 bunkers (NET-06 / PLAY-09, slice 9), but as measured
  today G12 is already over it. **Flagged to the owner** (truth rule: a check that looks wrong goes to the owner; it is not weakened here).
