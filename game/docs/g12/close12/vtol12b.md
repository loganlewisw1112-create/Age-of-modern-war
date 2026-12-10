# vtol12b: QRF VTOL leftovers (G12 "Still not done", bullet 5, 2026-12-09)

Owner: "fix everything left in the still not done list". This lane closes the QRF Insert VTOL (`a_cg_qrf_vtol`) part
of the bullet: the two ropes side-on, the ring and bar in the drop hover, and the door gun hidden under the wing.

## 1. The two ropes, side-on

What was wrong: in sheet rows 3 and 7 the camera looks at the craft from the side. Both rope bars stand at the same
place along the cabin (one out of each side door), so the far rope hangs exactly behind the near one. On screen it only
sits higher (its door and foot are further back). Most of it was hidden behind the near rope.

What changed (model only, `tools/art/g12_roster_models_veh.gd`, deploy frames only; base frames have no rope):
- `rope12_far(T, side)` finds the far rope: the two rope feet are within 4 px across the screen (rows 3 and 7 only)
  and the far one is higher on screen.
- Each rope swings on its own in the rotor wash. The far rope is drawn swinging fore and aft the other way from the
  near one (0.8 m mid-rope, `FAR12_BOW`). Its top stays on its bar and its foot stays on the sim's foot point, so
  the man still lands where the sim puts him.
- The far rope is a little fainter (62 % opacity, `FAR12_A`), as the further of two ropes in the dust.
- The real geometry gives no sideways offset here (the doors are opposite each other, as on a UH-60 or V-280);
  the parting comes from the wash swing and the depth offset.

Numbers (widest gap between the two ropes at the same screen height, px, hold and slide frames 2, 3, 6, 10, 12):

| | before | after |
|---|---|---|
| row 3 | 6 5 1 2 1 | 8 7 4 5 4 |
| row 7 | 7 5 2 3 2 | 9 8 6 8 6 |

These gaps are measured on the model drawn alone. On the shipped 1x sheet (vtol12br looked again after review) the
widest gap in frames 6, 10 and 12 is only 4 to 6 px, and only just under the hull. Below that the far rope lies over or
right beside the near one. At game scale the far rope shows as a short, faint fork under the hull, and the two ropes
still read as one line with a kink. The far rope's top swings the other way by choice; it is not set apart by the
real door geometry, which gives no offset side-on (the ropes really do hang one behind the other).

## 2. Ring and health bar in the drop and hoist hover

What was wrong: the deploy frames draw the VTOL 1.5 m (14.7 px) higher than its normal flight height, and the
Medevac Hook's hoist frames the same. The health bar stayed where it is for the normal height, so the higher hull
could cover it.

What changed:
- `presentation/view/entity_layer.gd`: the layer publishes `air_dy12` (unit id -> extra screen offset in px, minus is
  up) for a craft drawn above its normal height: the climb into the hover, the hold, and the sink back. It is the same
  offset the craft's picture moves by (the deploy or hoist frame's extra height plus the climb or sink offset). It is
  empty for every other unit.
- `presentation/view/overlay_layer.gd` (granted to this lane, need `view.ring_bar_dy12`): the bar is drawn at
  `_bar_pos12`, which adds that offset. Mid-drop the VTOL's bar sits 14.7 px higher (y 154.2 -> 139.5 in the test);
  every other unit's bar is where it was.
- The selection ring does not move (vtol12br). For an aircraft the ring is a ground ring at the craft's ground point,
  where its shadow is. It never takes the normal 34 px flight lift. Adding the hover offset (as vtol12bc did) lifted
  it 14.7 px off the ground, under neither the craft nor its shadow. So the ring now stays on the ground with the
  shadow, as in normal flight. This differs from the brief's wording ("the ring follows the craft's drawn height").

Measured: mid-drop the VTOL's offset is -14.7 px in facings 1, 3 and 7; the Hook mid-hoist -14.7 px; nothing at
normal height. Not looked at in a picture or a real match (no headless capture of the overlay exists); the window12
lane watches the real game.

Not changed (review nit): `air_dy12` is cleared only on a live refresh. `vis_units` and `vis_sp`, which the bar reads,
are also rebuilt only on a live refresh, so the three always match. The ring needs a live world to draw at all.

## 3. The door gun

What was wrong: the door gun sat at 0.35 m forward of the cabin centre, right under the wing (the wing's chord runs
from 0.55 m aft to 0.85 m forward). In the two side-on rows the camera looks down on the wing and the gun is under it:
0 gun pixels drawn in rows 3 and 7. The muzzle point there fell on the wing (code `n` in the muzzle table).

References: Bell V-280 Valor: two 6 ft side doors, the high wing more than 7 ft off the ground, "door gunners" with
wide fields of fire (Wikipedia "Bell V-280 Valor"; Breaking Defense, 2018-08, "Bell pushes V-280 gunship, shipboard
variants"). Door gunners on UH-60-class helicopters: a pintle gun at each side (Wikipedia "Door gunner").

A probe (`.plan/s12/tmp/vtol12ba/gunvis3.gd`) drew one gun alone and counted its pixels in all 8 rows for several
mounts. No single place on one side shows the gun in all 8 rows: the far side is behind the hull in some rows, and
under the wing (as before) the side-on rows hide it. A mount ahead of the wing, low in the door, shows it in every row
on the side turned to the camera.

What changed:
- A door gun in each side door, low at the forward edge of the door, ahead of the wing, angled a little down at the
  landing zone (breech 1.0 m forward, 0.9 m out, 1.3 m up; muzzle 1.1 m forward, 2.0 m out, 1.0 m up). Each looks out
  of a gunner's window at the forward edge of the door (the right side's plain window is now that window).
- The gun on the side turned toward the camera fires (`vgun12_fire_right`): flash, recoil, the reload can and the
  muzzle point. Left in rows 0, 5, 6, 7; right in rows 1 to 4. The other gun is drawn at rest.

Numbers (pixels of the firing gun drawn alone; distance from its muzzle to the nearest of them, px):

| row | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| before, gun px | 8 | 10 | 5 | 0 | 2 | 12 | 9 | 0 |
| after, gun px | 14 | 11 | 14 | 9 | 5 | 12 | 4 | 9 |
| after, muzzle to gun | 0.6 | 1.3 | 0.6 | 1.6 | 2.0 | 0.7 | 1.1 | 1.6 |

The shot point itself (vtol12bc). The game takes the VTOL's muzzle point from the sheet's plain "fire" column
(`muzzle7.json`, made by `tools/art/muzzle7_gen.gd`). That column drew the door gun with no flash. The measuring code
then snaps the point to the nearest pixel next to a clear or flash pixel, which put it on the outline, one pixel
diagonally off the gun end that the fire12 columns show when the VTOL shoots: 1.4 px in rows 2 and 5 (test_art12z
asks for 1 px at most). The VTOL's "fire" column now shows the door gun's burst (flash, no recoil), as the fire12
columns do (`tools/art/g12_roster.gd`, `_aircraft`, VTOL only). Tried and dropped: drawing that column without its
small pitch (row 3 went to 1.4 px) and a bigger or camera-facing flash (drew nothing in rows 3 and 7, where the gun
points almost at the camera).

| row | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| shot point to the gun end, before (px) | 1.0 | 1.0 | 1.4 | 1.0 | 0.0 | 1.4 | 0.0 | 1.0 |
| after (px) | 1.0 | 1.0 | 0.0 | 1.0 | 0.0 | 0.0 | 0.0 | 1.0 |

The door gun's recoil travel is 6 cm (was 12 cm): a pintle gun's barrel barely moves.

## 4. Regenerated

Only the VTOL was redrawn: `g12_roster.gd -- --only=a_cg_qrf_vtol --hd_only=a_cg_qrf_vtol`, then
`tools/art/muzzle12_gen.gd` and `tools/art/muzzle7_gen.gd`. A file-hash check of all of `assets/art` before and
after (and `git status` against the commit): the files that changed are the VTOL's own (`units/a_cg_qrf_vtol.png`,
`@2x`, `_shadow`, `_shadow8`, `_spin`, `_spin@2x`, the icon and the wreck), the group `manifest.json` (VTOL lines only), and in
`muzzle7.json` and `muzzle12_model.json` only the `a_cg_qrf_vtol` entry. Every other unit's files are byte-identical.

Pictures (looked at): `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` (deploy frames, rows 3, 7, 0, 2),
`vtol_base_8.png` (idle, 8 facings) and `vtol_fire_8.png` (a fire12 frame, 8 facings, muzzle point marked).

## Checks

- Lane test list (`test_vtol12b, test_vtolrope12, test_vtolsim12, test_hookhoist12, test_hooksim12, test_art12z,
  test_muzzle7, test_art, test_anim12, test_art_unique12, test_draw12z, test_view5, test_view6`):
  `RESULT pass=146 fail=0 files=13 time_ms=698849`.
- `test_art12z`: `ART12Z vtol shipped point to fire12 gun end (px) [1.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]`.
- `test_vtol12b`: `VTOL12B fire column flash px within 8 px of the muzzle per row [9, 10, 9, 0, 8, 11, 9, 0]`.
- Options-off hashes unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`.

## Still not right

- Side-on (rows 3 and 7) the two ropes still read as one line at game scale. The far rope shows only as a short,
  faint fork just under the hull (4 to 6 px wide at most on the 1x sheet in frames 6, 10 and 12); below that it lies
  over or beside the near rope. The real door geometry gives no offset here; the fork is the wash swing only.
- The selection ring stays on the ground in the drop and hoist hover; only the bar moves up. That is a choice against
  the brief's wording (see section 2) for the owner to confirm. Neither has been looked at in a picture or a match.
- In rows 4 and 6 the firing gun shows only 4 to 5 px (a short barrel end beside the hull).
- In the side-on rows 3 and 7 the door gun points almost at the camera and can hardly be seen at game scale: the
  shot point (1 px from the drawn gun end) sits on a dark blob at the bottom of the hull, not on something that reads
  as a gun, and the flash draws nothing there (0 flash pixels near the muzzle in the "fire" column).
- The computer player does not use the VTOL as a carrier (bullet 5, not in this lane).
- Not watched in a real game window (bullet 5, the window12 lane).
