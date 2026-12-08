# rbfix12: close-out fixes to the rebuilt units (2026-12-06)

Nine fixes to the units rebuilt from models in REBUILD12. Three agents worked on it (rbfix12, rbfix12b, rbfix12c).
Code changed: `tools/art/g12_rb.gd`, `g12_rb_armor_models.gd`, `g12_rb_core_models.gd`, `g12_rb_walk_models.gd`,
`g12_rb_xair_models.gd`, `g12_rb_inf.gd`, `tools/art/g12_anim.gd`. Nothing under `assets/` was written. Every build
went to scratch. The live art changes only when the orchestrator regenerates `g12_fit` and `g12_anim`.

Pixel numbers are at 1x unless the text says hi-def. Rows are the eight facing rows, counted from 0. Rows 3 and 7 are
the side views.

## Final scratch builds

| What | Folder | Build line | Checks (`bash .plan/s12/tmp/orch/rb_check.sh <dir> vehicle\|figure`) |
|---|---|---|---|
| 17 vehicles | `.plan/s12/tmp/rbfix12/b1` | `RB_RUN ids=17 ok=17 fail=0`, no `RB_EDGE` | see below |
| silent rotor | `.plan/s12/tmp/rbfix12/s3` | `RB_RUN ids=1 ok=1 fail=0`, no `RB_EDGE` | see below |
| 40 Shadow soldiers | `.plan/s12/tmp/rbfix12/f1` | `RB_RUN ids=40 ok=40 fail=0`, no `RB_EDGE` | see below |

The 17 vehicles are x_shock_truck, x_recovery_truck, x_ghost_drone_carrier, x_captured_tank, x_refit_ifv,
a_laser_tank, g71_hunter_tank, a_mlrs, g8_b_cargo_carrier, a_ugv, g71_ugv_mg, m_colossus, x_exo_mule, x_patrol_boat,
x_river_ghost, x_smuggler_boat and x_mini_sub. The 40 soldier ids are listed in
`.plan/s12/tmp/rbfix12b/inf_ids.txt`.

```
b1  [g12_fit --default]  ANIM12_CHECK group=g12_fit units=7 ok=7 skip=0 unarmed=1 fail=0
b1  [g12_fit --hd]       HD12_CHECK group=g12_fit units=7 ok=7 skip=0 upscaled=0 fail=0
b1  [g12_fit --motion]   MOTION12_CHECK group=g12_fit units=7 ok=7 fail=0 walker=1 wheeled=0 tracked=6 spin=0 armed=6
b1  [g12_anim --default] ANIM12_CHECK group=g12_anim units=10 ok=10 skip=0 unarmed=1 fail=0
b1  [g12_anim --hd]      HD12_CHECK group=g12_anim units=10 ok=10 skip=0 upscaled=0 fail=0
b1  [g12_anim --motion]  MOTION12_CHECK group=g12_anim units=10 ok=10 fail=0 walker=1 wheeled=3 tracked=2 spin=0 armed=9
s3  [g12_anim --default] ANIM12_CHECK group=g12_anim units=1 ok=1 skip=0 unarmed=0 fail=0
s3  [g12_anim --hd]      HD12_CHECK group=g12_anim units=1 ok=1 skip=0 upscaled=0 fail=0
s3  [g12_anim --motion]  MOTION12_CHECK group=g12_anim units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1
f1  [g12_fit --infantry] ANIM12_CHECK_INF group=g12_fit units=40 ok=40 skip=0 fail=0
f1  [g12_fit --hd]       HD12_CHECK group=g12_fit units=40 ok=40 skip=0 upscaled=0 fail=0
```

Logs: `.plan/s12/tmp/rbfix12b/b1.log`, `b1_check.txt`, `s3.log`, `f1.log`, `f1_check.txt`. The s3 checks were run
again on 2026-12-06 (`.plan/s12/tmp/rbfix12c/s3_check.txt`).

## 1. Wheels and tracks of units drawn larger or smaller than their model

**Problem.** A unit drawn at `scale` times its model had its wheel and track motion recorded in the model's own
metres. A truck drawn at 0.82 turned its wheels for the unscaled distance, so it slid over the ground.

**Change.** In `g12_rb.gd` (`motion()` and `_mesh`), the model is still posed in its own metres. The record is now in
metres as drawn: track `pitch_m` times scale, `roll.wheel_r_m` times scale, walker stride and foot positions times
scale, and `motion12.drawn_scale` is recorded. `move12_tile` is now 4 / (cycle length x scale).

| Unit | Scale | Recorded (live -> new) | `move12_tile` (live -> new) |
|---|---|---|---|
| x_shock_truck, x_recovery_truck, x_ghost_drone_carrier | 0.82 | wheel_r_m 0.6 -> 0.492 | 3.1831 -> 3.8818 |
| x_captured_tank | 1.3 | track pitch_m 0.224 -> 0.2912 | 5.9524 -> 4.5788 |
| x_refit_ifv | 1.09 | track pitch_m 0.255 -> 0.278 | 5.2288 -> 4.797 |

The numbers were read from the b1 manifest and the live `assets/art/g12_anim/manifest.json`. The cells did not change
(88x72, 86x70, 88x74, 114x86, 92x70). x_stealth_apc is drawn at 1.0, so it did not change. Aircraft have no ground
motion. MOTION12 passes on b1.

## 2. Shadow soldiers too dark; ace numbers

**Problem.** The Shadow soldiers were much darker than the other factions' soldiers. The cause was that
`g12_rb_inf.gd` used dark base colours (luminance 36 to 57), and `C.ramp` only multiplies them, so even the lit side
stayed near 50.

**Change.** A local `_ramp(base)` in `g12_rb_inf.gd` replaces all 116 `C.ramp` calls. A base darker than luminance 78
gets a mid tone of 0.5 Y + 39 in the same hue. The lit and glint tones are 36 and 66 above the mid tone. The shade and
deep tones are 0.8 and 0.6 of it. Brighter colours keep `C.ramp`.

**Numbers.** Idle frame, all 8 rows, opaque pixels (`python .plan/s12/tmp/rbfix12/meas_inf.py`):

| | median luminance | 90th percentile |
|---|---|---|
| Shadow, 40 soldiers, before | 33.4 | 89.4 |
| Shadow, 40 soldiers, after | 52.5 (per unit 44.3 x_officer to 56.2 x_ghost_mk1) | 110.4 |
| Human A | 62.8 | 122.2 |
| Human B | 59.9 | 124.2 |

The Shadow soldiers are still the darkest faction.

**Ace numbers.** Each ace now carries a gold 3x5 digit, 1 to 9 (`DIGIT` table and `_digit()`). The digit uses 1 px
strokes at 1x and 2 px strokes on the hi-def sheet (6x10 px). A 2 px stroke at 1x is not possible: the torso at 1x is
about 5x4 px, and a digit with 2 px strokes needs at least 5x7 px. Where the digit appears:

- front rows (0 to 2): on the chest;
- rear rows (4 to 6): on the back of the pack;
- side rows: none.

The old table in `g10_coalition.gd` was mirrored: its 2 drew as a 5.

**Front rows.** The rifle held across the chest hides the lower half of the digit. We measured how much of each digit
shows, using `python .plan/s12/tmp/rbfix12c/meas_digit.py`. The count is gold pixels shown against the digit's own
pixel count, taken over every frame except hit and die, on the given rows, for x_ghost_ace_05 and x_ghost_ace_08:

| | 1x shown | hi-def shown | frame-rows whole (of 300) |
|---|---|---|---|
| front rows, as built (chest centre, hip + 2.9) | 43% | 38% | 8 at 1x, 0 hi-def |
| front rows, test: top of the chest (hip + 4.4), 1 px strokes on hi-def | 52% | 41% | 10 at 1x, 16 hi-def |
| rear rows, as built | 99% | 80% | 296 at 1x, 67 hi-def |

The test did not show the digit whole, so it was undone. `g12_rb_inf.gd` is byte-identical to the source of the f1
build, and the test build differs from f1 only in rows 0 to 2. These are the reasons no small move works:

- **The digit fills the torso.** It is 5 figure units tall, and the torso from hip to shoulder is about 5.6 units.
- **The chest is covered.** In most frames the forearm and hands holding the rifle cross the chest. In the fire
  frames the rifle is shouldered and pointed at the viewer.
- **The shoulder and the side of the helmet are too small.** The shoulder and the side of the helmet were judged by
  size, not tested. At 1x each is narrower than the 3 px digit.
- **The helmet front would cover the visor.** The visor is one of the things that tells the aces apart.

The test pictures are `.plan/s12/tmp/rbfix12c/t1_cmp.png` and `ace05_before.png`.

## 3. Colossus muzzle flash too small

**Problem.** The in-game flash was not the cause: m_colossus fires `g6_core_cannon`, with flash 10, the same as the
tanks. The small flash was the one drawn in the sheet.

**Change.** `g12_rb_walk_models.gd` now draws the Colossus flash as `min(flash, 2.0) * 0.95` on its own part. It was
`min(flash, 1.2) * 0.75`. The cell is set to auto so the flash is not cut: 108x92 (pivot 54,66) -> 126x94 (pivot
66,66). The cell change is declared in `rebuilt12.cell.was`, and `scale_note` says why.

**Numbers.** The b1 picture `.plan/s12/tmp/rbfix12b/v_walk.png` shows a cyan flash about 14 px long at 1x. The tanks'
flashes are 10 to 15 px.

We also counted pixels that are bright in `fire12_0` but not in idle, mean per row
(`.plan/s12/tmp/rbfix12c/meas_flash2.py`). Here bright means luminance 170 or more, or orange. The counts:

- m_colossus: live 47, new 122;
- g71_hunter_tank: 13;
- x_captured_tank: 14.

This count includes every light that comes on in the shot, not only the flash. It shows that the shot frame grew.
It does not measure the size of the flash.

## 4. Exo mule knees

**Problem.** The knees were drawn the wrong way round. The LS3 legged robot (2012 photo, Wikimedia; crop
`.plan/s12/tmp/rbfix12/ls3_legs.png`) has its front knees pointing forward and its hind knees pointing back. The model
had them the other way.

**Change.** In `g12_rb_walk_models.gd`, the front knee start is hip + sf x 0.34, and `knee_hint` is +sf.

**Check.** We zoomed the hi-def idle frame, rows 3 and 7, in b1 (`.plan/s12/tmp/rbfix12c/mule_hd_idle.png`; the head
and gun are at the front). In both rows the front knees point forward and the hind knees point back. MOTION12 walker
passes on b1.

## 5. Tracked hulls did not rock

**Problem.** In move12 the hull ends moved 0.3 to 1.2 px, which reads as no rocking.

**Change.**
- `g12_rb.gd`: `ROCK_PX` 2.4, `ROCK_BOUNCE` 0.07 m, `ROCK_ROLL` 0.012. `rock_amp(ctx)` sets the peak hull pitch so
  the hull end moves about 2.4 px. Tracked move12 frames pass hull pitch, roll and bounce to the model. The
  whole-body pitch and lift stay at zero, so the tracks stay on the ground.
- `g12_rb_armor_models.gd` (`_hull`): applies them about the suspension.
- `g12_rb_core_models.gd`: the two small UGVs pitch about the track end that stays on the ground (UNITS `rock` 0.65).

**Numbers.** Hull end displacement against `move12_0`, side rows 3 / 7, in px
(`python .plan/s12/tmp/rbfix12b/meas_rock2.py`). Before, the live units moved 0.3 to 1.2 px.

| Unit | Row 3 | Row 7 |
|---|---|---|
| a_laser_tank | 2.0 | 2.0 |
| g71_hunter_tank | 2.0 | 1.9 |
| a_mlrs | 1.4 | 2.0 |
| g8_b_cargo_carrier | 1.5 | 1.8 |
| a_ugv | 3.0 | 3.2 |
| g71_ugv_mg | 2.1 | 1.9 |
| x_captured_tank | 2.7 | 2.6 |
| x_refit_ifv | 2.3 | 1.8 |

Picture: `.plan/s12/tmp/rbfix12b/rock.png`. The cells did not change.

## 6. Old command icons left behind by a `g12_anim` regenerate

**Problem.** `g12_anim.gd` removed only `units/*.png` before saving, so old command icons stayed in `icons/`.

**Change.** `_clear_icons(dir)` now runs before `GEN.save`. It reads the old manifest's `icons` map and removes only
the `icons/<file>.png` files that map lists. It skips any file that another `assets/art/*/manifest.json` names as
`g12_anim/icons/<file>`. It prints `G12_ANIM cleared <n> old icons`. Today no other manifest names `g12_anim/icons/`,
and all 24 icons belong to `g12_anim`.

Parse-checked only. Not run, as briefed. It first runs at the next `g12_anim` regenerate.

## 7. References for the soldiers' kit

The reference strings in `g12_rb_inf.gd` now cite pages opened on 2026-12-06. Each one says which parts came from the
old picture instead.

| Reference | Page | What the page gave |
|---|---|---|
| R_EXO, R_HULC | Powered exoskeleton | Lists HULC and TALOS; no build details |
| R_NVG, R_QUAD, R_LASER | Night-vision device | Helmet mounts, panoramic tubes, GPNVG-18 at 97 degrees, IR laser seen only through an NVD. The flip-up mount and the green beam come from the old picture. |
| R_RPG | RPG-7 | 40 mm tube, 950 mm, 85 mm warhead sticking out of the tube |
| R_GHILLIE | Ghillie suit | Loose burlap strips over a net |
| R_SAT | AN/PRC-117 | Manpack radio with a SATCOM antenna, 3.7 to 5.4 kg |
| R_EW | Thor III | Counter-RCIED jammer carried on backpacks |
| R_PMC | Private military company | Photos only. The kit look comes from the old picture. |
| R_MED | Combat medic | Aid bag; red cross often not worn |

All pages are on en.wikipedia.org. The smuggler boat's "general reference" line in `g12_rb_walk_models.gd` was
replaced. No "pages not fetched" note is left in `tools/art/g12_rb*.gd`.

## 8. Shadow boats drawn larger

**Problem.** The Shadow boats and the mini submarine were drawn at about 5.5 m, while the real craft are 12 to 29 m.

**Change.** In `g12_rb_walk_models.gd` the boats get new scales and cells, all set to auto. The cells are declared in
`rebuilt12.cell.was`, and `scale_note` gives the reasoning.

| Unit | Taken as | Scale | Cell was -> now (pivot) |
|---|---|---|---|
| x_patrol_boat | Mark VI patrol boat, 26 m | 1.43 | 80x64 -> 108x74 (53,54) |
| x_river_ghost | 15 m fast attack craft (an assumption) | 1.32 | 80x64 -> 98x72 (49,54) |
| x_smuggler_boat | go-fast, 12.5 m | 1.19 | 80x64 -> 94x70 (48,54) |
| x_mini_sub | Ghadir, 29 m | 1.64 | 80x64 -> 114x76 (56,54) |

All cells are 128 px or less.

**Broadside length in px.** This is the longest idle row, which is row 3 or 7
(`python .plan/s12/tmp/rbfix12c/meas_boats2.py .plan/s12/tmp/rbfix12/b1/g12_anim`):

| Shadow unit | live | b1 |
|---|---|---|
| x_patrol_boat | 62 | 87 |
| x_river_ghost | 60 | 78 |
| x_smuggler_boat | 62 | 73 |
| x_mini_sub | 57 | 92 |

| Other factions | px |
|---|---|
| m_hydro_skiff | 56 |
| a_patrol_boat | 60 |
| b_river_gunboat | 66 |
| m_amphib_crawler | 70 |
| a_landing_craft | 76 |
| b_barge_carrier | 88 |
| a_aa_frigate | 98 |
| b_monitor | 112 |
| a_destroyer | 116 |

The Shadow patrol boat is now as long as the barge carrier. The mini submarine sits between the barge carrier and the
AA frigate. The smuggler and the river ghost sit between the amphibious crawler and the barge carrier. All four are
shorter than the frigate, the monitor and the destroyer. Side by side: `.plan/s12/tmp/rbfix12c/boats_row3.png`.

**The boats are longer than planned.** The scales were meant to follow the other factions' boats: drawn length about
4.0 x L^0.21 m, which is about 78 / 69 / 67 / 80 px. The measured lengths are 5 to 12 px (7 to 15%) longer. The
reason is that the scale was worked out from the model hull length, while the picture also includes the outline, the
stern gear and the submarine's tail fin. The live pictures were already about 0.7 m longer than their models in the
same way.

To match the rule exactly, the scales would be about 1.28 / 1.17 / 1.09 / 1.42. They were not changed, because the
brief asked only for a measurement. The `scale_note` lengths (8.0, 7.1, 6.9, 8.2 m) are the model hull lengths, not
the picture lengths.

**Fixed after the lane (orchestrator, 2026-12-06).** The scales in `g12_rb_walk_models.gd` are now 1.28 / 1.17 / 1.09 /
1.42, and each `scale_note` says the length was measured on the whole picture. Scratch build
`.plan/s12/tmp/orch/boats1`: drawn 78 / 70 / 67 / 80 px against the rule's 78 / 69 / 67 / 80 px (within 1%), and the
animation, hi-def and motion checks pass for all four.

## 9. Silent rotor blades in the air

**Problem.** The airborne body frames drew solid blades on top of the spin layer.

**Change.** In `g12_rb_xair_models.gd` (`_sr`), the airborne body frames (no spin, landed 0.5 or less) draw only a
faint disc for the main rotor and the fan, with no blades. Landed frames keep the still blades. The spin layer did not
change.

**Numbers.** Semi-transparent dark blade pixels per frame, 8 rows: live 1030 to 1151, new 149 to 183 (idle 1088 ->
183).

**Side effect, fixed.** The reload12 frames had differed only by the blade angle, so ANIM12 failed: on row 3 the
reload12 frames were 0 px apart. Reload now shows:

- the bay doors cracking open;
- an ammunition cassette lowered out of each bay on its trapeze, one step per frame (1.4 m x ld);
- the chin gun swinging aft (0.95 PI x ld).

The cell is still 112x90. The build reports a size of 0.59 to 1.32 of the old picture (the guide is 0.6 to 1.5). The
low end is below the guide because the old picture's size included its turning blades. The checks pass.

## Also applied

The crew12 request `need` 835 (draw every alive-count crew sheet at hi-def too) is applied in `g12_rb.gd` `_figure`
and posted as `fact need.applied` (board seq 850). None of the 40 soldiers has alive sheets, so f1 is the same with
it.

## Not done

- **Front-row ace digits.** Fixed later by art12z (2026-12-08): the number now stands on a small plate above the
  helmet and shows whole in every frame and facing, 1x and hi-def ([art12z.md](art12z.md)).
- **1x digit strokes.** At 1x the digit strokes are 1 px.
- **Colossus flash.** It has no measured number of its own; the length is read off the picture (item 3).
- **Icon clearing.** `_clear_icons` in `g12_anim.gd` has not run yet (item 6).
- **Live art.** None of this is in the live art until `g12_fit` and `g12_anim` are regenerated. None of it was seen
  in the running game.
