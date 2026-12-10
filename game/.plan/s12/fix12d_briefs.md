# G12 "Still not done" round (owner 2026-12-09: "fix everything left in the still not done list")

The list is in `docs/G12_LATER_SLICES.md` under **Still not done** (read it). Every lane below closes its own
bullets. G12 only: no G13 work. The tree is committed and pushed at `434e88f1`; all work sits on top, uncommitted.

First read "Rules for every lane" at the top of `.plan/s12/fix12c_briefs.md` (game folder, Godot path, board posts,
hash rule, file ownership, art rules, doc rules). They all apply here, with these changes:

- The owner's sentence above is the authority to change sim, content and art for the items in the list (board fact
  `owner.authority`). It is not authority to change a normal match: the five options-off hashes must still hold.
  Where a bullet cannot be closed without changing a normal match, post `need owner.base_change` with the evidence
  and the smallest change, and finish the rest.
- Never change an existing test expectation. If one must change, post `need` naming test and line, and carry on.
- Each code fix gets a test that fails when the fix is reverted. Check the cause yourself before changing code.
  Write measured numbers, before and after, in the lane doc `docs/g12/close12/<lane>.md`.
- Do not edit `docs/G12_LATER_SLICES.md`. Post a `need` with the exact final wording for your bullets: what is
  now fixed, and plainly what is still not right.
- Several lanes run at once. Run at most one Godot at a time per agent, never kill a Godot you did not start, and
  expect timing tests to be slow. Edit shared files with small local edits only (never rewrite a whole file).
- No deployment gear in base art (ropes, hoists, litters, open doors only as their own animation tied to a real sim
  deployment). Show only the new design in pictures, never old-versus-new.
- Work fast. No new scope. If a bullet says "owner choice" or "the owner has not looked", it is not yours.

## aiwave12: computer player numbers (bullets 1 and 2)

Read `docs/g12/close12/ai12.md`, `wave12.md`, `econ12.md` first (what was tried, the probes, the numbers).
1. With `tactical_ai` on, at least two thirds of planned waves must strike (now 59%). Same probe, maps and seeds as
   wave12.md. Find from match evidence why the other waves do not strike before changing anything.
2. Missions are few (3 in 12 side-matches). Make the computer send missions often enough that "reach the target
   alive" can be measured on at least 12 missions, and report that number honestly.
3. With `tactical_ai` on, building units while saving must not cost research: Human A v Machine, six seeds, at
   least 18 projects again, with the steady unit flow kept.
4. Catalog units come late (often after 15 minutes) and Human B and Shadow have none. Give Human B and Shadow
   catalog units to build through the same stage and build-list rules, and bring the first catalog unit of every
   side forward to about 10 minutes in a normal-length match. Show them built and used in real matches.
All of it stays behind `tactical_ai`. Ordinary matches are the owner's choice and do not change.
Owns `sim/ai/` (all files), the computer's build-list content, new test file `tests/test_aiwave12.gd`.
Run at the end: every test file that names `sim/ai/` code or `tactical_ai` (grep), then the five hashes.

## vtol12b: QRF VTOL leftovers (bullet 5)

Read `docs/g12/close12/vtolrope12.md`, `vtolsim12.md` and the VTOL sections of `fix12c_briefs.md`.
1. Side-on facings: the far rope hangs straight behind the near one. Draw the two ropes so both read (the far rope
   from the far door, offset as the real geometry gives, a little fainter), in the deploy frames only.
2. The selection ring and health bar must follow the craft's drawn height during the higher drop hover (and for
   the Medevac Hook's hoist hover; the same code). In `presentation/view/entity_layer.gd`, small local edit.
3. The door gun is hidden under the wing in two facings, so shots there start from the wing. Fix at the source:
   either the gun mount is drawn where it can be seen in those facings (look at real V-22 / V-280 door or ramp gun
   photos first), or the muzzle point for those rows is the drawn gun. The shot must start at a drawn gun.
4. Regenerate only the VTOL; every other unit's files stay byte-identical (hash before and after). Rerun
   `tools/art/muzzle7_gen.gd` and check only the VTOL's entry changed.
5. Refresh `.plan/s12/tmp/vtolrope12/vtol_deploy_strip.png` and a base 8-facing picture; look at them yourself.
Owns `vtol()` and its helpers in `tools/art/g12_roster_models_veh.gd`, `tools/art/g12_roster.gd`, the VTOL's files
under `assets/art/g12_roster/`, `assets/art/muzzle7.json` (VTOL entry), `presentation/view/veh_anim61.gd`,
the ring and bar code in `entity_layer.gd`, new tests in a new file `tests/test_vtol12b.gd`.
Run at the end: `test_vtol12b,test_vtolrope12,test_vtolsim12,test_hookhoist12,test_hooksim12,test_art12z,test_muzzle7,test_art,test_anim12,test_art_unique12,test_draw12z,test_view5,test_view6`, then the five hashes.

## hook12b: Medevac Hook and fleet helicopter leftovers (bullets 6 and 7). Starts after vtol12b ends.

Read `docs/g12/close12/hookhoist12.md` and `## hookhoist12` / `## hookpic12` in `fix12c_briefs.md`.
1. The Hook has a medical job only where the Last Protocol hospital takes bookings. Find exactly which matches
   have `hospital71` bookings and why the others do not. Give the Hook its lift wherever its side has a hospital
   that can admit casualties. If that changes a normal match (hashes), put it behind the option the hospital system
   already uses and post `need owner.base_change` describing what a normal match would need.
2. A player's move order on the way out is overridden until the hoist starts. Make a player's move order cancel
   the lift cleanly at any time (booking released, casualty untouched or put back, nobody lost or doubled), for the
   Hook and for the fleet helicopter. The computer's own orders must not cancel it.
3. After a lift the Hook waits at the roof pad. Send it back to where it stood when it was booked (or its home
   pad if it has one), unless another lift is waiting.
4. In the four facings where the hoist door is turned away, door, arm and litter are hidden. Real crews put the
   hoist side toward the casualty: turn the Hook, as it settles into the hover, to the nearest facing that shows
   the hoist side to the camera, and check by pixel count that door, arm and litter show in every hoist it flies.
5. The cable is a faint 1 px line that vanishes over dark ground. Keep it thin and swaying (the owner rejected a
   thick rod) but readable over dark and light ground, for example a light core with a dark edge. Hoist frames only.
6. Fleet helicopter: if its casualty is admitted another way during the lift, release the booking at once and
   send the helicopter home.
7. Regenerate only the Hook; other units' files byte-identical; `muzzle7.json` unchanged by you.
8. Refresh `.plan/s12/tmp/hookhoist12/hook_base_8.png` and `hook_hoist_strip.png`; look at them yourself.
Owns `hook()` and its helpers in `tools/art/g12_roster_models_veh.gd`, the Hook's art files, the Hook part of
`presentation/view/veh_anim61.gd`, `sim/systems/hospital71.gd`, `sim/render_snap.gd` (hoist fields), new test file
`tests/test_hook12b.gd`. Do not undo vtol12b's work in the shared files.
Run at the end: `test_hook12b,test_hookhoist12,test_hooksim12,test_vtol12b,test_vtolrope12,test_vtolsim12,test_art12z,test_muzzle7,test_art,test_heli12,test_air12_close,test_creep_save12` plus every test file that reads `hospital71.gd` (grep), then the five hashes.

## muzzle12b: muzzle tips on four rebuilt units (bullet 4). Starts after hook12b ends.

Read `docs/g12/close12/art12z.md` and "vtolfix12" in `fix12c_briefs.md` (the same fault, fixed for the VTOL).
`g71_robot_mule`, `g7_a_strike_drone`, `g8_b_cargo_carrier`, `x_patron_cas` have model tips 3.6 to 6 px off the
drawn sprite in some rows, so those rows keep the rule-set point. Find which rows and why (model point,
projection, mirrored frame, hand-set row), fix at the source so the generator writes a point on the drawn muzzle
in every row, regenerate only what is needed, and check every other entry of `assets/art/muzzle7.json` is
unchanged. Older units without a 3D model keep rule-set points: measure how far those points are from the drawn
muzzle (worst and median, per unit) and write the table in the doc; fix any that are more than 4 px off by
correcting the rule row, not by redrawing.
Owns those four units' models and art files, `tools/art/muzzle7_gen.gd`, `assets/art/muzzle7.json`,
`assets/art/muzzle12_model.json`, new test file `tests/test_muzzle12b.gd`.
Run at the end: `test_muzzle12b,test_muzzle7,test_art12z,test_art,test_art_unique12,test_anim12`, then the hashes.

## draw12b: stand-in icons and main-thread reads (bullet 3)

Read `docs/g12/close12/draw12z.md`, `view12.md` and "drawmain12" in `fix12c_briefs.md`.
1. Units that do not come from a building production queue (CN facility units, drone bays, the Machine, Hive and
   Patron systems, reinforcements) and units spawned straight onto the map can show the stand-in icon for about
   0.5 s when many types appear at once. Prefetch their sheets on the worker path before they appear (when the
   source system or trigger is known, at match load for the side's possible spawns) so the stand-in shows for no
   more than a few frames. Measure stand-in time before and after on a probe that spawns 30 types at once.
2. About 143 facility-sign and effect pictures are read on the main thread at view setup (75 to 93 ms). Move them
   to the worker path; measure main-thread read count and time before and after.
Owns the view and sheet-loading files draw12z and drawmain12 changed (list from the docs), new test file
`tests/test_draw12b.gd`. `presentation/view/entity_layer.gd` is shared with vtol12b (ring and bar height only):
touch only sheet and icon loading there, with small local edits. `veh_anim61.gd` is not yours.
Run at the end: `test_draw12b,test_draw12z,test_view12_close,test_view5,test_view6,test_thread,test_hot_state,test_art`.

## scen12b: scenario writer (bullet 8)

Read `docs/g12/close12/scen12.md` and `world12z.md`.
1. Hard and Easy scale only the scenario's own forces. Make them scale the map's own units too when the map's
   content is in use (same rule, same numbers), and say so in the scenario screen and the report.
2. A map trigger or the headquarters rule can end the match before the scenario decides. Give the scenario screen
   a clear choice of who decides the end (the scenario's objectives alone, or the map's rules too); with
   "scenario alone" no map trigger and no headquarters rule ends the match. Pick the default that makes a written
   scenario always reach its own end, and keep the report line honest.
Owns the scenario writer files (`presentation/...scen...`, `sim/...scenario12...`), new test file
`tests/test_scen12b.gd`. All of it is inside the scenario writer; a normal match must not change.
Run at the end: `test_scen12b,test_world12z` plus every test file that names `scenario12` (grep), then the hashes.

## timber12b: timber lane (last bullet)

Read `docs/g12/close12/wood12s.md`, `small12z.md` and "timberfix12" in `fix12c_briefs.md`.
1. The park cell on the building's edge stays open. Shut it to every unit but the wood building's own vehicle,
   without trapping a unit that already stands there.
2. Only move orders are sent round a shut lane. Send every order type that paths a ground unit (attack-move,
   patrol, follow, gather, build, retreat, the computer's orders) round it the same way.
Timber gathered per 10 minutes must not drop for any side (measure before and after, the timberfix12 probe).
Owns `sim/systems/timber12.gd` lane code and the pathing hook it uses, new test file `tests/test_timber12b.gd`.
If the fix changes a normal match (hashes), stop and post `need owner.base_change`.
Run at the end: `test_timber12b,test_small12z` plus every test file that names `timber12` (grep), then the hashes.

## aiair12: the computer uses the VTOL and the Hook (parts of bullets 5 and 6). Starts after aiwave12 and hook12b.

With `tactical_ai` on only: the computer player uses the QRF VTOL as a carrier (loads a squad, flies it to a wave
or mission target, fast-ropes it down with the real `fast_rope` order, goes home) and books Medevac Hook lifts for
its wounded through the same `hosp_medevac` order a player uses. Show both in real matches (counts per match) and
that a match without `tactical_ai` is unchanged (hashes).
Owns `sim/ai/` (aiwave12 has finished), new test file `tests/test_aiair12.gd`. It does not edit `transport.gd` or
`hospital71.gd`; if an order is missing something, post `need`.

## window12: watched in a real game window (the "not watched" parts of bullets 3, 5, 6). Runs last.

Run the game in a real window (not headless) with a small driver script under `.plan/s12/tmp/window12/` that sets
up each case, and save real window screenshots (the viewport image) for: a paused match at far zoom (decor and
units drawn); a QRF VTOL fast-rope drop from start to end (6 frames); a Medevac Hook hoist from start to end
(6 frames, in two facings). Look at every picture yourself and write what a player sees, plainly, in
`docs/g12/close12/window12.md`. Fix nothing; report anything that looks wrong as a finding. Close the window when
done and kill only the Godot you started.

## muzzle12c: flash drawn under five flying units (found by muzzle12b, board need 3919)

Read `docs/g12/close12/muzzle12b.md` (the Patron CAS fix is the pattern) and board post seq 3919.
`x_stealth_transport`, `x_silent_rotor`, `x_stealth_drone`, `x_shock_drone` and `x_recon_drone` draw their fire-frame
muzzle flash below the aircraft: the model is lifted by its flying height inside the model function but the muzzle
point and the flash are projected on the unlifted pose, so the shot point is up to 25 px under the gun. Fix it at the
source the way muzzle12b fixed `x_patron_cas` (the lifted point in each unit's model), rebuild only those five units,
regenerate `assets/art/muzzle7.json`, and prove by file hash that no other unit's files or table entries changed.
Check every armed row of the five by pixel: the point is on the drawn gun and the flash is at the gun. Look at a
picture of each yourself. Also check by eye the 13 flagged older units muzzle12b did not look at, and write the
result per unit in the doc.
Owns `tools/art/g12_rb_xair_models.gd`, `tools/art/g12_rb.gd` (only if the fix cannot live in the models), those five
units' art files, `assets/art/muzzle7.json`, `assets/art/muzzle12_model.json`, new test file `tests/test_muzzle12c.gd`,
doc `docs/g12/close12/muzzle12c.md`. Another agent regenerates the Medevac Hook at the same time: run your
generator only for your five units and never rewrite the manifest rows of any other unit.
Run at the end: `test_muzzle12c,test_muzzle12b,test_muzzle7,test_art12z,test_art,test_art_unique12,test_anim12`, then the hashes.
