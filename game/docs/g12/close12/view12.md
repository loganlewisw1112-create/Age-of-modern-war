# Runtime drawing (view12): aircraft shadow, APC recoil, sheet gutters, hi-def setting, first-load stall, large armies, crew needs

Code: `presentation/view/entity_layer.gd`, `g3_view.gd`, `batch_art.gd`, `apc_gun7.gd`, `fx12.gd`,
`presentation/art/art_catalog.gd`, `presentation/menu/settings.gd`. Tools: `tools/perf/view12_army_probe.gd`,
`tools/perf/view12_tint_probe.gd`. Test: `tests/test_view12_close.gd` (10 tests). Nothing under `assets/` was written.
Scratch output: `.plan/s12/tmp/view12/`, `view12b/`, `view12c/`, `view12d/`.

Test line (the 13 named tests, run with the final game code at 10:22Z):
`RESULT pass=110 fail=0 files=13 time_ms=88989`, `TESTS OK`
(test_view12_close, test_anim12_runtime, test_hd12, test_view5, test_view6, test_g10_content, test_vis7,
test_motion12, test_lpperf7, test_look7, test_fx12, test_anim61, test_anim8). Log `.plan/s12/tmp/view12d/tests1.log`.
After that run only the probe in `tools/perf/` changed.

## 1. One shadow under each aircraft
Cause: `g3_view.gd` drew a second shadow for every air unit. It looked the sheet up under `res://assets/generated/`,
which is wrong for art-group sheets (their paths already start `res://assets/art/`), so the lookup failed and it fell
back to two stacked circles: the dark oval under the aircraft, on top of the sheet shadow the entity layer already
draws. Fix: the entity layer records which aircraft got their sheet shadow this frame (`air_shadowed`), `g3_view` skips
those and loads its file through `ArtCatalog._image` (both path kinds work). Aircraft outside that path keep the one
`g3_view` shadow.

Checked: `test_one_shadow_per_aircraft`. Screenshot `.plan/s12/tmp/view12c/shadow.png` (attack helicopter, strike
jet, transport gunship, zoom 2): one aircraft-shaped shadow under each, no dark oval. The pale discs round the
helicopters are the rotor blur.

## 2. APC roof-gun recoil
`apc_gun7.gd`: when the roof gun fires, the gun sprite moves back along its barrel (the barrel direction of the drawn
aim step) by up to `GUN_KICK_M` 0.12 m (1.2 art px), on the same spring as the hull kick of that vehicle, and is back
in place when the kick ends. Not while reloading.

Checked: `test_apc_gun_recoils_along_barrel_with_hull_spring` (direction along the barrel, size, back in place after
the kick window, nothing before the shot, the drawn sprite offset moves at the shot). Screenshot
`.plan/s12/tmp/view12c/recoil.png`, taken on the first frame a gun was drawn recoiled
(`last_recoil=[51, 0, (-0.12, 1.19)]`, 1.2 art px = 3 screen px at zoom 2.5): the gun and its muzzle flash sit
together on the turret. A 3 px move cannot be judged in a still picture; the test is the check.

## 3. Gutters round packed cells
Spin sheets (rotors, props, fans, cutters) are now repacked with a clear border round every cell: 8 hi-def px with
the edge colour spread into it on the hi-def atlas, 2 px on the normal atlas. Filtered, mipmapped drawing at far zoom
no longer pulls colour from the next cell. The other packed sheets were checked by reading the code: hi-def unit
sheets already had the 8 px border; the normal atlas pages are drawn without filtering or mipmaps, so they cannot
bleed; turret, wake, effect and shadow sheets are on the normal atlas.

Checked: `test_spin_cells_have_a_clear_gutter`.

## 4. Hi-def setting
Settings, Graphics tab: "Hi-def unit art (from the next match)", on by default, saved with the other settings. An
`ART_HD` value in the environment wins (the button is then greyed). It takes effect at the next match start.

Checked: `test_hd_setting_saved_and_env_overrides`. Screenshot `.plan/s12/tmp/view12c/settings.png`: the switch
is on the Graphics tab under Time of day.

## 5. First-load stall
Two changes: (a) team tint through a 256-entry byte table per colour instead of per-pixel calls (byte-identical
result); (b) in a windowed game a hi-def sheet is built on a worker thread (at most 2 at a time). The unit draws its
normal sheet meanwhile; when the hi-def sheet is ready it goes into the atlas and that unit type switches to it.
Tests and headless tools keep the build in line.

Probe: `tools/perf/view12_tint_probe.gd`, headless, one process per mode, the largest hi-def unit
(`a_mb_leviathan`, 18.65 M px per colour after packing), three team colours. Run 09:56Z before other lanes loaded
the machine. Main-thread ms per team colour:

| | colour 1 | colour 2 | colour 3 |
|---|---|---|---|
| before: hi-def sheet in line, per-pixel tint (`px`) | 2108 | 1307 | 1642 |
| byte-table tint, still in line (`bytes`) | 2150 | 1484 | 1389 |
| current code with the worker thread off (`line`: cache + atlas upload) | 2893 | 1562 | 1841 |
| current code as a windowed game runs it (`async`) | 683 | 277 | 226 |

- `px` colour 1 split: decode 641, layout 155, pack + tint 1258, atlas + mipmaps 53.
- The byte table gave no measurable gain (pack + tint 1216 / 1425 / 1340 against 1258 / 1260 / 1579). The step was
  not split further, so it is not known how much of it is the tint.
- `async`: what is left on the main thread is the normal sheet, which a game with hi-def off pays too (colour 1
  includes decoding it). Later frames: when a finished hi-def sheet goes into the atlas, the longest single step was
  86.8 ms (all steps together 276.8 ms). All three hi-def sheets were drawn 7.2 s after the unit first appeared.
- Headless: the GPU upload is not in these numbers (mipmap generation is).

Result: per new team colour of a large hi-def unit, the one-frame stall goes from 1.3-2.9 s to 0.23-0.68 s, plus at
most 87 ms in a later frame.

What is still there, seen in the army probe (400 units, hi-def on): in 5 of 6 runs one frame of 490-600 ms early in
the fight (hi-def off: 85-152 ms; 1500 units: 138-147 ms). The probe's worst-frame counters caught it once
(`.plan/s12/tmp/view12d/worst_400_1d.log`): in that frame new normal sheets were built in line (six normal atlas
pages uploaded), two finished hi-def sheets went into the atlas (three hi-def page uploads) and 28 units were cached.
Normal sheets were still built on the main thread here; section 8 moves them to worker threads.

## 6. Large armies: level of detail
The entity layer counts the units it drew last frame and picks an army level (windowed games only; headless tests
keep the full path; `ARMY_LOD=0` in the environment turns it off):

- Level 1, more than 120 units drawn (back to 0 below 96): the motion layer is off (smooth turning, ease, bob, hit
  reactions; walk, run, fire, reload and death frames stay, facing follows the sim). The effect layers run at their
  mid level: per-unit dust, exhaust, footfalls and rotor wash drop; shots, tracers, flashes and explosions stay.
- Level 2, more than 500 units drawn (back to 1 below 400): also, every second frame the entity layer keeps its last
  unit list instead of rebuilding it, while zoom and window size are unchanged (a camera pan moves the kept list with
  the canvas). The crowd moves at half the frame rate; camera, interface and effects keep the full rate.

Probe: `tools/perf/view12_army_probe.gd`, windowed 1600x900, zoom 1.0, vsync off, uncapped skirmish, two blocks of
N/2 units (hi-def mix of 20 unit types, 1000x hit points) attack-moving into each other. `--ab=40` switches army
level of detail off and on every 40 sim ticks inside one run, so both sides see the same machine load.
Grid script `.plan/s12/tmp/view12d/ab_grid.sh`, results `.plan/s12/tmp/view12d/grid_g2.txt` (10:29-10:34Z).

Frame time off / on, mean and 95th percentile, ms (CPU load sampled just before each run, from other lanes' jobs):

| units | art | CPU before | off mean | off p95 | on mean | on p95 | on: highest level | drawn off / on | mean change |
|---|---|---|---|---|---|---|---|---|---|
| 400 | normal | 29 % | 30.21 | 51.94 | 19.32 | 37.03 | 1 | 227 / 202 | -36 % |
| 400 | hi-def | 21 % | 26.80 | 56.23 | 15.86 | 26.27 | 1 | 225 / 198 | -41 % |
| 800 | normal | 12 % | 48.80 | 100.90 | 28.14 | 74.38 | 2 | 428 / 419 | -42 % |
| 800 | hi-def | 54 % | 55.94 | 105.53 | 29.97 | 74.64 | 2 | 462 / 428 | -46 % |
| 1500 | normal | 64 % | 54.12 | 124.11 | 30.26 | 79.75 | 2 | 897 / 860 | -44 % |
| 1500 | hi-def | 30 % | 56.70 | 130.57 | 33.42 | 86.70 | 2 | 867 / 807 | -41 % |

At 800 units the drawn count sits near 500, so level 2 is on only part of the time.

Where the time goes (ms per frame, off -> on): 400 hi-def: unit loop 10.37 -> 4.74, per-unit effects (fx12 scan,
update and draw build) 4.12 -> 1.07. 1500 normal: unit loop 24.55 -> 11.20 (kept frames count as 0), per-unit
effects 8.80 -> 1.16.

Level 1 alone (earlier grid `.plan/s12/tmp/view12c/grid_g1.txt`, 10:10-10:18Z, CPU 35-88 %, before level 2
existed): 400 -36 % / -39 %, 800 -32 % / -33 %, 1500 only -12 % / -14 %. Above 700 drawn units the motion layer was
already off without army level of detail, so at 1500 level 1 only removes the per-unit effects. Level 2 is what
brings 1500 units from -12 % to -44 %.

Level 2 on screen: four frames in a row at 1500 units (`.plan/s12/tmp/view12d/burst_0..3.png`, crop
`burst_grid.png`): the kept frames are the same picture as the frame before apart from effects (440 and 37 656 px
changed, the second from tracers going out), the rebuilt frame moves the whole crowd at once (193 057 px changed);
shots and tracers change every frame. No unit or health bar was doubled, missing or out of place. With level 2 the
crowd is redrawn about every 60 ms at 1500 units on this machine (2 x 30.3 ms), against 54 ms with level of detail
off and about 48 ms with level 1 alone (estimated from the level-1 gain at 1500), while
camera, interface and effects run at about 33 frames a second instead of 18-21. Level 2 is kept.

### Frame targets
Targets: mean at most 16.7 ms at 400 units and 33 ms at 1500, 1600x900. Plain runs with army level of detail on (the
windowed default), `.plan/s12/tmp/view12d/plain_p1.txt` and `worst_400_1*.log` (10:36-10:50Z):

| units | art | CPU before | other Godot jobs | mean | p95 | target met |
|---|---|---|---|---|---|---|
| 400 | normal | 6 % | 0 | 14.82 | 26.86 | yes |
| 400 | hi-def | 4 % | 0 | 13.21 | 20.82 | yes |
| 400 | hi-def | 12 % | 1 | 13.83 | 22.40 | yes |
| 400 | hi-def | 28 % | 3 | 15.72 | 25.94 | yes |
| 400 | hi-def | 18 % | 0 | 18.46 | 32.75 | no |
| 400 | hi-def | 40 % | 3 | 18.38 | 33.72 | no |
| 400 | hi-def | not taken | - | 22.03 | 45.04 | no |
| 1500 | normal | 30 % | 3 | 30.65 | 82.71 | yes |
| 1500 | hi-def | 23 % | 0 | 24.54 | 63.70 | yes |

1500 units: met in both art modes, also with other jobs running. 400 units: met on the two quiet runs (14.8 ms
normal, 13.2 ms hi-def), but the hi-def number swings from 13 to 22 ms between runs on this machine, so the margin is
small. The 95th percentile is well above the mean everywhere; at 1500 units the kept and rebuilt frames alternate,
so p95 is the rebuilt frame.

Checked also: `test_army_lod_steps_up_and_down_with_a_margin` (levels up and down with the 80 % margin, level 2,
which frames are kept), `test_army_lod_off_headless_and_env_overrides`,
`test_fx12_mid_level_keeps_shots_and_drops_per_unit_dust`.

## 7. Requests from crew12
- `a61_swap_rebuilt` (board seq 770): the runtime frame swap is skipped for sheets drawn from a model (spec has
  `rebuilt12`), so the crews show their own fire columns. Applied in `batch_art._a61_block`.
- `alive_hd_runtime` (seq 836): a crew with men down uses its own hi-def sheet when the manifest has one
  (`hd_alive_spec`, `cache_unit`), else the normal one. Applied.

Checked: `test_rebuilt_sheet_keeps_own_columns_and_alive_hd_spec`; `fact need.applied` posted for both.

## 8. Early-fight stall (view12e, view12f)
Section 5 left the normal sheet on the main thread. The first time a unit type showed in a team colour, its sheet was
decoded, packed and tinted inside one frame: 0.2-0.65 s for a large unit. Early in a 400-unit fight many types show
at once, so single frames took 0.2-0.8 s, and up to 1.5 s while the units stood waiting for their sheets.

What changed (`presentation/art/art_catalog.gd`, `presentation/view/batch_art.gd`, `presentation/view/entity_layer.gd`):
- In a windowed game the normal sheet is built on a worker thread too (decode, pack, tint). At most 4 sheet builds
  run at once (at most 2 hi-def); normal sheets start before hi-def ones, sheets for units on screen before the rest.
- Until its sheet is ready a unit is drawn as its level-of-detail icon in its own team colour. A squad that lost a
  man keeps its old picture until the smaller squad's sheet is ready. A unit is never drawn in another side's colour.
- What must stay on the main thread is spread over frames: at most one finished sheet goes into an atlas per frame;
  a hi-def page gets its mipmaps on a worker thread and at most one page is uploaded per frame; a hi-def sheet is drawn
  only after its page is uploaded.
- Every 15 frames the entity layer starts the builds for all units on the map, not only those on screen, so a unit
  that walks into view or leaves a factory usually finds its sheet built.
- No warm-up at the loading screen, so loading a match takes no longer.
- Tests and headless tools keep the in-line build. `SHEET_ASYNC=0` in the environment turns the worker build off in a
  window (`1` turns it on headless).

### Numbers
Army probe (`tools/perf/view12_army_probe.gd`, windowed 1600x900, zoom 1.0, 400 units in two blocks, as in section
6). The units stand still until every sheet is built ("loading"), then fight; "timed" is the fight. CPU is the whole
machine, sampled just before the run; "other Godot" counts Godot processes already running (other lanes' jobs).
Runner `.plan/s12/tmp/view12f/run_probe.sh`; logs `.plan/s12/tmp/view12e/probe_*.txt` and
`.plan/s12/tmp/view12f/probe_*.txt`.

| run | art | CPU | other Godot | worst timed ms | worst loading ms | frames over 100 ms |
|---|---|---|---|---|---|---|
| before, 10:52Z | hi-def | 63 % | 14 | 325.8 | 1505.8 | yes |
| before, 10:53Z | hi-def | 37 % | 8 | 199.3 | 47.0 | yes |
| before, 10:57Z | hi-def | 25 % | 2 | 169.7 | 1175.2 | yes |
| before, 10:54Z | normal | 96 % | 14 | 770.4 | 24.8 | yes |
| before, 10:57Z | normal | 31 % | 2 | 74.9 | 974.1 | yes |
| worker build, no prefetch, 11:03Z | hi-def | 78 % | 14 | 70.6 | 87.0 | 0 |
| worker build, no prefetch, 11:04Z | normal | 91 % | 14 | 68.2 | 69.5 | 0 |
| final, 11:15Z | hi-def | 45 % | 10 | 49.8 | 70.7 | 0 |
| final, 11:16Z | normal | 63 % | 8 | 39.5 | 45.8 | 0 |
| final, 11:23Z | hi-def | 83 % | 18 | 74.1 | 88.7 | 0 |
| final, 11:24Z | normal | 12 % | 0 | 35.9 | 59.2 | 0 |
| final, 11:24Z | hi-def | 47 % | 6 | 34.2 | 51.3 | 0 |
| final, 11:29Z | hi-def | 6 % | 0 | 40.0 | 53.5 | 0 |

- No frame over 100 ms in any final run, timed or loading, including the two quiet ones (11:24Z normal at 12 % CPU
  and 11:29Z hi-def at 6 % CPU, no other Godot running) and runs at 83-91 % CPU.
- Two more hi-def runs took a screenshot at frame 55 (89 % and 30 % CPU): timed worst 37.2 and 34.7 ms, and one
  loading frame of 165.7 and 118.2 ms. That frame is frame 56, the one that pays for saving the screenshot; the art
  work in it was about 5 ms. Without a screenshot no loading frame went over 100 ms.
- Art work over the whole quiet hi-def run: 0 sheets built on the main thread, 54 sheets put into atlases (147 ms in
  all, 2.7 ms each on average, one per frame at most), 40 normal page uploads (55 ms), 29 hi-def page uploads (88 ms).
- How long a stand-in icon shows: here all 400 units appear in one frame, so 32-35 sheets are queued at once and the
  last unit on screen waited 0.49-0.98 s for its sheet (0.71 s on the quiet hi-def run, 0.74-1.06 s without prefetch).
  Prefetch cannot help in this probe because nothing exists before the spawn.
- Same probe with 40 units: hi-def (45 % CPU, 10 other Godot) worst 40.8 ms timed, 61.6 ms loading; normal (90 % CPU,
  20 other Godot) 28.1 and 74.1 ms. No frame over 100 ms. These 40 units also appear all at once; a real match was not
  measured.

Tint probe (`tools/perf/view12_tint_probe.gd`, headless, `a_mb_leviathan`, three team colours): main-thread ms of the
first draw request per colour.
- Before (`--mode=async`, normal sheet in line): 500.0 / 222.5 / 231.7 (11:12Z, CPU 30 %).
- Now (`--mode=game`): 0.6 / 0.3 / 0.2 (11:31Z, CPU 83 %, 18 other Godot). The longest single main-thread step in the
  frames after was 19.9-20.4 ms at 39-46 % CPU and 73.5 ms at 83 % CPU. The normal sheets were drawn 0.5-1.5 s after
  the first request at 39-46 % CPU (1.1-3.0 s at 83 %), the hi-def ones after 2.7-5.0 s (4.6-9.4 s).
- The probe now reads the art list (0.18-0.54 s) and the unit list (0.22 s) before timing. The game reads both before
  any unit is drawn (match start and boot); before, they were counted in the first request.

Picture: `.plan/s12/tmp/view12f/standin_f55.png`, 400 units with hi-def on, frame 55 (25 frames after the spawn).
Most of the blue block is drawn as blue level-of-detail icons, a few units already have their sheets, none is in
another colour.

Checked: `test_normal_sheet_on_worker_thread_matches_inline` (the worker's sheet is byte-for-byte the in-line one),
`test_stand_in_rules_and_one_landing_per_frame`, `test_hd_sheet_drawn_only_after_its_page_upload`, all in
`tests/test_view12_close.gd` (13 passed, 0 failed). view12f fixed the test data of the second one: it compared a cell
whose base red is 0, and the tint shades by red alone, so that cell came out the same on the full and the two-man
sheet; it now compares a cell with red 55. Named list (`test_view12_close`, `test_anim12_runtime`, `test_hd12`,
`test_view5`, `test_view6`, `test_g10_content`, `test_vis7`, `test_motion12`, `test_lpperf7`, `test_look7`,
`test_fx12`, `test_anim61`, `test_anim8`, `test_art`): 120 passed, 0 failed (11:25-11:29Z, CPU 19-47 %).

Probe fix: one army probe run crashed (`sim/systems/vehicle_wear9.gd:48`, index out of bounds). The probe added its
400 units from the main thread while a sim step ran on a worker thread. It now waits for that step first
(`mv.world`), and gives its orders the same way. In the game, `match_view.gd` adds units through `world`, which waits
for the step the same way; the scenario spawns in `main.gd` were not checked.

## Not done
- Turret, wreck, building and effect sheets were still built on the main thread. Fixed by draw12z
  ([draw12z.md](draw12z.md)).
- When many unit types appear in the same frame, a unit can show its stand-in icon for up to about 1 s, and longer
  under heavy CPU load.
- When a hi-def sheet becomes drawable, every cached unit of that type is re-cached in the same frame (about 10 ms
  with many units, measured by view12e).
- Prefetch was not measured in a real match, and nobody has watched the stand-in icons in a real skirmish.
- The byte-table tint did not speed up the tint step; it was kept because it is byte-identical and not slower.
- Frame targets were judged on a machine shared with other lanes' Godot jobs. Each run's CPU load is in the tables;
  only two runs started below 10 % CPU. The 400-unit target holds on the quiet runs with a small margin.
- Level 2 was checked on four frames in a row and by numbers, not watched in motion by a person. If the crowd looks
  like it steps, set `ARMY_LOD2` in `entity_layer.gd` to 100000 (one line) to turn it off; level 1 stays.
- The 95th-percentile frame stays at 64-87 ms at 1500 units.

Fixed after the lane: the "View NE [Q/E]" label was drawn over the credits readout in the top bar
(`presentation/match_view.gd`, label at 12, 12; need `facing_label_overlap`). It now sits centred just under the [F3]
COMMAND button at the top centre. (It first went just right of the button, where the drone camera window covered it at
1920x1080; `test_ui_fit` caught that in the final regression.) Checked in a 400-unit windowed run with hi-def on (`.plan/s12/tmp/orch/eyes/army400.png`):
the crowd, carriers and guns draw at the right size and the top bar is clear.
