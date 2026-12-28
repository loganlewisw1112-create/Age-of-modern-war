# S2 last code review (reva41, commit 33e1fe52e)

**Verdict: REJECT, provisional.** One endless wait with an untrue reason is reproduced. The review stopped at 70% of its budget: the six required test files were NOT rerun. Section 5 lists what is left.

Scripts and raw output: `RUN/tmp/reva41` (copy each `test_*41.gd.txt` to `tests/*.gd` in a scratch copy; `test_esc41`, `test_pr41` and `test_pd41` extend the others).

## 1. Blocking finding: an arrival waits for ever behind a carrier that G13 itself is driving

**Steps** (`test_esc41.gd::test_esc`, no random; ticks counted from the first Send). Two linked bunkers, portal column 3 (`_halls(3)`), an untouched MB-10 Leviathan parked in Bunker A's portal-floor bay at (8.5, 2.6).
1. Send a Dray Freight Carrier from B to A.
2. Tick 292 (20 ticks after it is out of the ring): press **Hold** on it, at (5.09, -2.84).
3. Tick 312: send an IFV from B to A.
4. Tick 1212: press **Stop** on the carrier. G13 gives it a drive to the bay at (12.5, 2.6). It stops at (5.5, -1.34) in the portal lane.

**Result.** At tick 1812, and for 1501 more ticks (end of the run), nothing moves. In `test_rp41::test_rp1` the same case stood still for 3001 ticks.
- IFV: "Waiting at the portal: the Dray Freight Carrier is turning in front of it." **Untrue: the carrier stands still.**
- Carrier: "Waiting: a parked MB-10 Leviathan blocks its way." True. The Leviathan has no order and is never asked to make way.

**Does an ordinary order free it?**
| Order | Result |
|---|---|
| Stop the carrier again | accepted, still stuck |
| Move the carrier to (3, 6) | accepted, carrier does not move; the IFV's words become "a parked Dray Freight Carrier stands in the portal's lane" |
| Send the Leviathan to B2 | refused: too big for the lift |
| Cancel the IFV's trip | accepted, the IFV's trip ends; the carrier is still stuck in the lane |

Not tried: moving the Leviathan within its floor, sending the carrier back through the link, moving it to another spot.

**Cause (from reading; no fix was tried).** After Stop the carrier has no trip, only a G13 clear order. `_waits_for` (trips13.gd:2281) and `_break_ring` (:2331) follow trips only. `step_blocked` (:1413) stands the carrier before the Leviathan, and nothing asks that idle Leviathan to move. `LANE_WAIT` (:2028) is the wording for a vehicle that is driving. This goes against round25 (an idle vehicle without an order is moved; no two wait for ever) and round26 (true, named reasons).

**How likely in normal play: uncommon, and this is the weak side of the finding.**
- For: Hold and Stop are ordinary buttons. Random player orders reached the same class in 2 of 16 seeds (`test_fz41`: seed 14, still from tick 2615 to 4116; seed 2, still from 3391 to 4892). In seed 2 the Leviathan has a queued trip that waits for the carrier, so it is a full ring.
- Against: both seeds and the reproduction use Hold and then Stop on a carrier inside the portal lane. No case without Hold is known. The same steps end normally with Stop at 60 ticks (column 3), with an Atlas, old tank or IFV in place of the Leviathan at 20 ticks, and at column 5.
- The slice 2 practice match has its portals at column 7, which was not tested for this. There, 14 of 14 runs of random orders without Hold ended normally (`test_pr41`).

I call it blocking because the player's natural remedies leave the lane blocked. If "normal play" is read as excluding Hold then Stop in the lane, it belongs on the follow-up list; that is the orchestrator's or owner's call.

## 2. Follow-up list
1. **Probable ring through the lift, not confirmed.** `test_fz41` seed 13 (2 bunkers, 6 vehicles, Holds used and lifted), still from tick 3695 to 5196. Atlas u77 (stage lift): "a parked MB-12 Atlas covers the lift landing". Striker u75: "the MB-12 Atlas goes first across the hall". The second Atlas, on the landing, waits for a Striker. `_waits_for` returns -1 for a trip in stage lift. **Could be blocking: needs a short reproduction.**
2. **Bay count error, cause unknown.** "Floor holds 1 bays of parked vehicles and 2 reserved, more than its 2." `test_fz41` seed 16 at tick 233, and `test_pr41` seed 12 at tick 420, which is the practice match without Hold. Both scripts record only the first error, so how long it lasts is unknown. No lost vehicle was seen. **Must be explained before ACCEPT.**
3. An idle Atlas (Hold, then Stop) at (6.53, 0.60) blocks a carrier's way to the lift and is never moved: `test_fz41` seed 16, still from 2599 to 4100. The reason is true and named; compare round25.
4. A carrier the player parked in the way blocks others until moved: `test_fz41` seeds 9 and 15, `test_rp1` (column 3, Atlas, 60 ticks). True, named, by design (A58).

No crash was seen in the probe runs that finished.

## 3. Changes since 112167bd9 (B-322 to B-336)
Read: the whole sim diff, most of the presentation diff, the test diffs. By reading, the fixes for B-324a, B-326 to B-336 do what their rulings say, and tests exist for them. B-325's ring breaker works on trips only, which leaves the gap in section 1. I did **not** run any test against code without its fix, and did not open the RED logs or the mutant log.

## 4. Weakened tests
None found. One loosened limit is not cleared: test_overlap13s2, about lines 898-925, the "eye" limit is `ASIDE_REACH*2*1.5` while the hall keeps `*1.5`. The old limit and its reason still need checking.

## 5. NOT CHECKED
- The six required files: test_overlap13s2, test_freight13, test_fullfloor13, test_portal_motion13, test_carrier_damage13, test_net_flow13. None was run by me.
- Hold / Stop / Cancel during kneel, load and unload (`test_rq41`, written, never run); cancelled departures (`test_rp2`, `test_pd41::test_pc`); Stop without Hold in the practice match (`test_pd41::test_pd`: 1 case finished, ended normally).
- Floor switched off during trips; save and replay in the middle of a wait.
- Slice 2 plan, item by item, and each button. Seen only by reading: `common_error` (network13.gd:247) refuses every non-Human-A side and captured bunkers; a grep for TODO/FIXME/stub/"not implemented" in the G13 files found no unfinished code. test_fct13s2 was not run.
- The final suite summary shows FAIL lines for time-budget tests (test_hd_build13, test_floor_entry13, test_floor_hd13); I read only its first lines and did not look into them.
