# S2-fix23 code review (reva39, Opus 5.5): 12e335235..c27f9bf19 on g13-s2

Scope: `git diff 12e335235 c27f9bf19 -- game/sim game/presentation game/tests` (e905e3a4d lift labels, c27f9bf19 round 22; 11 files).
Read: S2-fix22 review (reva38), handoffs s2-dbg38/s2-dbg39, BUGS B-303..B-307, board answers round22, round21, carrier.trip_spot_check,
B-288, A58.moving, carrier.g12move. Scratch copy of exactly c27f9bf19 (`git archive`) for runs.
Cut short by a guard nudge at ~71% of the token cap: no probes or mutants were run (see NOT VERIFIED).

## Verdict
**REJECT** on B-308, a wrong result shown by an exact code path. The repair gate moved (understrike11.gd:1229-1233) and now lets the
repair start one tick earlier on the tick a Workshop finishes building. That also happens with G13 off, so it breaks "G13 off
unchanged". The fix is one line. The player-command gate and the park-order gate are otherwise sound as written. One more sibling of
the park order (B-309: the make-way order at the lift landing) is open in code, but I could not show it is reachable, so it is not a
REJECT ground.

## Findings
1. **B-308 (medium, G13-off behaviour change / wrong result) understrike11.gd:1222-1233, 247-248.**
   - The old loop gated the repair on `not building`. `building` is read at :1222, *before* this tick's `remaining_ticks` decrement at :1226.
   - The new `repair_why` reads `room.remaining_ticks > 0` at :247, *after* that decrement.
   - So on the tick the countdown goes 1 -> 0, old code repairs nothing and new code repairs (one tick of heal sooner). That holds with
     G13 off too: the remaining-ticks branch has no network13 gate.
   - Everything else in `repair_why` matches the old gate for both G12 and G13:
     - the same keys (powered from the caller, fit, `_shut13`, sector_operational, in_repair_bay only with network13);
     - the same order of tests;
     - no writes;
     - the B-294 `repairing` flag is set only where it was before (REPAIR_NOT_IN_BAY needs every earlier gate to pass, as the old outer `if`
       did).
   - Fix: pass `building` (pre-decrement) into the gate, or read remaining_ticks before the decrement. The card can keep reading the
     stored value, since presentation runs between ticks.
   - Not probed (cut short). The probe to run is under NOT VERIFIED.
2. **B-309 (medium, latent, round22 B-304 / B-298 sibling) trips13.gd:1529-1549 (make_landing_way), 1557-1573 (_way_spot).**
   - The make-way order is a G13 order that sends a vehicle to a spot: `{move, target: spot, way13, wait13}`. It has no park13, so nothing
     checks it again (retry_parks needs PARK_KEY, :551).
   - `_way_spot` tests its fallbacks (`Floor11.bay_points`) only against hulls' current poses (`_hull_room` on ufp). It does not use
     `_spot_clear`'s toward rule.
   - Two ways this goes wrong:
     - (a) A G13 parker P with a lower id is already heading to bay point W. W is given to the make-way vehicle V. P's re-check: V heads to
       W, but P has the lower id and heads to W, so P keeps going. V is never checked. Both end on W.
     - (b) After V is given W, a vehicle stops or is held on W (the R38a shape). V drives into it.
   - dbg38 left it out as "policy unchanged". The round22 `make_way_policy` ruling only covers *whether* an idle vehicle may be moved.
     It does not exempt that vehicle's target from B-304's re-check.
   - Reach in real play is NOT VERIFIED (no probe run).
3. **player_command coverage holds (by reading).**
   - world.gd:796-800 validates and then calls each handler's apply_command. Every bunker handler calls `player_command` first:
     - understrike11.gd:437;
     - understrike_floor11.gd:505;
     - trips13.gd:775 (trip and carrier);
     - links13.gd:182;
     - fullfloor13.gd:253 (after its own validate).
   - Vehicle fields used by every bunker apply: understrike11 `vehicle_id`; floor11 `bunker_unit_ids`; links13 `vehicle_id`; trips13
     `vehicle_id`, `carrier_id`, `trip_id`. Freight13, Works11 and fullfloor13 commands name no vehicle. CMD_VEHICLE_KEYS is complete for
     today's commands.
   - Hotkeys, group orders, AI, replays and loaded queues all reach the sim as `submit`ted commands, so they take the same path. No
     presentation code writes `uorder` or PARK_WHY (grep of presentation/ and ai/).
   - The COMMANDS-walk test (test_carrier_route13.gd:3682):
     - it is real for routing: a new `understrike_*`/`network13_*` command in a new system fails it, and so does one added to
       FREIGHT_COMMANDS;
     - it skips Understrike11/Floor11 entirely, and it checks field names only on a synthetic command. A new command that names a vehicle
       under a new field (for example `unit_id`) would pass it while `player_command` misses it. Latent; logged here, not as a bug.
   - Side note: FullFloor13._move_off (:402) and _tick_queue (:856) call Floor11.apply_command, so `player_command` also runs for those
     two G13-internal orders. They replace the order and add park13 straight after, so the effect is only an erased PARK_WHY. Harmless.
4. **PARK_LOCK (by reading).**
   - It lives on the order dict, so it is saved with `uorder` and is gone when any new order replaces it.
   - Every later G13 park (`_to_bay`, `_send_home`, `_send_clear`, clear_landing, retry_parks) writes a fresh order through `_park_order`.
     clear_landing runs only for a vehicle with no order (understrike_floor11.gd:1050-1055).
   - The one reuse of an existing dict is retry_parks :568-573, and it needs PARK_WHY. A locked order never gets PARK_WHY: the locked
     re-check skips `_park_mark`, and `_make_way`/clear_landing write a new order. So a lock cannot outlive the next G13 park order, and a
     vehicle that later goes on a trip is parked again normally.
   - Behaviour to note (allowed by the round21/22 wording):
     - a vehicle on a park drive that is only *named* by a command that does not move it (service, load) keeps driving its G13 park
       order;
     - if that drive stops short, the vehicle stands idle with no reason line.
5. **_park_order / the toward rule (by reading).**
   - Every sim write of a move order to a spot under network13 was checked by grep (`uorder =`, `.target =` across sim/). All of them use
     `_park_order` or add PARK_KEY (fullfloor13 :404, :858; trips13 :569, :3432 re-plan), with these exceptions:
     - portal eye/approach, lift-landing and escape orders (not parking spots);
     - make_landing_way (B-309).
   - Deadlock or livelock between two parkers: none found. The exemption needs the checker to head *exactly* to the spot it checks and to
     have the lower id, so of two overlapping heads exactly one wins (symmetric by id). A stopped-short order (target == ufp) is caught by
     `_drives_off`'s target==ufp branch and still covers the spot. Not probed.
   - Cross-floor: a vehicle heading to F2 is not in F2's `_hulls`, so it holds nothing there until it lands. Once it lands, the re-check
     can stop it *at the lift landing*. `_drive_on` (trips13.gd:858) gives `_bay_spot(to, size)` by list index with no clear test, which can
     be an occupied pose. The PARK_WHY branch re-sends it the next tick if any spot is free. Only a floor that filled up meanwhile leaves
     it standing on the landing (a B-288 first-half concern). Not probed; latent.
   - Carrier trip re-check (`_park_blocked` in `_tick_to_bay` :3408): it matters whenever a hull stops or is held on the carrier's bay
     while the carrier drives there. `retry_parks` now skips carrier trips (:551), so without `_park_blocked` that case has no check at
     all. Not re-logged (s2-dbg40 is writing the killing test).
6. **B-307 (by reading).** fullfloor13.gd:856-859. `_tick_queue` sends one vehicle per call (`break`), aimed at `spot` itself, with
   park13. Whether the claim table counts that order before the next call was not read in full (cut short). NOT VERIFIED.
7. **under_floor_view `_right_click(at := Vector2.INF)`** (:2693, :2724-2728). The production call passes no argument, so it takes the
   old branch unchanged: the `is_inside_tree()` return, then the mouse cell.
8. **Tests.** The diff (`git diff ... -- game/tests | grep '^-'` over assert/check lines) removes no assert line. The test_look13s2
   changes were not read line by line.

### Cosmetic / latent (not REJECT)
- The COMMANDS-walk test does not check field names for Understrike11/Floor11 commands (3).
- The cross-floor stop at the lift landing (5).
- A named-only command lets a park drive go on, and a stopped-short drive shows no reason line (4).

## What ran
- `APPDATA=... bash tests/run.sh --only=test_carrier_route13,test_trips13,test_fullfloor13,test_look13s2,test_hud13s2d` on the
  c27f9bf19 scratch copy. Result: `RESULT pass=229 fail=0 files=5 time_ms=722180` / `TESTS OK` (rc=0, 17:12:44Z to 17:24:48Z). Log:
  RUN/evidence/s2/reva39-tests.log.
- No probes and no mutants (cut short).

## NOT VERIFIED (exact commands)
- (Suite result now in: TESTS OK, see What ran.)
- B-308 probe: in a scratch copy, a test with G13 off (default_config). Put a damaged vehicle on a floor whose room is
  `{type: workshop, remaining_ticks: 1}`, with power. Do `w.step()` once and assert hp is unchanged. Run it on c27f9bf19 (expect FAIL) and
  on 12e335235 (expect PASS):
  `cd <scratch>/game && APPDATA="$(cygpath -w ../appdata)" bash tests/run.sh --only=test_r39probe::test_b308_no_repair_on_the_build_finish_tick`.
- B-309 probe: the test_trips13 dbg36 fixture (hold=false). Once the Leviathan gets its way13 order to W, put a vehicle on Hold at W (or a
  lower-id park13 parker heading to W). Run 300 ticks and check the worst `_box_gap` >= 0. Same command, selector
  `test_r39probe::test_b309_make_way_target_rechecked`.
- R38a, R38d, R38v were not rebuilt by me. Their rebuilds as committed tests: test_b304_a_borer_sent_home..., test_b303_a_load_order...,
  test_dbg39_a_switched_off... They are in the suite run above.
- Three own mutants against the gates (e.g. drop `player_command` in understrike11:437; drop the toward clause in `_spot_clear`; drop
  `_carrier_trip` skip): RUN/evidence/s2/reva39-mutants.log was not written.
- hash5 with G13 off (determinism reviewer): `bash tests/run.sh --only=test_hash5`. This matters for B-308.
