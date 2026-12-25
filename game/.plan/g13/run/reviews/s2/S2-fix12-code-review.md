# S2 fix round 12: code review (reva26)

Scope: `git diff b13cf54c4 12012d66f` (b83f77663 B-219/A58, f390fcd5f B-229/B-232, 12012d66f B-232 reach and the B-233/B-234 pins), plus fx80/fx81
(1a813dbac, b13cf54c4), which reva25 rejected and nobody re-reviewed. The run ended at the guard NUDGE (76%), so mutants and the targeted test run
did not finish. See NOT VERIFIED.

## Verdict: REJECT

The B-219 lift hook can set a carrier down at `Vector2.INF`. In the probe its position goes NaN and the trip stays stuck for good, and a saved and
loaded copy diverges from the live world (finding 1, B-235). Everything else I read is sound or info-level. The reject rests on that one bug and on the
fact that no test or mutant result was finished this round.

## Evidence I ran

- Probe RUN/tmp/reva26/probe26.gd (flow A as probe8/probe10/chk3). Output: RUN/evidence/s2/reva26-probe-qa-qb.log and reva26-probe-qc.log.
- The mutant run was started (RUN/tmp/reva26/run26.sh, mut26.py, gen.py, muts.txt). It was stopped at the NUDGE while M1 was applied and before
  its test finished. I restored full_floor_view13.gd from the pre-mutation copy: `cmp` was silent and `git diff --stat HEAD -- sim presentation tests`
  was empty. No Godot child of mine was left running.
- The targeted test run did not happen: RUN/evidence/s2/reva26-tests.log was **not written**.

## Findings

1. **understrike_floor11.gd:963-981, `_tick_transfer` with trips13.gd `lift_held`/`lift_landing`: a carrier can be set down at Vector2.INF and get
   stuck at NaN.** Severity: major (the carrier and its trip are lost for good, and save/load diverges). Bug **B-235**.
   - What: `lift_held` checks the destination floor once, before any rider gets off. The loop then sets riders down in cabin order. A rider with no
     order is "still" (`_still`) as soon as it is set down at its G12 `_landing` spot. The carrier that comes off after it can find all six spots
     covered, so `lift_landing` returns `Vector2.INF` and that is assigned to `unit.ufp`. Nothing guards against INF.
   - Reachable: G12 boards every queued unit with the same from and to into one cabin (`_tick_transfer`, the board loop). The player's Stop
     (`understrike_order` order `stop`) is accepted for a unit that is riding (preview `''`). It erases `uorder` and leaves the unit in `t.unit_ids`.
   - Repro (reva26-probe-qc.log, mode inject): practice13_s2 with flow A. At t46 the carrier (74) rides B2(42)->B3(44). A second carrier-def vehicle
     (90, no trip) is put first in the same cabin with a move order, as a boarded rider has, and the player's real Stop command is submitted for it.
     Results:
     - `QC[inject] t106 landed: carrier ufp=(nan, nan) other ufp=(5.6, 3.0) other order={  } trip stage=lift`
     - Still NaN at t1950, with the trip still in stage `lift`.
     - `save err=''`. The loaded copy has `carrier ufp=(5.6, 3.0)`, so the live and loaded worlds no longer match.
   - NOT VERIFIED: a natural boarding of both in one cabin. My "real" mode, with a decoy and a real move order, lost the race: `carrier rode before
     the other: not together`. The batching is a code read. The stop-while-riding step is real.
   - Fix direction: decide the hold against the cabin's own riders as well, for example by setting carriers down first or counting the riders' landing
     spots in `lift_held`. Never assign INF. Add a regression test with a still rider set down before the carrier.

2. **trips13.gd `lift_held` has no test of its own.** Severity: minor (test gap). `test_lift_landing_skips_a_spot_a_parked_hull_covers` tests only the
   pure `lift_landing`. The B-219 practice test never reaches a fully covered landing. Mutant M9 (`lift_held` always false) is expected to SURVIVE;
   it was NOT RUN. revb10's L:held probe (S2-fix11, 2d) exercised the hold, but outside the suite.

3. **tests/test_portal_load13.gd, test_b233: one sub-check is vacuous.** Severity: minor (test quality). On the drive,
   `FFV.deck_frame({}, 0, 450) != ""` is built from constants and never reads the carrier or its view, so "the view leaves the body alone" is not
   checked. The rest of the pin asserts real state:
   - `drive_ticks > 20`, with the stock untouched on the drive;
   - `work_first_stock == HAVE - WANT`;
   - `load_frames > 20`, with no bare bed once goods are aboard;
   - the rise draws the loaded clip.

   Fix: pass `FFV.view_fields(w, t)` and the real cargo.
4. **chk4 open question (a): answered. Turret fire is recorded correctly; 31 is not a crew or a garrison.**
   - Entity 31 is `def=recon kind=unit owner=0`, an armed Human A unit (`shielded=false`). Its hit on scout 87 at t80 is answerable without any
     record, so `hit_by` correctly stays empty (reva26-probe-qa-qb.log: `QA t80 scout 87 last_attacker id 31 def=recon ... shielded=false ... hit_by={  }`).
   - Turrets7, Turrets71 and Ciws7 all call `Damage.apply_hit` with the building as shooter (turrets7.gd:543-718, turrets71.gd:758-935,
     ciws7.gd:554). That sets `last_attacker` to the building (damage.gd:180), and `_hits` records any building of the side (`_shielded`).
     test_b216_an_a_t7_turret_that_hits_a_scout_is_answered_and_recorded covers this live.
   - NOT VERIFIED this round: I did not run that test (the test run did not happen).
5. **chk3 open question (b): answered. The tick-798 difference is B-229, as intended.**
   - Flow A turns the carrier back. At t798 trip 85 (`returned=true`) goes from the unload kneel to `work` (`at 798, until 958, moved 200`).
   - At b83f77663, `_goods_home` put all 200 into Storage on that edge. At f390fcd5f, `_turn_back_step` moves them a little each tick: fuel b1
     200, 202, 203 ... 218 at t812, with cargo 200, 198 ... 182. Stock plus cargo stays at 400, and by t958 the end state is the same, so the end
     hash is equal.
   - B-232 cannot act in flow A: `QB room-ticks with full13 and enabled=false: 0`.
   - fx82's "normal deliveries unchanged" holds, because this is a turn-back.
6. **practice13.gd:1026 `_armed_building` is now dead in the sim.** Severity: info. Since fx80, `_may_shoot` gates on the hit record only (A57(c)).
   `grep _armed_building sim presentation` finds only its definition, so it is kept only for the test pins. A57(c) allows it "as an extra check",
   but it checks nothing. Remove it or say so in its comment.
7. **test_hud13s2b test_b230 (edited): not weakened.** It moves from `Disabled`/`disabled` to the B-232 ruling: an exact `status == "Switched off"`,
   lines containing "shut down" and not "running". The assert has the same strength and follows the ruling.
8. **B-232: one rule now covers every reader.** Severity: info.
   - `Stock13.floor_off` is the one predicate. It is read by capacity, staged, FullFloor13 validate, repair_mult, repair_floor, look_state, `_shut13`,
     the bunker_hud status line and the freight_page13 switch and signature.
   - `room.has("full13")` keeps G12 unchanged.
   - `off13 or floor_off(room)` in `_shut13` and bunker_hud is redundant but harmless.
   - Switch-on now clears `enabled` on any full floor, as the ruling says.
9. **B-219/A58 and B-229: no other defects found by reading.**
   - B-219: `_drive_to` and `_drive_off` hold with a reason and retry every ROUTE_RETRY. `_free_spot` falls back to the target, and `_clear_way`
     then reports blocked rather than overlap.
   - B-229: `_turn_back_step` keeps stock plus cargo whole. It drops goods for a bunker of another owner, exactly as `_goods_home` did
     (trips13.gd:2706).
   - The let-through and `_enter_in` changes follow the orch rulings. `known` is still used at :769 and :773, so it is not dead.
10. **Faction rules (read only).** No change in range touches production or resources for the Machine. B-229 returns goods only to the carrier
    owner's bunker. A57(b), "no unarmed Human A unit lost in 14 runs", is a test in test_practice13s2. It is NOT VERIFIED this round because the
    tests were not run.
11. **Process slip:** once, a heredoc mistake started a bare `python -` reading stdin. It got EOF at once and exited. No other process was touched.

## Mutants

reva25's M1-M7 and my M8-M22 (RUN/tmp/reva26/*.old|new and muts.txt). Each `.old` matches its file exactly once; gen.py printed `matches 1` for
M8-M22, and M1 matched once. Only M1 was applied, and its test was cut off by the stop. Restored, `cmp` silent.

| id | file | change | test | result |
|---|---|---|---|---|
| M1 | full_floor_view13.gd stage_sub | divide by total | test_floor_view13 | NOT RUN (stopped mid-run, restored) |
| M2-M7 | reva25's set | see S2-fix78 review | as listed | NOT RUN |
| M8 | understrike_floor11 lift hook | G12 `_landing` for the carrier | test_carrier_route13 | NOT RUN |
| M9 | trips13 lift_held | always false | test_carrier_route13 | NOT RUN (expected SURVIVED, f2) |
| M10 | trips13 _drive_to | never hold when blocked | test_carrier_route13 | NOT RUN |
| M11 | trips13 _drive_to | circles, not hulls | test_carrier_route13 | NOT RUN |
| M12 | practice13 let-through walk | old `0 if known else walk_in*2/3` | test_practice13s2 | NOT RUN |
| M13 | practice13 _enter_in | straight line | test_practice13s2 | NOT RUN |
| M14 | stock13 floor_off | ignore enabled | test_fullfloor13,test_hud13s2b | NOT RUN |
| M15 | understrike11 _shut13 | drop floor_off | test_fullfloor13,test_hud13s2c,test_understrike11 | NOT RUN |
| M16 | bunker_hud status_line | drop floor_off | test_hud13s2b | NOT RUN |
| M17 | freight_page13 switch button | off13 only | test_hud13s2c | NOT RUN |
| M18 | trips13 _turn_back_step | prog = 1000 (all at once) | test_portal_load13 | NOT RUN |
| M19 | network_page13 _reopening | ignore owner | test_hud13 | NOT RUN |
| M20 | freight13 _plan | clearing = false | test_freight13 | NOT RUN |
| M21 | freight_page13 header | fixed "U" | test_hud13s2b | NOT RUN |
| M22 | practice13 _may_shoot | strike buildings never answered | test_practice13s2 | NOT RUN |

Next command, one Godot at a time and with no other agent editing:
`bash .plan/g13/run/tmp/reva26/run26.sh > .plan/g13/run/tmp/reva26/run26.out 2>&1`. It runs every mutant (it backs up each file, then checks with
`cmp`), then the targeted tests into RUN/evidence/s2/reva26-tests.log.

## NOT VERIFIED
- Every mutant result (M1-M22).
- The targeted tests: test_carrier_route13, test_fullfloor13, test_hud13s2b, test_hud13s2c, test_portal_load13, test_freight13, test_hud13,
  test_practice13s2, test_understrike11, test_borers12. Command: `bash tests/run.sh --only=<that list>`. I make no claim of TESTS OK.
- B-235 through a natural two-vehicle boarding (the race was not reproduced). The INF assignment, the stuck NaN and the save divergence are shown
  with one injected rider and the real Stop command.
- A57(b) and the turret answer test, this round.
- fx81 (B-227/228/230/231): code read only. The J button, the U alert, the hidden G12 toggle on full13 and the tooltips look right. No test was run.
