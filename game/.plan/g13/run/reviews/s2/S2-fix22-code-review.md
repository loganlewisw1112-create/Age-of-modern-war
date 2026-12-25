# S2-fix22 code review (reva38, Opus 5.5): 6d55fc29e..12e335235 on g13-s2

Scope: `git diff 6d55fc29e 12e335235 -- game/sim game/presentation game/tests` (d2ef0e32f f5.card + 12e335235 round 21; 7 files).
Rulings read: round21 (B-297..B-300), B-288, A58.moving, carrier.g12move; S2-fix21 review (reva37); handoff s2-dbg37; BUGS B-297..B-302.
Runs: on a scratch copy of exactly 12e335235 (scratchpad a38/game, `git archive`; not the worktree, where s2-fx104 is editing).

## Verdict
**REJECT** on B-303 (round21 B-297 / owner rule: a player command that leaves G13's park wait in place, so G13 drives a vehicle the
player has just given an order). Shown by a failing probe (R38d, moved 7.31 tiles). The fix is small. Everything else in the round holds:
reva37's four probes now pass, the new tests can fail (3/3 mutants killed), all five suites green.

## Findings
1. **B-303 (major, owner rule / round21 B-297) trips13.gd:3784-3800, understrike11.gd:510-514.** PARK_WHY is erased by
   understrike_order (understrike_floor11.gd:556-557), the trip send (trips13.gd:702) and bore/line orders (links13.gd:246) only.
   `network13_load_vehicle` / `network13_unload_vehicle` (`_apply_carrier`) and `understrike_service` keep it. Probe R38d: a waiting IFV
   (PARK_WHY) is ordered aboard carrier 74. A bay frees, and during the 800-tick load wait retry_parks drives it 7.31 tiles away from the
   carrier. Other paths checked: stop, hold, move, attack, attack_move and group orders all go through apply_command (cleared). Lift up and
   emerge take the vehicle off `floor.vehicles`; landing then runs clear_landing, which rewrites PARK_WHY. Rally, garrison and patrol do not
   exist for bunker vehicles. Set-home does not move a vehicle.
2. **B-304 (medium, latent, A58 / round21 B-298) links13.gd:282, trips13.gd:757, 2775-2780, 431-436.** The per-tick re-check covers only
   `park13` orders. These G13 park orders carry no `park13` and are never checked again: `_send_home` (a borer or Atlas back to its bay),
   `_to_bay` (every trip that ends in its bunker; the two-bay branch uses `_two_bay_spot()` with no check at all) and the home order at 757.
   `_drives_off` means "has a move order whose target is not where it stands". So a hull driving *toward* the spot also counts as leaving
   it. Two G13 parkers heading for one fallback spot each ignore the other until one stands.
   - Probe R38a: the exact `_send_home` order shape is aimed at a leaver's bay, and the player Stops the leaver. The parker drives into it
     (worst gap -1.38). In that fixture `_park_try` itself picked another spot, (8.5, 3.8), so real-play reach is NOT VERIFIED. Not a
     REJECT ground on its own.
   - **The links13 `_send_home` hole asked about is real** in code (same shape as R38a), with the same unverified reach.
   - Answers to 3b:
     - leaver stops: covered (test_b298 + mutant M2 killed);
     - leaver held: counted, because a Hold is not driving (r37 P2 now passes);
     - leaver cancelled and driving back to its bay: counted as "driving off", so it is open to the arrival race;
     - player re-orders the leaver back: G12 movement (A58.moving), allowed;
     - parker already inside when a G13-driven leaver returns: that order has no park13, so B-304 applies.
   - **park13 is saved**: it lives in `uorder`, and entities go through var_to_bytes (save_system.gd), which keeps every key.
3. **B-305 (low, card text, round21 B-300 follow-up) bunker_hud.gd:264-266.** The card now needs `in_repair_bay`, but not power, `_shut13`
   (off / floor_off / fit-out) or `sector_operational`, all of which the sim also needs (understrike11.gd:1199-1203). Probe R38v: a tank
   parked in its bay on a switched-off full Workshop keeps 10 hp for 30 ticks, and its card says "Repairing". Every other state is right:
   - G12 workshop: in_repair_bay is true there, as in the sim;
   - full Workshop driving: Moving;
   - parked in its bay: Repairing;
   - full hp: no Repairing.
4. **B-299 holds (by run).** under_floor_view.gd:2691 and 2698. r37 V1 passes, and mutant M3 (the rider counted as infantry) is killed on
   both stairs and lift.
   - Mixed selections:
     - rider + infantry: no deploy, it falls through to the move order;
     - rider + parked vehicle on the lift: lift-up for the parked one only; the rider is silently left out (it is a vehicle order, but only
       for part of the selection);
     - parked vehicle + infantry on the lift: the infantry is left out (pre-existing).
   - Surface-lift cargo is not in `floor_units`, so it is never in `on_floor`.
   - No dead click in the game: every branch either emits a command or reaches `_order`. The new `is_inside_tree()` return only fires
     headless.
5. **B-297 core holds (by run).**
   - `_park_try` writes nothing.
   - `_park_mark` is called only where G13 really parks: retry_parks, clear_landing, _send_clear, _make_way when sent, _to_bay, _send_home.
   - `_way_spot`, `_make_way` and `_unboard` query only.
   - r37 P1 and P1s pass; my R38b passes: a player Move drops park13 and PARK_WHY, and the vehicle stays after the spot clears.
   - Mutant M1 (no erase in apply_command) is killed by both test_b297 tests (moved 8.78 / 7.31).
   - After a player Move (arrived, order `{}`) or Stop, retry_parks no longer touches the vehicle. **But it is indistinguishable from any
     idle vehicle** (no order, no marker). Three approved paths can still move it:
     - `make_landing_way` (trips13.gd:1428-1449): only when a rider is actually blocked in the cabin and the vehicle's hull covers a
       landing spot;
     - the A27 idle sweep `_send_clear` (trips13.gd:736, 885, 2179, 2344): a vehicle left in a portal lane when a trip passes;
     - `_make_way`: queued trip vehicles only.
   - A Hold order makes it immune to all three. How often it bites: every time the player leaves a vehicle idle on the landing or in a
     portal lane and a rider or trip then needs that space. In normal play that is occasional, not rare. If the owner wants
     "player-placed" kept, it needs a marker that apply_command sets.
6. **Tests (e).** The diff has three removed assert lines:
   - test_b294 "still Repairing with a move order" and the no-Moving loop were replaced, as approved by round21;
   - test_b278's OR assert was replaced by a stricter branch (approved).
   No other assert was removed or loosened. Cosmetic: in test_b299, `types.all(... == "understrike_order")` is vacuous headless, because
   `_right_click` returns before `_order` when the view is not in the tree, so `got` is empty. Only the "never a deploy" half has teeth.
7. **G13-off (f).** The sim lines are gated:
   - apply_command `if net13`;
   - retry_parks is called inside the network13 branch (floor11:593);
   - links13 and trips13 are G13-only systems;
   - `park13` is only written by G13 orders.
   Presentation: `in_repair_bay` returns true for a non-full13 room, so the G12 card is unchanged. The `is_vehicle` split also runs with G13
   off, but it only changes anything when a non-infantry unit that is not in `floor.vehicles` is selected (cabin riders, a G13 feature).
   hash5 is for the determinism reviewer.

### Cosmetic (not REJECT)
- The test_b299 second assert is vacuous headless (above).
- `_drives_off` naming and semantics ("away from where it stands" rather than "away from this spot"); see B-304.

## What ran (scratch copy of 12e335235)
- `APPDATA=... bash tests/run.sh --only=test_carrier_route13,test_trips13,test_fullfloor13,test_look13s2,test_hud13s2d` ->
  `RESULT pass=213 fail=0 files=5 time_ms=551109` / `TESTS OK` (RUN/evidence/s2/reva38-tests.log).
- Probes, by direct Godot run of tests/run_tests.gd with `--only=` selectors (RUN/evidence/s2/reva38-probes.log):
  - reva37 P1, P1s, P2 and V1: **PASS** (4/4; each now holds);
  - R38a FAIL (B-304, fabricated target);
  - R38b PASS;
  - R38c does not apply: claim_spot gives INF in the _b262 fixture, so the claim-spot re-check flicker case was not reached;
  - R38v FAIL (B-305);
  - R38d FAIL (B-303).
- Mutants (scratchpad r38mut.sh -> RUN/evidence/s2/reva38-mutants.log). Each file was restored afterwards and checked equal by cmp.
  - M1 (no PARK_WHY erase in apply_command): KILLED;
  - M2 (retry_parks re-check off): KILLED;
  - M3 (cabin rider counted as infantry): KILLED.

## NOT VERIFIED
- hash5 with G13 off: `bash tests/run.sh --only=test_hash5` on 12e335235 (determinism reviewer).
- B-304 in real play: a probe where a full floor (claim_spot INF) has a leaver driving off the parker's G12 spot, a real trip arriving
  (`_to_bay`) or a borer finishing (`_send_home`), and the leaver then stopped. Run it with
  `cd <scratch>/game && APPDATA="$(cygpath -w ../appdata)" bash tests/run.sh --only=<probe>`.
- R38c: whether the per-tick re-check makes a parker flicker (sent, stopped, sent) when a claim spot is covered by a loose hull. It needs a
  fixture where claim_spot returns a spot.
- Two two-bay vehicles both sent to `_two_bay_spot()`.
- Real-game screenshots (headless only).

## Probe source (scratch, deleted with a38)
R38d, the REJECT probe, extends test_carrier_route13.gd. It uses `_b297_waiter(909983)`, then:
`w.submit({"type":"network13_load_vehicle","issuer":0,"building_id":a.id,"carrier_id":car.id,"vehicle_id":x.id})`, one step, then removes
the first other vehicle whose removal makes `_park_try(x)` != INF (vehicle 48), then `run_ticks(200)`, and checks that x moved < 0.05
(got 7.31). R38a is the test_b298 fixture with x's order `{"type":"move","floor_id":f.id,"target":<IFV bay>,"path":[],"phase":"plan"}`
(no park13), the IFV Stopped, and 300 ticks of worst `_box_gap`. R38v is the test_b294 fixture with `off13: true` on the room, the tank
parked in bay 0 and 30 ticks run.
