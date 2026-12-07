# Helipad homes, Vanta size, Overlord landing spot (heli12)

Owner picks (G12 close-out, items 3 and 4):
- (3) a small helipad is home to ONE helicopter, and only one can be built for it;
- (4) the Vanta is drawn about 6% smaller so it fits its 15 m roof deck, and the Overlord (19.6 m) gets a larger landing
  area at its home.

Four agents did this lane: heli12 (rules and the Vanta A drawing), heli12b (lost to a dropped connection, no changes),
heli12c (Vanta B, the landing spot, the art regeneration, test_heli12), heli12d (test results, the two needs below, this
write-up).

## (3) A pad is home only to craft that fit on it

Rule: a pad gives a home slot to a craft only when that craft fits beside the craft already homed there. "Fits" is the
room rule air12 made for parking: craft side by side stand at least the larger one's size apart (never under 0.9 tile),
and the row, centred on the pad, stays inside the pad. Sizes are the drawn sizes in `rules.g5_air.size_m`.

What that gives:

| Pad | Width | Home to |
|---|---|---|
| Human A Helipad (`a_helipad`) | 8 m | one helicopter (7 m), or two Loyal Wingman drones (2.1 m) |
| Human B Helipad (`b_helipad`) | 12 m | one Gunship (7.7 m) or one Heavy-Lift (9.6 m) |
| Airfield / Aerodrome base pads | 8 m | one helicopter |
| FARP, forward helipads | | no homes (visitors only, unchanged) |

- Production: `Airfield.can_produce` counts free homes by room (`Airfield.homes_free`), minus pad craft already queued.
  A Helipad with one helicopter refuses a second one with `no_free_pad` in the production queue. The build button
  asks the same check (`presentation/hud/hud.gd` train buttons call `w.preview_command` with `queue_unit`, which runs
  `production.gd` and `Airfield.can_produce`): it is disabled and its tooltip ends "Unavailable: <craft>: no_free_pad."
  (read in the code, not seen on screen).
- Homes: `Airfield.bind_home` only takes a slot that passes `Airfield.home_fits`. A craft made anyway (scenario, script)
  next to a full pad gets no home.
- Rebase: a pad craft cannot rebase to a pad with no room left for it ("No free hangar or pad there.").
- `Airfield.free_slots` still reports the raw slot count (a Helipad still has 2 slots); only the room check changed.
- Loyal Wingman drones on the Last Protocol start appear a few ticks after the helicopters. With a helicopter homed on an
  8 m pad, a drone does not fit beside it, so the drones now get no home on a helicopter's pad. They fly with no home
  and refuel and rearm as visitors on any free pad, as before. Two drones alone on a Helipad still share it.
- The fix12 pad-mate rule (`Air._mate_holds71`) is kept. It now only matters for saves made before this change, where
  two craft were already homed on one small pad. A visitor standing on a craft's home pad still makes the home craft
  wait beside it (AIRFIX71, unchanged).
- Before, a new craft that did not fit beside its pad-mate kept its home slot and set down beside the pad
  (air12's `Air.home_room`). That branch is gone: such a craft now never gets the slot.

Code: `sim/systems/airfield.gd` (section HELI12: `row_x`, `row_fits`, `size_tiles`, `home_fits`, `homes_free`,
`_homes_free_of`; `bind_home`, `can_produce`), `sim/systems/air.gd` (row math moved to Airfield, `home_room` removed,
rebase check).

## (4) Vanta drawn at 0.93

| | Before | Now |
|---|---|---|
| Vanta A (Human A finish) | 15.5 m across | 14.3 m |
| Vanta B (Human B finish) | 16.0 m across | 14.9 m |
| Roof deck of the Sentinel barracks | 15.0 x 7.0 m | unchanged |

Measured as the widest outline across the 8 facings of the landed frame, 11.3 px per m.
- Art: `tools/art/g7_vanta.gd` scales every Vanta A scene (all 48 loadout sheets, frames and wreck) by 0.93 about the
  ground point; `tools/art/g12_rb_air8_models.gd` gives `cn_vanta_b` scale 0.93 (built by `tools/art/g12_fit.gd`).
- Wrecks: the Vanta wrecks in `assets/art/g12_wrecks` are made from the live sheets. `tools/art/g12_wrecks.gd` got an
  `--only=<ids>` run that rebuilds just those wrecks and merges them into the group; it was run for the two Vantas only.
- Sim: hardpoint mounts in `content/g7/defs_g7_vanta.json` times 0.93 (nose 5.6 -> 5.21 m forward, side 1.75 -> 1.63 m
  out, rear -6.0 -> -5.58 m), so shots leave from the smaller drawing; `rules.g5_air.size_m` 14.3 and 14.9.
- The landing square stays 4 x 4 (16 m): the Vanta is still wider than a 3 x 3 (12 m) helipad and never takes one.

## (4) Overlord landing spot at the Airfield

- `a_airfield` has `vtol_spot: 5`: a 5 x 5 tile (20 m) landing spot beside the 8 m base, on the side away from the apron
  and the runways (`Airfield.layout_for(...).spot`, `Airfield.spot`). It has no cells of its own, like the runways.
  Placement refuses a site whose spot is off the map or not open ground ("No room for the landing spot here.").
- A craft homed at that Airfield's hangar that is wider than the base (more than 8 m: the 19.6 m Overlord) stands on the
  spot centre when it is built, and its return goes to the spot (`Air.pick71` mode "spot"). It is parked at its own
  hangar there (refuel, rearm). The 8.0 m VTOL Dropship still uses the base, as before.
- One craft on the spot at a time. If the spot is taken, a second wide craft uses the old place (the field), as before.
- Art: `tools/art/g5_bld_strip.gd` draws the spot (concrete slabs, white edge line, yellow touchdown circle, white H,
  green edge lights; `airfield.spot_pads` in the g5_bld manifest, 4 facings). `presentation/art/g6_vis.gd`
  `apron_tiles` adds it under the Airfield with the apron pads.

## Checks

- State hash, five full AI-against-AI matches of 14,000 ticks with every option off (`.plan/s12/tmp/ai12d/runs_c.gd`),
  run on the final sim code (after the mounts and sizes): base seeds 1, 2, 3 `6ee9c0407535` `9e73727e09b4`
  `6520b431c8fe`; Human B against Machine seeds 4, 5 `9dfd6f4aef29` `08f5ed47fe37`. All five equal to before; 0 script
  errors (`.plan/s12/tmp/heli12/hash_c.txt`, logs `h_123_c.txt`, `h_45_c.txt`).
- `tests/test_heli12.gd` (new, 5 tests): one helicopter per small pad (second refused with `no_free_pad`, a second
  made anyway gets no home, a dead helicopter frees the pad); two drones share a pad; rebase onto a full pad refused;
  the 5 x 5 spot clear of base, apron and runways for 4 facings and 0 to 3 extra strips; an Overlord built at the
  Airfield stands on the spot and its manual and low-fuel returns land back on it, parked at its hangar.
  `RESULT pass=5 fail=0 files=1`.
- Home check in matches (`.plan/s12/tmp/air12/home_probe.gd -- --only=cn_vanta_a,cn_vanta_b,a_overlord`): each craft
  made by the real production path, sent 14 tiles out, then home by the return order and by low fuel:
  `HOME done craft=3 not_home=0`. Overlord (19.6 m): on the spot, 0.00 tile from its centre, both returns, parked at its
  hangar. Vanta A 14.3 m and Vanta B 14.9 m: on the barracks roof deck, 0.00 tile, both returns.
- Art: regenerated `g7_vanta` (151 files), `g12_fit` for `cn_vanta_b` only, `g5_bld` (only the 22 helipad files an
  earlier lane had changed plus the 4 new spot pictures differ from the committed ones) and the two Vanta wrecks in
  `g12_wrecks`. In all four manifests every listed md5 matches its file.
- `tools/art/anim12_check.gd --group=g12_fit --only=cn_vanta_b`:
  `ANIM12_CHECK group=g12_fit units=1 ok=1 skip=0 unarmed=0 fail=0`; with `--hd`:
  `HD12_CHECK group=g12_fit units=1 ok=1 skip=0 upscaled=0 fail=0`; with `--motion`:
  `MOTION12_CHECK group=g12_fit units=1 ok=1 fail=0 walker=0 wheeled=0 tracked=0 spin=1 armed=1`.
  `g7_vanta` (Vanta A) is a G7 group with no G12 baseline, so the check cannot run on it ("cannot read the manifest or
  its baseline"); its art is covered by `test_vanta7` and `test_art_g5_air` below.
- Tests: the 29 air tests, fix12's 71 tests and `test_heli12` (72 files, two halves,
  `.plan/s12/tmp/heli12c/tests.sh`, logs `.plan/s12/tmp/heli12c/t1_A.txt`, `t1_B.txt`):
  half A `RESULT pass=349 fail=3 files=36`, half B `RESULT pass=351 fail=0 files=36` (700 pass, 3 fail).
  `test_airfield` (one home per small pad, need 1765 applied), `test_vtol8` (5 of 5, need 1598 applied),
  `test_airfix71` (6 of 6), `test_lpmode7`, `test_vanta7`, `test_art_g5_air`, `test_art_g5_bld` and `test_heli12` pass.
  The three failures, each rerun alone:
  - `test_air12_close::test_air12_two_gunships_one_helipad`: caused by the one-home rule; the test pins the removed
    land-beside branch. Fails alone too (`RESULT pass=6 fail=1`). Waits on need 1855 (Not done).
  - `test_muzzle7::test_tips_lie_on_the_barrel_in_the_fire_frame`: caused by the 0.93 Vanta drawing; the stored barrel
    tips are the old sheets' (254 bad, all Vanta). Fails alone too. Waits on need 1901 (Not done).
  - `test_perf_g6::test_elevation_cost_within_budget_probe`: a timing probe, not caused by this lane. In the run,
    7.42 ms per tick over a 5 ms limit with two test halves and other lanes' Godot runs going; alone it passes
    (`RESULT pass=7 fail=0`, 3.66 ms).

## Not done

- Waiting on the orchestrator (test and asset files this lane may not write):
  - need `test.air12_close` (board seq 1855): `test_air12_close::test_air12_two_gunships_one_helipad` pins the removed
    air12 branch (a second gunship made by script at a full 12 m pad keeps a home and sets down beside it). Now that
    gunship gets no home and starts in the air like any craft with no home, so "both on the ground" and the overlap
    check fail. The replacement lines check one home, the second not on the pad and in the air; a scratch copy of the
    file with them gives `RESULT pass=7 fail=0` (`.plan/s12/tmp/heli12d/patched_run.txt`).
  - need `assets.muzzle7` (board seq 1901): the barrel tips in `assets/art/muzzle7.json` were measured on the old
    Vanta sheets, so `test_muzzle7::test_tips_lie_on_the_barrel_in_the_fire_frame` fails (254 bad tips, all Vanta).
    Re-measured from the live sheets by the same code as `tools/art/muzzle7_gen.gd`: only the 51 Vanta entries change
    (`.plan/s12/tmp/heli12d/muzzle7_full_new.json`); `test_muzzle7` against it gives `RESULT pass=8 fail=0`
    (`.plan/s12/tmp/heli12d/m7_scratch.txt`). Until it is applied, Vanta muzzle flashes start a little off the barrel.
- The build button's tooltip shows the code word (`no_free_pad`), not a sentence, as it already did for
  `no_free_hangar`. Not changed here (HUD files are not in this lane).
- The landing spot art was checked in the generator's preview pictures (`.plan/s12/tmp/heli12c/spot_f0.png` to
  `spot_f3.png`), not in a game screenshot.
- `g7_vanta` has no G12 baseline, so ANIM12, HD12 and MOTION12 were run on `cn_vanta_b` (`g12_fit`) only.
- Only the Human A Airfield has a landing spot (the owner's pick named the Overlord). Other craft wider than 8 m keep
  their homes as before and were not looked at again here: Machine Hornet 8.5 m and Harrier 10.4 m on the Launch Rail,
  the CN stealth dropship 20.2 m (`content/g5/air.json` size_m; their returns are in the home table of
  `docs/g12/BUILDING_SIZES.md`).
