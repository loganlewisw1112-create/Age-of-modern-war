# Unit art leftovers (art12z, 2026-12-08)

The owner asked for every G12 "Still not done" item to be fixed. This lane did the five art items. The first agent
(art12za) wrote items 1, 2, 4 and 5 and the first tests; art12zb finished them, wrote item 3 and this page, and
regenerated the live art; art12zc added the missile-rail tips, fixed the muzzle draw scale and the owner's place-rule
list; art12zd ran the tests and the hashes and finished this page. Each of the first three was stopped by its budget.

## 1. Weapon crews carry what they bring (owner notes, top priority)

Owner: "hmg team shouldnt have an entire sandbag set up thats unrealistic and looks stupid moving around the map",
and "someone needs to carry the ammo can not just a random ammo can moving around the battlefield next to each hmg
team".

**What a real team does.** References looked at:
- M2 Browning .50 on the M3 tripod: gun 84 lb (38 kg), barrel 24 lb, tripod 44 lb, a 100-round can 35 lb; crew of
  up to four (leader, gunner, assistant gunner, ammunition bearer); on its low tripod the gun sits about 30 cm off
  the ground, gunner behind the spade grips
  (inetres.com/gp/military/infantry/mg/M2.html; en.wikipedia.org/wiki/M2_Browning, opened 2026-12-08).
- FAS M2 fact sheet: the gun is "crew transportable" over short distances with a limited amount of ammunition
  (man.fas.org/dod-101/sys/land/m2-50cal.htm).
- FM 3-22.68, crew-served machine guns: the assistant gunner loads and feeds the belt.
So the gun, the tripod and the cans are split between the men and carried. Sandbags are dug in where a team stays;
they do not travel with it.

**What changed** (`tools/art/g12_rb_crew.gd`):
- `FIELDWORK := false`: no crew brings fixed fieldwork any more. Gone from every frame: the HMG sandbag arc and its
  air-sight mast, the MG crate stack and spare-barrel case, the grenadiers' crate and range stake, the AT rocket
  crate, the commander's planted standard and map table.
- Stopped or firing: the gun stands on its tripod on open ground (the HMG tripod's front leg stood on a sandbag
  before; it now stands on the ground), crew behind it, the open ammo can beside the gun.
- Moving (walk, run, crawl, and a casualty dragged or carried): every item is on a man, in his hands or on his
  back. A crawling or dragged man keeps his load strapped along his back (receiver, barrel and can, cans, gun,
  tripod, rocket pack). Nothing lies on the ground and nothing moves by itself.
- Generator check: `scene()` reports `CREW_CARRY_FAIL` for any item with no carrier in a moving frame
  (`loose_items`), and (artfix12) `CREW_KIT_FAIL` for any frame whose kit is not the kit the crew marches with.
  The first check alone missed items that vanished (see "artfix12" below). The build printed neither line.
- The commander's idle picture is now one man wide (was a man, a flag and a table), so his entry carries a
  `scale_note` saying why.

**Numbers.** Moving frame-rows checked (5 crews, every moving frame, every facing, every crew size): 3696, loose
items 0 (`test_every_item_is_carried_while_the_team_moves`).

## 2. Crew frames no longer touch a crate (item 4)

Same equipment probe crew12 used (`.plan/s12/tmp/polish12e/thru2.gd`), after the change:
`THRU_TOTAL thru=0 up=0` (crew12 left 145: MG 135, HMG 10). Changes: a man's body costs the full penalty from the
first body point inside a piece of equipment (was from the third), the MG feed can stands 1.4 further out so the
prone gunner's head beside the feed tray stays clear, the prone MG gunner leans less to his left in the peek frame,
and a falling gunner may slide clear of a can. Most of the old touches were crates that are now gone (section 1).

## 3. Ace numbers readable in every frame (item 1)

The rifle held across the chest hid about half of the chest digit in the front rows. The number now stands on a
small dark plate on a mast from the pack, above the helmet, turned to the viewer in every facing, where no arm or
weapon reaches (`tools/art/g12_rb_inf.gd` `_ace_badge`). Reference: the sashimono, the small identification banner
a soldier wore on a pole fixed to the back of his armour (en.wikipedia.org/wiki/Sashimono). Digit 5 x 7 px at 1x,
10 x 14 px on the hi-def sheet.

**Numbers.** Share of each gold digit that shows (same measure as rbfix12, `meas_digit_all.py`): before, front rows
43 % (1x) and 38 % (hi-def). Now 100 % at 1x and 100 % on hi-def, in every frame of every facing row of all nine
aces (4176 frame-rows per scale, the least-shown one 100 %).

## 4. Track sag on every tracked vehicle whose upper run shows (item 2)

On move and turn frames the upper run hangs between its supports (rear wheel, each return roller, front wheel) in a
shallow curve, 5 % of the span (0.04 to 0.1 m), the rule the Seismic Crawler already had. Idle keeps the straight run.

| Vehicles | Generator | Sag |
|---|---|---|
| Seismic Crawler | g12_roster_models_veh | already had it (parts12) |
| a_laser_tank, g71_hunter_tank, a_mlrs, g8_b_cargo_carrier, x_captured_tank, x_refit_ifv | g12_rb_armor_models `_tpath(g, sag)` | added |
| machine tracked units | g12_machine_models `_track` (roster `_belt12`) | added |
| MB borers | g12_borer_models `_trk` (roster `_belt12`) | added |
| b_feller_skidder | g12_wood_units_models `_tpath(g, sag)` | added (granted by the orchestrator, board seq 2908) |

Hidden, so no sag drawn:
- Roster APC (a_cg_apc): hull and side skirts cover the upper run; parts12 found not one pixel changed.
- Catalog M-11 (m_juggernaut, "leviathan"): each of its four track units sits under an armour shell box
  (y 1.1 to 2.14 m from the centre line, z 1.0 to 1.35 m) that covers the belt's top run (y 1.07 to 2.03 m, z 1.0 m).
- Older groups (g5, g6, g7 tanks and APCs) have no posed running gear: their move frames are made in image space
  (G7Anim) from one drawing, so there is no belt to bend. Not changed.

## 5. Muzzle points from each gun's model (item 3)

Before, `tools/art/muzzle7.gd` found every muzzle by an image rule: the flash blob in the fire frame, or, with no
flash, the drawn pixel furthest along the facing. That second rule often picked a hull corner, a dozer blade or a
rotor tip, not the gun.

Now:
- `tools/art/muzzle12.gd`: a recorder. Each model's muzzle-flash function calls `tip(T, m)` with the model point the
  flash leaves from, the barrel end. It draws nothing; the pictures do not change.
- `tools/art/muzzle12_gen.gd` builds the fire-frame model of every G12 roster, catalog and borer unit at each of the
  8 facings (no rendering) and writes the projected barrel tips to `assets/art/muzzle12_model.json`.
- `muzzle7.gd` `model_tips`: where a unit has model tips (that file, or a rebuilt12 unit's `anim61.muzzle`, which
  `g12_rb.gd` projects from the unit's model muzzle point), the standing rows use them, snapped to the nearest opaque
  fire-frame pixel within 2 px (code `m`; a barrel seen end-on over the body is kept on the body, code `n`).

- Missile aircraft have no muzzle flash, so art12zc added the tip at the round's nose on its launch rail
  (`g12_catalog_models.gd` `_jet` for Raptor, Falcon, Stormwing; the Hornet's outer missile). Pictures unchanged.
  Every armed G12 model unit now has a model tip (28 units). The ones without one are unarmed, or fight in contact
  (Tracker bite, Mauler claw, Panthera pounce), so they have no muzzle.

Checked by eye: on M-11 Juggernaut every model tip sits on the end of the main gun; the old points were on the roof
rack. The Overlord's model tip is on its side-firing howitzer (the old rule picked the nose).

- Scale fix (art12zc): `muzzle12_gen.gd` first ignored each catalog unit's draw scale, so some tips landed off the
  sprite (m_jackal and others). It now uses the same scale the sheet was drawn at.

**Numbers.** `MUZZLE12_MODEL units=28` (roster 9, catalog 17, borers 2). The muzzle table
(`assets/art/muzzle7.json`, 454 units) now takes 447 standing rows from the model tip (code `m`). The rest keep the
image rule: 5085 rows from the measured flash (`f`), 864 from the edge rule (`e`), 492 end-on or camera-axis rows
kept on the body (`n`). Distance from each model tip to the nearest drawn fire-frame pixel, all 240 tips of the
28 units: 238 within 2.9 px; 2 more (see "Still not right").

## Owner's place-rule list (OWNER_PROP_REMOVED)

`tools/art/anim12_check.gd` checks that a rebuilt unit stands where the old one stood, by comparing its idle picture
box with the old picture. For three crews the old box held the sandbag arc, the crate stack and the rocket crate the
owner had removed, so the box moved though the men did not (FAIL lines: a_g71_mg_crew row 5 centre 2 bottom 7 px,
a_hmg_team row 0 centre 10 bottom 7 px, b_at_rocket_team row 1 centre 11 bottom 0 px). The owner said yes to these
three passing (board fact owner.authority, seq 2991; how to do it, seq 3009). So the check has a named list,
`OWNER_PROP_REMOVED = [a_g71_mg_crew, a_hmg_team, b_at_rocket_team]`. Only the place rule skips them, and it prints
one INFO line per unit saying so. Every other rule still runs on them. The baseline pictures are unchanged.
Test: `test_place_rule_skips_exactly_the_three_owner_crews`.

## artfix12: what the art review found, fixed (2026-12-08)

The art review (rw12a) proved that the crew pictures still broke the owner's rule "nothing moves by itself". Two
agents (artfix12a, artfix12b) fixed it.

**What was wrong.**
- Drag and carry frames: the wounded man and the man dragging or carrying him lost everything. The code emptied
  both men's items, so the HMG, tripod, rocket tube, rocket pack and grenade launchers vanished for those frames.
- Items made or lost between frames: a dropped "barrel and can" load drew only the can (no barrel) in prone and die
  frames; the MG crew's second can and slung rifle went missing the same way; a crawling HMG man got two tripods
  (one on his back, one more as a load).
- The generator check only asked "is every item on a man while moving". An item that vanished passed it.
- The fitting labels in `assets/art/g12_fit/manifest.json` still named the removed fieldwork (SANDBAG ARC,
  AMMUNITION CRATES, ROCKET CRATE, PLANTED STANDARD).
- Badger (a_mb_badger): the roof gun's barrel was a 0.05 m rod, too thin to draw a pixel at 1x, so its muzzle point
  sat on the hull.

**What changed** (`tools/art/g12_rb_crew.gd` unless named):
- `_casualty`: the wounded man keeps his load strapped on his back; the man dragging or carrying him puts his own
  load on his back (his hands are on the wounded man). For every weapon crew and every reduced crew size.
- `_dropped`: "barrel and can" draws the barrel beside the can; the MG crew's cans draw both cans and the slung
  rifle. The second tripod is gone. When a man dies, a survivor takes his load (`_crew_loads`). A lone gunner has no
  one to feed the belt, so it hangs from the gun. A rifle is drawn once (in hands, slung or laid down).
- New check: `kit_walk` counts the crew's kit on the march (gun, tripod, barrel, cans, tube, rocket pack,
  launchers, rifles, binoculars, map case) for each crew size; `kit_diff` compares any frame with it; `scene()`
  prints `CREW_KIT_FAIL` for each frame and facing that differs.
- Labels: fixed at their source, `tools/art/g12_fit_models.gd` LIST (now "NO FIELDWORK: ..."). They do not reach
  the manifest yet (see "Still not right").
- Badger (`tools/art/g12_borer_models.gd`): a thicker, raised roof gun is written and ready, but switched off
  (`RWS_THICK := false`), so every Badger picture stays the approved one. The ready version is a .50 cal drawn
  about twice its real thickness: barrel jacket 0.1 m, barrel 0.075 m, flash hider 0.1 m, light steel grey (the
  old rod was dark grey, the colour of the hull outline). The cradle sits 0.14 m higher (gun about 0.47 m over the
  roof), as on a Kongsberg Protector station on a Stryker. Switched on, the side view shows a 2 px barrel clear of
  the roof line with its own outline, and the muzzle point is on the flash hider. Why it is off: see "Still not
  right".

**Numbers.**
- Kit census (842 crew frames and sizes, 5 crews): 192 frames with lost or made kit before, 0 now.
  Undo the drag/carry fix: 36 bad. Undo the dropped barrel: 18 bad. So the check catches both.
- Equipment probe: `THRU_TOTAL thru=0 up=0`.
- Belt sag in a moving frame (test probe): borer `_trk` dips 0.057 m below its 0.72 m run, machine `_track` 0.048 m
  below 0.70 m; idle belts have no mid-span point.
- Badger, with the ready gun switched on (trial run): model tips 1 to 2 px higher, on the barrel, in all 8 facings;
  the cell grows from 92x74 to 92x76. Switched off (shipped): pictures and tips as before.

**New tests** (`tests/test_art12z.gd`): the kit check finds a lost or made item; every frame keeps the crew's kit
(every frame, facing and crew size); drag and carry keep the loads; the place-rule exemption on a shifted picture
(listed id passes, unlisted id fails); borer and machine belts sag when moving; no crew man drawn through
equipment (EQ_MIN 1); each ace digit whole on its dark plate.

**References.** M240 crew loads (gunner carries the gun, assistant gunner the tripod and spare barrel bag,
ammunition bearer the cans) and M2 crew loads (FM 3-22.68 and the M2 sources above); Kongsberg Protector remote
weapon station on the Stryker (M151), for the roof gun's height and look.

## Check lines
- Crews and aces (g12_fit --only, 18 units): no `CREW_CARRY_FAIL` line; equipment probe `THRU_TOTAL thru=0 up=0`.
- `ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0`
- `ANIM12_CHECK_INF group=g12_fit units=45 ok=45 skip=0 fail=0`, with the three INFO lines above (before the list:
  ok=42 fail=3).
- `HD12_CHECK group=g12_fit units=57 ok=57 skip=0 upscaled=0 fail=0`
- `MOTION12_CHECK group=g12_fit units=12 ok=12 fail=0 walker=1 wheeled=1 tracked=6 spin=4 armed=9`
- Feller-skidder: `CLEARANCE worst=0.242 m ok`, `STEP max=0.439 m limit=0.50 ok`,
  `LAYERS n=745 ... MISMATCH worst=24 px limit=24 ok`, `G12_WOOD_UNITS RESULT pass fails=0`.
- `G12_ANIM group=g12_anim units=24 files=143`
- `MUZZLE7 GEN units=454 buildings=44`, model rows 447.
- Tests (`bash tests/run.sh --only=test_art12z,test_muzzle7,test_art,test_anim12,test_crew71`):
  `RESULT pass=34 fail=0 files=5`, TESTS OK.
  After the skidder regen and the last g12_anim (both finished 03:32 local):
  `bash tests/run.sh --only=test_art12z,test_wood12b_art,test_anim12`: `RESULT pass=21 fail=0 files=3`, TESTS OK.
- Options-off hashes, unchanged: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37`.
- artfix12 (12:40Z, after the last regen of the five crews and the borers):
  kit census `CENSUS frames=842 bad=0` (no `CREW_KIT_FAIL`, no `CREW_CARRY_FAIL` in the regen);
  `ANIM12_CHECK group=g12_fit units=12 ok=12 skip=0 unarmed=3 fail=0`;
  `ANIM12_CHECK_INF group=g12_fit units=45 ok=45 skip=0 fail=0` (the three INFO lines);
  `HD12_CHECK group=g12_fit units=57 ok=57 skip=0 upscaled=0 fail=0`;
  `MOTION12_CHECK group=g12_fit units=12 ok=12 fail=0 walker=1 wheeled=1 tracked=6 spin=4 armed=9`;
  `ANIM12_CHECK group=g12_borers units=12 ok=12 skip=0 unarmed=10 fail=0`;
  `HD12_CHECK group=g12_borers units=12 ok=12 skip=0 upscaled=0 fail=0`;
  `MOTION12_CHECK group=g12_borers units=12 ok=12 fail=0 walker=0 wheeled=0 tracked=12 spin=12 armed=2`;
  `MUZZLE12_MODEL units=28 roster=9 catalog=17 borers=2` (same tips as before artfix12).
  With the Badger's ready gun switched on, the borer check failed:
  `FAIL a_mb_badger: cell or pivot changed: was 92x74 pivot [46.0, 48.0], is 92x76 pivot [46.0, 51.0]`.
  Tests: `bash tests/run.sh --only=test_art12z`: `RESULT pass=16 fail=0 files=1`, TESTS OK.
  `--only=test_art12z,test_anim12,test_muzzle7,test_art,test_crew71,test_borers12,test_art_unique12` (before the
  ace-plate test's colour rule was fixed): `RESULT pass=60 fail=4 files=7`. The other three failures are not this
  lane's art: `a_timber_harwarder` and `x_log_truck` have no sprite entry yet (test_art test_effects_and_icons and
  test_faction_coverage, test_art_unique12 test_no_definition_draws_the_placeholder).

## References used
- M2 Browning and its M3 tripod: inetres.com/gp/military/infantry/mg/M2.html; en.wikipedia.org/wiki/M2_Browning.
- FAS M2 fact sheet: man.fas.org/dod-101/sys/land/m2-50cal.htm.
- FM 3-22.68, crew-served machine guns (assistant gunner feeds the belt; ammunition bearer carries cans).
- Sashimono, the back-banner a soldier carried on a pole (en.wikipedia.org/wiki/Sashimono), for the ace badge.

## Still not right
- QRF VTOL (a_cg_qrf_vtol): corrected by vtolfix12, see the section below. The line that stood here was wrong: the
  tip is a door gun, not a missile nose, and the shot started 12.6 and 24 px off the gun, not 3 px.
- Older unit groups (g5, g6, g7) have no model, so their muzzle points still come from the image rule, and their
  tracks still have no sag (no posed running gear to bend).
- The three crews in OWNER_PROP_REMOVED skip the place rule until someone redraws their old baseline pictures
  without the fieldwork.
- artfix12: the fitting labels in `assets/art/g12_fit/manifest.json` still name the removed fieldwork (SANDBAG ARC,
  AMMUNITION CRATES, ROCKET CRATE, PLANTED STANDARD). The new labels are in `tools/art/g12_fit_models.gd`, but
  `tools/art/g12_rb.gd` (not this lane's file) copies the old spec for rebuilt crews. Asked the orchestrator to make
  it read the new label (board need seq 3170), then re-run `g12_fit.gd -- --only=` the five crews.
- artfix12: the Badger's roof gun still draws no pixel of its own at 1x, so its muzzle point sits on the hull. A
  thicker, raised gun is ready behind `RWS_THICK` but off: the Badger is not a rebuilt unit, so its idle picture is
  approved art that the check keeps unchanged, and the raised gun grows its cell from 92x74 to 92x76. The owner
  must choose (board need owner.badger_idle, seq 3205).
- artfix12: `assets/art/muzzle7.json` still holds the rows from before the HMG and MG crew sheets were regenerated.
  Lanes may not write it; the orchestrator was asked to re-run `tools/art/muzzle7_gen.gd` (board need).

**Owner decision 2026-12-08:** the Badger's thicker roof gun is on (`RWS_THICK := true`). Borer art and `muzzle7.json` regenerated; only the Badger's muzzle row changed. The notes above that call it off are history.

## vtolfix12: the QRF VTOL's muzzle point (2026-12-08)

**What was wrong.** The QRF VTOL fires a door gun on a pintle. Its body frames (idle, move, fire, landed, parked and
the idle12 and move12 frames) drew no gun at all; the gun showed up only in the fire12 and reload12 frames. When the
VTOL shoots, the game shows the fire12 and reload12 frames. The model tips (`muzzle12_model.json`) are right: they
sit on the gun as the fire12 frames draw it (0 to 1 px). But `muzzle7.gd` snaps each model tip on the plain "fire"
frame, which had no gun. In rows 1 and 5 nothing was drawn within 2 px of the tip there, so those rows fell back to
the old image rule, a point on the hull 12.6 px (row 1) and 24 px (row 5) from the gun. Rows 2 and 4 snapped to a
hull pixel 2 px off. It is not the projection, not a mirrored frame and not a hand-set row.

**What changed.**
- Owner decision 2026-12-08 ("Yes, draw it"): the door gun is drawn in every frame. `tools/art/g12_roster_models_veh.gd`
  `DOOR_GUN12 := true`.
- Only the VTOL was redrawn: `g12_roster.gd -- --only=a_cg_qrf_vtol --hd_only=a_cg_qrf_vtol`. Checked by file hash
  over all 366 sheet files: only the five VTOL pictures changed (`a_cg_qrf_vtol.png`, `@2x`, `_spin`, `_spin@2x`,
  `wrecks/a_cg_qrf_vtol_wreck.png`); in `manifest.json` only those five file hashes changed. Cell size, pivot and
  frame list are the same.
- `assets/art/muzzle7.json` regenerated (`MUZZLE7 GEN units=454 buildings=44 unit_rows flash=5085 edge=864
  model=449`). Against the committed table only the VTOL's row changed. `muzzle12_model.json` is unchanged (the
  VTOL's tips did not move). Backups: `.plan/s12/tmp/vtolfix12/backup2/`.
- `tools/art/muzzle7.gd` is back to the committed code. The first pass had added a fallback (nearest hull pixel
  within 6 px); with the gun drawn in the "fire" frame it never runs, so it was removed.
- Tried and not kept: snapping the model tips on the first fire12 column instead of "fire". It moved the points of
  55 units, and for the VTOL row 4 it was 1.4 px off the gun in the recoil frames. The "fire" frame, now with the gun,
  gives 1 px or less in every row.

**Numbers (distance from the shipped shot point to the gun's end as each fire12 frame of the live sheet draws it,
worst frame, rows 0 to 7, px).**
- Committed (02b2ffc2): 1.0, 12.6, 2.0, 0.0, 2.0, 24.0, 0.0, 0.0.
- After the first pass (gun not drawn): 1.0, 5.1, 2.0, 0.0, 2.2, 3.0, 0.0, 0.0.
- Now: 1.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0. Every row within 1 px. Table row now
  [-14,-6] [-23,-16] [-19,-21] [-4,-26] [14,-24] [23,-13] [19,-8] [4,-3], codes `mmmnmmmn`.

**Other units on the same path.** The Cap Knife's wing-root cannon is drawn only when firing, the same way, but its
tip sits over the body, so every row is within 1 px; nothing to fix. Four rebuilt units have model tips 3.6 to 6 px
from anything drawn in every frame, including fire12 (g71_robot_mule row 6, g7_a_strike_drone rows 0 and 2,
g8_b_cargo_carrier rows 2, 4, 5, x_patron_cas rows 0 and 4). That is a different cause (the model point itself is off
the picture), so they keep the image rule and are listed below.

**Tests** (`tests/test_art12z.gd`; the first pass's two tests were replaced):
- `test_vtol_shipped_point_within_1px_of_the_drawn_gun`: the shipped `muzzle7.json` point against the shipped sheet's
  fire12 frames, all 8 rows, 1 px or less. With the first pass's table it fails: [1.0, 5.1, 2.0, 0.0, 2.2, 3.0, 0.0, 0.0].
- `test_vtol_measuring_code_gives_the_shipped_point`: runs `measure_unit` and `model_tips` on the shipped sheet; the
  rows must equal the shipped table, all come from the model tip, and be 1 px or less from the gun. With the
  fire12-snap trial code in `muzzle7.gd` (JSON not regenerated) it fails: rows differ, row 4 at 1.4 px.
- `bash tests/run.sh --only=test_art12z`: `RESULT pass=18 fail=0 files=1`, TESTS OK.
- Lane set `bash tests/run.sh --only=test_art12z,test_muzzle7,test_art,test_anim12,test_anim12_runtime,test_art_unique12,test_crew71`:
  `RESULT pass=55 fail=0 files=7`, TESTS OK. No picture-hash list needed a change.

**Picture.** `.plan/s12/tmp/vtolfix12/vtol_shipped.png`: the 8 facings as shipped, one row, 4x, the fire12_0 frame
(what shows when it shoots) with the shipped point in magenta inside a cyan ring.

**References.** Door guns stay on their pintles in flight: CH-47 window pintle M240 (DVIDS, Nebraska Guard door
gunner practice), HH-60 door and pintle gunner stations (twz.com, twin M240 door guns for HH-60), door gunner
overview (Wikipedia, "Door gunner"). The gun model itself is the one already drawn in the fire12 frames; it is not
changed, only shown in every frame.

**Still not right.**
- g71_robot_mule, g7_a_strike_drone, g8_b_cargo_carrier, x_patron_cas: some model tips lie 3.6 to 6 px off the
  drawn sprite, so those rows still use the image rule. Not traced.
- `muzzle12_model.json` is out of date for the Badger (a_mb_badger): re-running `muzzle12_gen.gd` moves its tips by
  1 to 2 px (its roof gun changed after the table was made). Not this lane's unit, so the table was left as
  committed and `muzzle12_gen.gd` output was not shipped.

**Orchestrator notes, 2026-12-08:** in facings 3 and 7 the VTOL's body hides the door gun, so the shot point there sits on the hull at the model tip. After the Badger roof gun was switched on, `muzzle12_model.json` and `muzzle7.json` were regenerated; only the Badger's rows changed. Idle frames, 8 facings: `.plan/s12/tmp/vtolfix12/vtol_idle_8.png`.
