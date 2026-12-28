# S2 fix round 18: determinism and saves (619fa9497..d41b9496f, B-250..B-267)

Reviewer: revb15 (Opus 5.5). I wrote none of this code. This finishes revb14's PARTIAL review (its checks 3 and 4) on the current commit.
Clean copies: `git archive d41b9496f game | tar -x` (new) and `git archive 9c3ebf765 game | tar -x` (old, before B-249: a Leviathan parks at
BAYS[0]) into scratchpad/b15/{new,old}, with the worktree's `.godot/*.cfg`, `uid_cache.bin` and `.godot/imported` copied in.
`git diff --quiet 9c3ebf765 d41b9496f -- bin` -> BIN_UNCHANGED; `cmp` of both copies' bin/rts_core.dll with the worktree's -> DLL_EQ_new, DLL_EQ_old.
All runs one at a time through RUN/tmp/revb15/runall15.sh (APPDATA=RUN/tmp/revb15/appdata). Probe: RUN/tmp/revb15/probe15.gd = revb14's
probe14 plus targets P, Q, R, S (below), wait13/replan13 in the NEWKEY and RUN14 lines, and a LEV line in old mode. Speed: NOT MEASURED
(other Godots were running).

## Verdict: ACCEPT

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. hash5, G13 off, vs G12 | PASS: `HASH5 PASS (5/5)`, seeds 1-5 each MATCH | RUN/evidence/s2/revb15-hash5.log |
| 2. Same-seed double run (3000 ticks): g12, net13, practice13, practice13_s2_noorder, practice13_s2_flowA | PASS: run 1 = run 2 for all five. Values: g12 `3cfce4d7...`, net13 `fc8e7e78...`, practice13 `c92e530d...`, s2_noorder `f743eceb...`, s2_flowA `260dfbaf...` (flowA `raid=done`, order id 82 fuel 200). All five equal the values recorded at the earlier commit: no fix in 619fa9497..d41b9496f moved them (B-255/B-258/B-262/B-263 paths do not fire in these scenarios). | RUN/evidence/s2/revb15-endhash.log |
| 3. Save mid-state, load, run on, compare to unsaved run (19 targets) | PASS: `PROBE PASS mode=run (19 targets, 0 fail)`, each `s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME ... (end_typed=SAME)`, every CHECKS stock/count/fuel `[]`, 0 SCRIPT ERROR. States: D carrier held in the lift cabin (`lift_block13`, "covers the lift landing"); E held trip with `block_sig` (`sig_size=13`); L mid-escape (`escape13 live=true/bool loaded=true/bool`); M trip carrier with `stood13` (injected; `stood13 live=true/bool loaded=true/bool`); N lift-drive re-plan (`replan_at=13`); O Leviathan parked centred (10.5,2.6), flow A 1500 ticks; H/I/K stand on the lift drive (stand check as revb14 adapted it: `STAND ... same=true`); **new** P plain (no-trip) carrier standing under a player order, saved with `replan13 live=25/int loaded=25/int`, `stood13 true/bool`, `wait13 'Waiting: a parked IFV blocks its way.'/String` both sides, IFV moved at +30 (`wait13` 32 ticks, `replan13` 58 ticks after the save); Q plain way-round (`replan13` live 74 ticks after save); R carrier waiting in the lift cabin after a B-262 move-off (`words='Waiting: the Dray Freight Carrier waits in the lift: a parked IFV covers B2's lift landing.'`), 1500 ticks; S floor move-off +20 ticks (carrier and IFV on plain lift orders), 1500 ticks. Every new field (replan_at, replan13, wait13, step_block13, block_sig, stood13, escape13, lift13) is a plain Variant in a saved dict and round-trips typed. | RUN/evidence/s2/revb15-probe15-run.log |
| 4. Old saves (made at 9c3ebf765, loaded at d41b9496f, 1500 ticks) | PASS: `PROBE PASS mode=old (7 targets, 0 fail)`, 0 SCRIPT ERROR at load; old_lane, old_bay, old_link (250 fuel aboard), old_lift, old_sig, old_liftdrive, old_lev each `trip_ended_at` 1183/1150/1183/1374/1364/1274/1177, `resave_typed=SAME`, OLDCHK all `[]`. G12 saves: `test_save13::test_a_g12_save_loads_and_runs_to_g12s_own_hashes` in the test run (row 5). | RUN/evidence/s2/revb15-oldsaves-save.log, revb15-oldsaves.log |
| 4L. Leviathan saved at old BAYS[0] stays legal | PASS (behaviour): `LEV old build parked at t115 ufp=(8.5, 2.6) ... at_BAYS0=true`; after load it stays there (`LEV old_lev.sav [... ufp=(8.5, 2.6) ... order={  } ...]`, never moved by the new code) and flow A still runs: `FLOW old_lev.sav ... trip_ended_at=1177 lift_wait_ticks=0 carrier_floors=["42", "44", "link"]`. See finding 2 for `on_landing=true`. | RUN/evidence/s2/revb15-oldsaves.log |
| 5. Replays + save tests | PASS: `bash tests/run.sh --only=test_save,test_save13,test_save13s2,test_replay12,test_replay13,test_portal_load13` on the clean copy -> `RESULT pass=38 fail=0 files=6 time_ms=133506`, `TESTS OK` (test_replay13 replays a recorded G13 match to its hash). | RUN/evidence/s2/revb15-saves-tests.log |
| 6. Code read of `git diff 619fa9497..d41b9496f -- sim` | No hazard found (below). | this file |
| Speed | NOT MEASURED (machine busy; to be benched idle). | - |

## Code read (sim diff)

- G13 off: `_walk_clear` gates on `w.sys_state.has("network13")`; `_home`/`_ensure_positions` take `net13 := false` and only `apply_command`/`tick`
  pass `w.sys_state.has("network13")`; `lift_spots` is only called under `net13` (understrike_floor11.gd:993). Links exist only with network13.
  Consistent with check 1.
- Iteration: `_step_blocker` loops `_hulls` (floor.vehicles array order) with strict `<`, so ties keep the first; `_move_spot` loops bay index
  ascending; `_move_off` sorts by id; `_lev`/`_hull_nodes` loop arrays. No Dictionary-key iteration feeding sim state, no random, `Time.` or `OS.`.
- Caches: `legs := {}` in `_replan_plain` is local per call; no static or per-call memo that outlives a tick other than order/trip keys, which
  are saved (check 3).
- Floats: `ESCAPE_EPS = 0.0001` (B-261) is a fixed tolerance on the same float math every run; `float(found.best) < start` as the existing trip
  search. `on_landing` uses `distance_to <= reach` (pure function of saved state).
- Order dependence: `stood13` (and now `wait13`, `replan13`) of a plain carrier stay set at the end of a tick (P shows them live at save), and
  `_moving` reads another vehicle's `stood13` from the previous tick within the movement pass. They are saved in `uorder`, so a resume is exact
  (P: SAME 600 ticks).

## Findings

1. Harness fault (not a game bug): revb14's probe14.gd does not parse at 9c3ebf765 (`Static function "_escape()" not found`, line 441, a
   compile-time call to a function added later), so revb14's `runall.sh old` could never have run. Patched in RUN/tmp/revb15/probe14old.gd
   (dynamic `_ts().call("_escape", ...)`, unused in save mode).
2. Note, no bug: an old save's Leviathan at BAYS[0] (8.5, 2.6) reads `Trips13.on_landing(...) = true` (its hull at some heading could reach a
   lift-landing spot), the pose B-262 says no G13 relocation leaves a vehicle in. Nothing moves it after load, and in old_lev the carrier still
   landed (`lift_wait_ticks=0`) and the trip ended. Whether every carrier/heading combination can land beside it was not tested beyond flow A.
3. Note: the old_sig save made at 9c3ebf765 already holds the new 13-item `block_sig` (`form=new(cells)`, every retry a memo hit); the old
   12-item form path is covered only by revb13's run (9ad8be10d saves).
4. Note: the worktree shows untracked `sim/ai/*.gd.uid` files (git status); not from this review, not in the clean copies.

No new bug (BUGS.md last id B-272, checked before writing).

## NOT VERIFIED

- Speed (not measured by instruction).
- Old 12-item `block_sig` saves at this commit (finding 3); command: build a 9ad8be10d copy and run revb13's `runall.sh old` against d41b9496f.
- Landing beside an old BAYS[0] Leviathan for headings/carriers other than flow A (finding 2).
