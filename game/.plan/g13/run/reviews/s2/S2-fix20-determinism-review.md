# S2 fix round 20: determinism and saves (789471bdb..85ee7c6af, B-278..B-283, escape.creep)

Reviewer: revb17 (Opus 5.5). I wrote none of this code.
Clean copies (light, no `.godot/imported`; the worktree's `.godot/*.cfg` and `uid_cache.bin` copied in), made with `git archive <c> | tar -x` from
`game/`: scratchpad/b17/game = 85ee7c6af, and b17/o9c = 9c3ebf765 and b17/o789 = 789471bdb for the old saves. The prepared b17 copy in the brief did not
exist, so b17/game was made this way and is kept. o9c and o789 were deleted after a reparse-point check (both plain directories). `cmp` of each
copy's bin/rts_core.dll with the worktree's gave DLL_EQ for all three. `git diff --quiet 85ee7c6af -- sim` in the worktree gave WT_SIM_EQ_85ee.
Nothing ran in the shared worktree. Scripts are in RUN/tmp/revb17: runall17.sh (steps setup|parse|hash5|hash|run|old|tests), build17.sh,
add17.gd, and probe17.gd (= revb16's probe16 + add17).

## Verdict: ACCEPT

Every check ran and passed. No determinism, save or replay bug was found.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. hash5, G13 off | PASS: `HASH5 PASS (5/5)`, every seed MATCH | RUN/evidence/s2/revb17-hash5.log |
| 2. Same-seed double run end hashes | PASS: run 1 = run 2 for all five. g12 3cfce4d7 (as required), net13 fc8e7e78, practice13 c92e530d, s2_noorder f743eceb, s2_flowA 260dfbaf. All five also equal the values revb16 recorded (these flows never reach the new states) | RUN/evidence/s2/revb17-endhash.log |
| 3. Save, load, run on | PASS: 27 targets reached and all gave `s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`: A to V, Y and the new Z1 to Z4. W and X are NOT REACHED **by design**. Their fixture expects the re-ordered carrier to leave the cabin, which B-278 removed, and Z1 and Z2 replace them. `PROBE FAIL (29 targets, 2 fail)` counts only W and X | RUN/evidence/s2/revb17-saveload.log |
| 3a. Z1 rides_on | SAME. Carrier held in the cabin, re-ordered to floor 71: phase `lift`, cabin re-sent `from 42 to 71 ticks 120`, saved the tick after | same log, `TARGET Z1`, `Z17 Z1` |
| 3b. Z2 re-sent mid-ride | SAME. Saved at cabin ticks 60/120, with a command at +2 sending the carrier back to its source floor | `TARGET Z2` |
| 3c. Z3 overlap13 | SAME. `overlap13={48: -0.0100002}`, live and loaded both `[int:48=float]` (int key and float value kept through var_to_bytes) | `TARGET Z3`, `Z17 Z3` |
| 3d. Z4 floor being cleared | SAME. Saved on the move-off tick, both vehicles ordered to floor 42 bays (12.5,2.6) / (8.5,2.6). `FullFloor13.claims()` of every floor was equal live and loaded on all 27 targets (0 `LOADED` mismatch lines) | `TARGET Z4`, `Z17` lines |
| 4. Old saves | PASS: 7 saves made at 9c3ebf765 and 3 made at 789471bdb (`--mode=save16`, kept their d41_* names) all loaded on 85ee7c6af, ran 1500 ticks with no error, and gave `resave_typed=SAME`. `PROBE PASS mode=old (10 targets, 0 fail)`. Stock, count and fuel checks were empty | RUN/evidence/s2/revb17-oldsaves.log, -oldsaves-save9c.log, -oldsaves-save789.log |
| 5. Save and replay tests (test_save, test_save13, test_save13s2, test_replay12, test_replay13, test_portal_load13) | PASS: `RESULT pass=38 fail=0 files=6`, `TESTS OK` | RUN/evidence/s2/revb17-saves-tests.log |
| 6. Code read | Done: no hazard found (below) | this file |

## Code read (`git diff 789471bdb 85ee7c6af -- game/sim`)

- **G13 off.** `aboard` in apply_command, the `in_cabin` early return in `_tick_unit`, and `onward`/`rides_on` in `_tick_transfer` are each gated
  on `sys_state.has("network13")`. `claim_spot` is reached only from trips13 `_park_spot`/`_bay_target` and from FullFloor13 `_move_spot`, all G13
  paths. With G13 off, `count` = size - held (the removed `back` was always 0 off), and `landed` = `t.to` read before any change. Checks 1 and 2
  confirm the G12 path did not move.
- **Iteration.** `claims()` walks arrays (`vehicles`, `understrike_floors`, `promised`, `later`). The `net13_reserved` keys are sorted before use,
  and `kept` (from `_assign`) is only looked up by key. `cabin_wait` walks `aboard` and then the queue, both arrays. `onward.min()` picks the next
  floor. No Dictionary key order reaches sim state, and nothing uses random, `Time.` or `OS.`.
- **Identity.** `claims` uses `is_same(u, except)`. A trip's unit is either in a floor's `vehicles` or in `trip.unit` (moved at trips13:2012),
  never both, so identity is the same live and after a load.
- **New saved state.** `overlap13` (unit key: {int hull id: float depth}) is on the unit dict. Saves use `var_to_bytes` (save_system.gd:7). Z3
  shows the key and value types survive. The cabin re-send writes `from/to/ticks/total` into `understrike_transfer`, which is already saved
  (Z1, Z2). `claims()` is a pure function of saved state with no cache (equal on every target).
- **Mutation inside a check.** `_deep_floor` writes `overlap13` from inside `_step_blocker`, which `step_blocked` and `_touches_ahead` call, up to
  3 times a step. Every caller is in sim/systems/trips13.gd. A grep of sim, presentation and tools found no other caller, so it runs the same way
  live and after a load.
- **Floats.** `is_equal_approx` against the service spot and `_run_spot`, the `AT_SPOT` (0.75) distance tests, and OVERLAP_EPS are fixed
  constants applied to saved floats, so they are deterministic.

## Findings

1. **No new bug.** BUGS.md last id is B-283 (checked). Nothing new is logged.
2. **Note, behaviour (not determinism, not tested).** `overlap13` entries are erased only when `_deep_floor` sees that hull clear again. If the hull
   leaves the floor (or the carrier changes floor) while overlapped, its entry stays on the unit and is saved. If the carrier later overlaps the same
   hull id at a shallower depth, the floor used is the old, deeper start. That lets it go up to the old depth into the hull. It is deterministic,
   because the state is saved and Z3 round-trips it.
3. **Harness, mine/inherited (not a game bug).** revb16's `_newkey16` raises 2 SCRIPT ERRORs on target A (`_cabin16` on an empty unit dict,
   probe17.gd:1386). A's verdict lines still print SAME. Targets W and X in add16.gd assume the pre-B-278 leave-the-cabin behaviour and can no
   longer be reached. Z1 and Z2 replace them.
4. **Process.** The status with calls_used 6 that the guard flagged was the first setup Bash call posting at its end, after it had run in the
   background for about 15 minutes (three `git archive` copies). It was not a heartbeat.

## NOT VERIFIED

Nothing in checks 1 to 6. To re-run on the next commit (B-284 to B-286), change `85ee7c6af` in the `mk game` line of runall17.sh (and delete
scratchpad/b17/game first, or `mk` keeps the old copy). The old-save copies (o9c, o789) are rebuilt by `setup`:
- `bash RUN/tmp/revb17/runall17.sh setup`, then `parse` (expects `PROBE PASS mode=run (0 targets`)
- Check 1: `bash RUN/tmp/revb17/runall17.sh hash5`
- Check 2: `bash RUN/tmp/revb17/runall17.sh hash`
- Check 3: `bash RUN/tmp/revb17/runall17.sh run` (Z17 lines: overlap13 types, cabin, claims)
- Check 4: `bash RUN/tmp/revb17/runall17.sh old`
- Check 5: `bash RUN/tmp/revb17/runall17.sh tests`
- `build17.sh` rebuilds probe17.gd from probe16.gd + add17.gd.
