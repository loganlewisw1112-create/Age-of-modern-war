# REBUILD12: the 55 picture-only units rebuilt as models

Owner decision, 2026-12-04, to the question "Should I rebuild the 55 picture-only units (Colossus and the Shadow
Coalition) as models, so they get real hi-def and jointed walks, even though that replaces approved art?":
**"Yes, rebuild them"**. This is the authority for replacing the approved pictures of these 55 units and for the
changed rule in `tools/art/anim12_check.gd` (a unit marked `rebuilt12` no longer has to keep its old idle picture; it
must meet the rebuilt-unit rules below instead). Nothing else about the checks is relaxed.

Second owner decision, 2026-12-04, to "Should I give the rebuilt Shadow Coalition units eight facings and in-game
hi-def, updating those three tests to match?": **"Yes, eight facings"**. Every rebuilt unit therefore has eight
facing rows (`facings: 8`), including the 37 Shadow Coalition units whose old sheets had four, and the tests that pin
the four-row layout for those ids (`tests/test_g10_content.gd`, `tests/test_anim12.gd`) are updated by the
orchestrator at integration. Agents do not edit tests.

Third owner decision, 2026-12-04, to "Should the Shadow soldiers stay at their current large size, or do you want the
whole faction (all 40) brought down to true scale as a follow-on?": **"all the shadow soldiers need to be brought down
to true scale as the folow up"**. The old Shadow Coalition soldier pictures are about 56 px tall; every other
faction's soldiers are about 22 px (1.8 m at 9.8 px per metre plus headgear). The 14 Shadow soldiers in this rebuild
are therefore drawn at true scale (each carries that `scale_note`), and the other 26 Shadow soldiers (art group
`g10_coalition`) are rebuilt at true scale in a follow-up lane, so the faction lands at one size.

## What changes and what does not

The units stay where they are: art groups `g12_fit` and `g12_anim`, the same manifest entry, the same file names.

| Kept exactly (from `.plan/s12/base/<group>/manifest.json`) | Replaced |
|---|---|
| cell `fw` x `fh`, `pivot` (unless the unit declares a larger cell: see "Larger cells") | every pixel of every frame, drawn from a model |
| eight facing rows (Shadow Coalition: eight now, four before) | |
| frame names and their order; ANIM12 / MOTION12 columns after the old ones | the `@2x` sheet: rendered from the model at twice the size (no `upscaled`) |
| `anim61` keys the runtime reads, 8 muzzle points, team mask sheet | spin layers, gait data, wheel / track data: produced by the model |
| `alive_sheets`, `squad_size`, `anim7`, `armband7` for crews and soldiers | |

Every rebuilt entry carries
`"rebuilt12": {"model": "<file>::<function>", "refs": ["<real machine or kit, with source URL>", ...], "scale_note": ""}`.

## The look (owner rules, all standing)

- Research first: real-world reference for the machine or kit the unit is, before drawing. Record what you used in
  `refs`. Look at the old picture (`g12_rb_preview.gd --old=<id>`) before modelling.
- Keep the unit recognisable: same role, same silhouette class, same palette family (sample the old picture's
  colours), team colour in about the same place.
- True scale: 9.8 px per metre, a soldier is 1.8 m = 18 px. The rebuilt unit fits the old cell (or declares a larger one, see "Larger cells") and stands where the
  old one stood (same ground contact, within 0.6 to 1.5 times the old picture's size; if a true-scale machine cannot
  fit, post `need` and say why in `scale_note`).
- Working mechanisms, visible: wheels with hubs that turn by distance travelled, track links that run, road wheels
  and suspension, legs with hip, knee and ankle that plant their feet (four legs: three feet down), barrels that
  recoil, rotors and fans on their own spin layer, hatches, ramps and bays that open in the frames that show them.
- Hi-def: more than flat boxes. Panel lines, hatches, optics, stowage, antennas, exhausts, weld and bolt lines at 2x.
- Placement: nothing overlaps, nothing floats, muzzle flashes sit on the muzzle, feet and wheels sit on the ground.

## Mesh models (vehicles, aircraft, boats, walkers)

A lane's file `tools/art/g12_rb_<lane>_models.gd`:

```gdscript
const M = preload("res://tools/art/g7_cn_mesh.gd")     # read-only kit: M.part, M.prism, M.dpoly, M.dline, M.dpx, M.sub
const L = preload("res://tools/art/g12_lib.gd")         # read-only kit: cylf, cylz, rod, ring_pt, rp
const UNITS := {
    "a_laser_tank": {"fn": "laser_tank", "kind": "track", "weapon": "gun", "muzzle": Vector3(3.4, 0.0, 1.9),
        "refs": ["..."], "scale_note": "",
        "frames": {"pulse": {"fire": 0.5, "flash": 1.0}}},   # poses for this unit's own old frame names
}
static func laser_tank(S: Array, T: Dictionary, a := {}) -> void: ...   # metres; x forward, y right, z up
```

`kind`: `track`, `wheel`, `walker4`, `walker2`, `heli`, `tilt`, `quad`, `fan`, `prop`, `jet`, `boat`, `sub`, `hover`.
The pose dictionary `a` uses the keys `tools/art/g12_roster.gd::_plan` produces (read that function; examples of
models that read them are in `g12_roster_models_veh.gd` and `g12_catalog_models.gd`), plus these state keys:

| key | meaning |
|---|---|
| `D` | metres travelled: wheels turn by `D / r`, track links move by `D` |
| `gait` | walk cycle phase 0..1; `tstep`, `turn_s` for a step-turn |
| `rec`, `flash`, `smoke`, `fire` | recoil travel 0..1, muzzle flash 0..1, smoke 0..1, firing phase 0..1 |
| `ld`, `reload` | reload phase 0..1 |
| `rot` | rotor / prop / fan angle in the body picture; `spin` (angle) with `spin_only: true` draws only the spinning part |
| `steer`, `turn` | -1..1 |
| `damaged` | 0..1: battle damage on the model (holes, scorch, bent parts) |
| `landed` | 1: on the ground, gear down, rotors stopped |
| `bay` | 0..1: ramp, doors or bay open (unload, release) |

Old frame names map to poses by default (`idle` {}, `move` / `move_b` / `track_#` D steps, `walk_#` / `walk_a` /
`walk_b` gait phases, `fire`, `recoil`, `damaged`, `bank_l` / `bank_r`, `landed` / `parked`, `unload`, `hit`,
`flight`, `dive`). A unit's own names (`gunship`, `pulse`, `release`, `scale`, `sling`, `sling_b`, `sling_hook`,
`trail`, `work`, ...) are given in its `frames` table: look at the old frame, then give the pose that shows the same thing.

Preview while modelling (works before the pipeline exists):

```
"$G" --headless --path . -s tools/art/g12_rb_preview.gd -- --lib=res://tools/art/g12_rb_<lane>_models.gd --fn=<fn> \
   "--out=<abs png>" --old=<unit id> [--pose=gait:0.25 --pose=gait:0.5 ...] [--rows=4] [--k=2] [--lift=<m>] [--zoom=2]
```

## Figures (soldiers and crews)

A lane's file `tools/art/g12_rb_<lane>.gd` draws on a canvas, as `g12_roster_models_inf.gd` does:

```gdscript
const UNITS := {"x_pmc_rifle": {"figure": true, "refs": ["..."], "scale_note": ""}}
static func draw(cv, id: String, k: int, frame: String, o: Vector2, opt := {}) -> void: ...
#   k: facing row; frame: every name in the baseline frame list; o: the pivot on this canvas
#   opt.hk: 1.0 or 2.0 (hi-def: the same figure drawn at twice the size); opt.alive: men still standing (crews)
```

The figure is jointed (hip, knee, ankle, shoulder, elbow, wrist, head), and every frame is posed, not shifted pixels.

## Pipeline (lane `rb_core`)

- `tools/art/g12_rb.gd`: loads the lane files that exist, and for one id builds the whole entry: sheet, team mask,
  `@2x` sheet and mask, old frames, ANIM12 and MOTION12 columns, spin layer, `anim61`, muzzle points, `rebuilt12`.
- `tools/art/g12_rb_run.gd -- --ids=<a,b> "--out=<abs dir>"`: writes `<out>/<group>/manifest.json` and pictures for
  just those ids, plus old-beside-new strips. Lanes use only this; **lanes never write under `assets/`**.
- `g12_fit.gd` and `g12_anim.gd` build an id from the model only when it is in `g12_rb.gd::LIVE`. The orchestrator
  fills `LIVE` at integration. Until then a plain regenerate gives the old pictures.
- Every rebuilt sheet has eight rows, drawn at `V7.row_yaw(k)` like every other model-built unit. A unit whose old
  sheet had four rows gets `facings: 8`; the check compares new row r with old row `((r + 1) >> 1) & 3`.

## Acceptance (per unit, on a scratch build)

```
"$G" --headless --path . -s tools/art/anim12_check.gd -- --group=<g12_fit|g12_anim> "--dir=<out>/<group>" [--only=<id>] \
   [--infantry | --hd | --motion] ["--strip=<abs dir>"]
```

All four modes print `fail=0` for the lane's ids (vehicles: default, `--hd`, `--motion`; figures: `--infantry`, `--hd`).
The rebuilt-unit rules replace only the "idle frame unchanged" rule: `rebuilt12.model` and `refs` present, real `hd`,
the idle frame is a new picture, the unit stands where the old one stood at about the old size, and every old frame is
drawn on every row. Then the lane looks at its own strips, old beside new, and writes `docs/g12/anim12/rb_<lane>.md`:
per unit the references used, what differs from the old picture, and what is still weak.

## Integration (orchestrator, 2026-12-05)

All 81 units are live: `tools/art/g12_rb.gd::LIVE` lists the 12 vehicles and 19 figures of `g12_fit`, the 24 vehicles
of `g12_anim` and the 26 `g10_coalition` soldiers (written into `g12_fit`). The build reads only the tracked
`tools/art/g12_rb_base.json` (81 units). Regenerate in this order: `g12_fit.gd`, `g12_anim.gd`, `g12_wrecks.gd`,
`muzzle7_gen.gd` (about 19 minutes in all).

Checks on the live art after the last regeneration: see `docs/g12/SLICE12_ANIMATION.md`, section REBUILD12.

Added to `tools/art/anim12_check.gd --infantry`: a rebuilt soldier's extra state sheets (Ghost Wing camouflage) must
load, be one frame on eight rows, be drawn on every row, and have a hi-def twin of twice the size. Proved to fail on a
sheet with one row blanked.

Tests changed, and why (each still guards what it guarded before):

| test | was | now, for a unit with `rebuilt12` |
|---|---|---|
| `test_g10_content` approved-art, cache, Ghost set | `facings == 4` | `facings == 8` (owner: "Yes, eight facings") |
| `test_g10_content::test_g10_four_facing_sheets_resolve_at_runtime` | exact cell of a four-row grid | a valid packed cell, visible pixels, a different facing at each of the four cameras |
| `test_anim12::test_slice6_sheets_are_sound` | four rows | eight rows |
| `test_animb61::test_every_vehicle_def_has_its_frames` | four-row authored atlas | eight-row atlas |
| `test_g10_content::test_g10_runtime_poses_follow_snapshot_state` | two exact beam colours present only in `fire` | `fire` has at least 20 more bright laser-green pixels than `idle` (the rebuilt figure has a green helmet lens in every pose; measured 41 against 7) |
| `test_anim12::test_tracked_frames_differ_and_keep_the_hull` | hull pixel-identical between wheel frames | hull outline within 2 px between wheel frames (the model rides on its suspension; measured 1 px) |

The last two go beyond the facing change the owner named; they were reported to the owner on 2026-12-05.

Runtime: `ArtCatalog._merge_g5` now also takes `icons` from `g12_anim`, so a rebuilt vehicle shows its own command icon.

Faults found at integration and fixed:

- Team colour missing on `a_ugv`, `g71_ugv_mg`, `g71_hunter_tank`, `x_stealth_transport` (`test_art` caught it): team
  panels added to the four models.
- Rotor spin layer: `g12_rb.gd::spin_img` baked the faint rotor disc over the body at alpha 225, which painted a pale
  copy of the fuselage over every rebuilt rotorcraft in the game. Over the body only the solid blades and hub are kept
  now, as `g12_roster.gd` does. Seen in the running game, not by any check.
- Two shadows under the six Shadow aircraft (`x_stealth_transport`, `x_silent_rotor`, `x_patron_cas`,
  `x_stealth_drone`, `x_shock_drone`, `x_recon_drone`). The old pictures carried their ground shadow inside the cell
  and the rebuild copied that. The game lifts every aircraft off the ground and draws a shadow at its ground point, so
  the shadow in the cell was lifted with the sprite and hung in the air above the game's own blob. These six now ask
  for `"shadow_sheet": true` (and `"off": [0, 0]`): no shadow in the cell, an eight-facing ground shadow sheet like the
  other factions' aircraft, drawn by the game under the aircraft. Their size against the old picture reads smaller in
  height because the old picture's height included its shadow (said in each `scale_note`). Seen in the running game,
  not by any check.

## Larger cells (owner decision, 2026-12-05)

The old cells clipped some old pictures and forced their rebuilds to shrink (Shadow tiltrotor, strike jet and
helicopter stood at 0.56 to 0.91 of the old pictures, the captured tank at 0.65, the refit IFV at 0.64). The owner was
asked "Should I let rebuilt units that were clipped or shrunk use a larger cell so they appear at full size?" and
answered **"Yes, larger cells"**. That is the authority for relaxing the "cell or pivot changed" rule below; nothing
else about the rule changed.

How it works:

- A model entry asks for it with `"cell": "auto"` (or `[min w, min h]`). `g12_rb.gd::_grow` draws every frame on
  every facing, the spin layer and the aircraft ground shadow on a wide canvas and sets the cell to their bounding box
  plus 3 px, never smaller than the old cell, even in both sizes. The pivot moves with the cell, so the model keeps its
  place relative to the pivot. The frame list does not change (the frame budget still goes by the old cell width).
- The manifest entry records it: `rebuilt12.cell = {"was": [old fw, old fh, old pivot x, old pivot y], "by": ...}`.
- `anim12_check.gd::_larger_cell` passes a changed cell only when the entry is rebuilt, `rebuilt12.cell.was` is the
  baseline cell and pivot, the new cell is not smaller in either direction, and `rebuilt12.scale_note` says what size
  the unit is drawn at. Old and new pictures are then compared by their place relative to the pivot. A cell change
  without the declaration, or with a wrong `was`, still fails (proved on copies of a real build with the declaration
  removed and with a wrong old cell).

The sizes are the orchestrator's reading of "full size", not the owner's words: heavy ground vehicles at 0.82 of true
size (what the other factions' tanks are drawn at), aircraft at 0.56 (what the other factions' helicopters are drawn
at; the tiltrotor at 0.4 so its cell stays within 128 px), light vehicles at true size. Units that were only cut at
the cell edge keep their size and get a cell that holds them.

| Unit | Cell was | Cell now | Drawn at (was) |
|---|---|---|---|
| `x_stealth_transport` | 80x64 | 124x96 | 0.4 of true size (0.24) |
| `x_silent_rotor` | 80x64 | 112x90 | 0.56 (0.37) |
| `x_patron_cas` | 80x64 | 120x98 | 0.56 (0.36) |
| `x_captured_tank` | 80x64 | 114x86 | 0.82 of a T-72 (0.63) |
| `x_refit_ifv` | 80x64 | 92x70 | 0.82 of a BMP-2 (0.75) |
| `x_shock_truck`, `x_recovery_truck`, `x_ghost_drone_carrier` | 80x64 | 88x72, 86x70, 88x74 | 0.82 of a Ural-4320 (0.78) |
| `x_stealth_apc` | 80x64 | 86x72 | true size (0.94) |
| `x_technical_mg`, `_aa`, `_mortar`, `_recoilless`, `_rocket` | 80x64 | 82x70 (recoilless 84x70) | true size (same) |
| `a_ugv` | 48x40 | 70x58 | true size (same) |
| `g71_ugv_mg` | 48x38 | 58x50 | true size (same) |
| `a_g71_conductor` | 97x79 | 118x88 | 0.6 (same) |
| `a_g71_maint_drone` | 54x46 | 54x50 | true size (same) |

Not changed: every unit that already stood at the old picture's size. Drawing all vehicles of all factions at one true
scale is a game-wide change outside this rebuild. The Shadow boats and the mini submarine were first left at about
5.5 m, as in the old pictures. They were enlarged on 2026-12-06: see "Close-out fixes" below.

## Close-out fixes (2026-12-06, lane rbfix12)

All nine fixes, with their numbers and check lines, are in `docs/g12/close12/rbfix12.md`. This section records the
ones that change a rule or a cell in this contract. The scratch builds are `.plan/s12/tmp/rbfix12/b1` (17 vehicles),
`s3` (x_silent_rotor) and `f1` (40 soldiers), and all checks give `fail=0`.

**Motion record in drawn metres.** A unit drawn at `scale` times its model is still posed in the model's own metres.
Its MOTION12 record is now in metres as drawn, which `g12_rb.gd` (`motion()`, `_mesh`) writes:

- track `pitch_m`, `roll.wheel_r_m`, walker `stride_m` and the foot positions are multiplied by the scale;
- `motion12.drawn_scale` is recorded;
- `move12_tile` = 4 / (cycle length x scale).

Before, a truck drawn at 0.82 turned its wheels for the unscaled distance and slid.

| Unit | Scale | Recorded (was -> now) | `move12_tile` (was -> now) |
|---|---|---|---|
| `x_shock_truck`, `x_recovery_truck`, `x_ghost_drone_carrier` | 0.82 | wheel_r_m 0.6 -> 0.492 | 3.1831 -> 3.8818 |
| `x_captured_tank` | 1.3 | track pitch_m 0.224 -> 0.2912 | 5.9524 -> 4.5788 |
| `x_refit_ifv` | 1.09 | track pitch_m 0.255 -> 0.278 | 5.2288 -> 4.797 |

Their cells did not change.

**Hull rock.** In move12, a tracked unit's hull now pitches and rolls on its suspension, and the tracks stay on the
ground. `g12_rb.gd` sets the peak hull pitch with `ROCK_PX` 2.4 (hull end travel in px at 1x), `ROCK_BOUNCE` 0.07 m
and `ROCK_ROLL` 0.012. `g12_rb_armor_models.gd` applies it in `_hull`. In `g12_rb_core_models.gd`, the two UGVs pitch
about the track end that stays on the ground.

Hull end travel measured on b1, side rows 3 / 7 (the live art moved 0.3 to 1.2 px):

| Unit | Row 3 | Row 7 |
|---|---|---|
| `a_laser_tank` | 2.0 | 2.0 |
| `g71_hunter_tank` | 2.0 | 1.9 |
| `a_mlrs` | 1.4 | 2.0 |
| `g8_b_cargo_carrier` | 1.5 | 1.8 |
| `a_ugv` | 3.0 | 3.2 |
| `g71_ugv_mg` | 2.1 | 1.9 |
| `x_captured_tank` | 2.7 | 2.6 |
| `x_refit_ifv` | 2.3 | 1.8 |

The range is 1.4 to 3.2 px. The cells did not change.

**Shadow boats and mini submarine.** They are now drawn larger, under the same larger-cell rule (`"cell": "auto"`,
`rebuilt12.cell.was` declared, `scale_note` set). The scale follows the other factions' boats: drawn length about
4.0 x L^0.21 m for a craft L metres long.

| Unit | Taken as | Scale | Cell was | Cell now (pivot) | Broadside px, was -> now |
|---|---|---|---|---|---|
| `x_patrol_boat` | Mark VI, 26 m | 1.28 | 80x64 | 98x72 (48,54) | 62 -> 78 |
| `x_river_ghost` | 15 m fast attack craft (an assumption) | 1.17 | 80x64 | 86x70 (43,54) | 60 -> 70 |
| `x_smuggler_boat` | go-fast, 12.5 m | 1.09 | 80x64 | 88x68 (44,54) | 62 -> 67 |
| `x_mini_sub` | Ghadir, 29 m | 1.42 | 80x64 | 100x72 (49,54) | 57 -> 80 |

For comparison, the other factions' boats measure:

| Unit | Broadside px |
|---|---|
| `m_hydro_skiff` | 56 |
| `a_patrol_boat` | 60 |
| `b_river_gunboat` | 66 |
| `m_amphib_crawler` | 70 |
| `a_landing_craft` | 76 |
| `b_barge_carrier` | 88 |
| `a_aa_frigate` | 98 |
| `b_monitor` | 112 |
| `a_destroyer` | 116 |

The scales are measured on the whole picture, outline and stern gear included, as the other factions' boats were.
Drawn lengths 78 / 70 / 67 / 80 px against the rule's 78 / 69 / 67 / 80 px (scratch build
`.plan/s12/tmp/orch/boats1`; the first scales, taken from hull length alone, came out 7 to 15% long).

**Colossus cell.** The in-sheet muzzle flash of `m_colossus` was enlarged to match the tanks', and its cell grew so the
flash is not cut:

| Unit | Cell was | Cell now | Drawn at |
|---|---|---|---|
| `m_colossus` | 108x92, pivot 54,66 | 126x94, pivot 66,66 | same size as before |

The cell is declared in `rebuilt12.cell.was`, and `scale_note` says why.
