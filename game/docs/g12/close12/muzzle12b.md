# muzzle12b: muzzle points of four rebuilt units (G12 "Still not done", bullet 4)

2026-12-09. Agent muzzle12bb (successor of muzzle12ba, which left no work on disk).

## What was wrong

The bullet named four rebuilt units whose model tips were 3.6 to 6 px off the drawn sprite in some rows, so those rows
kept the old image rule. There were two different causes.

**x_patron_cas (rows 0 to 4).** The jet model is lifted 3.5 m into the air inside its own model function
(`g12_rb_xair_models.gd`, `_fly`, `ALT.cas`). `g12_rb.gd` projects the muzzle point on the pose without that lift.
So the shot point sat 19 px below the jet. In rows 1 to 3 it was in empty air (11 to 16 px from anything drawn); in
rows 0 and 4 it was 3.6 px off a wing. Rows 5 to 7 only looked right because the point happened to fall on the
fuselage. Not the projection maths, not a mirrored frame, not a hand-set row.

**g71_robot_mule, g7_a_strike_drone, g8_b_cargo_carrier.** These three are unarmed (model `weapon: "none"`, no weapon
in the game rules; they never fire). Their `anim61.muzzle` rows are the old picture's points: `g12_rb.gd` copies the
old entry's `anim61` and only re-projects the muzzle of armed units. `muzzle7.gd` took those stale points as model
tips. They were up to 10 px off the new sprites (mule row 5 10.2 px, cargo carrier row 7 10 px, drone rows 0 and 2
4 px). A fifth unit has the same model fault: `x_recovery_truck` has no weapon in its 3D model. But it is not
unarmed: the game rules give it a pistol (`content/g10/defs_g10_core.json`), so it fires. Its rows are now hand-set
on the cab window (see "Review fixes" below).

## What changed

- `tools/art/g12_rb_xair_models.gd`: the Patron's muzzle is `Vector3(1.2, -3.0, 1.3 + 3.5)`, the firing missile's
  nose height on its pylon plus the lift. A scratch rebuild (`g12_rb_run.gd --nobase`) gives the same six picture
  files, byte for byte; only `anim61.muzzle` changes. That one array was written into
  `assets/art/g12_anim/manifest.json`; nothing else in that file changed.
- `tools/art/muzzle7.gd` `model_rows`: an unarmed rebuilt unit (`anim12.weapon == "none"`) no longer gives a model
  tip. Its rows come from the image rule, which always puts the point on the drawn sprite. (This file is not in the
  lane's list; board `need` muzzle12b.files says why.)
- `assets/art/muzzle7.json` regenerated (`MUZZLE7 GEN units=454 buildings=44 unit_rows flash=5082 edge=872
  model=443`; before `flash=5085 edge=864 model=449`). Compared entry by entry with the table before this lane: only
  these five units changed: g71_robot_mule, g7_a_strike_drone, g8_b_cargo_carrier, x_patron_cas, x_recovery_truck.
  Every other unit and every building is the same. `muzzle12_model.json` is not changed.
- Backups: `.plan/s12/tmp/muzzle12b/` (`muzzle7_before.json`, `muzzle12_model_before.json`,
  `g12_anim_manifest_before.json`, and the committed copies `*_head.json`).

## Numbers (px from the shipped point to the nearest drawn pixel, rows 0 to 7)

| unit | before | after | codes after |
|---|---|---|---|
| x_patron_cas, model tip in fire/fire12 frames | 3.6, 11.3, 15.5, 14.0, 3.6, 0, 0, 2.0 (fire frame alone: 3.6, 16.1, 16.8, 14.0, 3.6, 0, 0, 2.0) | 0 in all 8 | mmmmmmmm (was eneeemnm) |
| g71_robot_mule, model tip vs fire frame | 0, 0, 2.2, 5.4, 9.8, 10.2, 5.7, 2.0 | no model tip; points 0 in all 8 | eneeenef |
| g7_a_strike_drone | 4.0, 2.8, 4.0, 0, 0, 0, 0, 1.0 | 0 in all 8 | eneeenee |
| g8_b_cargo_carrier | 7.1, 2.0, 6.0, 8.0, 5.7, 5.0, 7.2, 10.0 | 0 in all 8 | eneeenee |

The Patron's new table points are 0 to 2 px from the model tip (rows 5 to 7 snap 1.4, 2, 1 px to the sprite edge).
Rows 5 to 7 show the jet from above and behind: the missile is hidden under the wing there, so the point is on the
top of the wing or fuselage just above the missile. It is a drawn pixel, but not the drawn missile.

## Older units without a 3D model (rule-set points)

Probe `.plan/s12/tmp/muzzle12b/measure_old.gd`, log `old_after_fix.log`. For each unit with no model tip, each pose
and row: the distance from the shipped point to the drawn muzzle, taken as the flash root that `muzzle7.gd`'s own
flash rule finds in that row's firing frames (the pose's fire frame; for standing also fire12 and recoil). 149 units
are unarmed and never fire, so they were skipped. 7 units draw no flash in any firing frame, so nothing can be
measured (a_cg_tracker, a_exo_missile, a_submarine, at_gunner, g7_cn_strike_apc, g7_op_tactical_apc,
m_interceptor_swarm).

- 245 armed units, 4292 rows measured. Median 0 px, 95th percentile 0 px.
- 227 units: worst 0 px in every measured row.
- **These numbers prove little.** For a flash-rule row (code `f`, 5082 of the table's rows) the shipped point IS the
  flash tip this probe finds, so its distance is 0 by construction. The probe shows the rule agrees with itself, not
  that the point is on the gun. A lamp or glow in flash colours passes the same way. The real check of the flagged
  units was by eye (below, and muzzle12c for 13 of them).
- 18 units have a row over 0 px (75 rows over 4 px):

| unit | rows measured | rows with no flash | worst | median |
|---|---|---|---|---|
| a_cg_spider_killer | 8 | 0 | 13.0 | 10.8 |
| a_guided_arty | 8 | 0 | 56.2 | 0.0 |
| a_panthera | 8 | 0 | 6.4 | 3.6 |
| g71_m_sapper | 8 | 0 | 13.9 | 0.0 |
| g7_b_cn_strike_apc | 7 | 1 | 81.0 | 4.1 |
| g7_b_op_tactical_apc | 1 | 7 | 8.5 | 8.5 |
| m_amphib_crawler | 8 | 0 | 49.7 | 17.5 |
| m_artillery_node | 8 | 0 | 30.0 | 11.0 |
| m_assimilator | 8 | 0 | 33.1 | 30.4 |
| m_breacher_crawler | 4 | 4 | 14.6 | 11.2 |
| m_hover_tank | 8 | 0 | 36.2 | 0.0 |
| m_hydro_skiff | 8 | 0 | 2.2 | 0.0 |
| m_lancer | 8 | 0 | 12.2 | 0.0 |
| m_mauler | 8 | 0 | 17.5 | 7.1 |
| m_scout_crawler | 8 | 0 | 17.7 | 11.0 |
| m_spider_layer | 8 | 0 | 20.9 | 19.7 |
| m_tracked | 8 | 0 | 32.1 | 21.1 |
| x_recovery_truck | 6 | 2 | 25.2 | 12.8 |

Every one of the 75 rows over 4 px is an edge-rule row (`e` or `n`): the fire frame draws no flash there, and the
"flash" the probe found is in a fire12 or recoil frame. Checked by eye on four units (pictures in
`.plan/s12/tmp/muzzle12b/look_*.png`): on m_tracked, m_hover_tank, a_guided_arty and g7_b_cn_strike_apc the "flash" is a
cyan or white lamp, a glow strip or a sensor, not a muzzle flash; the shipped point is on the end of the barrel or arm.
x_recovery_truck draws no gun at all; its "flash" is an amber lamp. The other 13 units were checked by eye by
muzzle12c (`docs/g12/close12/muzzle12c.md`): three of them were off the gun. Those, the truck and two spider killer
rows are now corrected (next section).

## Review fixes (muzzle12br, 2026-12-10)

An independent review found the older-unit check above circular and five units still off the gun. Each was checked
on a pixel-grid picture of the fire frame (`.plan/s12/tmp/muzzle12br/look/<id>.png`, script `grid.gd`).

- `tools/art/muzzle7.gd`: new `HAND_ROWS` and `hand_rows()`, called in `build_table` after the model tips. For the
  listed rows the point is read by eye on the drawn gun and snapped to the nearest drawn pixel (code `h` at the sprite
  edge, `n` on the body). This file is not in the lane's list; board `need muzzle12b.files` says why.
- `assets/art/muzzle7.json` regenerated (`flash=5075 edge=853 model=443`). Compared with the table before: only these
  five units changed; every other unit and every building is the same.

| unit | rows | gun point | image rule to gun (px), before | table to gun (px), after |
|---|---|---|---|---|
| m_amphib_crawler | 0, 1, 2, 5, 6 | laser disc on the cab | 48.3, 26.2, 44.9, 12.5, 37.9 | 0 in all |
| m_artillery_node | 0 to 7 | mouths at the top of the mortar tubes | 36.8, 20.6, 37.5, 28.0, 21.1, 15.8, 11.3, 28.0 | 1, then 0 |
| g7_b_op_tactical_apc | 0 to 7 | roof weapon domes (twin .50; no barrel drawn) | 49.4, 26.6, 55.9, 68.2, 58.2, 12.0, 62.2, 68.1 | 0 in all |
| x_recovery_truck | 0 to 7 | cab window (pistol) | 25.5, 12.1, 25.6, 26.3, 46.6, 18.0, 46.6, 25.3 | 0 in all |
| a_cg_spider_killer | 0, 2 | front of the flechette pod (was a leg tip) | 7.8, 10.0 | 0 in both |

The gun points are read by eye, so each is good to about 1 to 2 px. In play the truck's pistol shot now starts at the
cab, not at the rear lamp or the crane top.

## Tests

`tests/test_muzzle12b.gd` (4 tests):
- `test_patron_generator_projects_the_muzzle_on_the_drawn_jet`: the model's muzzle carries the lift (z = 1.3 + ALT.cas),
  the shipped `anim61.muzzle` follows the model point, and it is 0 px from the drawn jet in all 8 rows.
- `test_patron_table_rows_all_from_the_model_tip`: codes `mmmmmmmm`, every point on a drawn pixel, within the 2 px snap.
- `test_unarmed_rebuilt_units_take_no_old_picture_point`: mule, drone, cargo carrier: no model tip, every row on the
  drawn sprite.
- `test_hand_rows_on_the_drawn_gun` (muzzle12br): the truck fires a pistol; for each hand-set row of the five units the
  table point is within the 2 px snap of the gun point, on a drawn pixel, code `h` or `n`; and the image rule alone
  is more than 4 px from the gun there. With the table from before this fix it fails (amphib row 0: table point
  [32, -1], gun point (-11, -23), and so on).
- With the two code fixes of muzzle12bb put back to the old code (manifest and table left as shipped), its tests
  failed (`Patron muzzle z 1.30 = missile height 1.3 + ALT.cas 3.50`; the `old picture's anim61.muzzle is not used`
  lines).

Run by muzzle12br after the review fixes:
- `bash tests/run.sh --only=test_muzzle12b`: `RESULT pass=4 fail=0 files=1`.
- Lane set `bash tests/run.sh --only=test_muzzle12b,test_muzzle7,test_art12z,test_art,test_art_unique12,test_anim12`:
  `RESULT pass=46 fail=0 files=6`, TESTS OK.
- Options-off hashes (`runs_c.gd`, base, seeds 1,2,3 and 4,5 Human B v Machine, 14000 ticks):
  6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37, all unchanged (art table only).

## Still not right

- Review nit, not fixed (owner: fix only bugs and gaps): the check "shipped anim61.muzzle rows follow the model entry's
  muzzle point" compares steps between rows, so a missing lift cancels out; only the constant check
  `z = 1.3 + ALT.cas` guards the Patron lift. A check of the absolute point at the real drawing origin is not written.
- `muzzle7.gd` is not in the lane's file list; the orchestrator has not yet confirmed the change (board need).
- The 227 "worst 0 px" units were not checked by eye; the flash-rule numbers cannot show a point that sits on a lamp
  in flash colours instead of on the gun.

- Same cause, other units (not this lane's): x_stealth_transport, x_silent_rotor, x_stealth_drone, x_shock_drone
  (and x_recon_drone by 3 px) draw their fire-frame muzzle flash below the aircraft, because `_fx` uses the same
  unlifted pose. Their table points sit on that floating flash (transport: 25 px under the nose gun). Board need
  `art.fly_flash_below` gives the smallest fix. Picture: `.plan/s12/tmp/muzzle12b/look_tr.png`.
- The three unarmed units' manifest entries still carry the old picture's `anim61.muzzle` (and `anim61.smoke`) arrays.
  They are no longer used for muzzle points. `anim61.smoke` is still used for damaged-vehicle smoke on these units and
  was not checked against the new pictures.
- Of the 18 flagged older units all are now checked by eye (4 here, 13 by muzzle12c, plus the truck). Left as they
  are: m_mauler rows 0 to 2 and m_spider_layer (melee or no gun drawn), m_breacher_crawler and m_scout_crawler rows 1
  and 5 (on the body, gun end-on), spider killer row 1 (on the body front, under the pod).
