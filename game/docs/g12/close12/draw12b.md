# draw12b: stand-in icons and main-thread reads (G12 "Still not done", drawing bullet)

Two open items: units that no production queue makes showed their stand-in icon for about 0.5 s when many types
appeared at once, and about 143 pictures were read on the main thread when the view was set up. Work by draw12ba
(code, probes) and draw12bb (test, fx_layer change, doc, checks).

## 1. Sheets of units that come from spawn systems, built ahead

**Before.** A unit that no building production queue makes (CN facility crews and APCs, drone bay drones, Machine
skirmish waves, Hive nodes, threat spawns, captains and lieutenants, exo suits, carrier drones) got its sheet only
once it was on the map. Only one unit sheet lands per frame, so 30 such types at once showed stand-in icons for
about 17 frames.

**What changed.**
- `presentation/view/entity_layer.gd`: `SPAWN_SRC` lists the spawn systems by their key in the world's system state,
  and where each names its unit types (a rules table, or an id prefix for the CN facility units). Every 15 frames,
  for each side and each system that runs in this match, once, `_prefetch_spawns` hands the side's unit types of
  that system (`spawn_defs`: that faction or shared, made by no production item) to the sheet builder.
- draw12br (after review): the side's stage no longer filters the types. The spawn systems do not check a type's
  stage: a stage-8 Machine's skirmish waves send brutes and siege walkers (stage 10), and before this fix a stage-8
  Machine got no prefetch at all. `SPAWN_SRC` now also covers the LP director (sieges, Lazarus, Reclaimer), Hive
  replication (`hive9`), the Patron contract mercs (`patron10`, another faction's units), the robot fleet seed
  (`fleet71`) and the supply carriers and drop pods (`supply8`).
- draw12br, draw12bs: the queue and spawn prefetches run on a pass frame (every 15th frame) as before, and now also
  on the first frame the world can be read after a pass frame where it could not (`_live_due`). With a busy sim
  thread the pass frames were often not readable, so in a stage-8 Machine match the spawn prefetch never ran (0
  types handed on in 700 frames; now 10 by frame 100, probe `.plan/s12/tmp/draw12br/tk.gd`, log
  `.plan/s12/tmp/draw12bs/tk2.log`). draw12br's first version ran the live part on any readable frame 15 frames
  after the last one; that broke `test_draw12z::test_prefetch_pass_starts_queued_units` ("not a pass frame"), so
  draw12bs changed it to the rule above, which keeps that test as it was.
- Not covered: the LP base army (flame tank, MLRS, MG crews) is placed when the Last Protocol base is built at match
  setup, so there is no earlier moment to build ahead. The Hive roster units (nanite ram, arc skimmer, vault spider)
  are spawned by no system in a match. Other systems that call `spawn_unit` and have no `SPAWN_SRC` entry of their
  own (for example LP reserves, LP defence packs, cores, sentinels, triggers, scenarios) are not covered either;
  their units show the stand-in as before when many types appear at once.
- `presentation/view/batch_art.gd`: `prefetch_spawn` queues those builds behind every other normal sheet. They start
  only when no other normal sheet waits for a slot, at most 2 at once (`LO_JOBS`), on low-priority threads, so a unit
  on screen or a production prefetch never waits behind them. They keep only their atlas copy (not the decoded file
  or the tinted sheet), to save memory.
- Only systems that run are used. Prefetching every spawn-only type of a stage-10 side at match start put about
  240 MB more into the atlas (260 MB against 17 MB), mostly for units that never come.

**Numbers** (probe `.plan/s12/tmp/draw12ba/sprobe.gd`, headless with the worker path on, stage 10, 30 spawn-only
types, 15 per side, 2 units each, spawned at once at frame 400 in front of the camera; results in
`.plan/s12/tmp/draw12ba/sp_*.txt`, two runs each):

| Run | Stand-in frames | Stand-in time | Stand-in draws | Longest wait | Atlas |
|---|---|---|---|---|---|
| before (HEAD files) | 17, 17 | 292, 296 ms | 252, 252 | 699, 742 ms | 16.8 MB |
| after, their spawn systems running | 0, 0 | 0 ms | 0, 0 | 30, 32 ms | 142.6 MB |
| after, the 5 types the running Machine waves cover | 0 | 0 ms | 0 | 50 ms | 33.6 MB |
| after, the old mixed list (stage 8, most systems not running) | 16 | 266 ms | 193 | 275 ms | 50.3 MB |

Rechecked by draw12bs after the stage and busy-frame fixes (results in `.plan/s12/tmp/draw12bs/sp_*.txt`):

| Run | Stand-in frames | Stand-in time | Stand-in draws | Longest wait | Atlas |
|---|---|---|---|---|---|
| stage-8 Machine against Machine, its 5 skirmish types, before (HEAD files), 2 runs | 16, 17 | 286, 294 ms | 66, 64 | 287, 239 ms | 16.8 MB |
| same, after, 2 runs | 0, 0 | 0 ms | 0, 0 | 39, 42 ms | 50.3 MB |
| same, after the `_live_due` change, 2 runs | 0, 0 | 0 ms | 0, 0 | 40, 38 ms | 67.1, 50.3 MB |
| stage 10, the probe's own 30-type list, every system marked running, 2 runs | 16, 14 | 277, 262 ms | 37, 51 | 117, 187 ms | 212.0 MB |
| same list, only its 24 types a spawn system names | 0 | 0 ms | 0 | 30 ms | |
| same list, only its 6 types no spawn system names | 18 | 300 ms | 46 | 141 ms | |
| stage 10, 30-type list, only the systems that really run (Machine waves) | 17 | 290 ms | 250 | 249 ms | 33.6 MB |

- The 6 types no spawn system names are the LP base army (flame tank, MLRS, MG crew), which is placed at match
  setup, and the Hive roster units (nanite ram, arc skimmer, vault spider), which nothing spawns in a match. In a real
  match the LP base army is on the map from the first frame, so its sheets build with the normal on-map prefetch.
- The second row is the probe with every spawn system of the side marked as running (76 types prefetched), so the
  types are known before they appear. The last row shows the limit: a type whose system has not started yet in the
  match (for example CN facility units before a facility is taken) is not prefetched and waits as before.

## 2. Facility-sign and effect pictures off the main thread

**Before.** At view setup the facility atmosphere layer (`fac_atmo7.gd`) read its 79 pictures (facility signs and
floor marks, vents, windsocks, oil, puffs, scorch, glow and light sprites) and packed them into its atlas, and the
effect layer (`fx_layer.gd`) read its 12 effect sheets (muzzle, explosions, smoke, flame jet, air strike effects), all
on the main thread.

**What changed.**
- `fac_atmo7.gd`: in a window (the worker path of the unit sheets) the pictures are read and packed into the atlas
  on a worker thread (`_art_build`); `_art_poll` hands them to the shared caches and makes the sprites on the next
  frames, then draws every canvas again. Until then the layer draws none of its sprites (a frame or so at match
  start). Headless it reads in line as before.
- `fx_layer.gd`: the same for the effect sheets (`_fx_read`, `_fx_poll`). Until they land an effect draws its plain
  fallback. draw12bb: the worker read no longer needs the layer to be in the scene tree at setup; `tick` lands it
  when there is no per-frame poll.

**Numbers** (probe `.plan/s12/tmp/draw12ba/mainreads.gd`: every picture decoded on the main thread by `start_match`,
headless with the worker path on, three runs each; results in `mainreads_before.txt`, `mainreads_after2.txt`):

| Run | Main-thread reads at setup | Of them effect and sign pictures | Main-thread read time |
|---|---|---|---|
| before | 143 | 93 | 110, 118, 181 ms |
| after | 52 | 2 | 36, 37, 58 ms |

- The atmo7 pictures land 1 frame after setup; the landing takes 0.8 to 1.2 ms on the main thread.
- The 50 reads left are the ground: 32 terrain tiles, 6 transitions, 12 G6 terrain pictures. The first frame needs
  them to draw the map. The 2 effect pictures left (`disabled_smoke.png`, `pinned.png`) are read by
  `g2_overlay.gd`, not a file of this lane.

## Check lines

- `tests/test_draw12b.gd` (7 tests): spawn types are spawn-only; a running system hands its types once per side;
  the frame pass hands a stage-8 Machine's skirmish types (brute included) on the first readable frame after a pass
  frame the world could not be read on (fails with the stage filter put back, and with the old pass-frame-only gate:
  2 failed checks, `.plan/s12/tmp/draw12bs/rev.gd` with `el_gate.gd`); the LP director, Hive replication, Patron,
  fleet and supply systems name their types (fails with `SPAWN_SRC` as before);
  spawn builds run at most 2 at once, leave a slot free, land in the atlas and keep no decoded file; atmo7 and
  effect pictures read on a worker thread with no main-thread read and the same atlas pixels and frames as the
  in-line read.
- Against the HEAD files the test fails: against all four it does not parse (no `spawn_defs`, `SPAWN_SRC`,
  `LO_JOBS`); against HEAD `fac_atmo7.gd` and `fx_layer.gd` only, it reports 79 and 12 main-thread reads
  (`.plan/s12/tmp/draw12bb/rev_run.gd`).
- Lane test list (draw12bc): `test_draw12b, test_draw12z, test_view12_close, test_view5, test_view6, test_thread,
  test_hot_state, test_art`: `RESULT pass=85 fail=0 files=8`, no script errors (`.plan/s12/tmp/draw12bc/full.txt`).
  An earlier run of the same list crashed inside `test_art` with failed memory allocations while the PC had about
  1.8 GB of free memory and other lanes were running Godot; it did not happen again.
- draw12bs, after the stage, spawn-system and `_live_due` changes: the full list crashed twice inside
  `test_art::test_entities_every_def` on failed memory allocations (other lanes' Godots running; `test_art` alone
  reaches about 19.7 GB of committed memory). `test_art` alone: `RESULT pass=7 fail=0 files=1`
  (`.plan/s12/tmp/draw12bs/art.txt`). The other 7 files: `RESULT pass=79 fail=1 files=7`
  (`rest3.txt`); the one failure is the timing check `test_thread::test_snapshot_matches_world` (11504 against
  5569 us, the PC under load); run alone twice it passes (`thr1.txt`, `thr2.txt`). `test_draw12b` with
  `test_draw12z`: `RESULT pass=30 fail=0 files=2` (`t2.txt`).
- Options-off hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (all five as before).
  draw12bs rerun after its change: the same five (`.plan/s12/tmp/draw12bs/h1.txt`, `h2.txt`).

## Still not right

- A unit type whose spawn system has not started yet in the match is not prefetched, so it can still show the
  stand-in icon (up to about 0.3 s when many such types appear at once). Prefetching every possible spawn type at
  match start would fix it but costs about 240 MB of atlas memory.
- Units from systems with no `SPAWN_SRC` entry (LP reserves and defence packs, cores, sentinels, triggers,
  scenarios), the LP base army at match start and the Hive roster units are not built ahead: 6 such types spawned
  at once showed the stand-in for 18 frames (300 ms).
- Spawn prefetches use more atlas memory (33.6 MB instead of 16.8 MB with the Machine waves running, 50 to 67 MB in
  a Machine against Machine match).
- In a window the facility signs and effects are missing for about one frame at match start.
- 52 pictures (the ground, and 2 overlay pictures) are still read on the main thread at setup.
- Measured headless only, not watched in a real game window.
