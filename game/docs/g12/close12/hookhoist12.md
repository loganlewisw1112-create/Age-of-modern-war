# hookhoist12: the Medevac Hook's rescue hoist

Owner, 2026-12-09: "fix the medevac hook the same way" (the same fix the QRF VTOL had: vtolrope12, vtolsim12,
vtoljoin12). Lane agents hookhoist12 (a), hookhoist12c, hookhoist12d. Nothing is committed; the tree is 181af109 with
the VTOL work and this lane's work on top.

## What was wrong

- **The picture.** `hook()` in `tools/art/g12_roster_models_veh.gd` drew, in every frame (idle, move, fire, landed,
  parked, banks, damaged, idle12, move12, the wreck and the icon), an open cabin door, the hoist arm, a cable paid out
  about 3 m and an orange litter swinging under it. A Hook flying home, or parked on its pad, still showed a stretcher
  hanging under it.
- **The game.** The Hook's definition has `"medevac": true`, but nothing in the game read that flag (the same as the
  VTOL's `capacity`). Hospital lifts (`hosp_medevac`, `sim/systems/hospital71.gd`) only used the hospital fleet
  helicopter (`hosp71_fleet: "heli"`). Before this lane a player could build a Hook, fly it and park it; it carried
  no one and never took part in a lift.

## What a player can do with a Hook now

- In a match with the Last Protocol hospital (the only place `hosp_medevac` exists), a side that owns a living Hook
  gets real lifts: the Hook is one of the side's lift helicopters (`Hospital71._helis`), and the nearest free one
  (fleet heli or Hook) takes each booking, as before.
- A Hook does not land for the casualty. It flies to a hover point beside him, so that the end of its hoist boom is
  right over him, holds still and runs the hoist:

  | phase | time | ticks | what happens |
  |---|---|---|---|
  | lower | 3 s | 60 | right cabin door slides open, boom swings out, empty litter goes down on the cable to the ground |
  | strap | 2 s | 40 | litter on the ground; from the first tick of this phase the casualty is in it (his unit is hidden and stays on the foot) |
  | up | 3 s | 60 | litter winched up, turning slowly |
  | stow | 1 s | 20 | litter pulled in at the door, boom folded, door shut |

  Then it flies him to the hospital's roof pad, where he is admitted, exactly as a fleet heli does.
- From the first strap tick to the end of up the casualty's unit stays on the hoist foot, where the litter is drawn.
  This holds for a downed (G5 wounded) soldier too, which is the case the hospital card books: G5 Medical moves a
  rider to his carrier every tick, so the hoist puts him (and his pinned spot) back on the foot every tick until the
  stow takes him into the cabin. (Fixed after the second review; before, a downed soldier sat at the hover point,
  about half a tile from the litter, for the whole strap and up.)
- A move order from the player during lower, strap or up cancels the pickup: the casualty is on the ground (in lower
  where he lies; in strap or up at the hoist foot, a downed soldier pinned there), his booking is cancelled, the Hook
  is free and flies the order. During the stow he is already in the cabin, so the lift goes on. (hook12b: a player's
  order now also cancels on the way out, for the Hook and the fleet heli; see `hook12b.md`.)
- If the casualty himself moves during lower (more than half a tile from the foot, or walking), the hoist stops at
  once and the Hook flies to a new hover point over him; his booking stays. He is never pulled back to the old spot.
  At the strap he is put on the foot from at most half a tile away (measured 0.31 tile). Only a soldier who can still
  walk can do this; the hospital card books downed soldiers, who cannot.
- If he is admitted another way while the Hook is on its way or hoisting (for example a G5 medical delivery into the
  hospital), the Hook's booking ends and the Hook is free. (hook12b: a fleet heli's booking now ends the same way and
  the heli goes home.)
- A Hook shot down mid-hoist follows the existing lost-lift rule: the casualty waits on the ground for the next
  helicopter. In lower he never left his spot; in strap or up he falls at the hoist foot (off the litter); in the stow
  he is in the cabin and is where the Hook fell.
- In a normal match (no Last Protocol hospital) the Hook still has nothing to do with wounded. Its pictures no longer
  show a litter.

## What changed

- `sim/systems/hospital71.gd` (owner approval for this unit, board fact `owner.authority`): `hoist12(u)` (def
  `medevac: true` and `aircraft: "heli"`), Hooks in `_helis`, the hover goal `_goal` / `_goal_f` (facing fixed when the
  lift is assigned, snapped to the 8 drawn rows, so the hover point does not drift), `_hoist_start`, `_hoist_tick` (runs
  every tick while a hoist runs, so the phases end on exact ticks; it pins the Hook on its hover point). Constants
  `HOIST12 = {lower_s 3, strap_s 2, up_s 3, stow_s 1, foot_u 0.2375, foot_v -0.475}`: the hoist foot is 0.95 m forward
  and 1.9 m to the right of the centre (4 m a tile), turned with the facing. State is plain data, saved and hashed:
  `hk12` on the Hook, `sys_state.hosp71.hk` (Hook ids in a hoist), booking phase `"hoist"`.
- `sim/render_snap.gd`: `snap.g7u[id].hoist12` for the view (table below); a Hook's casualty in the litter is hidden
  like any evac rider (`FLAG_ABOARD`).
- `tools/art/g12_roster_models_veh.gd` (`hook()` only; `vtol()` untouched): both cabin doors shut, the hoist boom
  folded aft along the roof edge over the right door, no cable, no litter in any base frame. New `hook_hoist12()` pose
  list (14 frames), `hook_foot12`, `_hook_door`, `_hook_hoist`, `_litter`, `HOOK12_FOOT (0.95, -1.9)`, `HOOK12_HZ 1.5`.
- `tools/art/g12_roster.gd`: `HOIST12 = {a_cg_medevac_hook}`; the hoist12 frames are drawn as their own ANIM12 set and
  the cell is fitted to hold them (cell 200x116 -> 200x140 at 1x, pivot moved with it).
- `assets/art/g12_roster/`: regenerated the Hook only (`-- --only=a_cg_medevac_hook --hd_only=a_cg_medevac_hook`). By
  sha256 of every file under `assets/art` (before / after: `.plan/s12/tmp/hookhoist12/before.sha`, `after.sha`) only
  the Hook's 11 files changed (sheet, @2x, masks, shadow, shadow8, spin, spin@2x, wreck, icon) and the manifest; in the
  manifest only the Hook's rows changed (`fh`, frames + 14 hoist12 names, `anim61.hoist12`, `anim61.muzzle` (the smoke
  point list of an unarmed unit, re-measured on the new cell), byte counts, file hashes). `assets/art/muzzle7.json` was
  left alone by the lane; that was a mistake, corrected below ("Muzzle table"). Backups: `.plan/s12/tmp/hookhoist12/backup/`.
- `presentation/view/veh_anim61.gd`: `hoist12_cols`, `hoist12_frame`, `hoist12_climb`, `hoist12_col`, `hoist12_cas`.
- `presentation/view/entity_layer.gd`: next to the VTOL deploy hook, a Hook with a `hoist12` entry draws the hoist
  column and its height offset; no hover bob while the litter is out.
- `content/g10/defs_g10_counterghost.json`: not changed (the existing `medevac: true` is now read).

## How the picture follows the sim

The view has no clock of its own. Every frame comes from the snapshot tick and the phase ticks:

| frames | when (ticks from the phase start) |
|---|---|
| 0 door sliding open | lower 0-5 |
| 1 boom out, litter at the head | lower 6-13 |
| 2-5 litter going down | lower 14-59, in four equal parts |
| 6-7 on the ground, casualty strapped in (alternate every 10 ticks: the cable sways) | strap |
| 8-11 winched up, turning | up, in four equal parts |
| 12 pulled in at the door | stow 0-9 |
| 13 boom folded, door shutting, no litter | stow 10-19 |

No `hoist12` entry (moving, landed, parked, cancelled, before or after the hoist) means base frames. The moving flag
is not read, so a one-tick moving blip cannot flicker. The casualty is drawn in the litter in frames 6-12 only, which
start on the tick the sim hides his unit; before that he is the real unit standing at the hoist foot. He is never drawn
twice (checked every tick in the end-to-end test).

The hoist frames draw the craft 1.5 m higher than the base frames. Without that, the litter on the ground was hidden
under the hull in sheet rows 5, 6 and 7. The view eases into that height while the door opens (lower ticks 0-13) and
back while the door shuts (stow ticks 10-19), so the first and last hoist frames do not jump (at most 1.5 px a tick).

### Snapshot fields: `snap.g7u[id].hoist12`

| field | meaning |
|---|---|
| `ph` | `"lower"`, `"strap"`, `"up"` or `"stow"` |
| `t0` | tick the hoist began (the Hook held still over him) |
| `t1` | tick the current phase ends |
| `ts` | `{lower, strap, up, stow, end}`: tick each phase begins (`end` = stow over) |
| `end` | same as `ts.end` |
| `at` | hover point (tiles) |
| `f` | facing, snapped to the 8 drawn rows |
| `foot` | hoist foot on the ground (tiles) = where the casualty is |
| `cas` | casualty entity id |

## References (looked at before drawing; 2 web searches, no page fetches)

- DVIDS, Alaska Army National Guard HH-60M Black Hawk rescue hoist training, images 7954071, 7954077, 7954081
  (2023-07-26): flight medic on the hoist cable, the crew chief guiding the cable from the open right cabin door, the
  hoist on its boom above the door.
- DVIDS image 673936, joint medevac operation: litter stirrups into the HH-60M's litter pan, the casualty strapped in.
- DVIDS news 521114 (2008): the HH-60M's hoist is external and electric, so it takes no cabin space.
- US Army TM work package for the UH-60 rescue hoist (recoveryvehicles.tpub.com TM 1-1680-320-13&P): "reel cable all
  the way up and rotate boom in to stowed position": the boom folds in when the hoist is not in use.
- Collins Aerospace Goodrich rescue hoist 44311 (UH-60L / UH-60M).
What the drawing takes from them: the hoist boom over the right cabin door, door open only for the hoist, cable with a
Stokes-style litter on a four-leg bridle, the litter turning slowly on the way up and pulled in through the door, boom
folded and door shut in transit.

## Pictures for the owner (new design only)

- `.plan/s12/tmp/hookhoist12/hook_base_8.png`: idle, 8 facings, 2x, whole aircraft in frame (the rotor blades are the
  separate spin layer in the game and are not in this sheet picture).
- `.plan/s12/tmp/hookhoist12/hook_hoist_strip.png`: 3x, the hoist in order (base frame, frames 0-13, base frame) for
  sheet rows 2, 3 (hoist door toward the viewer) and 6, 7 (hoist door on the far side), each frame at the height the
  view draws it.

## Check lines

- `bash tests/run.sh --only=test_hooksim12`: 8 pass (lift goes to the Hook; phases on exact ticks from the hover,
  never landed; foot turned with the facing; move order cancels in lower and strap; Hook lost mid-hoist; save / load in
  each phase gives the same hash; snapshot fields; fleet heli lift identical to HEAD).
- `bash tests/run.sh --only=test_hookhoist12`: 8 pass (no cable, litter, casualty or open door in any base frame,
  wreck, icon or spin layer; hoist frames tell the rescue; litter on the sim foot in all 8 rows, 3 px or less (measured
  dx -2..0, dy -3..-2); picker follows the phase ticks; end-to-end every tick; columns by name; entity_layer hook;
  unarmed).
- Fleet heli as on HEAD: `.plan/s12/tmp/hookhoist12/head_probe.gd` reloads `hospital71.gd` with the HEAD 181af109 copy
  (`head_hospital71.gd`) and measures the fleet-heli lift: aboard tick 140, admitted tick 270, same 6 heli positions,
  with HEAD and with this lane's file.
- Revert check: with the entity_layer hook switched off, `test_entity_layer_hook_draws_hoist_columns` fails.
- Five options-off hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (unchanged).

## Picture fixes after the picture review (hookpic12, 2026-12-09)

The picture review (`.plan/s12/tmp/review/findings_rv6p.json`, P1 to P4) found four faults. What was done:

- P1, two rotor discs. The hoist frames draw the Hook 1.5 m higher in the cell (HOOK12_HZ), and the VTOL's deploy
  frames do the same. The spin layer (the rotor disc) stayed at the base frame's hub, about 15 px under the drawn hub,
  so two discs showed. `presentation/view/entity_layer.gd` now lifts the spin layer by the same amount on a hoist or
  deploy frame (`spin_dy`). Checked by driving the real `EntityLayer._refresh` headless in all 8 facings for both units:
  one disc, on the hub. Tests: `test_one_rotor_disc_on_the_hoist_frames` (Hook) and the hookpic12 test in
  `tests/test_vtolrope12.gd` (VTOL). No art changed for P1.
- P2, jump when a hoist ends early. Before, a hoist cut short (move order in lower, strap, up or stow; Hook destroyed)
  dropped the craft 14.7 px in one tick. `VehAnim61.hoist12_col` now remembers the last hoist height per unit and sinks
  back over at most 8 snapshot ticks (HOIST12_SINK_T), 1.8 px a tick, as the normal end does. Tests:
  `test_hoist_cut_short_sinks_back`, `test_entity_layer_hoist_cut_short_does_not_jump`. The VTOL's rope drop already
  sinks back when cut short (`deploy12_col` "close", 0.3 s), so it was left as it is.
- P3, the cable was a thick black rod. Cause: the cable was a 1 px opaque line, and the sheet's outline pass puts a dark
  edge on both sides of every solid pixel, so it came out 3 px wide and black. Now the cable is drawn see-through
  (steel grey, alpha 0.36). The outline pass treats alpha under 0.6 as empty, so it leaves the wire alone. Two runs of
  the cable share an end pixel; 0.36 is chosen so that pixel, blended twice, is still under 0.6 (a first try at 0.55
  went solid at every joint and looked like a bead chain). The cable bows with a slight S in the rotor wash, and its
  run count follows its length, so short cables have no stacked joints. Only the Hook's hoist frames changed.
  Test: `test_cable_is_a_thin_swaying_wire` (counts see-through wire pixels in the long-cable frames 3-5 and 8-9 on the
  door side, at least 6 a cell, bowing over 2+ columns; the old opaque rod has none). The cable count in
  `_stats` (test 2) now counts the wire too; its limits did not change.
  (hook12b: the see-through wire vanished over dark ground. The cable is now one opaque pixel of light steel with the
  outline pass's dark edge on each side, still 1 px of cable and still bowing. With the owner's yes (board need
  3834), `test_cable_is_a_thin_swaying_wire` now counts the light core pixels instead of the see-through ones, keeps
  the bowing check, and checks the wire is never more than 2 px across.)
- Art: regenerated the Hook only. By sha256 of every file under `assets/art/g12_roster` and `muzzle7.json`, before
  (`.plan/s12/tmp/hookpic12a/hash_before.txt`) and after (`.plan/s12/tmp/hookpic12b/h6.txt`, same after the last run):
  only `units/a_cg_medevac_hook.png`, `units/a_cg_medevac_hook@2x.png` and `manifest.json` changed. `muzzle7.json` was
  byte-identical after this round (see "Muzzle table" below). The VTOL's art did not change, so
  `vtol_deploy_strip.png` was not redrawn.
- P4, the 8-facing probe (`.plan/s12/tmp/hookpic12b/probe8.gd`, log `probe8.log`). It puts the Hook on each of the 8
  sides of the casualty, books a real lift and, every tick, checks the frame the view picks against the sim phase. Result
  in all 8 facings (sheet rows 0-7): all 14 hoist frames shown, every frame in its phase, the Hook never landed or moved
  during the hoist, the casualty never drawn twice and never missing, the largest height step 1.47 px a tick, base
  frames only after the hoist.

What a player sees in each facing (sheet row; the hoist door is on the Hook's right side):

- Rows 1, 2, 3, 4 (door toward the viewer): the whole rescue reads: door slides open, boom swings out, the litter goes
  down on a thin swaying cable, the casualty is strapped in, the litter comes up turning and goes in at the door, door
  shuts.
- Rows 0, 5, 6, 7 (door away from the viewer): the door and the boom are behind the hull. The
  litter shows only low on the cable and on the ground (frames 4-8); close under the cabin (frames 1-3, 9-12) it is
  hidden by the hull, as it would be from that side. A player sees the Hook hover still, a litter appear under it,
  the casualty vanish into it, and the litter rise out of sight.
- In every facing the cable is faint: a 1 px see-through grey line. Over light ground it shows; over dark ground or
  the Hook's own hull it is hard to see.
- (hook12b) The Hook no longer hoists in rows 0, 5, 6 and 7: as it settles into the hover it turns, one row every 3
  ticks, to the nearest of rows 1-4, so the door side faces the camera. The cable is now a light core with a dark edge
  and reads over dark and light ground. See `hook12b.md`.

Check lines for this round:

- `bash tests/run.sh --only=test_hookhoist12,test_vtolrope12,test_vtolsim12,test_art12z,test_draw12z`: RESULT pass=79
  fail=0 files=5.
- Five options-off hashes: `6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37` (unchanged).

## Sim fixes after the second review (hookhoist12r, 2026-12-09)

The second review (rv6s) found that the real player path was never tested: the hospital card books only G5 downed
soldiers, and every test used a soldier who was merely hurt. What was done (all in `sim/systems/hospital71.gd`, Hook
only; the fleet heli and the abstract lift are untouched):

- A downed casualty stayed at the hover point, not on the foot, for all of strap and up (G5 Medical moves a rider to
  his carrier every tick). Now the hoist puts him and his pinned spot (`wnd_pos`) back on the foot every tick of
  strap and up (`_put_on_foot`). A cancel in strap or up leaves him pinned at the foot; before, he ended at the hover
  point (79.84, 109.76) instead of the foot (80.00, 110.00).
- A casualty who walked during lower was pulled back 6.24 tiles at the strap. Now the hoist stops as soon as he moves
  (walking, or more than `walk_r` 0.5 tile from the foot); the booking stays and the Hook hovers over him again. A
  Hook does not start a hoist over a walking man.
- A Hook lost in strap or up: the casualty now falls at the foot and his rider flag is cleared at once; the Hook's
  hoist state is erased (no hoist frames on a wreck).
- Admitted another way during a Hook lift: the booking ends and the Hook is free (before, he was flagged aboard the
  Hook while inside the hospital).
- Tests added to `tests/test_hooksim12.gd` (9 to 17): downed casualty on the foot every tick; downed cancel in strap
  and up; cancel in up and in the stow; Hook lost in lower, strap, up (downed) and stow, hoist list empty at once;
  hover pin; strap puts him on the foot on its first tick; foot = the model's hoist arm (catches a flipped side);
  walk-off in lower; admitted during the lift. `tests/test_hookhoist12.gd` gets `test_end_to_end_wounded_casualty`
  (the view test with a downed soldier: frame per phase every tick, on the foot, never drawn twice).
- Revert check (`.plan/s12/tmp/hookhoist12r/mut.gd`, in memory, log `mut.log`): each of 9 reverts fails its test
  (rider pin, wnd_pos, lost-at-foot, lost list cleanup, hover pin, strap set_pos, foot side, walk stop, admitted).
- `bash tests/run.sh --only=test_hooksim12`: RESULT pass=17 fail=0.

## Muzzle table (orchestrator, 2026-12-09)

`test_muzzle7::test_tips_lie_on_the_barrel_in_the_fire_frame` failed for the Hook after the art change: the muzzle
generator had read the old baked-in orange litter as a muzzle flash, so the Hook's stored points sat on a litter
that is no longer drawn. `tools/art/muzzle7_gen.gd` was run again. Compared with the committed file, only the
`a_cg_medevac_hook` entry changed (rows `fnffefff` -> `eneeenee`: edge points on the hull, no flash points). The
Hook is unarmed, so nothing fires from these points. `bash tests/run.sh --only=test_muzzle7`: 8 pass.

## Still not right

- The Hook only does lifts where `hosp_medevac` exists: Last Protocol matches with the hospital. Elsewhere it still has
  no medical job. The owner decided (board need 3833) that the Hook stays Last Protocol only.
- (hook12b fixed: a player's order on the way out now cancels the lift; after a lift the Hook goes back to where it
  stood or takes the next waiting lift; the Hook turns to show the door side for the hoist; the cable reads over dark
  ground; a fleet heli's booking ends when its casualty is admitted another way. See `hook12b.md`.)
- The casualty in the litter is small at game scale (an olive body, a helmet and two white straps).
- The computer player books lifts only with the `tactical_ai` option on, in Last Protocol (lane aiair12).
- Save and load after the casualty is admitted (about 500 ticks after the booking) gives a different final hash in
  `sys_state.creep` and `fissures7.age`. The HEAD hospital file with a plain fleet heli does the same, so it is not
  from this lane; it belongs to whoever owns creep / fissures7 save and load.
- From rows 0, 5, 6 and 7 the rescue would be only half seen (door, boom and the top of the cable behind the hull);
  since hook12b the Hook turns to rows 1-4 before it hoists, so a hoist is no longer drawn in those rows.
