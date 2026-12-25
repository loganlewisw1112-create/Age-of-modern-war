# S2 fix round 2, lane (b): determinism, saves, replays, speed

Reviewer: revb4 (Opus 5.5). I built none of slice 2. Commit under review: `git show 828118944` (sim: trips13.gd kneel/load at the portal,
understrike11.gd `_shut13`, practice13.gd raid arm/spawn, fullfloor13.gd alert event keys). Tree HEAD `828118944`
(`git rev-parse --short HEAD`). The uncommitted changes in the tree are RUN docs and tools/art only, not sim/.

## Verdict: ACCEPT

Nothing in the fix round breaks determinism, G13-off behaviour, saves or replays. The findings below are info or minor, and none needs a fix
before the merge.

## Checks run

| Check | Result line | Evidence |
|---|---|---|
| G13 off, five seeds vs G12 (`bash .plan/g13/run/tools/hash5.sh . <log>`) | `HASH5 PASS (5/5)`, each `MATCH` | RUN/evidence/s2/revb4-hash5.log |
| Saves, replays, portal load tests (`--only=test_save13s2,test_save13,test_save,test_portal_load13,test_replay13`, own APPDATA) | `RESULT pass=23 fail=0 files=5 time_ms=75777`, `TESTS OK` | RUN/evidence/s2/revb4-saves.log |
| G12 save loads | `PASS test_save13::test_a_g12_save_loads_and_runs_to_g12s_own_hashes` (fixture tests/fixtures/g12_save13.*) | same |
| Slice 1 save loads | `PASS test_save13s2::test_a6_a_slice_1_save_loads_and_plays_on` (fixture tests/fixtures/s1_save13.*) | same |
| Live world vs loaded world, new probe RUN/tmp/revb4/kneel_probe.gd: practice13_s2, keep 200 fuel, upgrade B1 floor 3, reopen the cut link, keep 100 ore. One fresh world per target. At the hit: save, load, typed compare of every `trip.kneel`, then step the LIVE and the loaded world 600 ticks with the same orders, comparing state_hash every tick | `TARGET load:kneel at=207 ... SAME 600 ticks`, `load:work at=221`, `load:rise at=381`, `unload:kneel at=1889`, `unload:work at=1903`, `unload:rise at=1983` (holds `kneel.order`), `fit at=801`, `raid:sent at=222`, `raid:leaving at=822`, all `kneel_fields=SAME -> SAME 600 ticks`; `PROBE PASS (12 targets, 0 fail)`, `EXIT=0` | RUN/evidence/s2/revb4-live-vs-load.log |
| Player move order to a kneeling carrier (work stage, load and unload), then 2500 ticks with Stock13.check and Network13.count_check every tick | `INTERRUPT load ... preview='' ... first_problem=[]`, `INTERRUPT unload ... preview='' ... first_problem=[]` | same |

How the kneel fields are saved: `trip.kneel` lives in `sys_state.network13.trips`, and the save body is `var_to_bytes(world.to_dict())`
(sim/save_system.gd:7, :49). Types survive, including the Vector2 in `kneel.order.target`. The probe's typed compare finds them equal after
the load, in all six stages.

## Code read (per-tick cost and order)

- trips13.gd `_tick_kneel` (~:2846-2890): O(1) per kneeling trip, plus `Floor11.find_unit` (understrike_floor11.gd:69-73), which scans only
  that bunker's units. It runs only for trips that hold `kneel`. Nothing in it grows with the number of bunkers or trips.
- trips13.gd `_goods_total` iterates `_sorted(goods)`. `portal_view` is integer math only (`* 1000 /`, `(shown * 6 + cap / 2) / cap`) and
  is listed in PURE, so it writes nothing. No floats in sim state, no wall clock, no random source.
- practice13.gd `_loaded_and_driving` (:193-196) is O(1). It is called inside the existing armed-state loop (`ids.sort()` at :257), which
  runs only while `s2.raid == "armed"`.
- understrike11.gd `_shut13` (:236-237) is O(1) and is used in `borer_workshop` (:293) and `_tick_operations` (:1199). With G13 off neither
  `off13` nor `up13` exists, so the result is false as before. HASH5 confirms it.
- fullfloor13.gd :309 and :378: only the event payload key changes (`type` -> `floor_type`). The events are G13-on only.

## Findings

1. **Info, no row.** trips13.gd: after an unload at the portal, `_tick_kneel` fires `_job_event(..., "unloaded")` when the rise ends.
   Then `_tick_stop` "arrive"/"dest" fires it a second time when `unloaded13` is set. Freight13.on_trip_event "unloaded" (freight13.gd:452-454)
   only sets `state = "returning"` and `reason = ""`, so the second call changes nothing. It is deterministic, and the books balance in the
   probe. It would matter only if someone later adds an emit to that branch.
2. **Info, no row (lane a).** practice13.gd:196: a carrier trip without `kneel` arms the raid when `load13` is false. A carrier that drives
   empty through a link to a source bunker that is not its home would arm the raid before any goods are aboard. In practice13_s2 the first
   trip loads at its home bunker (probe `raid:sent at=222`, during load:work), so the script works as A53 intends.
3. **Info, no row (lane a).** understrike_floor11.gd validate_command accepts a G12 move order for a carrier that is kneeling on a trip
   (probe `preview=''`). `_tick_kneel` then drops `kneel`, and the stock books and count-once checks stay clean for 2500 ticks
   (`first_problem=[]`). Whether the player should be able to give that order is an orders question for lane (a), not a determinism defect.
4. **Info, no row.** `_shut13` builds a `{}` default (`room.get("up13", {})`) for every floor on every tick, in the G12 path too. The cost
   is negligible, and the G13-off hash is unchanged.
5. **A53 note (lane a).** The contract says the phases run to_portal, at_portal, in_link. The code keeps `trip.phase` and adds `trip.kneel`.
   Saves cover it either way (probe above).

## NOT VERIFIED

- Speed: nothing was timed (ORCH runs the bench). The per-tick claims above come from reading the code.
- The probe's `raid:cut` hit landed on the same tick as `raid:sent` (222), because `link_raids` was not empty yet. A save taken exactly
  during the cut was not isolated. The 600-tick windows from tick 222 cover the cut and its hold, and they matched tick for tick.
- I did not play a replay recorded on this commit. test_replay13 and test_save13 replay tests pass.
