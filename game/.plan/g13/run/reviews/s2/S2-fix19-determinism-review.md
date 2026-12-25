# S2 fix round 19: determinism and saves (d41b9496f..789471bdb, B-269..B-277)

Reviewer: revb16 (Opus 5.5). I wrote none of this code. Stopped early by a guard NUDGE (orch, 70%), so most checks were not run.
Clean copy: `git archive 789471bdb game | tar -x` into scratchpad/b16/new, with the worktree's `.godot/*.cfg`, `uid_cache.bin` and
`.godot/imported` copied in. `cmp` of its bin/rts_core.dll with the worktree's gave `DLL_EQ_new`. `git diff --quiet 9c3ebf765 789471bdb -- game/bin`
gave `BIN_UNCHANGED`. `git diff --quiet 789471bdb -- game/sim` gave `WT_SIM_EQ_789`. Nothing ran in the shared worktree.

## Verdict: NOT VERIFIED (no ACCEPT, no REJECT)

The run stopped partway, so there is no verdict. Nothing I ran failed. The code read found no determinism hazard (see the code read below).
Checks 1, 2, 4 and 5 were not run, and check 3 is partial.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. hash5, G13 off, vs G12 | NOT VERIFIED (not run) | - |
| 2. Same-seed double run end hashes (g12, net13, practice13, s2_noorder, s2_flowA) | NOT VERIFIED (not run) | - |
| 3. Save, load, run on vs the unsaved run | PARTIAL. The first 11 of revb15's targets (A to K) each gave `s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)` at 789471bdb. The NEWKEY16 lines for K and L show `unit_typed=SAME`, with `target` a Vector2 both live and loaded. The run was stopped during target L because of the nudge. NOT VERIFIED: L to S and the new targets T to Y. | RUN/evidence/s2/revb16-probe16-run.log (cut off partway) |
| 4. Old saves (7 made at 9c3ebf765, plus d41b9496f saves before `cabin_why13`) | NOT VERIFIED (not run) | - |
| 5. Save and replay tests (6 files) | NOT VERIFIED (not run) | - |
| 6. Code read of `git diff d41b9496f..789471bdb -- sim` | Done: no determinism hazard found (below). One behaviour note (finding 2). | this file |

## Code read (sim diff)

- **G13 off.** `leaves_cabin` is reached only through `spots.has(id)`, and `spots` is filled only under net13. `cabin_wait` is gated
  `if net13`. `back` stays 0 when G13 is off, so `count` is unchanged. `_ensure_positions(entrance, true)` is called only from trips13, and
  trips exist only with network13. `_sent_to` and `_given_run` are G13 full-floor paths. Nothing in the G13-off path changed.
- **Iteration.** `_sent_to` loops `entrance.understrike_floors` and `other.vehicles` (arrays). `_given_run` loops bays in ascending order.
  `cabin_wait` loops `understrike_transfer_queue` (an array) and takes `held[0]`. Nothing iterates Dictionary keys into sim state, and nothing
  uses random, `Time.` or `OS.`.
- **Caches.** None are new. `bay_points(floor)` is computed per call, and the `words` and `points` values are local.
- **Floats.** `is_equal_approx` compares a saved `uorder.target` Vector2 with `_run_spot` (a mean of bay points). That is a pure function of
  saved state with a built-in tolerance. The K and L lines show the target round-trips as the same Vector2. `OVERLAP_EPS` (1e-4) and
  `ESCAPE_EPS` (= OVERLAP_EPS) are fixed constants applied to the same float math on every run. That is deterministic, and a load reads the
  same poses.
- **New state.** `cabin_why13` is a String on the unit dict and `wait13` is a String on `uorder`, both inside saved dicts. Their round trip
  with type was NOT VERIFIED (targets T, U and V did not run). The test `test_b277_..._keeps_its_reason_on_the_unit...` does a save and load
  with an equal-hash check, but I did not run it.
- **Hash movement to expect in check 2.** `_note_lift_block` now also writes `order.wait13` for a trip carrier held in the cabin, and
  `OVERLAP_EPS` changes which steps of an overlapped carrier are refused. Either one can move the G13-on end hashes (practice13, s2_flowA)
  when such a state happens. It cannot move g12.

## Findings

1. **Harness, mine (not a game bug).** The first `setup` step of runall16.sh used `git archive <c> game` from inside `game/`
   (`fatal: pathspec 'game' did not match any files`). It is fixed in the script (`cd "$WT/.."`). That cost the run its time: copying a
   928 MB `.godot/imported` three times took about 15 minutes.
2. **Note, behaviour (not determinism).** `_step_blocker` (trips13.gd:1194) compares each tick's step against `_room_floor` of the
   carrier's *current* pose. With OVERLAP_EPS at 1e-4, an overlapped carrier can go up to 1e-4 tiles deeper on each tick. A path that stays
   nearly tangent to a hull could creep deeper over many ticks (about 0.1 tile in 1000 ticks; with 1e-6 it was about 0.001). Not tested.
3. **No new bug.** BUGS.md last id is B-283 (checked before writing). Nothing new is logged.

## NOT VERIFIED: commands to re-run (probe scripts kept, runnable on the next commit)

Scripts: RUN/tmp/revb16/runall16.sh, build16.sh, add16.gd, and probe16.gd (= revb15 probe15 + add16, 8 edits). For a new commit, edit the
`new:` hash in runall16.sh's setup line. `build16.sh` rebuilds probe16 when probe15 changes.
- Setup: `bash RUN/tmp/revb16/runall16.sh setup`
- Check 1: `bash RUN/tmp/revb16/runall16.sh hash5` (expects `HASH5 PASS (5/5)`)
- Check 2: `bash RUN/tmp/revb16/runall16.sh hash` (run 1 vs run 2; recorded 3cfce4d7 / fc8e7e78 / c92e530d / f743eceb / 260dfbaf)
- Check 3: `bash RUN/tmp/revb16/runall16.sh run` (25 targets A to Y; the new targets are T to Y, see add16.gd header; NEWKEY16 lines print
  `cabin_why13`, `wait13` and `target` with types)
- Check 4: `bash RUN/tmp/revb16/runall16.sh old` (7 saves from 9c3ebf765, plus d41_held, d41_noorder and d41_moveoff from d41b9496f via
  `--mode=save16`; the OLD16 lines show the carrier at the end)
- Check 5: `bash RUN/tmp/revb16/runall16.sh tests`
- Probe targets T to Y never ran, so whether each one reaches its state is unknown.
