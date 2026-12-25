# S2 fix round 3, lane (b): determinism, saves, replays, speed

Reviewer: revb5 (Opus 5.5). I wrote none of this code. Commit under review: 84faacab5 (`git diff 828118944 84faacab5 -- sim tests`:
practice13.gd raid planner, trips13.gd turn-back unload kneel / `kneeling()` / `job_event_spy`, understrike_floor11.gd kneel refusal).
Tree HEAD 84faacab5; `git status --short -- sim tests` shows only ` M tests/test_floor_view13.gd` (s2-art6's file, not sim).

## Verdict: ACCEPT

G13 off is unchanged, live and loaded worlds match tick for tick at every new planner state and every turn-back kneel stage, the new s2
keys survive a save with their types, and the planner's new loops all use total orders. One minor finding (B-168): a save written by
828118944 while the scripted raid was `sent` (or `leaving`) does not play on in 84faacab5. 828118944 is an unmerged commit on g13-s2,
so this hits only in-branch dev saves. Slice 1 and G12 saves load and play on. It does not block the merge, but it should be fixed or
ruled out before slice 2 closes.

## Checks run

| Check | Result line | Evidence |
|---|---|---|
| G13 off, five seeds vs G12 (`bash RUN/tools/hash5.sh . RUN/evidence/s2/revb5-hash5.log`) | `HASH5 PASS (5/5)`, seeds 1-5 each `MATCH` | RUN/evidence/s2/revb5-hash5.log |
| Saves, replays, portal (`tests/run.sh --only=test_save13s2,test_save13,test_save,test_portal_load13,test_replay13`, APPDATA=RUN/tmp/revb5/appdata) | `RESULT pass=26 fail=0 files=5 time_ms=89208`, `TESTS OK`; includes `PASS test_save13s2::test_a6_a_slice_1_save_loads_and_plays_on`, `PASS test_save13::test_a_g12_save_loads_and_runs_to_g12s_own_hashes`, `PASS test_portal_load13::test_a_kneeling_carrier_refuses_a_move_order_until_it_has_risen`, `PASS test_portal_load13::test_the_unloaded_event_fires_once` | RUN/evidence/s2/revb5-saves.log |
| Live vs loaded, new probe RUN/tmp/revb5/raid_probe.gd. One fresh practice13_s2 world per target. At the hit: save, load, typed compare of `practice.s2` and of the whole `to_dict()`, then step the live and the loaded world 600 ticks with the same orders, comparing state_hash every tick | Scenario A (keep 200 fuel at B2 from B1): `A:waiting at=19`, `A:walk at=27`, `A:slots at=243`, `A:cut at=444`, `A:via at=842`, `A:ret:kneel at=708`, `A:ret:work at=722`, `A:ret:rise at=882`. Scenario B (keep 1 from B2, A55d let-through): `B:waiting at=543`, `B:skip at=547`. Every line `s2_typed=SAME whole_typed=SAME -> SAME 600 ticks` | RUN/evidence/s2/revb5-live-vs-load.log |
| Kneeling carrier refusing a move (turn-back unload, work stage): move, attack_move and hold sent to the live and the loaded world | each `live='This carrier is kneeling to load or unload at the portal: wait until it has risen.' loaded='...'` (same text), `-> SAME 600 ticks books=[]` | same |
| Old save from slice 1 | `PASS test_save13s2::test_a6_a_slice_1_save_loads_and_plays_on` | revb5-saves.log |
| Old save from 828118944: a real build of 828118944 (`git archive 828118944` into a scratch copy outside the repo) wrote saves; loaded in 84faacab5 and played 1500 ticks | `SAVED sent at=249 ... s2={"raid":"sent","ids":[88,89,90,91],"at":219,"home":[16,9],"cell":[14,9]}` -> `LOADED sent at=249 -> ran to 1749 raid=leaving party=4`, with `SCRIPT ERROR: Invalid access to property or key 'all'` x542 (practice13.gd:798), `'spot'` x929 (:828), `'trip'` x29 (:777). The `done` save (`LOADED leaving at=6000 -> raid=done`) plays on clean | RUN/evidence/s2/revb5-oldsave-timing.log |
| Same with s2 stripped to the 828118944 key set inside 84faacab5 (probe `--mode=old`) at walk, slots, via | same three errors; `raid=leaving party=4` after 1500 ticks in all three | revb5-live-vs-load.log |
| Timing (busy machine, not a gate): 2000 ticks of practice13_s2 flow A, each build in its own scratch copy, run twice | 828118944: `total_ms=4415`/`4230`, `per_tick_us=2207`/`2115`. 84faacab5: `total_ms=5205`/`4855`, `per_tick_us=2602`/`2427`, `worst_tick_us=35135`/`34133 at=19` (the plan tick). Each build gives the same end hash on both runs | revb5-oldsave-timing.log |

## Code read

**Iteration order (item 5).** Every new loop is over an integer range, a route array (index order), `s2.ids`/`s2.all` (spawn order),
sorted bunker ids (`_raid_marks`, `_clear_of_bunkers`), or a list that is sorted on a total key before use: `_slots` sorts
`[-round(m*20), near, j, i]` and `[near, j, i]`, `_places` and `_edges` sort `[len_sq, y, x]`, and `_bend` sorts `[round(len*100), y, x]`.
`_edges` builds a Vector2i set dictionary and then sorts its keys. Unsorted dictionary or index loops feed only order-free results:
`_raid_cell_now` iterates `R._candidates` (SimIndex order) and `per`, but only counts and takes a max, and the main cell comes from
`Raids13._main_cell`, which iterates `_sorted(per)` with ties going to the lower index. `_clearance` takes a min and `_off_base` an any.
`Network13.trip_of` (used by `kneeling`) iterates `_sorted(trips)`.

**Floats, clock, random.** Float math is used for geometry only. Sort keys are rounded to ints. s2 holds only ints and int arrays
(`slots` are integer `[i, j]` steps, `lead`/`late` are ints). The only float write is `unit.pos = at` (a slot point), and unit positions
are already Vector2 in G12. A grep of practice13.gd for `randi|randf|rng|Time.|OS.get|ticks_msec|unix` finds nothing.

**A\*.** `_walk_points` calls `Movement._line_clear` and `Movement._compute` (native `find_path` or AStarGrid2D `get_id_path` on the nav
grid). Both are pure in the nav grid, which is rebuilt on load, and they write nothing to the sim. Tie-breaks belong to the engine's A*,
which is deterministic for one build. The live-vs-load windows that cover the plan (A:waiting, B:waiting) and the re-checks after load
match. Fog, which `is_visible` reads, is a saved key (save_system.gd:25).

**job_event_spy (item 6).** It is written only in trips13.gd:2433-2434 (`if job_event_spy is Array: append`) and is never read in sim/.
`grep -rn job_event_spy` finds only trips13.gd and tests/test_portal_load13.gd:212-229. It is a script static, outside `to_dict`, so it
is not saved or hashed. Each test sets it to `[]` and puts it back to `null` inline (see finding 3).

**Per-tick cost (item 7).**
- `armed`: O(trips) with an O(1) `_carries_goods` each. `_plan` (the cut-cell search, `_places`, `_slots`, `_slots_clear`, and A* walks
  per candidate) runs once per trip picked, then the state moves on to `waiting` or `done`. That plan tick is the 34-35 ms worst tick at
  tick 19.
- `waiting`: `_enter_in` (Floor11.find_unit, O(units in that bunker)) and four `is_visible` per tick. See finding 2 for the re-plan branch.
- `sent`: O(party) per tick, plus `_raid_cell_now` (O(Machine units x route)) only on the link's scan tick. `leaving`: O(party).
- None of the per-tick work grows with the number of bunkers or trips beyond the existing trips loop. `_raid_marks` (O(bunkers x floors))
  runs only inside plan-time checks.
- trips13 `_tick_kneel` adds an O(1) turn-back branch. `kneeling()` is O(trips) and runs only in `validate_command`.

## Findings

1. **Minor, B-168.** A save taken in 828118944 with `s2.raid == "sent"` or `"leaving"` does not play on in 84faacab5. `_raid_step` reads
   `s2.trip` (:777, scan ticks) and `s2.all` (:798), and `_leave_step` reads `s2.spot` (:828) without a default, so every tick throws a
   script error. The party of 4 is never removed, because the RAID_HOME_LIMIT removal sits after the failing line, and raid stays `leaving`.
   The code means to read old saves: `_bend_of` says "saves from before A55e have none" and defaults `bend`. Shown with a real 828118944
   build. 828118944 is unmerged in-branch work, so only dev saves are affected. Armed, done, slice 1 and G12 saves are fine.
2. **Info, no row.** `_wait_step`: when the chosen edge cell has come into the player's sight, it calls `_places` + `_slots` +
   `_slots_clear` again (every map-edge cell with four `is_visible` each, plus A* walks). When that finds nothing it returns, and it runs
   again the next tick, for as long as the trip waits. The cost is bounded by the trip (it ends, or the state moves to `armed`), and it is
   deterministic. It is a per-tick plan cost only in that corner, and this probe never hit it.
3. **Info, no row.** test_portal_load13.gd:212-229 resets `job_event_spy` inline and not in a teardown. A script error inside `_run`
   would leave it an Array for the rest of that file's tests. It is harmless to the sim (never read, never hashed); at worst it uses memory.
4. **Info, no row.** The new s2 keys set by attribute (`s2.bend = ...`, `s2.index`, `s2.slots`, `s2.late`, `s2.all`, `s2.bent`, `s2.seen`,
   `s2.cut`, `s2.left`, `s2.via`, `s2.out`, `s2.skip`) are StringName keys, while the keys in the literal are String (the probe prints
   `"spot"` next to `&"bend"`). var_to_bytes keeps the type, and the typed compare after load is SAME. This follows the existing pattern
   (`s2.cut`, `s2.left` in 828118944 also print as `&"cut"`).
5. **Info.** Wall time is up about 15% on this scenario (busy machine). Most of it is outside the single 35 ms plan tick. Not a gate, and
   not attributed further.

## NOT VERIFIED

- A 828118944 save taken in `leaving`: my old-build save loop missed that window (the leaving state ended within 30 ticks) and wrote a
  `done` save. The leaving path is shown only by the stripped-key probe (`OLD A:via`).
- The finding 2 re-plan branch (edge seen while waiting) was read in code only, never reached.
- A move refusal during a load kneel was not run in my probe. It is covered by `PASS test_portal_load13::test_a_kneeling_carrier_refuses_a_move_order_until_it_has_risen`.
  My probe's second refuse target (`A:waiting`) was a probe fault (no kneeling trip at that state) and is not a sim result.
- I did not play a replay recorded on 84faacab5 beyond test_replay13 / test_save13 (pass).
- Timing is busy-machine wall time from one scenario, run twice.
