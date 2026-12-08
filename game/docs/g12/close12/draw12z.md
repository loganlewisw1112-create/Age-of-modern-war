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
  airfield runway and apron tiles. Map decor, map POIs and the stand-in icons are still read on the main thread (see
  "Still not right"). A finished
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

## Check lines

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

## Still not right

- A unit can still show its stand-in icon for about 0.4 to 0.7 s when many unit types appear in the same frame
  (400 units, 33 sheets queued). Only one unit sheet lands per frame, and a test fixes that rule. Turret, wreck and
  building sheets now wait 3 or 4 frames at most.
- At match start there are about 6 stand-in frames in total (each building or resource shows the stand-in for 3
  or 4 frames at most).
- Still read on the main thread the first time they are needed (drawfix12 left them; see section 3): map decor and
  map POIs (`entity_layer.gd` `_build_decor`, `_build_poi_decor`, `_build_coast_decor`) and the stand-in icons
  (`lod_icons.gd`).
- The stand-in icon `lod_vehicle.png` is still read on the main thread once (about 1 ms).
- Exit time: draw12za saw one probe run end minutes late. That was the runner, not the game: its CPU sample
  (PowerShell) and process count (`tasklist`) took minutes on a machine at 100 % CPU, and Godot itself always
  exited with code 0. Measured with `.plan/s12/tmp/draw12zb/exitchk.sh` (the probe now prints `VIEW12_QUIT`): from
  quit to process end took 2.9 s and 1.1 s with this change, 1.7 s and 1.1 s with `STATIC_ASYNC=0`.
- Nobody has watched the barks or the stand-ins in a real windowed skirmish.
