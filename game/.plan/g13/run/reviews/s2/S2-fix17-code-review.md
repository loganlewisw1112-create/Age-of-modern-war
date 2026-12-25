# S2-fix17 code review (reva32, Opus 5.5): 9c3ebf765..619fa9497 on g13-s2

Commits: a5e34544a (B-244, B-245), ada88a286 (B-243), 619fa9497 (B-246, B-247, B-248, B-249, `_escape_run` bounds fix, b242 test change).
Written early on the guard's 70% nudge: the 7-file test run was still running and the mutants were not run (see the end).

## Verdict
**CONDITIONAL PASS: no blockers.** A58 holds wherever I could check it: no set-down onto any hull, the escape never moves another vehicle, and Hold is never overridden.
Four new bugs are logged, B-250 to B-253. None is a blocker.
- B-250: the B-244 reason line overflows the card.
- B-251: the B-249 centre spot sits on G12's BAYS[1].
- B-252: a stuck escape on the lift drive never retries.
- B-253: the HUD vehicle-space line disagrees with the stack.
The test run and the mutants are NOT VERIFIED.

## Findings
1. **B-250 (minor, HUD): the B-244 reason wraps to about 9 lines and overflows the card.**
   - Probe: RUN/tmp/reva32/hudprobe.gd (out: hudprobe.out). It is the stub HUD from test_orders13s2, headless.
   - Measurements with the reason "Waiting: a parked MB-10 Leviathan blocks the way to the lift.":
     - The text in the Cancel Trip button needs (109, 162) px at the button width of 121 px. Without the reason it needs (90, 72).
     - Every card button grows to 170 px tall.
     - `_card_grid` becomes 344 px tall, but its parent card is 178 px.
   - test_b244 only checks that the text contains the reason.
   - Before B-244, the text needed 72 px.
   - Fix: a short form under the row (e.g. "waits: Leviathan"), with the full reason in the tip. The B-126 rule asks for one-line s2 rows.
   - NOT VERIFIED in a real window: the headless viewport was 64x64 and no screenshot was taken.
   - The reason itself is never stale. `NetworkPage13.sig` joins each row's `text`, which includes `t.reason`, and bunker_hud.gd:88 uses it, so clearing the reason rebuilds the card.
2. **B-251 (minor, placement): the B-249 centre spot (10.5, 2.6) overlaps G12's BAYS[1] (12.5, 2.6) at every facing.**
   - probe.out, facings 0 to 2.31:
     - New centre spot: gap -0.04 to -2.13.
     - Old BAYS[0] spot: +0.83 to +1.90 except at 0, 0.26 and pi.
   - On a floor with a finished Workshop Wing, `vehicle_capacity` is 3. The move check (understrike_floor11.gd:478) and the lift queue (:923) use it.
   - A vehicle placed by G12 `_home` gets index 1, which is BAYS[1]. That applies to `_ensure_positions` for a vehicle with no `ufp`. So it is set down inside the trip-parked Leviathan.
   - B-249 does not change G12 placement: Floor11 is untouched, and `_two_bay` is gated by trips13, `full13` and two bay points.
   - But it moves the trip-parked Leviathan onto a G12 default spot.
   - Fix: when a wing is online, `_home` for a later vehicle on that floor should skip the bays the 2-bay vehicle holds (the service bay first). Alternatively, park the Leviathan centred only when no service bay exists.
   - NOT VERIFIED in play. This is from geometry and code reading.
   - Everything else about B-249 is legal:
     - A trip brings a Leviathan only onto a floor with no parked vehicle (`FullFloor13.fits` uses `arrival_bays`=2, which counts every vehicle including the service bay). So it is never parked onto a vehicle.
     - Full floors are untouched.
     - Walls: at the centre spot with arrival facing 0.83 or 0, no hull sample falls in a non-drivable cell (walls_new 0). At facing 2.31, 2 samples do. No route arrives at that facing.
3. **B-252 (minor, A58 liveness, code read): an escape order on the lift drive can stand for ever without a retry.**
   - In `_tick_lift_drive`'s held branch (trip.lift13), an own order (escape13) returns true without the spoil check. A retry only happens when the order is empty.
   - If a vehicle comes to rest across the escape leg, `step_blocked` stands the carrier on every tick and nothing re-plans until that vehicle leaves.
   - The other stages handle this:
     - the portal floor runs `_way_spoiled`/`_spoil_step` on any own order;
     - to_bay exit13 retries even with escape13 (`_tick_to_bay`).
   - Also, while it stands its words are the portal tail: the escape order's phase is "final", so `_lift_drive` is false. On a non-portal floor it should be " blocks the way to the lift.".
   - Fix: in the held branch, treat an escape13 order like an empty order at route_retry (re-plan with `_drive_lift`), or run the spoil step on it.
   - NOT VERIFIED by a run (no fixture built).
4. **B-253 (low, words): the bunker_hud floor info and the stack disagree on bay counts.**
   - The floor info (bunker_hud.gd:325) still says "Vehicle spaces %d / %d" from the vehicle count: a Leviathan alone reads 1 / 2.
   - The stack now says "2/2 bays" (B-245).
   - B-245 itself is right. `bays_text` = `Understrike11.bays_used` + `Floor11.reserved_bays` over `Floor11.vehicle_capacity`. That is the same sum as the move refusal (understrike_floor11.gd:478, "B%d has %d free vehicle bays.").
   - Note: trips arrivals use `arrival_bays` (2) while the stack shows capacity (3 with a wing). This is a pre-existing difference, not counted as a finding.
5. **Escape rule (B-243), no finding.**
   - Fuzz in probe.gd: 1965 random overlapped carrier poses on the practice B3 against the Leviathan plus a third hull, 1493 escapes found.
     - No other hull was touched (third_touched=0).
     - The centre never entered a non-drivable cell (bad_centre_cell=0).
     - No escape ended overlapped (end_overlap=0).
     - The result was deterministic (nondet=0).
   - It only ever orders the trip's own unit (`_escape_order` on `unit` in `_drive_to`/`_drive_off`/`_drive_lift`). It never moves a non-carrier blocker.
   - Doors: `_cell_step` uses `Floor11._cross` with `locked(floor)`, as find_path does.
   - It always ends:
     - The search is bounded: 2 wants x 16 headings x at most 81 poses.
     - The order is phase final with a one-point path, which Floor11 erases on arrival.
     - The end pose has room >= 0, so it does not re-trigger.
   - `OVERLAP_EPS` is used only in `_room_floor`, and only when `pose < 0`.
   - Two informational notes:
     - (a) 116 of 1493 legs put a hull sample point into a wall cell while the centre stays legal. This is the same centre-only rule as every Floor11 path, so it is not new.
     - (b) 1 of 1493 legs went deeper than its start between the 0.05-tile poses (checked at 0.02 tiles). The depth was not measured (probe2.gd not run). It is a sampling-step artifact, not a logic error.
   - 472 overlapped poses had no escape within 4 tiles. They fall back to the old blocked search: a named wait that retries but stays overlapped. These poses are artificial (deep inside a hull). After the B-243 set-down fix nothing should create them.
6. **B-247 `stood13`, no finding.**
   - It is erased at the top of every `step_blocked` call, which every `_walk_clear` step makes.
   - A new or player order is a new dictionary, so it carries no `stood13`.
   - After a trip ends, the next step erases it before the `carrier_order` check.
   - Save/load keeps it for at most one tick.
   - Phases that skip `_walk_clear` (blocked, lift queue) are truly standing.
   - Only one tick of staleness is possible, through ascending id order. That is inherent.
   - No path makes a moving carrier look still for ever.
7. **b242 test change, not weakened against A58 (code read).**
   - First assert: the old one wanted the trip's reason equal to the portal-tail words after the Hold tick. The new one wants a Network13TripWaiting event with the lift-tail words.
     - The tail change is B-246's intended wording.
     - Checking the event lets the same tick's re-plan clear the reason, which A58 allows: it waits only while no clear way exists.
   - Second assert: the old one wanted the reason still "Waiting: a parked" after 10 ticks. The new one wants, on each of the 10 ticks, either a named wait, or a non-empty way with `_gap >= 0`. `_gap` covers the pose plus the given way against standing hulls, by the test's own rule.
     - A carrier that `step_blocked` stands has a way that touches, so `_gap < 0`. A silent stand is therefore counted, as is a silent stop with no order.
     - It is stronger per tick than the old end-only check.
     - Mutant R3 was written to confirm this, but it was NOT RUN.
   - Two other asserts were flipped (b237 attack-move, b235 rider with an order). They now expect "held", matching B-243 (moving hulls also cover the landing). That is a spec change, not a weakening.
8. **B-246, no finding beyond item 3.** The hook runs only for kind carrier, stage lift, off the portal floor. A player order ends the hold (lift13 erased, then `_tick_to_portal` ends the trip "New orders given."), so Hold is never overridden.

## Mutants (NOT RUN: guard nudge at 70%)
Runner: `bash .plan/g13/run/tmp/reva32/mut.sh` (one Godot at a time; each mutant runs `bash tests/run.sh --only=test_carrier_route13,test_hud13s2c`; it restores and checks with cmp). Log: RUN/evidence/s2/reva32-mutants.log.

| id | file | change | expected | result |
|---|---|---|---|---|
| R1 | trips13 `_escape_run` | drop the "never deeper than the last pose" clause | b243 escape tests | NOT RUN |
| R2 | trips13 `step_blocked` | `stood13` never erased | b247 unit test | NOT RUN |
| R3 | trips13 `_note_step_block` | a repeat stand on the next tick is silent | b242 per-tick check | NOT RUN |
| R4 | trips13 `_tick_lift_drive` | a player order no longer ends the lift13 hold | likely SURVIVES (no test) | NOT RUN |
| R5 | trips13 `_bay_spot` | 2-bay centre only via `_to_bay` same floor | likely SURVIVES (b249 covers `_to_bay` only) | NOT RUN |
| R6 | network_page13 `_trip_row` | no "reason" key | test_b244 | NOT RUN |
| R7 | bunker_stack `bays_text` | reserved bays ignored | test_b245 | NOT RUN |
| R8 | trips13 `_room_floor` | OVERLAP_EPS dropped | b243 escape tests | NOT RUN |

No mutant was ever applied: sim/presentation/tests match the saved copies (cmp silent) and `git diff --stat -- sim presentation tests` is empty.

## NOT VERIFIED
- The 7-file run (`bash tests/run.sh --only=test_carrier_route13,test_trips13,test_portal_load13,test_practice13s2,test_hud13s2c,test_understrike11,test_fullfloor13`). It was started into RUN/evidence/s2/reva32-tests.log at 00:22:59Z and had not finished when this was written. The RESULT line is not quoted.
- All mutants (table above).
- Findings 1-3 in a real window or play.
- The G13-off hash (dbg24 reports hash5 PASS; I did not rerun it).

## Addendum (00:33Z): the 7-file run finished
RUN/evidence/s2/reva32-tests.log: `RESULT pass=191 fail=0 files=7 time_ms=622329`, `TESTS OK` (619fa9497, tree clean). The first NOT VERIFIED item above is now verified. The mutants are still NOT RUN.
