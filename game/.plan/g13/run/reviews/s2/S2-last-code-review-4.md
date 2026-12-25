# S2 last code review, part 4 (reva44, commit c590396c7, changes since ce66df370)

**Verdict: REJECT, for one finding that this commit did not cause (section 1).** The four fixes (B-349 to B-352) hold; I found nothing blocking in them.
No fix below has been run.

Logs: `RUN/evidence/s2/reva44/`. Probes: `RUN/tmp/reva44/` (`zz44_*.gd`, run by absolute path; nothing was written into the game copy).

## 1. Blocking: three plain Moves stop a bunker's lift for ever
**Steps** (any bunker with G13 on; no Hold, no Send, no trip):
1. Send vehicle A from B1 to B2.
2. While A is in the lift, send vehicle C, which stands on B2, to B1. C drives to the lift landing and queues there.
3. Send A back to B1: while it still rides, or when its card already says "Waiting: a parked IFV covers the lift landing."

**Result:** A stays in the cabin and C at the landing. Neither had moved after 4000 ticks, when the probe stopped. The cabin is taken, so nobody else in that bunker can use the lift.

**Evidence (dead.log):** 12 of 12 tries stuck: small floor and full Workshop, three vehicle pairs, step 3 while riding or while held. Without step 3 all 6 tries ended, in 766 to 873 ticks. Met twice in random play too: 1 of 16 runs with a full Workshop (lift-9.log, case 16) and 1 of 25 traffic runs with the regression test itself, seed 212 (traffic-210.log: a Badger in the cabin at B1 with an order back to B2, a Striker on a trip queued at the landing, 1810 ticks).

**Cause:** `Jam13._need` (jam13.gd:295) returns "nothing holds it" for a rider whose order is for another floor than the one the cabin stopped at, and :301 does the same for one queued for the lift. So neither is ever served. Only vehicles for which `_lands_clear` is true ride on by themselves (`rides_on`, trips13.gd:1892).
**Not new:** ce66df370 has the same line (its jam13.gd:294), and on small floors this commit does not change the landing. I did not run ce66df370.

**What frees it (all 12 cases):** Stop or a Move to C, or sending A on to B2. Both cards name the vehicle in the way.

**Why I call it blocking:** it breaks s2.jam_rule with ordinary clicks, every time, as B-350 did; and the message in step 3 invites the click that causes it. Against that: one order frees it, and it was there before. If the orchestrator rules it rare, nothing else here stands against the merge.

**Smallest fix (not run):** in `_need`, leave out the test on `order.floor_id` for a rider, and give `goal` only when the order is for that floor. C would then step aside as it does without step 3. Test to add: the steps above, with both timings.

## 2. The four fixes
| Bug | Root cause or symptom | Result |
|---|---|---|
| B-349 | Root cause. `_eye_first` only lets a vehicle strictly nearer to the eye go first, so two cannot wait for each other through it. `_need` now also serves one on its last tiles. | dbg54's log: test_trips13 88 of 88. I did not rerun it. |
| B-350 | Root cause: the target is now where the floor's own way ends. | 32 new cases (seeds 1 to 32; B1, B2, full Workshop; portal columns 3 to 9), 23 of them held for more than 300 ticks: all ended, longest stand 716 ticks. |
| B-351 | (a) hopeless marks end after 300 ticks; (b) two abreast leave straight on or back. | 35 new pairs: all ended. 12 dense halls with the 16 moves set as used up: all ended. 8 dense halls untouched: all ended. |
| B-352 | Root cause: the wash bay is closed and the landing moved to the aisle. | 12 starts in the wash bay: all came out. 24 lift runs with full floors: 23 ended, the other one is section 1. |

By reading: no static query state (the closed cells are filled at load), nothing depends on the view, loops that decide are in sorted or saved order, and the new field in `jam13.c` is saved. An old mark without it only means one more look.

The comment at `_rolls` says "for the words only". That is not so: "first" or "drive" also decides who counts as waiting for whom (`_first_tid`). I found no harm in it.

## 3. Tests
No check is weaker.
- **Landing (test_floor_types13):** right. The old point stood in the wash bay wall and in the skip hopper. The new test also asks for open floor there.
- **Closed tiles (test_workshop13):** right. The old line demanded an open wash bay, which was the fault. The new one names every closed tile and still asks for each bay to be open to the aisle.
- **b331 (test_overlap13s2):** each look now runs the search to its end, with a limit of 200; the "not again" looks still require 0.

## 4. Follow-up list
1. **A hull can turn into a neighbour at a corner of its way** (dn9-used.log, tick 1559: one carrier 0.46 tiles, about 1.8 m, inside another). When less than 0.001 tiles of a step are left after a corner, `Floor11._walk` turns the vehicle, but `_hull_room` (trips13.gd:4557) ignores so short a leg and measures the old facing. Neither line is in this diff. Shown by the trace and by reading. Met once, in a run where I had set the 16 moves as used up; the same seed without that was clean. In that run a Delver also stood 990 ticks (limit 900).
2. **An Atlas 0.11 tiles inside another driving Atlas** for one tick, in a match loaded from a ce66df370 save (rdold.log, case 2, tick 876). Cause not looked for; perhaps the same. Also a Badger 0.06 tiles into a standing carrier (seed 214, tick 1269; the test's limit is 0.05).
3. Raiders on a full Workshop start inside the wash bay and move straight on (`RAID_ENTRY`, understrike_floor11.gd:703-706), so they walk through its wall. From reading. fx120 noted it too.
4. Still open from part 3: one asked to step aside twice loses its order (jam13.gd `_aside`). It happened 0 times in my 55 hall runs.

## 5. Saves
- Saved in the middle of a service: 6 saves; with a vehicle in or just leaving the wash bay: 12 saves. Each time the hash was the same at loading, for 300 ticks after it, and against the match that ran on.
- Nine saves made by ce66df370 load, and all orders in them end. Four had an Atlas crossing the wash bay, one a hopeless mark of the old shape. The four with a full Storage were quiet: no vehicle was under way there.

## 6. Runs
- **Random traffic, seeds 200 to 224** (test_random_orders, 5 runs of 5): 23 pass, 2 fail. Seed 212 is section 1, seed 214 is follow-up 2. The longest stand in the other 23 was 850 ticks.
- **G13 off:** hash5.sh 5 of 5 (hash5.log). **Practice hash:** 59c75b27, the same (practice.log).
- No script error and no memory failure in any log I count here.

## 7. NOT CHECKED
- The game in a window: pictures, words, HUD. B-353 is with fx121.
- test_trips13, test_jam13, test_workshop13 and the other suite files: I read dbg54's logs (all pass), I did not run them.
- Borers at work and vehicle loading during a jam. Raids on a full Workshop.
- ce66df370 was not run for section 1 or follow-up 1: its copy (`dbg54/old`) was gone by then, removed by somebody else.
- A save during a jam on a full floor, and an old save with a vehicle under way on a full Storage.
