# S2-fix21 code review (reva37, Opus 5.5): 85ee7c6af..6d55fc29e on g13-s2

Scope: `git diff 85ee7c6af 6d55fc29e -- game/sim game/presentation game/tests game/tools` (16 files). Rulings read: B-284, B-288, B-288.tests,
B-294.repair_gate, look.s2, B-290, B-291, card.vehicle_spaces, test.b235_b237_fixture, expect.b278, B-278, B-271, A58.moving, A58.pose,
carrier.g12move, b263.b235; the S2-fix20 review (reva36). Runs: on a scratch copy of exactly 6d55fc29e (scratchpad a37/game; the worktree's
uncommitted bunker_hud.gd / test_look13s2.gd edits from s2-fx103 are not in it).

## Verdict
**REJECT** on B-297 (rule breach: G13 drives away a vehicle the player placed or stopped) and B-299 (broken control: a cabin vehicle's
right-click deploys the floor's infantry). Both shown by a failing probe. B-284, B-285, B-286, the B-288 set-down and the B-294 sim gate hold, and
their new tests can fail (4/4 mutants killed).

## Findings
1. **B-297 (major, owner rule) trips13.gd:390-396, 431-448; understrike_floor11.gd:533-557: PARK_WHY outlives a player order.**
   - `_park_spot` sets PARK_WHY whenever it finds no clear spot, also when only probing (`_way_spot` for an idle vehicle at the landing,
     `_make_way`). Only a later `_park_spot` clears it; `apply_command` never does.
   - `retry_parks` treats any vehicle with PARK_WHY and no order as waiting and gives it a move order once a spot clears.
   - Probe P1: player Move to a free point; it arrives (order `{}`), PARK_WHY still set; a bay frees; it is driven 8.78 tiles away. P1s: after a
     player Stop it is driven 7.31 tiles away. FAIL both.
2. **B-298 (medium, f5 / two vehicles one spot) trips13.gd:405-424: `_leaving` counts a vehicle as gone by its trip phase.**
   - A vehicle standing still in its bay on a trip in phase `held` (or to_portal/at_portal before it moves) does not count for `_spot_clear`.
   - Probe P2 (fabricated trip entry): `_spot_clear` on the IFV's own spot is true with the trip, false without. FAIL.
   - The parker's target is fixed when given; nothing checks it again if the trip stays held, is cancelled, or the vehicle is re-ordered and
     stops. That answers 3d: yes, two vehicles can be sent to one spot. Real-play reach with a real held trip NOT VERIFIED.
3. **B-299 (medium, broken control) under_floor_view.gd:270 + 2685-2690.**
   - B-292 made the cabin rider selectable on the cabin's floor. `_right_click` calls every selected unit not in `floor.vehicles` infantry.
   - The rider is still in its source floor's list, so on the cabin's floor right-click on the lift or the stairs sends
     `understrike_deploy_infantry`. understrike11.gd:475-483 then deploys all infantry stationed on that floor, none of which was selected.
   - Probe V1: stairs -> `["understrike_deploy_infantry"]`, lift -> `["understrike_deploy_infantry"]`. FAIL. (Surface-lift cargo had the same
     split before: pre-existing; B-292 widens it.)
   - A plain right-click on the floor goes through `_order` -> `understrike_order`, the normal command path (apply_command keeps phase lift):
     correct. No sim writes from the view (`_update_transfer_cabin`, `_cabin_riders`, `_lift_words` only read).
4. **B-300 (low, text that lies) bunker_hud.gd:263-265.** The card's `repairing` ignores `FullFloor13.in_repair_bay`: on a full Workshop a vehicle
   driving to its bay shows "Repairing" and hides its Moving line while the sim gives it no hp (B-294 gate). test_b294_card_shows_one_state_line_
   when_repairing asserts this ("still Repairing with a move order"). The look.s2 ruling says Repairing wins once the vehicle is in its bay.

### Checked and holding (by reading, plus the runs below)
- a. **B-284** trips13.gd:1279-1294: the floor is `max(best, pose) - EPS` per hull. A step is refused below `best - EPS` (`_step_blocker`
  1253-1257). The reset happens only when the pose reads more than EPS below best, and no own step can end there, so the carrier cannot use it
  to creep. One residual: Floor11 line 711 turns a unit to face a threat without a step. A pose that reads deeper only because of that turn
  resets the floor. NOT VERIFIED that a carrier ever takes that path. **B-285** `prune_overlaps` (1297-1313) erases an entry for any hull not
  in `_hulls` now or not overlapping, and every entry for a cabin rider. Gated on network13 (floor11:589). Mutants MR1 and MR2 are killed.
- b. **B-286**: `_still`/`_hulls` skip `_aboard(w)`. Every production caller in the diff passes `w`: `_drive_to`, `_drive_lift`, `_drive_off`,
  `_way_spoiled`, `_spoil_step`, `_way_imminent`, `step_blocked`, `_replan_plain`, `_free_spot`, `lift_landing`, `lift_spots`,
  `_note_lift_block`, `cabin_wait`, `_clear_way_run`, `_tick_to_portal`, `_tick_to_bay`, `_send_clear`, `_make_way`, `_to_bay`, links13
  `_send_home`, fullfloor13 `_move_words`. I found no production caller in the diff without `w`; tests call some without it (allowed by the
  ruling). Mutant MR3 is killed.
- c. **B-288** `make_landing_way` (trips13.gd:1405-1426) picks only a non-carrier with an empty order. Hold is `{"type":"hold"}`, so it is
  never picked. It moves one mover per floor (WAY_KEY) and names the reason on the mover. `lift_spots` gives non-carriers their G12 spot when
  clear, else the carrier search, else a wait with a reason (`_note_lift_block`). The only "moved under a player order or stance" path I found
  is finding 1, through PARK_WHY that the probing in `_way_spot` leaves on the vehicle. No loop seen: the single mover gate plus a target
  checked clear of the other hulls.
- d. **B-296** `_unboard` (3815-3836) keeps the passenger aboard with no clear spot and restores its pose. Cosmetic: a passenger with no
  earlier `ufp` keeps (-99,-99) after a failed try.
- e. **B-294 gate** understrike11.gd:1204-1206: gated on `w.sys_state.has("network13")`. `in_repair_bay` returns true for any floor that is
  not `full13 == "workshop"`, so a G12 workshop with network13 on repairs as before. G13 off is untouched (hash5 not rerun by me). Mutant MR4
  is killed.
- f. `RAIL_REACH` (portal_view13 797-810) only changes draw order. `_label_clear` drops a label when no step is clear, which is allowed by
  B-293. Lift label: "idle" replaces "at surface". The Vehicle spaces line is hidden when `vehicle_capacity == 0` (card.vehicle_spaces).
  SHIP_WORDS are full phrases again (reva36 f4 fixed). Shipment sub is now two lines; ship/order/trip rows share the s2 small font.
- g. **Tests**: three `-` assert lines. test_b235 `..._at_inf` (Hold fixture) and test_b278 `a_non_carrier...` are both named in
  B-288.tests. In test_b278 the last assert was loosened from "the held carrier still waits" to "lands there too or still waits". That is
  inside the approved test, and the fixture now moves the IFV, which clears the carrier's landing, so the old assert could not hold. Cosmetic
  note: the new assert is close to vacuous. No other removed or loosened assert.
- h. Known open, not re-logged: f5 PARK_WHY is shown on no card (s2-fx103).

### Cosmetic (not REJECT)
- test_b278 non-carrier: the carrier assert is now an OR (above).
- bunker_hud.gd:333-335: the B-253 comment now sits on the "Troops" branch.
- `_unboard` leaves (-99,-99) on a passenger that had no pose.

## What I ran (scratch copy of 6d55fc29e)
- `APPDATA=... bash tests/run.sh --only=test_carrier_route13,test_trips13,test_fullfloor13,test_hud13s2d,test_look13s2`
  -> `RESULT pass=205 fail=0 files=5 time_ms=649922` / `TESTS OK` (RUN/evidence/s2/reva37-tests.log).
- Probes (scratchpad a37/game/tests/test_r37probe.gd, test_r37view.gd) -> `RESULT pass=0 fail=4`: P1 moved 8.78, P1s moved 7.31, P2
  clear=true, V1 stairs and lift deploy_infantry (RUN/evidence/s2/reva37-probes.log).
- Mutants (scratchpad a37/mut.sh) -> RUN/evidence/s2/reva37-mutants.log, all **KILLED** (exit 1), files restored and checked equal to the
  worktree by cmp:
  - MR1: ratchet off (`start[id] = float(start[id])`), killed by test_b284_an_escaped_carrier...;
  - MR2: prune keeps every entry, killed by test_b285;
  - MR3: `_hulls` counts cabin riders, killed by test_b286;
  - MR4: the B-294 gate off, killed by test_b294_a_vehicle_driving_to_its_bay....

## NOT VERIFIED
- hash5 with G13 off: `bash tests/run.sh --only=test_hash5` (or the run's hash5 tool) on 6d55fc29e.
- B-298 with a real held trip (not a fabricated entry). Write a probe that starts a real trip whose vehicle stands held in its bay and parks
  a second vehicle (retry_parks) on that floor. Run it with `cd <scratch a37>/game && APPDATA="$(cygpath -w ../appdata)" bash tests/run.sh --only=<probe>`.
- The B-284 reset path through the threat-facing turn (floor11:711) on an armed carrier.
- Screenshots of B-289/B-292/B-293 in the real game (headless only here).
