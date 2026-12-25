# S2 code review, lane (a): reva17 + reva18

Branch g13-s2, HEAD 54061caac ("practice raid cuts the link mid-trip, carriers park on their home floor not in full-workshop repair bays (A51)").
Diff `git diff 74999cb9..HEAD -- . ':!.plan' ':!docs/g13/stages'`. Stage art (tools/art/g13_stage_storage.gd, g13_floor_storage_stage.gd,
docs/g13/stages) out of scope. Reviewers: reva17 (Opus 5.5, handoff RUN/handoff/reva17.json), reva18 (Opus 5.5). Neither built any of slice 2.

## Verdict: ACCEPT, with B-132 to fix in the fix round

No blocking finding. One wrong result (B-132, minor: a switched-off full Workshop keeps working) and three test gaps. B-132 must be fixed and
its wrong test corrected before slice close; it does not block the code review because it costs no power, credits or units and nothing else
reads off13 wrongly.

## Test result (run by reva18)

`bash tests/run.sh --only=<19 slice 2 test files>` (test_carrier13, test_carrier_park13, test_carrier_trips13, test_cut_freight13, test_fct13,
test_fct13s2, test_floor_types13, test_floor_view13, test_freight13, test_fullfloor13, test_integrate13s2, test_orders13s2, test_practice13s2,
test_raids13, test_replay13, test_save13s2, test_stock13, test_storage13, test_workshop13), log RUN/evidence/s2/reva18-tests.log:

    RESULT pass=201 fail=0 files=19 time_ms=228796
    TESTS OK

(reva17's run RUN/evidence/s2/reva17-tests.log was stopped and is 0 bytes; not used.)
G13-off hash: RUN/evidence/s2/revb2-hash5.log (written 16:11, after HEAD 16:06) "HASH5 PASS (5/5)"; not rerun by this lane.

## Findings

1. **B-132, minor (wrong result).** `sim/systems/understrike11.gd:1190-1198` (`_tick_operations`) repairs vehicles on a workshop floor and
   counts down `remaining_ticks` gated on `powered` and `sector_operational` only; it never reads `room.off13`. `borer_workshop`
   (understrike11.gd:283-291) does not read it either, so a switched-off full Workshop can be picked as the borer's floor when another
   workshop keeps `room_online(entrance, "workshop")` true (production.gd:36). s2.md:144 says room_online is false while `room.off13`, and the
   button (presentation/hud/freight_page13.gd:367) says "Shut this floor down." while the view shows "shutdown" (fullfloor13.gd:718).
   Repro: full Workshop with a damaged vehicle, `network13_floor_switch` on=false, step: hp still rises (at the module rate, since
   `repair_mult` returns 100 when off). tests/test_workshop13.gd:107-114 asserts that 100 % rate while off, i.e. the test encodes the bug
   (ORCH ruling). Found by reading; NOT VERIFIED by a run.
2. **B-133, minor (test gap).** tests/test_fct13s2.gd:197-213 `test_rule7` greps only res://sim/systems/ files named ai*/_ai/g4b/machine*;
   the AI is in res://sim/ai/ (not scanned). The runtime half runs with the AI off (`_sides('machine')` sets sides[1].ai=false), so it passes
   vacuously. Mitigation exists: test_raids13.gd:462-478 scans res://sim/ai recursively; RUN/evidence/s2/wp10-ai.log "WP10 AI RUN PASS: no AI
   side queued a network13_* order in 2 x 12000 ticks"; wp12-ai.log "count_errors 0 stock_errors 0" for both AI runs.
3. **B-134, cosmetic (test).** tests/test_fct13s2.gd:180-193 `test_rule6` loops over `_others()` but never uses the id; the same check runs once
   per label.
4. **B-135, cosmetic (test gap).** tests/test_orders13s2.gd:662-664: the real mouse/key test makes zero checks inside the suite (PASS in 5 ms,
   RUN/evidence/s2/wp11a-test-3.log:2); its real evidence is the driver, RUN/evidence/s2/wp11c-mouse.log "MOUSE failures=0 []". The 'mine'
   list at :438 still names 'Source' though the button reads 'From ...'.

## Checked, no finding

- network13.gd routing, ID_FIELDS, faction gate in common_error, tick order, count_check + Stock13.check + link.load recount; world.gd COMMANDS,
  validate_config, end-of-step reconcile; understrike11 hooks (room_online off13/fit, on_floor_dug, loot, repair mult) (reva17).
- stock13, fullfloor13 validate/apply/tick/fits (G12 path equals the old formula with G13 off), freight13 validate, trips13 carrier validators,
  raids13 tick, freight_page13, hud.gd, floor_card13 (reva17).
- Old tests changed: only test_fct13 (KNOWN list, A39), test_replay13 (A38, stronger), test_floor_types13 (tests added); none weakened (reva17).
- Cargo lost (s2.md:190): trips13.gd:2462 `_lose_goods` empties the cargo before spending, so goods leave the ledger once ("network13_cargo_lost",
  food via Food12.take); `_wreck` destroys the passenger with the carrier; `_strand` emits one Network13UnitsLost with count 1 + passengers.
- Freight: test_freight13.gd:602 ping-pong (one ShipmentStarted in 3 runs, A keeps its level) and one test per D15 plan text (:434-469).
- A51(a)/(b): test_practice13s2.gd p3 asserts the carrier is in the link and held ("blocked ahead") when the sabotage cuts it, out of loot
  reach, then back with nothing lost; step 5 asserts all four damaged vehicles hold a repair bay with an empty queue13, no carrier in a bay, and
  all repaired; the queue workaround is gone. test_carrier_park13 k1-k3 regression tests present and passing.
- A51(c): test_save13s2.gd:230 a6 loads the slice 1 fixture, plays 600 ticks with no rejection, and proves the state equals slice 1's once
  `link.load` (0) is removed; the post-load hash difference is printed, not asserted, as A51(c) accepts.
- G13-off view: test_floor_view13.gd:169 draw list of a small workshop/storage/barracks equal with G13 on and off; :188 full floor drops the
  G12 props and doors.

## Not checked by this lane (NOT VERIFIED)

Runtime repro of B-132; trips13 phase-by-phase save hashes beyond the tests above; art and stage files (out of scope).
