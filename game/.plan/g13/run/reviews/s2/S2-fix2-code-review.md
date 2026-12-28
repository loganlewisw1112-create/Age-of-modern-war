# S2 fix round 2, code review lane (a) (reva20), commit 828118944 (context 13ea9df35)

**Verdict: REJECT**, for one major finding: B-155, the practice raid in owner step 3. Every other item (B-140..B-147, A52, A53, A54) is fixed at its root. Each regression test I mutated fails without its fix, and no assert was weakened. The four new PURE entries only read. Once B-155 is fixed (and B-156 with it, since it is the same timing code), this lane can accept.

## Tests run (this machine, HEAD 828118944, game sim/presentation/tests clean in the worktree)
- `bash tests/run.sh --only=test_portal_load13,test_text13s2,test_workshop13,test_floor_view13,test_orders13s2,test_portal_motion13,test_carrier_trips13,test_cut_freight13,test_practice13s2`
  gave `RESULT pass=114 fail=0 files=9 time_ms=185377`, `TESTS OK` (RUN/evidence/s2/reva20-head-tests.log).
- Kneel save probe (RUN/tmp/reva20/kneel_save.gd, built on the test_portal_load13 fixture): save/load in load:work, unload:kneel, unload:work and unload:rise.
  Every case reads `err='' hash_eq_at_load=true hash_eq_600=true count_check=[]` (reva20-kneel-save.log). The `kneel.order` dict survives a save.
- Raid probes (RUN/tmp/reva20/raid_probe*.gd) build the match exactly as test_practice13s2 does, with keep 200, 400 and 100
  (reva20-raid-probe.log, -probe2.log, -probe-amt400.log, -probe-amt100.log).

## Mutants (each one: edit, run, restore from a .bak copy; `git diff --stat` empty after each one, quoted in each log as `restored diffstat: []`)
| # | Mutant | Test | Result |
|---|---|---|---|
| M1 | trips13.gd:2799: put back `_stop_for(w, trip, "arrived_source", "load")` (load in the bay) | test_portal_load13 | KILLED: 3 fail, e.g. "kneel, work, rise at each end (got ["unload:kneel", ...])", "the goods are aboard now, not before (got 0, expected 250)" (reva20-mut-M1.log) |
| M2 | understrike11.gd:236 `_shut13` without the fit clause | test_workshop13 | KILLED: "fit-out: not picked as the borer's workshop (got 41, expected -1)", "fit-out: no build time counted (got 70, expected 100)" (M2.log) |
| M3 | fullfloor13.gd:309/378 `floor_type` back to `type` | test_text13s2 | KILLED: "Storage start line: ... upgrading to a full full floor" (M3.log) |
| M4 | full_floor_view13.gd:419 deck step from cargo, not `shown` (before the A53 amendment) | test_floor_view13 | KILLED: "unload work, 250 of 450 still shown, cargo 0: pallets_4 (got kneel_3 ...)" (M4.log) |
| M5 | practice13.gd:261 without `and _loaded_and_driving(trip)` | test_practice13s2 | KILLED: "the carrier trip entered the link" fails (the cut lands before it enters) (M5.log) |
| M6 | freight_page13.gd: the Stock line back to `key_name: plan` | test_text13s2 | KILLED: "the Stock line shows the row and the plan: STOCK · Bunker 2 · Fuel: Next: waiting for a carrier." (M6.log) |

Note on M2: the "no repair during the fit-out" asserts pass even under the mutant, because a fit-out floor has 0 free bays (fullfloor13.gd:144). The test still fails on the borer and build-time asserts, so A54 is guarded.

## Item by item
- **B-140 (awaited mouse test):** test_orders13s2 now awaits `_settle` until the buttons are stable. The fixer's driver evidence: fx65-b140-mouse-green.log (3 runs, `MOUSE failures=0 []`) and -red.log (`MOUSE failures=5`). I did not run the driver again: NOT VERIFIED by me beyond reading those logs. PASS on reading.
- **B-141 / A54:** `_shut13` (understrike11.gd:236) gates `_tick_operations` and `borer_workshop` on off13 or fit. G13 off has neither key. Mutant M2 is killed. PASS.
- **B-142:** the event key is now `floor_type` because `emit()` stamps `type`. The root cause was the key collision, and it is fixed at the emitter (fullfloor13.gd:309, :378). The HUD reads FloorTypes13 names. No other reader of `ev.type` exists for these events (grep). M3 is killed. PASS. (test_orders13s2.gd:562 builds an event with the key `type_`. It only checks owner/other-side routing, so this is harmless.)
- **B-143:** `row_text` plus a plan line with words for each shipment state, and the source button carries the full bunker name. M6 is killed. PASS.
- **B-144 / A53 + amendment:** the load moves from `_tick_stop` "source" (trips13.gd:2799, which now sets `load13`) to `_tick_to_portal` at the eye (`_start_kneel`). The unload happens at the far portal in `_tick_emerge` (`_unload_here`). The goods move only on the kneel to work tick (`_tick_kneel`), and the test checks stock + cargo on every tick. The deck step during work comes from `shown`, with ceil and at least 1 while cargo > 0 (full_floor_view13.gd:419-421). Save during a kneel is safe (probe above). M1 and M4 are killed. PASS, with the deviations in f3 and f4.
- **B-145 / A52:** `stage_sub` reads the `ad_pass[type][phase]` flag. Storage is true and workshop false (test_shipped_stage_manifest_flags_and_files). The G12 scaffold is not drawn under stage art, and Back Rooms is enabled exactly when stage art is drawn. The old "only when approved" test was replaced, because A52 supersedes s2.md:55/256. That is not a weakening. The look of the art is NOT VERIFIED by me (I made no render; I cite fx67/fx68 evidence).
- **B-146:** `riders()` in network_surface13.gd only reads: trip phase, pos, dir and goods_of. The marker is drawn on the link line. Its look is NOT VERIFIED by me (fx66-surface-carrier.png).
- **B-147:** whole unit names cut at 22 characters, no repeated words, grouped refusals (`group_alerts`), and the alert band placed above the bottom card. Tests are in test_text13s2. PASS.
- **Test loops 5 to 600 with break** (test_carrier_trips13.gd:437, test_cut_freight13.gd:303). The assert after each loop is unchanged (`carrier_at == "source"`). The loop now covers the drive to the portal and stops at the first kneel tick. This is not weakened.
- **The four new PURE entries** (test_portal_motion13): `is_carrier`, `goods_of`, `passenger_of` (trips13.gd:2372-2383) are single-expression reads. `portal_view` (:2894) reads the kneel and calls `carrier_unit`, `_goods_total` and `Freight13.load_max` (Content reads). Nothing writes. `_deck13` (under_floor_view.gd:2210) reads only. PASS.
- **Faction rules:** none of this touches who may build or command what. The kneel runs only on Human A carrier trips (`kind == "carrier"`, job >= 0).

## Findings
1. **B-155, MAJOR (owner step 3, A49b/c): the raid party appears out of nothing next to the link in Human A's view, and vanishes in view.**
   - practice13.gd:30-31 set RAID_CLEAR 9 and RAID_REACH 2.
   - At t=219 the four scouts are spawned on (16,9)-(17,10). That is 2 tiles from the link middle (14,9) and 7.6-8.8 tiles from Bunker 1, and `w.is_visible(0, pos)` is true for all four. Fog is real here (fog.gd:431).
   - Network13LinkRaided comes at t=220, while the carrier is still kneeling at the portal. It enters the link only at t=394.
   - On leaving (t=821) they are erased within 1-4 ticks, still visible, 5.3-6.6 tiles from Bunker 1's entrance. The reason is that `s2.home` is the spawn cell (practice13.gd:305), and `_leave_step` removes them within 3 tiles of home.
   - So A49(b)'s walk home means nothing now. The party never walks anywhere out of sight.
   - SLICE2_PLAY.md:19-21 still says "walk in from the map edge ... they hear it as it enters", which is false (A49c).
   - Evidence: reva20-raid-probe.log, reva20-raid-probe2.log.
2. **B-156, minor: the cut lands mid-trip only for small loads.**
   - The arming waits for the load's work stage, so the cut lands SABOTAGE_TICKS after the work starts.
   - With keep 400 the work stage runs 219-539, and the link is blocked while the carrier is still loading. The carrier never enters the link, and the trip ends at t=554 (reva20-raid-probe-amt400.log).
   - Keep 100 and keep 200 do stop inside the link.
   - Q21 says "always mid-trip".
3. **B-157, minor (A53 deviation): a turned-back carrier's goods go back to Storage in its home bay** (`_goods_home`, trips13.gd:2459), with no kneel. A53 says no goods move outside the portal. The test's log4 does not check `moved_outside`. ORCH should rule on this or amend A53.
4. **B-158, cosmetic: two inconsistencies in the carrier deck.**
   - (a) `portal_view.pallet_step` rounds (trips13.gd:2913), while the amendment says ceil. The view ignores that field, and test_portal_load13 asserts the rounded value 3 for 250/450 (ceil would give 4).
   - (b) `deck_frame` (full_floor_view13.gd:425-426) shows the standing `goods_travel` frame through the whole unload kneel and the whole load rise. Those two moves never use the manifest clips, so the carrier pops between kneeling and standing.
5. Already logged by revb4, and I agree: B-152 (the "unloaded" event fires twice), B-153 (an empty carrier can arm the raid while it is in to_bay), B-154 (a move order is accepted while the carrier kneels).

No dead buttons found: the Back Rooms button is enabled exactly when it has a picture (test_floor_view13).
