# S2 fix round 14: determinism and saves (d1bc8b4b0..b2c873a54, B-237)

Reviewer: revb11 (Opus 5.5). I wrote none of this code. Range = one commit, b2c873a54 (trips13.gd, test_carrier_route13.gd).
Clean copies: `git archive <commit> game | tar -x` of b2c873a54 and d1bc8b4b0 into my scratchpad (no spaces), with the repo's
`game/.godot/*.cfg` and `uid_cache.bin` copied in. `git diff --quiet d1bc8b4b0 b2c873a54 -- game/bin` -> BIN_UNCHANGED; rts_core.dll
byte-equal to the worktree's in both copies (`DLL_EQ`). One Godot at a time. APPDATA=RUN/tmp/revb11/appdata. Scratch copies deleted.
Probe: RUN/tmp/revb11/probe11.gd (setups from test_carrier_route13's B-237 fixtures `_held_in_lane`, `_move_blocker`, `_ride_with_still_rider`;
end-hash cases and flow A orders as RUN/tmp/chk3/probe_tick.gd).

## Verdict: ACCEPT (all five checks run and passed; no new bug)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 on clean b2c873a54 | `HASH5 PASS (5/5)` (seeds 1-5 MATCH) | RUN/evidence/s2/revb11-hash5.log |
| 2a. Hold atlas in the portal lane, carrier waits (named reason), saved t1500; both worlds move it away at +50 | `TARGET A s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; reason at save `Waiting: a parked MB-12 Atlas stands in the portal's lane.`; trip ended t1725, fuel 300 whole every tick, stock/count checks empty | RUN/evidence/s2/revb11-probe11-run.log |
| 2b. `_way_spoiled` re-plan mid-drive: the Hold atlas set down (injected, live world before the save) on the carrier's way home at t1609; saved t1610, the tick the carrier re-planned (path `[(7.5,0.5)..(12.5,2.6)]` -> `[(8.5,2.65),(12.5,2.6)]`) | `TARGET B ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; trip ended t1666, fuel whole | same |
| 2c. `_detour_nodes` long way: Hold atlas sent to bay 0 (across the door row); first detour way t1556 (turns (0.5,0.5), (0.5,5.5) are `_detour_nodes` turns), saved t1566 still on that path | `TARGET C ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; trip ended t1786, fuel whole | same |
| 2d. Carrier held in the cabin with `lift_block13` set (practice, Hold rider); saved t111, both worlds move the rider at +100 | `trip keys at save (loaded world): ["lift_block13=Dray Freight Carrier", "reason=Waiting: a parked Dray Freight Carrier covers the lift landing.", "stage=lift", ...]`; `TARGET D ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)` | same |
| 2. Overall | `PROBE PASS mode=run (4 targets, 0 fail)`, 0 SCRIPT ERROR | same |
| 3. 3000-tick end hashes d1bc8b4b0 vs b2c873a54 | g12 EQUAL (3cfce4d7...), net13 EQUAL (fc8e7e78...), practice13 EQUAL (c92e530d...), practice13_s2_noorder EQUAL (f743eceb...), practice13_s2_flowA EQUAL (260dfbaf..., same as chk3's f390fcd5f). flowA per-tick: `FLOWA_PER_TICK: IDENTICAL_3000` (no tick differs, no named wait seen) | RUN/evidence/s2/revb11-endhash.log |
| 4. Old saves made at d1bc8b4b0, loaded at b2c873a54, 1500 ticks | `PROBE PASS mode=old (4 targets, 0 fail)`, `script_errors_in_load_run=0`. old_lane (Hold atlas in lane, carrier on approach t5), old_bay (carrier driving home, to_bay), old_link (in_link, 250 fuel aboard), old_lift (cabin held, old text `Waiting: a parked vehicle covers the lift landing.`, no lift_block13): every trip ended, fuel 300/300/300/400 whole every tick, stock/count checks empty, no non-finite ufp, resave typed SAME. old_lift's reason was upgraded on the first transfer tick to the named form, then cleared. | RUN/evidence/s2/revb11-oldsaves.log |
| 5. Code read | See below. | |

Note on the evidence lines: the `trip0 phase=...` in the OLD lines and `end_trip` in the CHECKS lines are the trip at the end of the run
(the dict is read after the loop); the state at save is the `SAVED` line / the `trip keys at save` line.

## Code read (check 5)

- `_detour_nodes`: BFS over `Vector2i` cells, directions fixed `[(1,0),(-1,0),(0,1),(0,-1)]`, FIFO queue (`head` index), first visit wins,
  so ties go by that fixed order. Blocked cells come from `still` in floor `vehicles` array order (`_still`), cell scan y then x ascending.
  `prev` and `g2.blocked` are keyed by `Vector2i` (int); no float keys. `g` is copied (`g.duplicate()` + `blocked.duplicate()`), and
  `Floor11._grid` builds a fresh dict per call (no cache), so nothing outside the call is touched. Output: turn cells as Vector2 in path order.
- `_search`, `_way_spoiled`, `_blocker_name`, `_moving`, `_still`, `_traffic`, `_waits_route`, `_waits_lift`: pure, array-order loops;
  `_blocker_name` keeps the first vehicle on a tie (strict `<`). Float math only in `_hull_room`/`_box_gap`, as already reviewed (revb10).
- No `randi`/`randf`/`Time.`/`OS.` in trips13.gd; the only `static var` is the pre-existing test `job_event_spy`.
- New saved state: `trip.lift_block13` (a String, only under network13). It is saved (2d typed SAME) and also re-derived on every transfer
  tick with `ticks == 0` (`lift_spots` -> `_note_lift_block`) before `lift_wait` reads it. Re-plans store only order dicts of the existing
  shape (`path` Vector2s, `phase`, `target`) and `route_retry` (int). No new key outside sys_state/entities.
- G12: every changed line is in trips13.gd, reached only with `network13` on; HASH5 and g12 end hash equal.

## Findings

No new bug (BUGS.md last id B-237). One note, not a bug:
- N1. `Trips13.lift_spots` (and so `lift_held`, a name that reads like a query) now writes sim state: `_note_lift_block` sets or erases
  `trip.lift_block13`. The only sim caller is `Floor11._tick_transfer`, and presentation cannot call it (not in `PURE`), so play is
  deterministic. But a test or probe that calls `lift_held` on one world only (revb10's probe10 `_held()` in L:held does, on the live world
  each tick) now changes that world's state and can split live/loaded hashes. Future probes should compare with `lift_landing` instead,
  or the write could move to `_tick_transfer`.

## NOT VERIFIED

- That the carrier never overlaps the Hold atlas after the 2b re-plan (gap per tick was not measured by my probe; reva29's area).
- The B-237 tests themselves were not run by me; only the probe's own setups built from them.
- Liveness of repeated `_way_spoiled` re-plans (plan -> final -> spoiled loops) was not probed; determinism only.
Rerun: rebuild the two clean copies, copy RUN/tmp/revb11/probe11.gd into each `game/`, run `-s res://probe11.gd -- --mode=run` (new),
`--mode=hash` (both), `--mode=tk --case=practice13_s2_flowA` (both), `--mode=save --dir=<abs>` (old) then `--mode=old --file=<abs .sav list>` (new).
