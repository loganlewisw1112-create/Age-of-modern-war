# hook12b: Medevac Hook and fleet helicopter leftovers (G12 "Still not done", bullets 6 and 7)

Owner 2026-12-09: "fix everything left in the still not done list". Work by hook12ba (points 1-8), hook12bf
(frame 2 cable, tests, docs), hook12bg (end tests, hashes, check lines) and hook12br (fixes from an independent
review: section 2 "Waiting lifts", 2 "AI commanders", the revert check). Brief: `.plan/s12/fix12d_briefs.md` `## hook12b`.

Files: `sim/systems/hospital71.gd`, `tools/art/g12_roster_models_veh.gd` (the Hook's hoist cable only), the Hook's
art files, new `tests/test_hook12b.gd`. `sim/world.gd` got one line from the orchestrator (board need 3803): after
`Land12.on_applied`, `Hospital71.on_applied(self, c)` when `sys_state` has `hosp71`. Every change runs only where
`hosp71` state exists, which is Last Protocol, so a normal match is unchanged (five hashes below).

## 1. Where the Hook has a medical job

Found, no code changed:

- `hosp_medevac` exists only in Last Protocol. `Hospital71.validate_command` refuses it without `sys_state.lp`.
- A booking also needs the side's own `a_g71_hospital` (`content/g71/defs_g71_cn.json`, `buildable: false`). Only
  `LpSetup.build_g71` places it, from `content/g71_lp/lp_base_cnops.json`, for the Last Protocol side.
- In a normal match the G5 hospitals (`content/g5/support.json`, `a_hospital` / `b_hospital`) admit casualties that
  G5 Medical evac carriers bring in. Nothing books a lift there, and the Hook has no wounded slots, so it is not a G5
  evac carrier.
- Giving the Hook a job in a normal match changes a normal match, so it was not done. It was put to the owner as
  board need 3833 (`owner.base_change`), with the smallest change: make the Hook a G5 evac carrier (wounded slots) and
  let `medical.gd` pick a casualty up with the hoist instead of landing. The owner said no: the Hook stays Last
  Protocol only, and a normal match does not change.

## 2. A player's order cancels a lift

`Hospital71.on_applied(w, c)`, called from `world.gd` for each applied command. A direct order (move, attack and the
other `SimWorld.DIRECT_ORDERS`) from a player side to a booked helicopter:

- on the way out: the booking is erased, the casualty is not touched, the helicopter flies the order and is not
  sent back (Hook and fleet heli);
- in the hoist (lower, strap, up): the lift is cancelled; in lower he never moved, in strap or up he is put back at
  the hoist foot;
- once he is aboard (stow, flying back): the order is flown and the lift goes on, so nobody is lost.

Orders from a computer side (or with `ai_cmd`) never cancel. During the hoist a computer move is stopped and the
hover held. Before: on the way out the lift re-ordered the helicopter every 2 s, so a player's order was overridden.

Waiting lifts (hook12br). A review found the fix only half done: the helicopter the player ordered away was free, so
a second lift still waiting for a helicopter took it back on the next medevac tick and sent it to that casualty. Now
a helicopter ordered off a lift is marked (`h71po`, listed in `sys_state.hosp71.po`) and no lift is given to it until
the player's order is done: it has stopped, has no path, is not holding, and at least 5 s (100 ticks) have passed since
the order (so a stop order keeps it stopped a moment). Then a Hook is free again. A fleet heli then goes back on
Medical auto evac, centred where the player left it (so it is not flown away), so it is never left off auto evac and
still taken for lifts. Measured (two casualties, one Hook, `test_player_order_is_not_overridden_by_a_waiting_lift`):

| | before | after |
|---|---|---|
| Hook ordered away on the way out: ticks on the waiting lift during the order | 244 | 0 |
| same: distance from the player's target when it stops | 43.15 tiles | under 1.5 |
| Hook ordered away in the strap: ticks on the waiting lift / distance | 78 / 18.88 tiles | 0 / under 1.5 |
| Fleet heli, one more casualty than fleet helis: ticks on a waiting lift / distance | 214 / 39.75 tiles | 0 / under 1.5 |

After the order is done the waiting lift does get the Hook (same test).

AI commanders (hook12br). An AI commander's order (`ai_cmd`) to a player-side helicopter never cancels a lift. On
the way out this already held. In the hoist it did not: the hoist checks only whether the Hook moves, so any move on
a player side cancelled. Now `on_applied` marks a Hook in the hoist that gets an `ai_cmd` order (`h71ac`) and the hoist
stops that move and holds the hover, as for a computer side. Commanders pick armed units and the Hook is unarmed, so
this may never happen in play.

## 3. After the lift

When the Hook delivers (or its booking ends because he was admitted), it takes the next waiting lift of its side;
if none, it flies to its home pad if it has one, else back to where it stood when it was booked. Measured: back at
(79.0, 62.0), the booking point, 0.00 tiles off; a waiting lift is assigned on the delivery tick. Before: it stayed
over the roof pad.

## 4. Hoist side toward the camera

The hover facing is now picked from sheet rows 1, 2, 3, 4 only (the rows where the right cabin door faces the
camera). Approach rows 0-7 map to rows 1, 1, 2, 3, 4, 4, 4, 1. As the door slides open the Hook turns from its
arrival facing one row (45 degrees) every 3 ticks. Real crews put the hoist side toward the casualty (references in
`hookhoist12.md`: US Army UH-60 hoist photos and the TM work package).

Pixel counts, frame 6 (litter low on the cable), 1x sheet, per row 0-7:

| | r0 | r1 | r2 | r3 | r4 | r5 | r6 | r7 |
|---|---|---|---|---|---|---|---|---|
| open door px | 0 | 50 | 109 | 200 | 112 | 0 | 0 | 0 |

Rows 0, 5, 6 and 7 are no longer flown in a hoist. In rows 1-4, frames 1-12: door at least 3 px, litter 55-75 px in
frame 6 and at least 4 px in every frame, arm shown in every frame (drum in frames 1 and 11; in frames 2-10 the drum
or the light cable leaving its head).

## 5. The cable

Before: a see-through grey line (alpha 0.36), which vanished over dark ground. Now: one opaque pixel of light steel
(`HOOK12_CORE` 206, 210, 200); the sheet's outline pass gives it a dark edge on each side. It reads over dark ground
(the core) and over light ground (the edge). Still one pixel of cable, still bowing in the wash. The last run at the
hook is dark, except on a short cable of one or two runs (frame 2, litter just leaving the head), which is all core.
That last part is hook12bf's: before it, frame 2 in rows 1 and 4 had 0 core px and its drum hidden behind the litter;
now 10, 12, 11, 9 core px in rows 1-4. Core px per long-cable cell (frames 3-5, 8-9): 13 to 39; every core pixel
has a dark edge except one in one cell (27 of 28).

`tests/test_hookhoist12.gd::test_cable_is_a_thin_swaying_wire` counted see-through wire pixels that are no longer
drawn. With the owner's yes (board need 3834, directive 4028) only that test changed: `_wire_px` now matches the
opaque light core, the bowing check is kept, and a new check says the wire is never more than 2 px across in a pixel
row (measured widest 1). Long-cable cells: 13 to 39 core px, spread over 1 to 5 columns (2+ in 18 of 20 cells).

## 6. Fleet heli: admitted another way

`admit()` ends any helicopter booking for the admitted man on that tick: `evac_by` cleared, hoist state erased, the
fleet heli released (back on auto evac over its pad), the Hook sent home as in 3. Before: the fleet heli flew him
anyway and the admit at the pad failed until the hospital tick put his ward flag back.

## 7. Only the Hook regenerated

`tools/art/g12_roster.gd -- --only=a_cg_medevac_hook --hd_only=a_cg_medevac_hook`. sha256 of every file under
`assets/art` before and after (`.plan/s12/tmp/hook12bf/art_before.sha`, `art_after.sha`, 43,475 files): only
`g12_roster/units/a_cg_medevac_hook.png`, `a_cg_medevac_hook@2x.png` and `g12_roster/manifest.json` changed, and in
the manifest only those two file-hash rows. `assets/art/muzzle7.json` was not touched by this lane.

## 8. Pictures

`.plan/s12/tmp/hookhoist12/hook_base_8.png` (idle, 8 facings) and `hook_hoist_strip.png` (rows 1-4, the rows it now
hoists in), plus `.plan/s12/tmp/hook12bf/strip_dark.png` (same over dark ground) and `look_f1_4.png` (frames 1-4 of
rows 1 and 4 over dark and light ground). Looked at: door, arm, litter and cable show in every hoist frame; the cable
reads on both grounds.

## Check lines

- `bash tests/run.sh --only=test_hook12b`: RESULT pass=17 fail=0 (hook12br; was 12, plus 5 new tests).
- Revert check (`.plan/s12/tmp/hook12br/revert.sh`, log `revrun.log`; the reviewer's own run for 2, 2d, 4a, 6). Each
  fix was undone on its own and its tests run:

| fix undone | tests that fail |
|---|---|
| 2 player order cancels (reviewer) | 3 tests |
| 2 waiting lift does not take a helicopter the player ordered away (`h71po` skip) | `test_player_order_is_not_overridden_by_a_waiting_lift`, `test_fleet_heli_order_is_not_overridden_by_a_waiting_lift` |
| 2d computer orders do not cancel (reviewer) | 1 test |
| 2 AI commander order holds the hoist (`h71ac`) | `test_ai_commander_order_does_not_cancel_the_hoist` |
| 3 next waiting lift first (`_hook_home` a bare return) | `test_hook_takes_an_earlier_waiting_lift_on_delivery` (the older `test_hook_takes_the_waiting_lift_first` still passes: the ordinary tick gives the lift the same tick when its key sorts later), `test_hook_goes_back_after_the_lift` (reviewer) |
| 4a hover row (reviewer) | 2 tests |
| 4b turn one row every 3 ticks (`_hk_face` returns the hover row) | `test_hook_turns_two_rows_one_row_at_a_time` (rows 6-5-4 and 7-0-1; the older `test_hook_turns_as_it_settles` flies only one-row turns and still passes) |
| 6 admitted another way (reviewer) | 1 test |

  The cable art (5) was not reverted (that needs the art made again); it is checked only by the pixel tests.
- End list (`test_hook12b,test_hookhoist12,test_hooksim12,test_vtol12b,test_vtolrope12,test_vtolsim12,test_art12z,
  test_muzzle7,test_art,test_heli12,test_air12_close,test_creep_save12`, plus the files that read `hospital71.gd`:
  `test_aiair12,test_hospital71,test_infect71`): RESULT pass=150 fail=0 files=15, TESTS OK (hook12bg). A first run
  crashed in `test_art` when the machine ran out of memory (Godot alloc failed, rc 139); the rerun passed. hook12br rerun after its fixes, in two halves (one run died out of memory again, Rust alloc failed,
  `.plan/s12/tmp/hook12br/end_oom1.log`): RESULT pass=76 fail=0 files=7 and RESULT pass=80 fail=0 files=8, both
  TESTS OK (156 pass, 15 files; `end_a.log`, `end_b.log`).
- Five options-off hashes: 6ee9c0407535 9e73727e09b4 6520b431c8fe 9dfd6f4aef29 08f5ed47fe37 (all as before).
  hook12br rerun after its fixes: the same five (`.plan/s12/tmp/hook12br/hash.log`).

## Still not right

- A normal match has no lift bookings, so there the Hook has no medical job. The owner chose this (need 3833).
- Not watched in a real game window; checked headless and in sheet pictures only.
- The computer player books lifts only with the `tactical_ai` option on, in Last Protocol (lane aiair12, not this
  lane).
- The casualty in the litter is small at game scale.
- The cable art (5) has no revert check; its pixel tests were written against the new art.
- After the player's order is done, a fleet heli goes back on auto evac centred where the player left it, not over
  its roof pad; the player must send it home if they want it there.

## Seen in a real window (2026-12-10, window12)

On the night Last Protocol map the hoist cable is hard to see in one facing and not seen in the other, the Hook's
hull looks washed out under the rotor disc, and the litter is drawn on top of a wall when the casualty lies against
it. The line above that says the cable reads over dark ground holds for the 1x sheet pictures, not for that map.
