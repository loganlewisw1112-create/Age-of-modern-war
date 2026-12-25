VERDICT: REJECT

Reviewer reva40, 2026-12-22. Reviewed commit 112167bd9. The branch moved on during the review (9ab4db9f2, 30026eb9c: tests only); those two commits are not reviewed.
Stopped at the 70% budget nudge: the three mutants and test_trips13 did not run. See "Not verified".
Probe source: evidence/s2/reva40-probes.gd.txt (it ran as tests/test_rv40.gd on a scratch copy). Evidence paths are relative to .plan/g13/run/.

# Findings

## 1. BLOCKING (B-325): two departures on a floor with two portals wait for each other for ever
- Where: sim/systems/trips13.gd _go_block, _queue_key (hull13) and _unblock (the early return for a vehicle that "goes first").
- Player sees: two vehicles stand still. Both cards say "Waiting: another vehicle goes first across the hall.", or the carrier says "a parked Cold-War Tank blocks the way to the portal" while the tank waits for the carrier. No vehicle is named in the first case. By code reading, cancelling one trip is the way out (not run).
- Repro (rv3_swap): bunker A floor 1 has portals at x 3 and 9, linked to bunkers B and C. Move an Atlas to the staging point of portal 2 and another to that of portal 1. Send each through the portal the other stands at. Neither trip had ended after 4000 ticks. Same for carrier + tank, and for portal pairs 3/8 and 4/9 (6 of 12 cases). IFV + IFV and Atlas + tank end.
- Cause: each hull covers the other's way or end spot. The queue order picks who goes first, but that one is blocked by hull too, and _unblock never moves a vehicle that has a trip.
- Rule broken: round25, "two never wait on each other forever".
- On c27f9bf19 the same clicks end in all 12 cases (248 to 837 ticks). Caveat: that build stops 1.2 tiles left of the click (B-311), so the poses differ, and it lacks the round 24 hull guard.
- Evidence: evidence/s2/reva40-probe-rv3_swap.log, reva40-probe-old-c27f9bf19.log.
- Limit: needs two portals on one floor, so it is not in the scripted steps of PLAY_G13_S2.bat.

## 2. BLOCKING (B-326): a floor upgrade with a vehicle on Hold never ends, and its reason is false
- Where: sim/systems/fullfloor13.gd:393 (_move_off skips a vehicle on Hold), _move_words (:572) and _vehicle_error (:126), neither of which knows about Hold.
- Player sees: "Waiting: moving 1 vehicle(s) off this floor." for ever. Nothing moves and nothing says that Hold is the cause. The upgrade order is accepted with no warning.
- Repro (rv4_fit_hold): IFV on the small Workshop floor, Hold, then Upgrade. The dig ends at tick 1065; at tick 30000 the text is the same, the IFV is still on Hold and the room is still small.
- New in round 24: on c27f9bf19 the same orders move the IFV off and the full Workshop is done at tick 1675 (reva40-probe-old-c27f9bf19.log).
- Leaving the vehicle on Hold is right. The missing part is the reason: name the vehicle and say it is on Hold.
- test_overlap_move_off_never_moves_a_vehicle_on_hold checks the pose only, not the reason.
- By code reading, the same words show when _spot_clear refuses every free bay (:398). Not run.
- Evidence: evidence/s2/reva40-probe-rv4_fit_hold.log.

## 3. BLOCKING under round24 rule (3), small in size (B-324 part 1): the first step of a vehicle that never drove swings into its neighbour
- Where: trips13.gd:3882 (also :3516 and :3609): a missing ufacing reads as 0.0 for the mover and PARKED_FACING for an obstacle.
- Player sees: a new borer on a full Workshop turns its hull up to 0.28 tiles (about 1.1 m) into the vehicle in the next bay, for 3 to 6 ticks.
- Repro (rv6_built), player orders only after the fixture: small Workshop on floor 2, portal on floor 1. Upgrade; queue an Atlas, then a carrier; send the Atlas on a trip. Gap 0.909 before, worst -0.284, 6 ticks. Delver -0.225 (3 ticks), Ironclad -0.236 (4 ticks). Titan beside an Atlas stays clear.
- s2-dbg47 has a three-line patch and tests in tmp/s2-dbg47/.  With the patch the probe was stopped part way (evidence/s2/reva40-probe-rv6-with-dbg47-patch.log); the cases that ran:
  - RV6   a_mb_atlas gap before 0.909 worst 1.124, 0 ticks in the a_g13_carrier, trip to_portal
  - RV6   a_mb_delver gap before 0.909 worst 1.082, 0 ticks in the a_g13_carrier, trip to_portal
  - RV6   a_mb_ironclad gap before 0.909 worst 1.082, 0 ticks in the a_g13_carrier, trip to_portal
- Evidence: evidence/s2/reva40-probe-rv6_built.log.

## 4. MINOR, needs an orch ruling (B-327, B-324 part 2): local defence drives a waiting trip vehicle into a hull
- Where: sim/systems/understrike_floor11.gd:725 and :757. No hull check. This is G12 code; the G12 to HEAD diff of the file has no line touching it.
- Player sees: during a raid, a vehicle that waits for its trip drives toward the raiders through a parked vehicle.
- Repro (rv8_real_raid): the game starts the raid itself (4 Machine units placed beside the entrance). Atlas waiting for a tank on Hold at (9.5, 2.6): worst -0.357, 75 ticks. Carrier waiting for an Atlas on Hold at (8.5, -1.9): worst -1.103, 107 ticks.
- In a grid of Hold positions, 2 of 44 waiting cases hit (rv7).
- I rate it minor because no G13 order drives the vehicle; round24 does not say which side local defence falls on.
- Evidence: evidence/s2/reva40-probe-rv8_real_raid.log, reva40-probe-rv7_defence_grid.log.

# B-324
(a) REACHABLE. A vehicle has no ufacing until its first step, so every built or practice vehicle starts that way. Tested: built in play (finding 3) and parked by the practice function (rv1: 528 cases, 36 went deeper, all on full Workshop floors, none on small floors). The rv1 cases with the portal on the full Workshop floor itself are an impossible layout: the game refuses that upgrade when the portal has a link. Only the 12 lift cases (floor 2) count.
By code reading: the lift needs a drive first, so the key is set; _exit sets it on link arrival; a save keeps the missing key missing. Those three were not run.
(b) REACHABLE. Finding 4.

# B-303 to B-307 at 112167bd9
No mutant was run, so "would fail without it" rests on reading, not on a red run.
| Bug | Code | Test (passed in my run unless noted) |
|---|---|---|
| B-303 | fixed: trips13.gd:453 player_command, called at trips13:815, links13:182, fullfloor13:253, understrike11:438, understrike_floor11:503 | test_carrier_route13 test_b303_* (4) |
| B-304 | fixed: trips13.gd _park_order, _spot_clear, retry_parks :583; links13:283 | test_carrier_route13 test_b304_* (6) |
| B-305 | fixed: understrike11.gd:243 repair_why, used by the sim (:1231) and the card (bunker_hud.gd:266) | test_hud13s2d test_b305_* exists; NOT run by me |
| B-306 | fixed in code: _park_try (trips13.gd:396-400) checks the claimed bay with _spot_clear | I found no test that names B-306; coverage NOT VERIFIED |
| B-307 | fixed: fullfloor13.gd:864 | test_fullfloor13 test_b307_* |

# Slice 2 against the plan
"Read" means I found the code and the test by name and did not run that test.
| Item | Built and wired | Test | State |
|---|---|---|---|
| LOG-01c | stock13.gd; ticked at network13.gd:308-310, world.gd:723 | test_stock13 | built (read) |
| LOG-01d | content13/units13.json, production13.json; art full_floor_view13.gd:352 | test_carrier13, test_carrier_trips13 | built (read) |
| LOG-01e | freight13.gd; tick network13.gd:323; orders in freight_page13.gd:251 | test_freight13 | built (read) |
| FLR-02 | fullfloor13.gd:61-386; order freight_page13.gd:389 | test_fullfloor13 (20 passed) | built, but finding 2 |
| FLR-03 | stock13.gd:335-422; floor_card13.gd | test_storage13 | built (read) |
| FLR-05 | fullfloor13.gd:588-875; understrike11.gd:1231-1239 | test_workshop13 (read), test_fullfloor13 (run) | built, but finding 3 |
| LOG-02b | trips13.gd:4247 to Freight13.on_trip_event | test_cut_freight13 | built (read) |
| DEF-01 | raids13.gd; tick network13.gd:325 | test_raids13 | built (read) |
| FCT-S2 | network13.gd:71 and :254; orders through one validator | test_fct13s2 | built (read) |
| SAFE-S2 | saves and replay | test_save13s2, test_practice13s2 test_a5_* | tests exist; revb21 covers this |
| PLAY-02 | PLAY_G13_S2.bat:44, practice13.gd _slice2 | test_practice13s2 | built (read); not played by me |
All ten new network13 orders have a control in presentation/. A search for TODO, FIXME and stub in the *13.gd files found none. The button behaviour itself was not tested.

# Existing assertions changed, 74999cb9 to 112167bd9
Ten lines removed in five files. Tests added inside slice 2 and changed later in the slice are not in this list.
| Test | Change | Ruling |
|---|---|---|
| test_fct13 KNOWN | list extended by the ten slice 2 orders | A39, cited in the test |
| test_links13 (borer home) | expected spot now from _park_spot; exact two-bay check added | B-260, cited; I did not look up its board entry |
| test_portal_motion13 PURE_SIM_CALLS | four read-only names added | fx68 note in the test; no board ruling looked up |
| test_replay13 | expected hash now includes the G13 units; two checks added | A38, cited |
| test_trips13 cancelled stager (3 lines) | "home and idle at the end" became "reached home, then idle and clear", with four more checks | expectation.cancelled_stager |
| test_trips13 idle in chamber | home of a two-bay vehicle is the two-bay centre | B-260, cited |
| test_trips13 b098 save | fixture two became two_eye | expectation.b098_save |
Within slice 2, round 24: test_b243 and test_b237 had their click moved, covered by expectation.b311_fixtures.
None of these looks like a check weakened just to pass.

# Suites run on the scratch copy of 112167bd9
- test_overlap13s2, with the uncommitted B-319 test: 26 passed, 0 failed
- test_repair13s2: 2 passed; test_fullfloor13: 20 passed; test_carrier_route13: 102 passed. Logs evidence/s2/reva40-test_*.log

# Not verified
- test_trips13: not run.
- Mutants: three prepared (instant set-down ignoring driving hulls; own wait reason not restored after a stand; facing of a promised spot), none run.
- The s2-dbg47 patch against finding 3 beyond the cases listed there, and against the suites.
- Commits 9ab4db9f2 and 30026eb9c. The first rewrites stand-in checks in test_floor_view13; whether the storage floor check survived needs a look.
