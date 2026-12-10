# muzzle12c: muzzle flash under five flying units (G12 "Still not done", found by muzzle12b)

2026-12-09. Agents muzzle12ca, then muzzle12cb (tests, hashes, this file's test lines). Board need 3919 (`art.fly_flash_below`).

## What was wrong

Five Shadow Coalition aircraft drew their fire-frame muzzle flash below the aircraft, in empty air or on the
ground shadow: `x_stealth_transport`, `x_silent_rotor`, `x_stealth_drone`, `x_shock_drone`, `x_recon_drone`.

Each model is lifted by its flying height inside its own model function (`tools/art/g12_rb_xair_models.gd`, `_fly`,
`ALT`: transport 6.5 m, silent rotor 3.0, stealth drone 0.85, shock drone 1.4, recon drone 0.3). `tools/art/g12_rb.gd`
projects the muzzle point (`anim61.muzzle`) and draws the flash (`_fx`) on the pose without that lift. So both the
shot point and the flash sat under the gun. The muzzle table (`assets/art/muzzle7.json`) took its points from there.
Same cause as the Patron CAS jet that muzzle12b fixed.

## What changed

- `tools/art/g12_rb_xair_models.gd`: each of the five units' `muzzle` z is now the gun height plus its flying height
  (`1.25 + 6.5`, `0.92 + 3.0`, `0.28 + 0.85`, `0.3 + 1.4`, `0.17 + 0.3`), as the Patron's is. A comment says to keep
  them together. The fix lives in the models; `g12_rb.gd` is not changed.
- The five units were rebuilt from their models (`.plan/s12/tmp/muzzle12c/put5.gd`, which calls `g12_rb.gd` `build`
  for those five ids only). First, with the old models, the build gave every picture file and every manifest line
  of the five byte for byte as shipped, so the rebuild changes nothing else. After the fix only two files per unit
  change: the sheet and the 2x sheet (`units/<id>.png`, `units/<id>@2x.png`). Masks, shadows, spin sheets and icons
  are the same bytes.
- `assets/art/g12_anim/manifest.json`: only the five units' `anim61.muzzle` arrays and the ten file hashes of the
  changed sheets (spliced into the text, `.plan/s12/tmp/muzzle12c/splice.py`; 50 lines changed). Nothing else.
- `assets/art/muzzle7.json` regenerated (`MUZZLE7 GEN units=454 buildings=44 unit_rows flash=5082 edge=872 model=443`,
  the same counts as before). Compared entry by entry with the table before this lane: only the five units changed
  (codes still `mmmmmmmm`, the points moved up onto the guns). Every other unit and every building is the same.
- `assets/art/muzzle12_model.json` is not changed (these five units are not in it).
- File hashes of every file under `assets/art` before and after: only the ten sheets, the g12_anim manifest and
  `muzzle7.json` changed from this lane. The Medevac Hook files and the g12_roster manifest also changed in the same
  time; that is the Hook lane working at the same time, not this lane (lists:
  `.plan/s12/tmp/muzzle12c/art_md5_before.txt`, `art_md5_after.txt`).

## Numbers (fire frames: fire and fire12_*, all 8 rows)

Shipped point to the nearest drawn aircraft pixel (not counting the flash), worst row, px:

| unit | before | after |
|---|---|---|
| x_stealth_transport | 26.0 | 1.4 |
| x_silent_rotor | 17.1 | 1.4 |
| x_stealth_drone | 9.0 | 1.0 |
| x_shock_drone | 15.0 | 1.4 |
| x_recon_drone | 4.1 | 1.4 |

The flash is drawn at the shipped point before and after (flash centre 0.5 to 1.5 px from it); before, both were in
the air. After, the flash sits on the gun and covers its tip, so the nearest non-flash pixel is about 1 px away.

Point moved up by: transport 25 px, silent rotor 17, stealth drone 8, shock drone 14, recon drone 3 (1x pixels).

Checked by eye (`.plan/s12/tmp/muzzle12c/look_<id>.png`, fire frame, 8 rows, point marked): the flash is at the nose
gun of the transport and the silent rotor, at the nose of the stealth drone, at the chin gun of the shock drone and
under the nose of the recon drone, in every row.

## The 13 older units muzzle12b did not look at

Pictures: `.plan/s12/tmp/muzzle12c/look13/<id>.png` (fire frame and fire12_0 or recoil, 8 rows, shipped point in
magenta, muzzle12b's flash-rule hit in yellow). Gap = shipped point to the nearest drawn pixel of the firing frame the
game shows (`gap13.log`). All points are on or next to the drawn unit (worst 3 px). In every unit the yellow "flash"
muzzle12b's probe found is a lamp or a glow strip, not a muzzle flash, as muzzle12b found on its four.

| unit | weapon | gap worst | by eye |
|---|---|---|---|
| a_cg_spider_killer | flechette pod on a neck | 0 | not right in rows 0 to 3 and 7 when looked at (rows 0 and 2 on the tip of a front walking leg near the ground, rows 1, 3, 7 on the hull); rows 4 to 6 on the pod. Corrected by muzzle12cr after review: the legs are not weapons. muzzle12br has since set rows 0 and 2 by hand onto the pod front; rows 1, 3 and 7 are still on the hull |
| a_panthera | pounce (melee) | 0 | on the head; fine |
| g71_m_sapper | charge | 0 | on the charge pod at the front; fine |
| g7_b_op_tactical_apc | twin .50 | 0 | not right: on the front edge of the hull, not on the roof mounts (no barrel is drawn) |
| m_amphib_crawler | laser | 0 | not right in 5 rows: rows 3, 4, 7 on the cab's laser disc; rows 0, 1, 2, 5, 6 on a hull end |
| m_artillery_node | plasma mortar | 0 | not right: on the hull front corner or side, not on the tube mouths |
| m_assimilator | claw (melee) | 3.0 | no fire frame (recoil shown); on the claw arms in most rows |
| m_breacher_crawler | shaped charge | 0 | on the charge arm's head in 6 rows; rows 1 and 5 on the body front |
| m_hydro_skiff | laser | 0 | on the bow laser disc in every row; fine |
| m_lancer | rail | 0 | on the back rails; fine |
| m_mauler | claw (melee) | 0 | rows 3, 4, 6 on the head or arm; rows 0 to 2 on the middle of the body |
| m_scout_crawler | drone gun | 0 | on the barrel tip in 6 rows; rows 1 and 5 (gun end-on) on the body |
| m_spider_layer | drone gun | 2.8 | no fire frame (recoil shown); no gun is drawn; points at the front legs |

Correction (muzzle12cr, 2026-12-10): the first version of this table called the Spider-Killer fine. It is not: its
weapon is the flechette pod on its neck (`tools/art/g12_roster_models_inf.gd`), and in rows 0 and 2 the point was on a
leg tip, in rows 1, 3 and 7 on the hull. The op APC, Amphib Crawler, Artillery Node and Spider-Killer rows 0 and 2 have
since been set by hand by lane muzzle12br (`tools/art/muzzle7.gd` `HAND_ROWS`, `docs/g12/close12/muzzle12b.md`).

No rule row was changed by this lane: these points come from `tools/art/muzzle7.gd`'s image rules, which this lane does not own,
and the brief asks only to look and write it down.

## Tests

`tests/test_muzzle12c.gd` (3 tests):
- `test_model_muzzle_carries_the_flying_height`: each muzzle z = gun height + ALT.
- `test_shipped_point_and_flash_on_the_drawn_gun`: the shipped `anim61.muzzle` follows the model (absolute position from
  the pivot, within 1 px; measured 0.5 px or less), and in every fire
  frame of all 8 rows the point is within 1.5 px of the drawn aircraft and the flash centre within 2 px of the point.
- `test_table_rows_on_the_gun`: every muzzle7 row of the five is on the drawn aircraft and its flash (2.5 px).
- With the five muzzle values put back to the old ones (art left as shipped): test 1 fails for all five units
  (`RESULT pass=2 fail=1`). With the old art, the gap measure of tests 2 and 3 gives 4.1 to 26 px (table above), over
  their limits.
- Review fix (muzzle12cr): the "follows the model" check used to compare each row's offset from row 0, so a shift shared
  by all 8 rows (the missing flying height is exactly that) cancelled out. It now compares absolute positions. With the
  five muzzle values put back to the old ones it fails for all five units, and test 1 too
  (`RESULT pass=1 fail=2`, `.plan/s12/tmp/muzzle12cr/revert.log`); before this change that check passed on the revert.

End test list, run by the successor agent muzzle12cb (2026-12-10, after the fix, other lanes working at the same time):

- `bash tests/run.sh --only=test_muzzle12c,test_muzzle12b,test_muzzle7,test_art12z,test_art_unique12,test_anim12`:
  `RESULT pass=41 fail=0 files=6`, TESTS OK.
- `bash tests/run.sh --only=test_art`: `RESULT pass=6 fail=1 files=1`. The one failure, `test_faction_coverage`,
  came from the machine running out of memory while it loaded sheets (101 `Parameter "mem" is null` errors in
  `load_mem_png`; bash could not fork at the same time; another Godot on the machine held about 20 GB). The units
  it named were different in each run (first run: the HMG team, Mechanized Borer and g71 crew sheets; second run:
  Machine and Shadow sheets). Run alone straight after:
  `bash tests/run.sh --only=test_art::test_faction_coverage`: `RESULT pass=1 fail=0 files=1`, TESTS OK.
- So all 48 tests in the list pass; `test_art` passed in two runs (6 tests, then the seventh alone), not one.
- Options-off state hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (all five as
  required; the lane changes art only).

After the review fixes, run by muzzle12cr (2026-12-10, other lanes working at the same time):

- `bash tests/run.sh --only=test_muzzle12c,test_muzzle12b,test_muzzle7,test_art12z,test_art,test_art_unique12,test_anim12`:
  `RESULT pass=49 fail=0 files=7`, TESTS OK (`test_art` passed in the same run this time).
- Options-off state hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (all five as required).

## Still not right

- `g7_b_op_tactical_apc`, `m_amphib_crawler` (5 rows), `m_artillery_node` and `a_cg_spider_killer` rows 0 and 2 were
  on the unit but not on the gun; lane muzzle12br has since set them by hand onto the drawn gun.
- `a_cg_spider_killer` rows 1, 3 and 7: the point is on the hull, not on the flechette pod (row 1 sees the pod end-on).
  Which end of the pod is the mouth is read by eye only. Fixing it needs more `HAND_ROWS` in `tools/art/muzzle7.gd`
  (not this lane's file).
- `m_mauler` rows 0 to 2 and `m_spider_layer` are melee or show no gun.
- `x_recon_drone`: its muzzle uses 0.17 m as the gun height, but the drawn barrel tip is at 0.27 m, so the point and
  flash sit about 1 px under the barrel tip (gap measured 1.4 px, inside the test limit). Not fixed: it needs the recon
  drone rebuilt and the muzzle table regenerated, and the owner asked to skip nits that are not one-line fixes
  (directive 2026-12-10). The test's gun-height list also says 0.17, so it would not catch this.
- Like muzzle12b, the flash and point are right only in flight. These five units' fire frames are all in flight; a
  landed or parked frame never fires, so it is not affected.
