# REBUILD12 lane `rb_core` (pipeline) and `rb_core2` (its successor)

Contract: `docs/g12/REBUILD12_CONTRACT.md`. Owner decisions: rebuild the 55 picture-only units; eight facings for all
of them (board `fact rb.rows8`).

## The pipeline

| file | what it does |
|---|---|
| `tools/art/g12_rb.gd` | `build(id)` makes the whole sprite entry of one id from its lane model; `put(out, id)` merges it into a generator's `out` (images, manifest section, command icon). `LIVE` lists the ids the group generators build from models. |
| `tools/art/g12_rb_run.gd` | scratch build: `-- --ids=a,b "--out=<abs dir>"` writes `<out>/<group>/manifest.json`, `units/*.png`, `<out>/strips/<id>.png` (old beside new, rows 1, 3, 5, 7, plus the new ANIM12 line). |
| `tools/art/g12_rb_preview.gd` | one model, one pose set, beside the old picture, while shaping a model. |
| `tools/art/g12_rb_core_models.gd` | this lane's two units: `a_ugv`, `g71_ugv_mg`. |
| hooks | `g12_fit.gd::_unit`, `g12_fit.gd::_figure`, `g12_anim.gd::_unit`: `if RB.LIVE.has(id) and RB.put(out, id): return`. |

What `build` does. It reads the lane files `tools/art/g12_rb_*_models.gd`, `g12_rb_inf.gd`, `g12_rb_crew.gd` at run time
(a file that does not parse is skipped and named in an `RB_LIB` line), and the old entry from the tracked
`tools/art/g12_rb_base.json` (the pre-ANIM12 baseline: cell, pivot, old frame names, anim61, alive sheets, and the old
idle rect per row). Only `--snapshot` and the old-beside-new strips read `.plan/s12/base/`.

- Mesh mode (vehicles, aircraft, boats, walkers): 8 rows at `V7.row_yaw(k)`; the old frames posed from the default
  pose table plus the unit's `frames`; ANIM12 and MOTION12 columns planned as `g12_roster._plan` plans them; body keys
  lift / pitch / roll / yaw applied by the pipeline; auto-fit offset (median over rows of the old idle bbox; four-row
  old sheets compared through row `((r + 1) >> 1) & 3`); the `@2x` sheet and mask rendered from the model at twice the
  size; `anim61.muzzle` (and `smoke`) projected for the 8 headings; pipeline-drawn flash and smoke kept 2 px off the
  cell edge; air shadow sheets; spin layer (`spin12`); `rebuilt12 {model, refs, scale_note}`; `facings: 8`.
- Figure mode (soldiers, crews): the lane's `draw(cv, id, k, frame, o, opt)` for every frame, row and sheet (main 1x and
  2x, every alive sheet 1x); Shadow soldiers without `walk_5` get the 19 ANIM12 frames and their `_nvg_down` copies
  appended; `anim61`, `anim7`, `armband7`, `squad_size`, `nvg_offset` kept; optional `fitting: true` lays the
  `g12_fit_models.gd` equipment over every frame as `g12_fit.gd` does.

## Fixes by `rb_core2`

1. Spin layer. `spin_img` drew layer pass A as `{spin_off: true, spin: p}`. A model that tests `spin_off` before `spin`
   then drew no spinning part, so the layer was empty and the check said "the spinning part shows on 0 of 8 facing
   rows" (lane `rb_air8`, all five aircraft; the lane worked round it in its model). A and O (`spin_only`) no longer
   carry `spin_off`; only B (the body without the part) does. A model written either way now works.
2. `RB_EDGE`. It listed every frame whose used rect touched the border (faint shadow and smoke too), so every unit
   showed nearly every frame. It now counts opaque pixels (alpha > 0.5, the check's `OPAQUE`) on the border column
   and row, exactly as `anim12_check._edge` does, and prints one line per unit, only when a frame is cut:
   `RB_EDGE <id> cut by the cell edge in N frames, worst: <frame> r<row> <px>px, ...; check FAILS: <frames>`.
   "check FAILS" lists the frames the check rejects (more cut pixels than the idle frame of the same row + 2).
3. `g71_ugv_mg` palette: the body was a guessed tan; the old picture is green olive (sampled 96,118,58 lit,
   40,46,30 shade). Now 92,110,58 / 58,68,40.

4. Shadow Coalition aircraft (`g12_anim.kind` air, no shadow sheet; need `rb.air_shadow` from `rb_xair`): their old
   pictures carried the ground shadow in the cell, so the pipeline now draws it in the cell straight below the model
   and marks the entry `air: true` (check air rules, `fx12` rotor / jet effects, `g12_wrecks` air hulk). Per unit
   override: `UNITS shadow_in_cell`. The lane's own model shadow (`SHADOW_IN_MODEL`) must be off, else it doubles
   (test: `x_recon_drone` 0.83 x 1.53 with both on).
5. Tracked baseline (`fact rb.base`): `build` / `put` read only `tools/art/g12_rb_base.json`; `--snapshot` writes it,
   `--nobase` builds without `.plan`. Proof: `a_ugv`, `g71_ugv_mg` built from the file and with `--nobase` are
   `diff -r` identical to each other and to the earlier `.plan`-based build (`.plan/s12/tmp/rb_core2/own`); the
   `g10_coalition` stand-in figures (`x_ghost_ace_01` with 7 states, `x_officer`) likewise identical.

## Proof of the three paths not yet proven (other lanes' models, read-only)

Scratch `.plan/s12/tmp/rb_core2/run2` (built after the fixes, lane files as of 2026-12-05 01:2x), checks by
`.plan/s12/tmp/rb_core2/chk.sh run2`:

| unit (path) | build | default | `--hd` | `--motion` |
|---|---|---|---|---|
| `x_captured_tank` (old four-row sheet) | ok, `facings 8`, off (1,-8), size 0.61..1.20 | fail: model (see below) | `HD12_CHECK ... ok=1 fail=0` | `MOTION12_CHECK ... ok=1 fail=0 tracked=1 armed=1` |
| `a_g71_conductor` (rotor spin layer) | ok, size 0.82..1.24 | `ANIM12_CHECK group=g12_fit units=1 ok=1 fail=0` | `HD12_CHECK ... ok=1 fail=0` | `MOTION12_CHECK ... ok=1 fail=0 spin=1 armed=1` |
| `x_exo_mule` (four-legged walker) | ok, size 0.74..1.47 | fail: model (see below) | `HD12_CHECK ... ok=1 fail=0` | `MOTION12_CHECK ... ok=1 fail=0 walker=1 armed=1` |

The remaining default-mode failures are model faults, posted to the lanes as `fact rb.x_captured_tank` (to
`rb_armor2`: idle12 0 px change with the earlier file, fire12 row 0 / row 1 barrel and flash past the edge, reload12_2
9 px of 10, then with the newer file the y offset -8 puts it 10 px below the old ground line) and `fact rb.x_exo_mule`
(to `rb_walk2`: move12 / fire12 / turn frames cut on rows 0, 1, 5; unit at 1.47 of the old size). Not re-verified after
the lanes' own fixes; the lanes run their own checks.

Own units after the palette fix, `.plan/s12/tmp/rb_core2/own`:
`ANIM12_CHECK group=g12_fit units=2 ok=2 skip=0 unarmed=0 fail=0`, `HD12_CHECK group=g12_fit units=2 ok=2 skip=0
upscaled=0 fail=0`, `MOTION12_CHECK group=g12_fit units=2 ok=2 fail=0 walker=0 wheeled=0 tracked=2 spin=0 armed=2`.

## The 26 other Shadow Coalition soldiers (`g10_coalition`), owner decision: all 40 to true scale

Board `fact rb.api2`. `g12_rb.gd` now searches the baselines `g12_fit`, `g12_anim`, `g10_coalition` in that order
(snapshot `.plan/s12/base/g10_coalition/`), and `OUT_GROUP` sends a `g10_coalition` unit to group `g12_fit`, section
`infantry` (g12_fit entries replace older ones in the catalog). Same treatment as the 14: old 20 columns in order,
ANIM12 soldier frames and their `_nvg_down` copies appended, 8 rows, real `@2x`, `g10` / `anim_board` /
`nvg_offset` kept, `rebuilt12.base = "g10_coalition"`. Ghost units' `states` (rest, walk, sprint, fire, hit, battery,
shield) are drawn again by the lane's `draw` with `frame = states[st].pose` and `opt.state = st`, 8 rows, 1x and 2x;
each state keeps `anim_frame`, `pose`, `fw`, `fh` and gets `file`, `mask`, `facings: 8`, `hd`.

Proof with a stand-in model (rb_inf's `draw`, which has a default kit), script `.plan/s12/tmp/rb_core2/g10test.gd`,
scratch `.plan/s12/tmp/rb_core2/g10`: `RB x_ghost_ace_01 figure ... frames=58 (old 20) sheets=1 states=7 ...
base=g10_coalition`, `x_officer ... states=0`; `ANIM12_CHECK_INF group=g10_coalition units=2 ok=2 skip=0 fail=0`;
`HD12_CHECK group=g10_coalition units=2 ok=2 skip=0 upscaled=0 fail=0`. The state pictures themselves are not checked
by any tool.

- `anim12_check.gd` (orchestrator's file, not edited): works today as `--group=g10_coalition "--dir=<out>/g12_fit"`
  with `--infantry` / `--hd` (baseline dir from `--group`, sheets from `--dir`); a dir that also holds the 14 g12_fit
  soldiers fails those as "not in the baseline", so use `--only` or a separate `--out`. Clean change: baseline per id
  from `sp.rebuilt12.base` (else `--group`), and optionally a states check (each state sheet `fw` x `fh * facings`,
  non-empty on every row).
- `g12_fit.gd` hook (added): it visits only `FM.LIST` and `FM.FIGURES`, so after the `FM.FIGURES` loop it runs
  `for id in RB.extra_ids("g12_fit"): RB.put(out, id)`. `RB.extra_ids(group)` returns the `LIVE` ids whose baseline
  group maps to `group`. `put` builds from the `.plan` snapshot (not the catalog's current entry) and writes the icon.
- Runtime: `presentation/` reads no unit `states` (only `tests/test_g10_content.gd`); the `g10` pose table and the
  ANIM12 sets resolve by name, `nvg_offset` 10 still fits the unchanged old columns, rows follow `facings`. Breaks only
  in tests: `test_g10_content.gd` pins `facings` 4 for the 17 Ghost ids and a four-facing atlas (`cached[41] == 4`) for
  the deferred ids.

## Going live (orchestrator)

Agents ran no group generator and wrote nothing under `assets/`. To go live:

1. Put every id whose lane posted `done` (all four check modes `fail=0`) into `const LIVE: Array` in
   `tools/art/g12_rb.gd`. Ids are the unit ids themselves (for example `"x_captured_tank"`, `"a_g71_conductor"`).
   An id that fails to build (`RB <id>: <err>` pushed as an error) silently falls back to the old path, so after each
   generator count the `RB <id> mesh|figure` lines against `LIVE`.
2. The build reads its baseline only from the tracked `tools/art/g12_rb_base.json` (71 units: every lane `UNITS` id
   and the 26 `g10_coalition` soldiers; the whole old entry plus the old idle / first-frame opaque rect per new row).
   `.plan/` is not needed. If a lane adds an id, re-run `g12_rb_run.gd -- --snapshot` while `.plan/s12/base/` is
   still there (prints `RB_SNAPSHOT units=<n> missing=[]`). Commit the lane model files `tools/art/g12_rb_*` and
   `g12_rb_base.json`.
3. `g12_fit.gd` already builds `LIVE` `g10_coalition` soldiers (`RB.extra_ids("g12_fit")` loop after
   `FM.FIGURES`). Run, in this order, each `--headless`: `tools/art/g12_fit.gd`, then `tools/art/g12_anim.gd` (each builds its LIVE
   ids from the model and every other id as before). A build is about 60 to 100 s per mesh unit, so the two groups
   take roughly an hour together for 55 units.
4. Then everything that derives from these sheets:
   - `tools/art/g12_wrecks.gd`: wrecks are cut from the sheet the catalog resolves (`ArtCatalog.manifest()`), row by
     `ArtCatalog.unit_sheet_row(k, facings)`, so it handles 8 rows. All 24 `g12_anim` ids and 12 of the 31 mesh /
     figure ids in `g12_fit` have a wreck there; it must run after step 3 or those wrecks show the old picture. Its
     `NO_ICON` icons (6 `g12_anim` ids) are also cut from the new sheet, row 1.
   - `tools/art/muzzle7_gen.gd` (writes `assets/art/muzzle7.json`): measures barrel tips from the fire frame of the
     sheet the catalog resolves, by `facings`; must run after step 3 (the `test_muzzle7` tip test reads the new sheets).
   - Command icons: `RB.put` calls `C.icon(out, id, sheet, fw, fh, 1)` (row 1, the three-quarter view, as every
     8-row unit). See problem 1 for `g12_anim`.
5. Tests that pin four rows for Shadow Coalition ids (`tests/test_g10_content.gd`, `tests/test_anim12.gd`) are the
   orchestrator's to update (owner decision "Yes, eight facings").

### Does a LIVE id give the same entry as the scratch build? (read, not run)

Yes. `g12_rb_run.gd` and both hooks call the same `RB.put(out, id)` -> `RB.build(id)`; `build` ignores the generator's
`src` and reads the baseline and the lane file itself, so the entry is identical: `facings: 8` (set in `_mesh` and
`_figure` for every unit, four-row old sheets included), `hd {k: 2, file, mask}` (real render, no `upscaled`),
`spin12` with `file`, `hd_file`, `n`, `part`, `blades`, `hz`, `ramp_s`, `skip` (spin sheets written by `put` with the
other images), the air `shadow_sheet` / `shadow`, alive sheets (figure mode rewrites each `alive_sheets[n]` as
`{file, mask}`, the only keys the baseline has), and the icon. The hook returns before the generator's own anim12 /
hd_put / spin_put, so nothing is appended twice. The generators clear `units/*.png` before saving, so the old
four-row files do not linger.

### Runtime keys that change when a Shadow Coalition unit goes from 4 to 8 rows

Read in `presentation/view/batch_art.gd` and `presentation/art/art_catalog.gd`:

- Rows: every row lookup goes through `ArtCatalog.unit_sheet_row(row, facings)` or `four := facings == 4`
  (`batch_art` lines ~128, 368, 422, 486, 542 via cache slot 41, 772, 787; `art_catalog` 426, 465). With
  `facings: 8` and an 8-row sheet these use the row directly. Resolves.
- HD: `BatchArt.hd_spec` and `ArtCatalog` (~650) serve `hd` only when `facings == 8`. The rebuilt Shadow units
  therefore get in-game hi-def for the first time (intended by the owner decision). Resolves.
- `g10.anim_board` pose table (`batch_art.cache_unit` ~236): columns found by name (`hit`, `flight`, `gunship`,
  `run_0`, `run_3`, `die_0..2`), plus the ANIM12 sets `a12` / `a12n` by name (`walk_0..5`, `run_0..5`, `idle`,
  `idle_0`, `idle_1`, `fire`, `fire_s`, each with `_nvg_down`). The rebuilt entries keep the old frame names in their
  old order and append the new ones, so every name resolves. 14 `g12_fit` soldiers and 6 `g12_anim` vehicles carry
  `anim_board`.
- `nvg_offset` (10 on all 14 soldiers): used as `column + nvg` for the old columns (`coalition_pose` last line). The
  old columns keep their order (plain 0..9, goggles-down 10..19), so the offset still holds; the appended ANIM12
  columns are looked up by name, not by offset. Resolves.
- Spin layer: `BatchArt.spin12_of` copies the entry's `facings` into the layer spec and picks the row with
  `unit_sheet_row(row, facings)`; the rebuilt layer has 8 rows and the entry says 8. Resolves.
- Squad sheets: `G5Art.squad_sheet` returns `alive_sheets[n]` (`{file, mask}`), drawn with the entry's `facings`. Resolves.

### Problems found (not fixed: runtime / other files)

1. Icons of `g12_anim` units stay old. `ArtCatalog._merge_g5` takes `g12_anim` only for `vehicles`; an `icons` entry
   from `g12_anim` is added only when no earlier group has one, and 23 of the 24 have one from `g10_coalition` (1 from
   `g71_defences`). Only the 6 in `g12_wrecks.NO_ICON` get a new icon. Fix (orchestrator): add `"icons"` to the
   `g12_anim` branch of `_merge_g5`, or add the 18 ids to `g12_wrecks.gd` `NO_ICON`. (`RB.put` already writes the
   icon into the `g12_anim` output, which therefore gains an `icons` section and `icons/` folder.)
2. `g12_anim.gd` clears only `units/*.png` before saving, so stale `icons/*.png` would stay; harmless while the
   catalog ignores them.
3. (Fixed) the `.plan/s12/base/` dependency: see step 2.
4. Old frame `fire` is posed with a baked flash; the runtime may also draw its own flash at `anim61.muzzle` in that
   legacy frame (possible double flash). Not verified in game.
5. Rows 1 and 5 are three-quarter views (`V7.row_yaw` twist 0.36 rad, orchestrator `rb.rows8`); old pictures show those
   rows head-on, so the strips differ there by design.

## Units of this lane

References: THeMIS flyer https://products-webfiles.edgegroup.ae/s3fs-public/2025-02/milrem-themis-combat-with-rws-flyer-en.pdf,
https://milremrobotics.com/themis-family, https://en.wikipedia.org/wiki/THeMIS, https://en.wikipedia.org/wiki/Uran-9
(two web searches by `rb_core`, no fetches).

- `a_ugv`: THeMIS Combat with a 30 mm RWS and sensor mast, olive. Differs from the old picture: three-quarter rows 1 / 5,
  darker olive, size 0.84..1.47 of old. Weak: the 2x detail is thin; the tracks read dark.
- `g71_ugv_mg`: THeMIS with a 12.7 mm RWS behind a gun shield, ammunition rack on the rear deck, green olive (now
  sampled from the old picture; it was tan). Size 0.83..1.44 of old. Weak: as `a_ugv`.
