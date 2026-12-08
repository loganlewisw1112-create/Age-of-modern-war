# draw12z: drawing in the game (G12 close-out)

Two open items from `docs/G12_LATER_SLICES.md` "Still not done": sheets built on the main thread, and barks that
did not follow their unit. Work by draw12za, finished by draw12zb.

## 1. Turret, wreck and building sheets off the main thread

**Before.** view12 moved unit sheets to worker threads. Turret, wreck, building, rubble, resource, wall, pad,
wake, sink, effect, shadow and timber-layer sheets were still cut and tinted on the main thread the first time they
were needed. In the view12 probe (400 units) that was 6 or 7 sheets, 89 to 107 ms of main-thread work, often in a
single frame.

**What changed** (`presentation/view/batch_art.gd`, section "draw12z: the other sheets off the main thread too"):
- Each of those sheets (turret, wreck, building, rubble, resource, wall and pad, wake and sink, effect, spin,
  shadow, timber layer) is now built on a worker thread, the same way view12 builds unit sheets. drawfix12 added the
  airfield runway and apron tiles. drawmain12 moved map decor, map POIs and the stand-in icons too (section 4). A finished
  sheet is handed to the art caches on the main thread, at most 4 per frame (this is only storing it; it takes
  about 0.02 ms each).
- While a sheet is being built, the game draws:
  - a turret: nothing extra, the vehicle is drawn whole from its own sheet;
  - a building or wreck: its previous picture (the last state of the same building, same colour), else the
    stand-in sprite;
  - an effect, shadow, spin or timber layer: nothing, for those few frames.
- When a unit is first seen, its turret and wreck sheets start too. When a building is first seen, up to 8 states
  of its family start, plus rubble and resources once.
- Small sheets and normal unit sheets now run as high-priority worker jobs. Before, they were low priority and
  waited behind hi-def builds. Hi-def builds keep their own 2 slots and start only when no normal sheet waits.
- `STATIC_ASYNC=0` in the environment turns it off (old in-line building), for measuring only.
- `presentation/art/art_catalog.gd`: counters for the probe only (decodes and tints on the main thread, and which
  files). No behaviour change.
- `tools/perf/view12_army_probe.gd` prints three new lines: `VIEW12_SMALL`, `VIEW12_MAIN`, `VIEW12_MAIN_FILES`.

**Numbers** (view12 probe, 400 units, zoom 1.0, 1600x900; the machine was busy with 8 to 38 other Godot processes
and 60 to 100 % CPU, so frame times swing a lot between runs).

| Run | Sheets built on main thread | Main-thread time | Worst frame | Load worst frame | Small-sheet wait (longest) | Unit stand-in (longest) |
|---|---|---|---|---|---|---|
| before, hi-def on | 7 | 97 ms | 75.5 ms | 70.2 ms | (in line) | 604 ms |
| after, hi-def on | 0 | 0 | 50.1 ms | 42.1 ms | 59 ms / 3 frames | 520 ms |
| before, hi-def off | 6 | 89 ms | 72.2 ms | 70.8 ms | (in line) | 529 ms |
| after, hi-def off | 0 | 0 | 90.2 ms | 80.0 ms | 233 ms / 3 frames | 688 ms |
| after, hi-def on, units die | 0 | 0 | 72.5 ms | 57.4 ms | 81 ms / 3 frames | 426 ms |
| after, hi-def off, units die | 0 | 0 | 70.6 ms | 38.6 ms | 125 ms / 4 frames | 491 ms |

- "Sheets built on main thread" is `sh_inline` in `VIEW12_SMALL`. The probe counts only from the spawn (frame 30)
  on, so pictures read at match start (map decor, POIs, airfield tiles) are not in these numbers. In every after
  run, the only file decoded on the main thread after the spawn was `lod_vehicle.png`, the stand-in icon itself (about 1 ms, `lod_icons.gd`).
- Before, the main-thread files were the strike APC pod and its mask, `m_jackal_wreck.png` and `a_vanguard_wreck.png`.
- The "after, hi-def off" run had 95 to 100 % CPU and 16 to 38 Godot processes; its worst frame (90 ms) was a
  54 ms texture upload, not a sheet build.
- Building and wreck stand-ins: about 6 stand-in frames in total in each after run, all at match start (each
  building or resource waits 3 or 4 frames at most). The counter (`static_standins`) goes up once per frame per
  waiting building, so 6 is frames, not buildings: for example 2 buildings for 3 frames each.
- Results: `.plan/s12/tmp/draw12za/probe_g2_before.txt` and `probe_g2_after.txt`.

## 2. Barks follow their unit

**Before.** A bark (the unit's line in its language, 4.5 s) stayed where the unit was when it spoke.

**What changed** (`presentation/hud/world12_view.gd`): a bark keeps the id of the unit that spoke. Every frame it
moves to the point where the unit was drawn that frame (smooth between sim steps), or the unit's position if it was
not drawn.
- An enemy unit is followed only while the player can see it. Out of sight, the bark stays where it was last seen,
  so it gives nothing away.
- When the unit dies, the bark stays where the unit was last drawn until its 4.5 s are up.

## 3. Review fixes (drawfix12)

The review (`.plan/s12/tmp/review/findings_draw.json`) found four things. All four were checked in the code and were
right.

1. **The doc said too much.** It said no sheet is built on the main thread any more. Airfield tiles, map decor, POIs
   and the stand-in icons were still read there. Changed:
   - Airfield runway and apron tiles now go through `BatchArt._img` (`entity_layer.gd`, airfield strips). In a
     window a tile still being read is left out for that frame and the field's tile list is built again next frame,
     so nothing is read on the main thread and nothing is cached half done. Headless and with `STATIC_ASYNC=0` it
     reads in line as before.
   - Map decor and POIs were not moved. They are read once, when the view is set up, before the first frame of the
     match (a camera turn rebuilds them from pictures already read). Moving them needs a rebuild-when-landed path
     for the decor chunks; that is more change than the gain (a load-time cost, not a stall in play). Listed under
     "Still not right".
   - The stand-in icons are in `lod_icons.gd`, which this lane does not own. Listed under "Still not right".
   - drawmain12 later moved decor, POIs and the stand-in icons with a rebuild-when-landed path (section 4).
   - The wording above is narrowed to the sheets that were moved. `docs/G12_LATER_SLICES.md` has the same claim;
     the corrected line was posted to the orchestrator as a `need`.
2. **Stand-in wording.** `static_standins` counts frames, not buildings (one per frame per waiting building). The
   lines above now say "stand-in frames".
3. **No tests for five worker paths.** Added one test each for effects (`resolve_fx`), shadows (`resolve_shadow`),
   timber layers (`resolve_w12`), spin gutter sheets (`resolve_spin`) and wake/sink sheets (`resolve_sheet`, the same
   path walls and pads use). Each one, with the worker path on: the first call returns false and caches nothing,
   the sheet is queued for a worker thread, nothing is built on the main thread, it lands after `flush_frame`, and
   the pixels equal the in-line build (spin: equal to `gutter_sheet` in line, normal and hi-def).
4. **Rotated build stages were not prefetched.** `_sh_prefetch_bld` found the family by cutting `_damaged`,
   `_build`, `_fire` and `_open` off the end. `rot_1_build_0` ends in a number, so it stayed its own family and only
   that one state started. Now `bld_family` cuts the ending and then a `_build_<n>` stage: `rot_1_build_0` gives
   `rot_1`, `build_2` gives `built`. The family is started in a fixed order (the pose, its build stages, damaged,
   then the rest), still at most 8. Before, a rotated building waited 3 or 4 frames on its old picture at each new
   build stage; now the next stages are already building when the first is shown.

Tested by reverting: putting the old family rule back fails `test_rotated_build_stage_prefetches_its_family`
(3 checks); caching `[]` before the wait in `resolve_fx` fails `test_effect_sheet_on_worker_thread` (3 checks).
The 400-unit probe was not rerun (presentation only, and the change only moves when airfield tiles are read and
which build stages start early).

## 4. Map decor, POIs and stand-in icons off the main thread; units from a factory have their sheet (drawmain12)

**Before.** Map decor (trees, rocks), map POIs, coast pieces and the stand-in icons were read on the main thread
the first time they were needed. In the 400-unit probe the stand-in icon `lod_vehicle.png` was still read on the
main thread after the spawn. A unit whose sheet was not built yet showed its stand-in icon; with 33 sheets queued
at once the longest wait was about 0.46 to 0.49 s.

**Cause, checked in the code.** `entity_layer.gd` `_build_decor` called `ArtCatalog.decor` (which reads the tree and
rock files) and `ArtCatalog._image` for POIs and coast pieces. `lod_icons.gd` `icon` called `ArtCatalog._image`.
Unit sheets were only started when a unit was already on the map (`BatchArt.prefetch`, every 15 frames), so a unit
leaving a factory had nothing built for it.

**What changed.**
- `lod_icons.gd`: the icon pictures go through `BatchArt._img` (a worker thread in a window). All icon pictures
  start when the view is set up. Until one has landed, its class draws the plain dot for that frame and asks again.
  Headless and with `STATIC_ASYNC=0` they are read in line as before.
- `entity_layer.gd` `_build_decor`: first checks that every picture it will read (tree and rock decor, the map's
  POIs and coast pieces) is already read. If not, those pictures start on worker threads (after the sheets of
  buildings and units on screen), no decor is drawn, and the decor is built again in the first frame after they
  all landed. Rebuilding the decor takes 8 to 18 ms once (six runs after the change: 8.2, 8.4, 9.1, 9.7, 11.5 and
  18.3 ms, measured by calling it again in the probe).
- `entity_layer.gd` `_prefetch_queued`: every 15 frames, each item in a building's production queue
  (`production.gd`, the `{item}` entries) starts the sheets of the units it will make (once per item and side), as a
  prefetch. A unit then leaves its factory with its sheet built. Only those queues are read; the other ways units
  appear are not covered (see "Still not right").
- Not done: prefetching both sides' whole rosters at match start. Measured: Human A has 60 unit types at stage 8
  (373 MB of sheets once read), Human B 52 (314 MB), Shadow 32 (317 MB), Machine 20 (41 MB). Most are never built in
  a match, so this would cost far more memory than it saves. Units from production queues are covered; units from
  the other spawn paths are not.

**Numbers** (400-unit probe, hi-def on, zoom 1.0, 1600x900; probe copy `.plan/s12/tmp/drawmain12a/probe.gd`, which adds
counters from match start and `--queue_s=4`: the units' production items are queued 4 s before the spawn, a short
stand-in for a factory's train time). Each cell is the range over two runs: one by drawmain12a
(`.plan/s12/tmp/drawmain12a/probe_before.txt`, `probe_before_q.txt`, `probe_after2.txt`, `probe_after2_q.txt`) and one
by the reviewer (`.plan/s12/tmp/review/rv3d/p_head.txt`, `p_head_q.txt`, `p_after.txt`, `p_after_q.txt`). The machine
had 2 to 16 other Godot processes running, so single runs move a lot; two runs per row is few.

| Run | Main-thread reads after spawn | Main-thread reads from match start | Longest stand-in wait | Stand-in draws | Load wait |
|---|---|---|---|---|---|
| before | 1 (`lod_vehicle.png`) | 153, 90 to 143 ms | 462 to 495 ms | 2427 to 2963 | 4.8 to 5.0 s |
| after | 0 | 143, 80 to 88 ms | 497 to 521 ms | 2793 to 2877 | 5.0 to 5.4 s |
| before, queued 4 s earlier | 1 | 153, 93 to 100 ms | 493 to 498 ms | 2593 to 2743 | 4.9 to 5.0 s |
| after, queued 4 s earlier | 0 | 143, 85 to 93 ms | 231 to 286 ms | 123 to 183 | 1.4 to 1.5 s |

- Building and wreck stand-ins after the change: 6 stand-in frames, longest small-sheet wait 55 to 57 ms (4 frames),
  the same as before. A first try read the decor pictures ahead of the buildings on screen; that made it 15 to 18
  frames and up to 463 ms, so they now go after them.
- Measured one by one (headless): the 8 tree and rock pictures take 4.9 ms to read, all 29 POI pictures 26.5 ms
  (longest `poi_hangar.png`, 4.1 ms), the 9 coast pieces 5.0 ms, the 9 stand-in icons 4.2 ms.
- Units spawned straight onto the map (the first two rows) still wait as before: about 0.5 s, because only one unit
  sheet lands per frame. Units from production (the last two rows) wait 231 to 286 ms at most; the remaining wait is
  the one type in the mix that no production item makes (`g7_b_cn_strike_apc`, a CN facility unit) and squads not
  at full strength.
- drawmain12b did not rerun this probe: it runs in a window, and the lane rules allow only headless Godot runs. Its
  changes (section 5) touch the far zoom and when the decor list is made, not the zoom-1.0 path this probe times.

## 5. Review fixes (drawmain12b)

**1. Paused match at far zoom never built the decor (a bug drawmain12 added).** At far zoom `_refresh` reuses the last
list of icons while its key (sim tick, zoom, window size, fog, entity count) does not change, and returned before
the decor rebuild and before `art.flush_frame()`, which lands the worker reads. In a paused match or the editor the
key never changes, so the decor waited and the icons stayed dots until the player unpaused or zoomed. The reviewer
saw it in a window (`.plan/s12/tmp/review/rv3d/pausefar.gd`: no decor and dot icons for all 400 frames).

What changed (`entity_layer.gd`):
- `_far_reuse`: a far frame is not reused while the last one waited on decor or icon pictures (`_far_pend`, set by
  `_far_done` after each built far frame). Those frames are built in full, so the decor is built and the icons asked
  again as soon as their pictures land.
- A reused far frame still calls `art.flush_frame()`; when a read lands there, the next frame is built in full. This
  also lands building and other sheets in a paused far view.
- The decor rebuild and the prefetch pass moved into small functions (`_decor_step`, `_prefetch_pass`) with the same
  code, so tests can run them.

Measured (headless with `SHEET_ASYNC=1`, so the worker path is on; `.plan/s12/tmp/drawmain12b/pausefar.gd`, paused at
frame 5, zoom 0.4): before (one run), the decor was built between frame 60 and 90 (only because some headless frames changed the key);
after, at frame 17 in 3 of 3 runs, and then the far list is reused again (352 or 353 of the next 383 frames). The HEAD
copies build the decor at once (they read it on the main thread). Files: `pf_before.txt`, `pf_after1.txt` to
`pf_after3.txt`, `pf_head1.txt`, `pf_head2.txt`.

**2. Source-text tests replaced.** `test_build_decor_waits_and_rebuilds` only looked for strings. It is replaced by
behaviour tests (below). The airfield-tile test from drawfix12 is an older test and was left as it is.

**3. Decor after buildings.** The decor reads start as prefetches (after anything on screen). A test now pins that.

**4. Decor list follows the map.** `_build_decor` lists the decor pictures again from the current map each time, so a
POI added later (map editor, a new map in the same view) is read on a worker thread, not on the main thread.

**5. Units from other spawn paths.** Not prefetched; listed under "Still not right". Each of those systems keeps its
next unit in its own form (the CN facility keeps `{kind}` and builds crews through another system, drone bays,
Machine, Hive and Patron systems, reinforcements). There is no one place that says which unit comes next, so covering
them cleanly means reading each system's state; not done here.

## Check lines

- drawmain12b: see the end of this list.
- drawmain12: `bash tests/run.sh --only=test_draw12z` `RESULT pass=18 fail=0 files=1` (13 earlier tests, 5 new). Neighbours
  `--only=test_draw12z,test_view12_close,test_hd12,test_anim12_runtime,test_forge_match12,test_view5,test_view6,test_vis7,test_motion12,test_fx12,test_look7,test_wood12v`
  `RESULT pass=101 fail=0 files=12`; `--only=test_art_g3b,test_art_g4_units,test_art_g5_naval` `RESULT pass=12 fail=0 files=3`.
  New tests: a stand-in icon is read on a worker thread (dot until it lands, nothing read on the main thread);
  the icon prefetch starts every icon; decor pictures wait for worker reads; `_build_decor` checks before it reads
  and `_refresh` rebuilds it; a queued production item starts its unit's sheet once. Tested by reverting: reading
  the icon in line and making `_decor_files_ready` always true fails 2 tests (9 checks).
  Presentation only; nothing under `sim/` changed, so the state hashes were not run.
- drawfix12: `bash tests/run.sh --only=test_draw12z` `RESULT pass=13 fail=0 files=1`. Neighbours
  `--only=test_view12_close,test_view5,test_view6,test_hd12,test_wood12v,test_motion12,test_anim12_runtime,test_look7,test_draw12z`
  `RESULT pass=75 fail=2 files=9`: both failures are in `test_wood12v` (`a_timber_harwarder` and `x_log_truck`
  missing from the art catalog). Their sheet files are deleted in the working tree while another lane regenerates
  the wood unit art; they do not touch the files this lane changed.
- `tests/test_draw12z.gd` drawfix12 tests (8 new): effect, shadow, timber layer, spin gutter and wake/sink sheets
  on the worker path; a rotated build stage prefetches its family; family names; airfield tiles go through the
  worker path (a source check).
- Tests: `bash tests/run.sh --only=test_draw12z,test_view12_close,test_hd12,test_anim12_runtime,test_forge_match12,test_view5,test_view6,test_vis7,test_motion12,test_fx12`
  `RESULT pass=73 fail=0 files=10` (draw12zb, after the last code change).
- `tests/test_draw12z.gd` (new, 5 tests): a building sheet built on a worker equals the in-line one; the next
  building state keeps the old picture until it lands; turret and wreck sheets build off the main thread; with
  `static_async` off they build in line; a bark follows its unit and stays where it died.
- State hashes (normal match unchanged, this is drawing only): `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`
  (the two `runs_c.gd` commands from the brief, draw12zb, 11:03-11:07Z 2026-12-08; all five as expected).
- Probe: `ENVX= bash .plan/s12/tmp/draw12za/run_probe.sh <tag> 400 <0|1>` (add `ENVX=STATIC_ASYNC=0` for before).
- drawmain12b: `bash tests/run.sh --only=test_draw12z` `RESULT pass=23 fail=0 files=1` (18 earlier tests less the
  source-text one, 6 new). Neighbours `--only=test_draw12z,test_view12_close,test_hd12,test_anim12_runtime,test_forge_match12,test_view5,test_view6,test_vis7,test_motion12,test_fx12,test_look7,test_wood12v,test_perfdraw71`
  `RESULT pass=113 fail=0 files=13` (the run prints "1 resources still in use at exit"; it comes from the neighbour
  files, not `test_draw12z`, which prints nothing alone).
  New tests: the decor waits and is built once its reads land; a paused far view (same key every frame) lands the
  reads, builds the decor, gives the icon its picture and never reuses a list while the decor waits; a reused far
  frame still lands a read and the next frame is built; decor reads start after what is on screen; the decor list
  follows the map; the prefetch pass starts queued units only on a pass frame with the live world.
  Tested by reverting, on copies of `entity_layer.gd` (`.plan/s12/tmp/drawmain12b/m_*.gd`, run with `mrun.gd`), each
  of these fails at least one test: reuse ignoring the wait flag, no landing in a reused frame, no decor rebuild, the
  decor list not cleared, decor reads as visible jobs, no queued-unit prefetch, the wait flag never set.
  Presentation only; nothing under `sim/` changed, so the state hashes were not run.

## Still not right

- Units from building production queues now find their sheet built (section 4). Turret, wreck and building sheets
  wait 3 or 4 frames at most.
- Units that appear any other way get no sheet before they appear and can show the stand-in for about 0.5 s, the
  same as before: CN facility units (the strike APC and its crews, the helipad craft), drone bays, the Machine,
  Hive and Patron systems, cores, reserves, strikes, fleets and reinforcements. How often many such types appear at
  once was not measured.
- At match start there are about 6 stand-in frames in total (each building or resource shows the stand-in for 3
  or 4 frames at most).
- Map decor, POIs and the stand-in icons are now read on worker threads (section 4). Still read on the main
  thread when the view is set up: about 143 other pictures (75 to 93 ms, in one frame before play starts), mostly
  facility signs and floor marks (`fac_atmo7.gd`: `st_*`, `w_*`, `vent`, `windsock`) and effect sprites (`oil*`,
  `puff*`, `scorch`, `glow`). They are not in this lane's files.
- A unit spawned straight onto the map (not from production) can still show its stand-in icon for about 0.5 s
  when many unit types appear in the same frame: only one unit sheet lands per frame.
- Exit time: draw12za saw one probe run end minutes late. That was the runner, not the game: its CPU sample
  (PowerShell) and process count (`tasklist`) took minutes on a machine at 100 % CPU, and Godot itself always
  exited with code 0. Measured with `.plan/s12/tmp/draw12zb/exitchk.sh` (the probe now prints `VIEW12_QUIT`): from
  quit to process end took 2.9 s and 1.1 s with this change, 1.7 s and 1.1 s with `STATIC_ASYNC=0`.
- Nobody has watched the barks or the stand-ins in a real windowed skirmish.
