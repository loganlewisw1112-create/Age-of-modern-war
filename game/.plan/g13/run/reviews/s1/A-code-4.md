Verdict: ACCEPT (simulation part of slice 1 at 01185502; portal view and art left out as asked). No blocking finding. One medium, four minor, two cosmetic.

Reviewer: reva4 (wrote none of this code). Code: read-only checkout G13_Dev/verify/game at 01185502 (`git log -1`: "01185502 Fix B-036 ..."). Nothing in
the verify tree was written. Probes in RUN/tmp/reva4/ (p1.gd, p2.gd), run with `godot --headless --path verify/game -s <abs probe> -- <mode>` and
APPDATA pointed at RUN/tmp/reva4/appdata. Mutations were made in memory only (GDScript.source_code + reload, restored after each), never on disk.

## Headline runs
- Suite, every slice 1 test file (17 files, test_*13): `RESULT pass=196 fail=0 files=17 time_ms=262573` / `TESTS OK` (evidence/s1/reva4-tests.log).
  No failure, so no rerun alone was needed.
- G13 off, five seeds: `HASH5 PASS (5/5)`, all five expected hashes MATCH (evidence/s1/reva4-hash5.log).

## Blocking findings
None.

## Other findings
1. MEDIUM. trips13.gd:953-958 + :1011-1029. A vehicle held at its own destination's mouth by the A22 lane gate (`at_portal`, `arriving`) comes
   out onto the portal floor even when that floor is now raided. `_settle` checks trapped and capture, then `_lane_busy`, then
   `if arriving: _arrive(...)`; `_arrive` checks only the RESERVED floor, never the portal floor it exits on. The in-link path (`_at_end`,
   :887-891) holds on a raided portal floor (A9). Probe (p1.gd `raid`): trip at the destination mouth with `arriving` set exactly as `_at_end`
   writes it, then B1 raided: `exited_onto_raided_floor=true phases=["at_portal", "to_bay", "ENDED"]`; control, same raid while the trip is in
   the link: `exited_onto_raided_floor=false` (evidence/s1/reva4-probe-raid.log). Reachable in play: a stager at the eye whose floor is raided is
   cancelled by `_tick_to_portal` (no usable route), the lane is then "clear" (the cancelled vehicle has no trip) and the waiting arrival drives
   out into the raid. The non-arriving `_settle` path has no portal-floor raid check either (older code), so the fix belongs in `_settle` for both.
   Not a deadlock and not a count error (`err=0`).
2. MINOR (latent: no G12 path changes an entrance's owner, as for B-036). A23 is not met when one end is DESTROYED and the other CAPTURED. `trapped()`
   (trips13.gd:133-141) returns false as soon as one end's entrance is empty, so the old B-036 shuttle comes back. Probe (p1.gd `deadcap`), trip
   at 50 %: capture B, destroy A -> over 3000 ticks `phases={ "in_link": 124, "held": 2690, "returning": 186 } changes=40 returning_ev=26`, never
   ended, the reason "Waiting: Bunker 2 is in enemy hands." repeated; cancel answers "That trip is in the link: it cannot be stopped now." (not the
   A23 reason). Same with A captured, B destroyed (`changes=41 returning_ev=26`). count_check stayed empty (`err=0`)
   (evidence/s1/reva4-probe-deadcap-raid.log). A23 says the vehicle "does not shuttle"; R16's "stranded" or the trapped stand would both be
   honest outcomes, the shuttle is not. `_leave_trapped` (:161-168) also falls to `_far_end` when no end is its side's (own.size()==0).
3. MINOR. A22 overlap after a cancel. When the staging Leviathan's trip is cancelled, the vehicle stays where it stopped in the chamber, but
   `_lane_busy` (:855-870) only looks at vehicles on a `to_portal` trip, so the waiting arrival drives out through it. Probe (p1.gd `chamber`,
   cancel at +40/+120 ticks): overlap of the two bodies (sum of `body_radius` minus distance) `after_cancel` 2.68 / 3.66 tiles at x0=3 and 0.5 /
   3.0 at x0=8, i.e. nearly on top of each other; every run still finishes (`done=true`, `errors=0`) (evidence/s1/reva4-probe-chamber.log).
   test_a_stager_cancelled_while_an_arrival_waits_lets_it_in cannot see this: `_chamber_run` measures only vehicles that are on a trip. Same blind
   spot for any parked or player-moved vehicle standing in the chamber.
4. MINOR (test gap). ORCH's `turned_back` change in `_settle` (:1002-1006) is right and changes a REACHABLE path, not only A23: a trip that reaches
   its own destination, finds no bay, waits at the portal and then gets a bay. Probe (p2.gd `dest`): now `events=["Network13TripArrived::"]`;
   with the old line restored in memory (`dest9`): `"Network13TripReturning::Turned back: no open way to go on.", "Network13TripEnded:returned:..."`
   although it parked in its destination (evidence/s1/reva4-probe-dest.log). The mutation run (M9 below) shows no test fails on the old line.
   It needs its own test (destination full on arrival, then a bay frees: Arrived, no "Turned back").
5. MINOR (test honesty, not a code bug). The A22 tests are narrower than their names: `_chamber_run` builds every portal at x0 = 3 (`_pair`), so the
   hall-turning case (x0 8..9, staging at (x0+2.5, 3.5)) is never run by the suite, and `hall_worst` is computed but never asserted. My sweep covers
   it: Leviathan at x0 3..9 x gaps -200/-160/-60/0/300 and Atlas at x0 3/8/9: `zone 0.0, hall 0.0, done true, errors 0` in all 41 runs; the arrival
   waited 25-192 ticks where the gate applied (evidence/s1/reva4-probe-chamber.log). So the code holds; the suite would not notice if it stopped holding
   at 8..9.
6. COSMETIC. `bay_refusal` (network13.gd:134-148) skips raided or non-operational floors silently, so a no-lift machine can be told "has no free
   vehicle bay on B1, its portal floor" while B1 has free bays but is raided. Every other sentence is true in every case I could build: only the
   Leviathan has `understrike_bays` >= 2 in content/units.json and it is `understrike_no_lift`, so the "best single floor" count is never shown for a
   lift rider needing two bays. The send path usually refuses earlier with "There is no open link" in that case (usable() checks raids).
7. COSMETIC. to_portal capture (both ends) ends the trip "The link to Bunker 2 is held by the enemy." (p1.gd a23, to_portal rows). True, but it
   does not mention that the vehicle's own bunker was taken too.

## Step 1: staging and turning
- approach_point/_stage_clear: every machine at every column is covered by test_staging_body_clear..., test_every_machine_gets_through_every_portal_column...
  (PASS in the suite) and both fail when the old staging point is restored (M8). My chamber sweep (above) found no overlap, no stuck trip, no reissued
  order loop at x0 3..9. Staging points seen: Leviathan (x0+2.5, -2.0) for 3..7 and (x0+2.5, 3.5) for 8..9, as A22 says; Atlas (5.5,-0.95) at 3,
  (x0+2.5, 0.8) at 8..9.
- _stopped_short: one reissue per stop, then the floor's own order runs; a closed or short path ends the trip with a reason. Not seen looping. M7 shows
  the sealed-room test fails without it.
- The search loop in approach_point is bounded (base + k*0.25 <= 16 or base - k*0.25 >= nearest), so it cannot run for ever.

## Step 2: lane gate
- 2 and 3 vehicles both ways: no deadlock in the suite sweeps or in my 41 + 8 runs. Reasoning check: `at_portal` is not in LINK_PHASES, so a waiting
  arrival frees link capacity and the stager at the eye can always enter; the stager never waits on the arrival. No cycle found.
- Cancelled stager: no deadlock (`done=true`), but finding 3. Stager's floor raided: finding 1. Destroyed portal bunker: read only (on_entrance_destroyed
  :1185-1196 destroys an at_portal unit at a dead end; the stager is lost with its bunker), not run. Bay taken meanwhile: the reservation is kept while
  `arriving` waits and `_arrive` re-picks if it was lost; not run separately.
- Save and load during a real lane wait (p1.gd `lanesave`, x0 3 and 8): `eq=[true, true, true, true, true, true]` (at the save and 1/20/40/400/1200 ticks
  on), both copies finished, count_check [] (evidence/s1/reva4-probe-lanesave.log). The probe did not record the phase at the save tick.

## Step 3: A23
- Both ends captured, by human_a and by machine, at to_portal, in_link, held, returning, at_portal with `arriving`, to_bay; then end a or end b retaken
  (p1.gd `a23`, 24 runs, evidence/s1/reva4-probe-a23.log). In-link phases: stands still (`phases={ "held": 1500 } changes=1 returning_ev=0`), reason
  "Both ends of the tunnel are in enemy hands.", cancel refused with that reason, captor refused ("That tunnel was bored by another side: a capture
  does not hand over its link." for human_a; "Only Modern Human bunkers can do this." for machine), save/load `save_eq=true` over 1/40/400 ticks, and on
  retaking either end `trips_left=0 parked_there=true err=0 cc=[]`. at_portal+arriving: stays at_portal, same reason and refusals, parks on retake.
  to_portal: ends "The link to Bunker 2 is held by the enemy." (finding 7). to_bay: the unit is already out on the floor and finishes there (G12
  owns it). count_check empty on every tick in all 24 runs (`err=0`).
- Captor use of the link: `usable()` now needs `link.owner` (links13.gd:519-520); find_route goes through `_usable`; the captor's send is refused.
  M2 shows the usable test fails without the owner line. I did not find a path where a captor uses, extends or orders on a link it did not bore,
  but I did not run Links13's cut/reopen/line/connect orders from a captured end (NOT VERIFIED).
- Link collapse while trapped and the trapped side defeated: not run (NOT VERIFIED). Read: a collapse goes through on_link_lost/_link_gone, which
  ignores `trapped`; with both ends captured `_settle` then marks it trapped at the portal.
- `turned_back`: needed a test (finding 4).

## Step 4: B-037, B-038, B-039
- B-037: on_portal_built returns for a side that does not play G13 (links13.gd:465) and `_forfeit_g13_works` (understrike_works11.gd:549-555) withdraws
  the unfinished G13 work with no refund (the refund would have gone to the captor). M4 makes test_b037 fail. A Human A captor of a half-dug portal
  still finishes it (plays() is true): consistent with a captured finished portal staying with its bunker; noted, not a finding.
- B-038: practice13.gd:109-110 now calls Construction.placement_error. See M6 for whether its test can fail.
- B-039: finding 6; otherwise each sentence is true for every unit in units.json.

## Step 5: tests
- Weakened, skipped or deleted between 88421d1a and 01185502: `git diff ... -- game/tests | grep '^-'` shows one removed check, the old B-039 wording
  in test_trips13::test_two_trips_never_claim_one_bay, replaced by the new wording in the same check_eq. Nothing else removed.
- Fail-first (mutations, in memory; p2.gd; evidence/s1/reva4-mutations.log, which is sorted by line kind: pair the n-th "MUT" with the n-th
  "clean" and n-th "mutated"; M8 rerun appended at the end). Every test passes clean first.
  | # | mutation | result |
  |---|---|---|
  | M1 | trapped() always false | both_ends_captured (human_a unlined, machine lined) fail=5 each ("it did not move (got 3888, expected 7992)"); test_save_and_load_while_trapped fail=0 |
  | M2 | usable() ignores link.owner | test_a_link_is_usable_only_for_the_side_that_bored_it fail=1 |
  | M3 | _lane_busy never busy | chamber test fail=5 ("worst 2.69 tiles"), three-vehicle test fail=2 |
  | M4 | B-037 forfeit off | test_b037 fail=8 |
  | M5 | B-039 old wording | test_b039 fail=3 |
  | M6 | B-038 placement check off | test_b038 fail=2 ("it is at (38, 2)") |
  | M7 | _stopped_short off | sealed-room test fail=2 ("New orders given."), old-staging-point save test fail=2 |
  | M8 | old staging point (eye + out * base) | staging table test fail=1, every-column drive test fail=9 |
  | M9 | turned_back reverted | retake tests and save-trapped test all fail=0: nothing guards it (finding 4) |
  | M10 | `if arriving` path dropped | chamber test fail=5 (count check: reserved bays), cancelled-stager test fail=0 |
  So the new tests do fail on broken code, with two gaps: M9 (finding 4), and test_save_and_load_while_trapped passes with trapping switched off
  (M1): it checks equal hashes and the phase "held" after 100 ticks, which the old shuttle also shows. The trap itself is guarded by the
  both_ends_captured tests, so this is weak, not missing.
- The rewritten A22 test is honest in what it asserts (zone overlap, done, count check, refusals only for a full bay), but see finding 5 for its reach
  (x0 = 3 only, hall not asserted) and finding 3 (cancelled vehicle not measured).

## Step 6: determinism
- New sim code iterates `_sorted(trips)`, `_sorted(net.links)`, floor arrays and work arrays in order; no Time, randi/randf, OS ticks, keys()/values()
  in the added sim lines (`git diff | grep`: no hit). The staging floats feed `uorder.target` as G12's floor code already does with `ufp`.
- G13 state stays in sys_state.network13 trip records (`arriving`, `trapped`, optional, read with get()). Old saves: test_save13 G12 save and
  test_a_save_heading_for_the_old_staging_point_is_sent_on_to_the_new_one PASS. `_forfeit_g13_works` returns at once when network13 is absent.
- G13 off: HASH5 PASS (5/5).

## NOT VERIFIED
- Link collapse while trapped; trapped side defeated; Links13 cut/reopen/line/connect issued by a captor from a captured end.
- A destroyed portal bunker during a lane wait, and a bay taken meanwhile, as runs (read only).
- The real main-scene game (no screen or HUD run by me); the portal view and art (out of scope).
- Cross-platform float determinism of the staging maths (same as G12's floor code).
