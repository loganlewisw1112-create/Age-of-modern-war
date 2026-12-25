# S2-fix19 code review (reva35, Opus 5.5): d41b9496f..789471bdb on g13-s2

Commits: 843f0314c (B-268), 004e372c5 (B-274, B-275), 3c3d8e29e (B-269..B-272), 789471bdb (B-273, B-276, B-277).
Files: sim/systems/fullfloor13.gd, trips13.gd, understrike_floor11.gd; presentation/hud/bunker_hud.gd, floor_card13.gd, network_page13.gd;
tests test_carrier_route13, test_hud13s2d.
Rulings read (board.jsonl): A58.moving, A58.pose, B-262, carrier.g12move, b263.b235, B-271, carrier.cabin_noorder, carrier.idle_overlap,
B-263.hud. No orch answer with topic `B-250` exists on the board (grep found none).

**Cut short by a guard NUDGE (72%, raised by my own overstated estimate; the meter said 183948).** This review is from reading the code. The
probe file is written but was NOT RUN, and no test or mutant was run. See "NOT VERIFIED".

## Verdict
**REJECT.** Finding 1 comes from reading the code: the new B-271 "leave the cabin" path puts a carrier down on a floor with no hull check, and it
jumps the carrier back across floors with no ride. That breaks the A58.moving rule "Lifts never land a carrier on any hull, whatever the trip
state". Findings 2 and 3 are likely holes in B-271 and B-269 that the probe was written to show. They are not yet shown. Orch can confirm or
clear them by running the probe (RUN/evidence/s2/reva35-probe.gd.txt, copy it to tests/test_r35probe.gd on a scratch copy).

## Status of the S2-fix18 findings
- f1 / B-269 (same bay in one pass): closed for one pass. `_held` now marks each sent vehicle at the run whose centre equals its order target
  (`_given_run`, fullfloor13.gd:612). Holes for later passes and the service bay remain (finding 3).
- f2 / B-270 (two tolerances): closed. `ESCAPE_EPS := OVERLAP_EPS` (trips13.gd:2714). OVERLAP_EPS is used in only one place, `_room_floor`
  (trips13.gd:1206), and gives 0 for a clear pose (pose >= 0). So **a clear carrier never gets the 1e-4 slack**. trips13 runs only with
  network13, so G13-off is unchanged (grep: no other use in sim/ or presentation/). Note 4 covers one side effect.
- f3 / B-271 (no reason in the cabin): closed for the reason. `_note_lift_block` writes wait13 with or without a trip, or cabin_why13 when there
  is no order, and `cabin_wait` gives queued users their words. The new way out (`leaves_cabin`) brings finding 1. A same-floor re-order is not
  covered (finding 2).
- f4 / B-272: closed. Both calls now pass `true` (trips13.gd:1712, 2105). They are G13-only callers.

## Findings
1. **(blocking: A58 breach + teleport) understrike_floor11.gd:1006-1011, a carrier that leaves the cabin is put down where it boarded with no hull
   check, and on another floor than the cabin.**
   - What happens: when `leaves_cabin` is true (a new plain order to another floor), the carrier is dropped from `t.unit_ids` and only gets
     `phase = "plan"`. Its `ufp` is still the spot on the source floor where it boarded, which is the lift link point (`_tick_unit` queues it at
     `link.pos`, understrike_floor11.gd:839-843).
   - Why that is wrong:
     - The cabin has ridden to and stopped at `t.to`, so the carrier is back on the source floor at once, with no ride back.
     - Nothing checks that spot against the hulls there now. Any vehicle queued for the lift since then stands at that same link point
       (G12 queueing, no vehicle-vehicle collision).
     - `lift_spots` keeps clear of hulls only on the landing at `dest`. The way back has no such check.
   - Repro (written, NOT RUN): probe `test_q2`. `_b271` fixture, an IFV on the source floor ordered to the third floor until
     `waiting_for_lift`, then the held carrier is re-ordered to the third floor. One `w.step()`, then print `_hull_room([car.ufp], [ifv], car)`.
     Expected from the code: a negative gap.
   - test_b271_..._obeys_a_new_order checks only that the carrier left the cabin and reached the other floor. It never checks where it was put
     down.
   - Fix idea: ride the cabin back (or onward) to the new floor as a normal transfer, or put it down through the same hull-clear check
     (`lift_spots`) on the floor it really lands on.
2. **(likely major, NOT VERIFIED) a held carrier re-ordered to a new spot on the floor it waits for drives on the floor it left while still in
   the cabin.**
   - What happens:
     - `apply_command` (understrike_floor11.gd:549-552) sets a new uorder with `phase "plan"`.
     - `leaves_cabin` is false here, because floor_id equals `t.to`.
     - `_tick_unit` skips only `phase == "lift"` (understrike_floor11.gd:691). The carrier, still in `t.unit_ids` and still in `src.vehicles`,
       plans and drives on the source floor. It can reach the link point and queue again (`_queue_transfer`) while it is in the cabin.
   - When the landing clears, `_tick_transfer` moves it to `dest` from wherever it drove, and its second queue entry can then ride it again.
   - This hole predates these commits (B-235/B-258 made the cabin hold), but B-271's ruling says that a re-ordered held carrier "is obeyed".
   - Repro (written, NOT RUN): probe `test_q3` counts ticks where the carrier is in the cabin and moved, or in the cabin and queued.
3. **(likely major, NOT VERIFIED) B-269: two vehicles can still get one spot.**
   - (a) A sent vehicle that has stepped off onto its new floor is skipped by `_held`, whose loop covers other floors only (`other == floor`,
     fullfloor13.gd:591). `_assign` then counts it by bay order (`bays13`, or first free run), not by where it is driving. So the bay it is
     driving to can show as free to a later `_move_off` pass. This is the reva34 Atlas case, one pass later. Probe `test_q1`.
   - (b) `_sent_to` (fullfloor13.gd:437) sees only vehicles on other floors that have an order to the service bay. A vehicle parked in the
     service bay with no order, or one on `dest` driving to it, is not seen, so a move-off can be sent on top of it. Probe `test_q5`.
   - (c) A vehicle sent to the service bay has a target that is not a bay centre, so `_given_run` returns -1 and it also holds the first free run
     (`held.append`). A shorter vehicle can then be refused a bay that only the long one could not use (on_landing), and get Vector2.INF.
     The fit-out still says why through `_move_words`.
   - No test covers (a), (b) or (c). test_b272 is the only service-bay test.
4. **(note, not blocking) OVERLAP_EPS 1e-4 ratchet for an overlapped carrier.**
   - `_room_floor` is measured from the current pose on every tick, so an overlapped carrier may get up to 1e-4 tile deeper per tick.
   - A pose that reads -1e-7 from rounding alone counts as overlapped, so a touching carrier gets the same slack.
   - Size: one hull length of drive, about 50 ticks, comes to about 5e-3 tile (2 cm).
   - A58.pose says "never deeper". It was the same before at 1e-6.
   - Fix idea, if orch wants it: measure the floor from the pose at the start of the escape or plan, not per tick. Analysis only.
5. **(low, HUD words, B-274 incomplete) freight_page13.gd:108 still says "waiting for a carrier" for `assigned`.** The Stock page's line is
   "Goods on the way: waiting for a carrier." (freight_page13.gd:135), while the sim has already given the shipment its carrier and trip (B-274's
   own finding). network_page13 was fixed and this page was not.
6. **(low, HUD) the removed hint "load a carrier on the portal floor" (B-275) is not anywhere the player looks.** The handoff says it is on the
   Stock page. A grep of presentation/hud and sim/systems/{freight13,stock13} finds no text saying that carriers load on the portal floor. The
   Stock page has "Ship 1 Load" with "A carrier takes up to %d pallets ...", which names no floor.
7. **(low, rule) test_b277_... writes `user://fx97-b277.sav`** (test_carrier_route13, the B-277 save check). AGENT_RULES says any driver that
   writes user:// must run with its own APPDATA, and tests/run.sh does not set one. The file is removed at once, but it lands in the owner's real
   save folder whenever the suite runs.

## What holds (checked by reading)
- **G13 off.** Each new line in understrike_floor11 is behind `spots.has(id)` (only filled when net13) or `net13 and ...`. `back` stays 0 when G13
  is off, so `count` and the events are unchanged. cabin_why13 is only written from `_note_lift_block`, which is G13 only.
- **The reason is set and cleared:**
  - held: wait13 or cabin_why13;
  - step-off: not-held branch, both erased;
  - re-order to another floor: erased in the `back` branch;
  - unit death: the unit is gone, the held list is empty, and `cabin_wait` clears the queued users.
  - Hold given to a no-order held carrier: wait13 goes on the hold order and cabin_why13 stays stale while it is held. `wait_tail` prefers wait13,
    so it is shown once. Probe q4 checks that it is erased at step-off (NOT RUN).
- **Save and load.** cabin_why13 lives on the unit, so `var_to_bytes` saves it. test_b277 checks the hash and the kept value (not rerun by me).
- **B-273.** `article`: initialisms by letter, a word by its sound. Every "Waiting: a parked ..." string is right ("a parked"). The other "a %s"
  strings in sim/presentation are not vehicle names. `clip_reason` takes both "a " and "an "; the `_waits_lift` and `WAIT_CABIN_MARK` matches
  still match, since the article is not in them.
- **HUD.** "Riding the lift" uses the cabin's stop when there is no floor_id. Each line shows the tail once.

## Test expectations changed in this range
- test_carrier_route13 `PASSING` const: "a %s" became "%s %s" via `_art`. Fair. `_art` is an independent table plus a fallback, so it is not
  circular for the AN_TABLE names. For lift-class names it uses its own rule ("MB" -> an).
- test_carrier_route13 b273 `seen >= 8` became `>= 7` (fx98): a fixture count fixed to the unit data (7 lift-class). Fair.
- test_hud13s2d lines 162 and 252: "Waiting: a %s" became `Trips13.with_article`. This **is circular**: it uses the function under test, so a
  wrong article would pass these two tables. It is covered elsewhere by test_b273's fixed table. Not weakened overall; noted.
- No check was deleted or loosened elsewhere in the range (diff read).

## Tests and mutants
- RUN/evidence/s2/reva35-tests.log: **NOT RUN** (guard nudge before the first Godot launch).
- RUN/evidence/s2/reva35-mutants.log: **NOT RUN**. Planned mutants:
  - M1: `_held` `if b >= 0` -> `if false`
  - M2: `_sent_to` -> false (I expect it to SURVIVE: no service-bay double test)
  - M3: `leaves_cabin` drop `not order.has("net13_trip")`
  - M4: OVERLAP_EPS -> 1e-6
  - M5: drop `unit.erase(CABIN_WHY)` in the not-held branch
  - M6: drop the clearing `elif` in `cabin_wait`

## NOT VERIFIED
- The probes q1-q5 (findings 1-3, q4): written, not run.
- Every test file: test_carrier_route13, test_trips13, test_fullfloor13, test_hud13s2d, test_save13s2.
- All 6 mutants.
- HUD fit of the long cabin-wait line ("Waiting for the lift to B3 · Waiting: the Dray Freight Carrier waits in the lift: a parked MB-10 Leviathan
  covers B3's lift landing.  ·  Prioritize Lift ...", about 170 characters) on the unit card. Not measured.
- No window, no screenshots.
