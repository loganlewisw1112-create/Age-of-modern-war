# S2 fix round 15: determinism and saves (b2c873a54..9ad8be10d, B-238)

Reviewer: revb12 (Opus 5.5). I wrote none of this code. Range = one commit, 9ad8be10d (trips13.gd, test_carrier_route13.gd): a leg cache keyed
by point pair, a blocked-answer memo `trip.block_sig` (Array), `trip.replan_at` and `_spoil_step`/`_way_imminent`.
Clean copies: `git archive <commit> game | tar -x` of 9ad8be10d and b2c873a54 into my scratchpad (no spaces), repo `game/.godot/*.cfg` and
`uid_cache.bin` copied in. `git diff --quiet b2c873a54 9ad8be10d -- game/bin` -> BIN_UNCHANGED; rts_core.dll `cmp`-equal to the worktree's in
both copies (DLL_EQ). One Godot at a time. APPDATA=RUN/tmp/revb12/appdata (saves/ never appeared there; probe saves are removed after load).
Probe: RUN/tmp/revb12/probe12.gd = revb11's probe11 plus targets E, F, G, SIG and MEMO lines, an `old_held` save and `--mode=trace`.
Scratch copies deleted at the end.

## Verdict: ACCEPT (checks 1-3 pass; check 4 passes for the 3 old saves reached; no new bug)

## Checks

| Check | Result line | Evidence |
|---|---|---|
| 1. hash5 on clean 9ad8be10d | `HASH5 PASS (5/5)` (seeds 1-5 MATCH) | RUN/evidence/s2/revb12-hash5.log |
| 2a-2d. revb11's targets at 9ad8be10d | A (Hold atlas in lane, saved t1500), B (spoiled re-plan, saved t1610, `replan_at=1620` in the save), C (detour way, saved t1566), D (cabin, `lift_block13`): each `... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; fuel/stock/count clean; A, B, C trips ended (t1725, t1666, t1786) | RUN/evidence/s2/revb12-probe12-run.log (its E and F lines are superseded, see below) |
| 2e. Save while held with `block_sig` set | Hold atlas left on the approach; after 3 retries, saved t36 mid window (`route_retry=41`). `TARGET E s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; `MEMO E ... live={ "hit": 5, "miss": 1, "first_miss": 90 } loaded={ "hit": 5, "miss": 1, "first_miss": 90 } same=true` (the miss is the atlas moved away by the +50 command) | RUN/evidence/s2/revb12-probe12-efg.log |
| 2e. block_sig types and round trips | `SIG types live/loaded/fresh =[int,String,float,Vector2,Vector2,int,bool,int,int,int,int,[int,String,Vector2,float]]` (all three identical). Floats: the two `ufacing` (64-bit, `0.0`, `1.5707963267949`) plus Vector2 parts. `SIG eq: live==loaded true live==fresh_live true loaded==fresh_loaded true`. `SIG round trips == live: var_to_bytes true var_to_str true JSON.stringify false JSON.from_native false`. `SIG Array == semantics: [1]==[1.0] false`. Memo hit on a third loaded world: `hit_path={ "path": [], "blocked": true } (560 us) full_search={ "path": [], "blocked": true } (42866 us) same_answer=true full_search_sig==saved true; hashes unchanged` -> `SIG OK` | same |
| 2f. Save in a re-plan window, carrier stopped before a touch | `stopped by _spoil_step at t14: replan_at=22 route_retry=22 reason=Waiting: a parked MB-12 Atlas blocks the way to the portal. (it drove the tick before; replan_at unchanged this tick)`, atlas injected right ahead at t13 (test b238 #1's pose search, live world before the save). `TARGET F ... whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`; `PROBE PASS mode=run (1 targets, 0 fail)` | RUN/evidence/s2/revb12-probe12-f.log |
| 2g. (extra) Save in a re-plan window while still driving a spoiled way ("keep") | `keep window at t14: replan_at=22 phase=final`; `TARGET G ... -> SAME 600 ticks (end_typed=SAME)`, MEMO same=true | RUN/evidence/s2/revb12-probe12-efg.log |
| 2. Overall | All 7 targets SAME 600 ticks, typed SAME at save and end; 0 SCRIPT ERROR in the three run logs. F, G and E trips had not ended at +600 because they were saved at t14-36 (a whole trip takes ~1700 ticks); `--mode=trace` showed F reach `in_link` at t324 and G `to_bay` by t595 (RUN/tmp/revb12/trace_F.log, trace_G.log). | |
| 3. 3000-tick end hashes b2c873a54 vs 9ad8be10d (RUN/tmp/chk3/probe_tick.gd `--mode=hash`) | g12 EQUAL (3cfce4d7...), net13 EQUAL (fc8e7e78...), practice13 EQUAL (c92e530d...), practice13_s2_noorder EQUAL (f743eceb...), practice13_s2_flowA EQUAL (260dfbaf..., as fx89 and revb11). No change to explain. | RUN/evidence/s2/revb12-endhash.log |
| 4. Old saves made at b2c873a54, loaded at 9ad8be10d, 1500 ticks | old_lane (t5, approach), old_bay (t1075, to_bay driving), old_link (t337, in_link, 250 fuel aboard): every trip ended (t1183, t1150, t1183), `fuel0=300 fuel_end=300 stock_check=[] count_check=[] fuel_bad=[] inf=[]`, `resave_typed=SAME`; `PROBE PASS mode=old (3 targets, 0 fail)`, 0 SCRIPT ERROR in the load run. old_lift and old_held were NOT REACHED (see NOT VERIFIED). | RUN/evidence/s2/revb12-oldsaves.log |

The first `--mode=save` attempt failed to parse at b2c873a54 (probe referenced `Trips13._way_imminent` statically); fixed to `_ts().call`, rerun
(the log holds the rerun; the parse error line is gone).

## Code read

- Memo exactness: `_clear_way` erases `block_sig` on every call and sets it only on a blocked answer, so the key always matches the last search.
  It lives in the trip (saved state) and var_to_bytes keeps every element's type and value (2e). Godot 4.7's `Array ==` is type-strict
  (`[1]==[1.0] false`), so a changed type could only miss (a full search, same answer), never hit wrongly. JSON would change ints to floats and
  Vector2 to String (shown), so a JSON path would always miss; saves do not use JSON (save_system.gd: var_to_bytes body; replays store commands).
- A memo hit and a miss leave the same state (blocked, same `block_sig`), so a hash cannot tell them apart; the MEMO lines check the hit
  condition itself on both worlds every retry tick.
- `_block_sig` records the grid only by the sizes of `blocked/open/doors/foot` (plus lock, ids, defs, poses). A cell change that keeps all four
  counts would hit a stale "blocked". Deterministic either way (the memo is saved), so not a determinism finding; flagged for the code reviewer.
- Leg cache key `Vector4` of the ordered point pair: local to one `_clear_way_run`, filled in call order, so live and loaded fill it alike.
- `replan_at` is an int (`w.tick + ROUTE_RETRY`), read with `int()`; it is never erased, so it stays in the trip (saved; typed SAME in B, F, G).
- No `randi`/`randf`/`Time.`/`OS.` added; G12 untouched (hash5 and g12 end hash equal).

## Findings

No new bug (BUGS.md last id B-238). Note, not a bug:
- N1. In F the carrier's pose at the stop tick touches the injected atlas (`pose_gap_ok=false` at t14). world.gd runs `UnderstrikeFloor11.tick`
  (movement, line 698) before `Network13.tick` (trips, line 700), so a hull teleported within one step of the carrier between ticks is driven into
  before `_spoil_step` sees it. The atlas was placed by the probe, not by play; whether a real play path can bring a still hull that close is
  A58 (reva30's area). Determinism held.

## NOT VERIFIED

- old_lift: not reached at b2c873a54 (`SAVED old_lift ... NOT REACHED`); the probe's condition compares the reason to `Trips13.WAIT_LIFT`, but the
  old build already gives the named text (`Waiting: a parked Dray Freight Carrier covers the lift landing.`). Harness fault. revb11's D-like case
  at the new build passes (2d).
- old_held (an old save of a carrier held by `_drive_to` with `route_retry` and no `block_sig`): not reached; the Hold-atlas fixture at
  b2c873a54 waits at_portal by the lane rule instead. Rerun: build it like target E (atlas at `onway`) in `_save`, then
  `-s res://probe12.gd -- --mode=save --dir=<abs>` (b2c873a54) and `--mode=old --file=<abs>/old_held.sav` (9ad8be10d).
- N1 on a real play path; liveness of repeated stop/replan cycles beyond 600 ticks.
- The B-238 tests themselves were not run by me.
