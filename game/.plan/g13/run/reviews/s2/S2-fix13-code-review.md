# S2 fix round 13: code review (reva28)

Scope: `git diff 12012d66f d1bc8b4b0` (HEAD of g13-s2, checked with `git rev-parse --short HEAD` = d1bc8b4b0):
6027c1bf4 (B-235: `Trips13.lift_spots`, WAIT_LIFT, lift_held test, B-233 pin fix) and d1bc8b4b0 (B-236: later carriers keep clear of earlier
carriers' spots). Files: sim/systems/trips13.gd, sim/systems/understrike_floor11.gd, tests/test_carrier_route13.gd, tests/test_portal_load13.gd.

## Verdict: ACCEPT

reva26 finding 1 (B-235) is fixed at the root, and finding 2 (no test of `lift_held`) is closed: the old survivor M9 and six new mutants of
the hook are all KILLED. The 9 targeted files pass (190/0, TESTS OK). With network13 off the G12 transfer path is unchanged in behaviour. One new
minor bug, B-237, is logged. It is a gap in the A58 "still" test that B-219 introduced and this round inherits, not a regression, so it does not
block this round.

## Evidence I ran
- Mutants: `bash RUN/tmp/reva28/run28.sh > RUN/tmp/reva28/run28.out` (gen28.py, mut28.py, muts.txt). Each `.old` matched once (gen28.py printed
  `matches 1` for all 7). Each file was backed up, and after every mutant `CMP <id> silent (restored)` and `RESTORED ... identical=True`.
  `git diff --stat HEAD -- sim presentation tests` was empty at the end.
- Targeted tests: RUN/evidence/s2/reva28-tests.log, `RESULT pass=190 fail=0 files=9 time_ms=643759` then `TESTS OK`. The nine files were
  test_carrier_route13, test_trips13, test_portal_load13, test_practice13s2, test_understrike11, test_understrike_works11, test_borers12,
  test_save13s2 and test_integrate13s2.
- Probe for the Hold order: RUN/tmp/reva28/probe28.gd, output in RUN/evidence/s2/reva28-probe-hold.log.
- I ran one Godot at a time, and all of them finished on their own.

## Findings

1. **B-235 fixed. The hold is decided for the whole cabin before anyone steps off, and INF is never assigned.** Verified.
   - `lift_spots` puts each orderless vehicle rider as a ghost at its G12 `_landing` spot, then picks each carrier's spot against the still hulls
     plus those ghosts.
   - In `_tick_transfer`, a carrier with INF gets `continue` before anything moves it. It stays in `t.unit_ids` (`t.unit_ids = held`), and the
     next tick tries it again.
   - Only `spots[id]` values that are not INF reach `unit.ufp`.
   - The probe scenario (stopped rider set down first) is now `test_b235_a_still_rider_set_down_first_never_puts_the_carrier_at_inf`. It checks:
     - the carrier never goes INF or NaN;
     - it is held for more than 200 ticks with reason `WAIT_LIFT`;
     - once the rider is moved, it lands with gap >= 0, its trip leaves the lift stage, and the wait is cleared.
   - M23 (assign INF instead of holding) reproduces reva26's exact symptom: `tick 106 (nan, nan)`, `least gap -1.225`. The test kills it.
2. **G12 / network13-off path: identical behaviour (code read).**
   - With `net13` false, `spots` stays `{}`. Then `spots.has(id)` is always false, so the loop runs exactly the old G12 statements.
   - `held` stays empty, so the `else` branch runs the old `entrance.erase("understrike_transfer")`.
   - `count = size - 0` equals the old `(t.unit_ids as Array).size()`, so both emitted events carry the same payload.
   - The same holds with network13 on and no carrier aboard. `lift_spots` only reads state, apart from `duplicate()` ghosts it throws away.
   - The orch ruling (seq 6924, "net13 only, G12 byte-identical") is met. The fixer's hash5 PASS (RUN/evidence/s2/dbg20-hash5.log,
     fx85-hash5.log) agrees. I did not rerun hash5.
3. **Can WAIT_LIFT get stuck forever? Yes, by design, but with a reason and a way out. Minor, design note, no new bug id.**
   - A carrier waits as long as a still hull covers all six landing spots. That includes a stopped rider from its own cabin, which is the test case.
   - The cabin itself does unload: every other rider steps off, and only the held carriers stay. So "a cabin that never unloads because of its
     own riders" cannot happen. Only the carrier waits on them.
   - The reason is shown: `Waiting: a parked vehicle covers the lift landing.`, emitted once as Network13TripWaiting. `_clear_wait` cannot wipe it,
     so it stays until `lift_wait(false)` on step-off. The way out, moving the parked vehicle, is tested.
   - The cost: while it waits, `lift_busy` is true, so the entrance's whole lift queue waits too, Auto Reinforce emergency entries included.
     B-219 already held the whole cabin, so this round makes it narrower, not wider. Still, the reason does not name the vehicle, and the six
     landing spots lie 0.4 apart, so any one parked hull near the landing blocks all six.
   - I suggest that orch or the owner decide whether a long WAIT_LIFT should time out, for example to another landing spot or by ending the
     carrier's trip. NOT VERIFIED: a Stop sent to the held carrier as a player escape. By code read it erases `uorder`, so `carrier_order` goes
     false and the carrier lands the G12 way, which may overlap.
   - Power loss while held: `_engage_reserve` computes `pos = 1.0` (ticks 0) and picks the destination again. Code read only.
4. **New bug B-237 (minor, A58): a vehicle under a Hold order is not "still".** `_still` counts only vehicles with an empty `uorder`, but Hold sets
   `uorder = {"type": "hold"}` (understrike_floor11.gd:529).
   - Probe, using the test_b235_lift_held fixture with the other hull standing on the destination landing:
     - no order: `P28 no order: held=true spots={ 74: (inf, inf) }`;
     - Hold order: `P28 hold order: held=false spot=(5.6, 3.5) gap_to_hold_hull=-1.25795842913448`.

     With the Hold order, the carrier would be set down overlapping it.
   - It predates this round (B-219's `_still`), and `_free_spot` and the drive check use the same predicate. Logged OPEN in BUGS.md.
5. **B-236 fixed. Its test is honest, and stronger than its first assert suggests.** Verified.
   - `lift_spots` appends each chosen spot as a ghost, so later carriers keep the same A58 gap from it.
   - The test's "no spot or gap >= 0" is the right contract, not a weakening. With M25 (no reservation) the two carriers got
     `{ 90: (5.6, 3.0), 74: (6.4, 3.0) }`, and those hulls touch. The six spots are 0.4 apart, so "both land at once" cannot happen with a
     carrier hull. The second waits, as it should.
   - The strong part is the one-clear-spot case:
     - `lands.size() == 1`;
     - the first in cabin order takes the spot;
     - the other is held;
     - it lands once the floor empties.

     M25 fails it with `got 2, expected 1`.
   - Possible tightening (optional): assert `spots[ids[1]] == Vector2.INF` for the empty floor, since that is what happens.
6. **B-233 pin now reads the real cargo and view.** Verified.
   - The drive check is now `FFV.deck_frame(FFV.view_fields(w, t), cargo, 450)` with `cargo != 0` and `drawn != ""` checked. A `loaded` latch
     limits it to the outbound drive, before the first kneel.
   - The test passes (`PASS test_portal_load13::test_b233_...`). reva26 finding 3 is closed.
   - I did not mutate the drawing to prove it now bites. NOT VERIFIED.
7. **Small code notes (info).**
   - `lift_spots` walks `unit_ids` in cabin (queue) order, not ascending id. It is deterministic, and the B-236 rule "first in cabin order wins" is
     tested.
   - After a partial unload, the emitted event's `count` is the number that stepped off, and the event fires again when the held carrier lands.
     The HUD may show two transfer lines for one cabin. NOT VERIFIED in the HUD.

## Mutants (all on test_carrier_route13, RUN/tmp/reva28/run28.out)

| id | file | change | result | killing assert |
|---|---|---|---|---|
| M9b (reva26 M9, re-targeted: the old line no longer exists) | trips13 lift_held | `return false` | KILLED | "a still rider set down first covers every spot: held" (+3) |
| M23 | floor11 _tick_transfer | never hold: assign the INF spot | KILLED | "never INF or NaN (got tick 106 (nan, nan) ...)" |
| M24 | trips13 lift_spots | drop the orderless-rider ghosts | KILLED | "waits in the cabin ... (0 ticks)", "a still rider ... held" |
| M25 | trips13 lift_spots | no B-236 reservation | KILLED | "one clear spot: one carrier lands (got 2, expected 1)" |
| M26 | trips13 lift_wait | never say WAIT_LIFT | KILLED | "it says why it waits (got , expected Waiting: ...)" |
| M27 | floor11 _tick_transfer | held carriers dropped (transfer erased) | KILLED | "the carrier steps off once there is room (tick -1)" |
| M28 | trips13 lift_spots | riders with orders counted as still | KILLED | "a rider with an order is not still: not held" |

The tally is 7 of 7 KILLED, and every file is restored (`cmp` silent).

## NOT VERIFIED
- Hash5 and the G12 / network13-off hash this round: I relied on a code read plus the fixers' dbg20-hash5.log and fx85-hash5.log.
- A Stop sent to a held carrier as the player's escape, and what happens to its trip.
- A natural (not injected) cabin with an orderless rider and a carrier, and the HUD showing the partial-unload events.
- That the B-233 pin kills a drawing mutant.
- B-237 on the drive stages (`_free_spot`, `_drive_to`), which is expected by code read only.
