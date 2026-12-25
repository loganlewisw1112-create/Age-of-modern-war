# S2 fix round 21: determinism and saves (85ee7c6af..6d55fc29e, B-284..B-296)

Reviewer: revb18 (Opus 5.5). I wrote none of this code. Stopped at the guard's 72% nudge: checks 4 and 5 did not run.
Clean copies (git archive, light, no `.godot/imported`; worktree `.godot/*.cfg` + `uid_cache.bin` copied in) in
`C:/Users/logan/AppData/Local/Temp/claude/s/709508116595/scratchpad/b18`: game = 6d55fc29e, o9c = 9c3ebf765, o789 = 789471bdb, o85 = 85ee7c6af.
Setup gave DLL_EQ for all four and WT_SIM_EQ_6d55. Scripts in RUN/tmp/revb18: runall18.sh (steps setup|parse|hash5|hash|run|old|tests),
build18.sh (probe18.gd = probe17.gd + add18.gd, reproduces probe18.gd byte for byte), add18.gd (new targets Z5..Z10). Parse: `PROBE PASS mode=run (0 targets`.

## Verdict: ACCEPT (conditional: checks 4 and 5 NOT VERIFIED)

Every check that ran passed and the code read found no determinism, save or replay hazard. Old-save loading (4) and the save/replay test
files (5) were not run; if either fails, this becomes REJECT.

## Checks

| Check | Result | Evidence |
|---|---|---|
| 1. hash5, G13 off | PASS: `HASH5 PASS (5/5)`, all seeds MATCH | RUN/evidence/s2/revb18-hash5.log |
| 2. Same-seed double run | PASS: run 1 = run 2 for all five. g12 3cfce4d7 (required), net13 fc8e7e78, practice13 c92e530d, s2_noorder f743eceb, s2_flowA 260dfbaf: none moved | RUN/evidence/s2/revb18-endhash.log |
| 3. Save, load, run on | PASS: 33 targets reached (A..V, Y, Z1..Z4, new Z5..Z10), all `s2_typed=SAME trip_typed=SAME whole_typed=SAME -> SAME 600 ticks (end_typed=SAME)`. W, X NOT REACHED by design (pre-B-278 fixture, as in revb17). `PROBE FAIL (35 targets, 2 fail)` counts only W and X. 2 SCRIPT ERRORs are the known revb16 harness error on target A (`_newkey16`) | RUN/evidence/s2/revb18-saveload.log (Z5..Z10 first tried alone: revb18-saveload-Z5,Z6,Z7,Z8,Z9,Z10.log, revb18-saveload-Z8.log) |
| 3a. Z5 PARK_WHY / retry_parks | SAME. Vehicle 909997 waiting, `park_why13="Waiting: no free bay on B1."`, saved at t11; +2 the carrier is sent to another floor so the retry runs after the load | `TARGET Z5`, `Z18 Z5` |
| 3b. Z6 way13 / make_landing_way | SAME. Leviathan with order `way13: true, wait13 "Making way: the MB-12 Atlas needs the lift landing."`, Atlas held in the cabin (ticks 0), saved t149; trip ended in the run | `TARGET Z6` |
| 3c. Z7 non-carrier rider held | SAME. IFV in the cabin at a covered landing (`wait13 ... covers the lift landing`), saved t264; +2 the carrier drives to bay 2 | `TARGET Z7` |
| 3d. Z8 overlap13 ratchet mid-escape | SAME. Start depth -0.80, ratchet raised to -0.5168, pose -0.466, saved t4 mid-escape; live and loaded `[int:48=float]` | `TARGET Z8`, `Z17 Z8` |
| 3e. Z9 full Workshop, B-294 gate | SAME. Network13 on, vehicle hp 225/450 driving to repair bay (10.4,3.0), saved t8 | `TARGET Z9` |
| 3f. Z10 passenger kept by _unboard | SAME. `_unboard` returned false with a blocker on the free bay; passenger 48 still aboard, no PARK_WHY left on it, pose restored (8.5,2.6); +2 the blocker is sent to another floor | `TARGET Z10` |
| 4. Old saves (9c3ebf765, 789471bdb, 85ee7c6af) | NOT VERIFIED (not run) | - |
| 5. Save/replay tests (6 files) | NOT VERIFIED (not run) | - |
| 6. Code read | Done: no hazard found (below) | this file |

## Code read (`git diff 85ee7c6af 6d55fc29e -- game/sim` + under_floor_view.gd)

- **G13 off.** prune_overlaps / retry_parks (Floor11.tick), clear_landing / make_landing_way (_tick_transfer, `net13`), and the B-294 gate
  (`sys_state.has("network13")`) are all gated. `_aboard`/`_leaving` return [] with no world or no network13. Checks 1 and 2 agree.
- **Iteration.** `_aboard` walks `_sorted(bunkers)`, `_leaving` `_sorted(trips)`, prune_overlaps `_sorted(start)`; everything else walks arrays
  (floors, vehicles, unit_ids, LANDING_SPOTS, bay points). No Dictionary order reaches sim state. No random, `Time.` or `OS.`.
- **New saved state.** `park_why13` (unit), `way13` + `wait13` (order), `overlap13` ratchet values, `understrike_transfer.total`: all on saved
  dicts (var_to_bytes); Z5..Z10 round-trip them.
- **Mutation inside queries.** `_park_spot` now writes/erases PARK_WHY; `_deep_floor` writes the ratchet on every call (idempotent for one pose).
  All callers are sim (trips13, links13 `_send_home`, fullfloor13); a grep of presentation and tools found no caller of `_park_spot`,
  `_spot_clear`, `_deep_floor`, `_step_blocker`, `_hulls`, `_still` or `_unboard`. Same calls live and after load.
- **Floats.** `distance_to < 0.01`, AT_SPOT, OVERLAP_EPS, `_box_gap < 0` on saved floats: deterministic.
- **View (under_floor_view.gd).** `_update_transfer_cabin`, `_cabin_riders`, `_lift_words`, `_label_clear`, `label_hits_vehicle` only read
  entrance state and write view fields (`_cabin`, labels). Cabin selection writes no sim state outside the command path.

## Findings

1. **No determinism bug.** No BUGS.md row added (next free id is B-297).
2. **Note, behaviour (not determinism, not tested).** `_way_spot` (make_landing_way) calls `_park_spot` on a candidate vehicle only to try its
   spot, and `_park_spot` sets PARK_WHY on it when that spot is covered. A vehicle only considered for making way (and then not moved, or moved
   to a bay instead) keeps PARK_WHY, so `retry_parks` later drives it to its G12 spot by itself and its card says "Waiting: no free bay".
   Deterministic (saved), but worth a look by the owner of B-288/dbg36.
3. **Harness.** Same 2 SCRIPT ERRORs on target A as revb17 (`_newkey16`); W and X unreachable by B-278 design.

## NOT VERIFIED (exact commands; scratch copies kept for these)

- Check 4: `bash RUN/tmp/revb18/runall18.sh old` (saves from o9c via probe14 `--mode=save`, o789 and o85 via probe16 `--mode=save16` into
  b18/saves and b18/saves85, then probe18 `--mode=old` on game; expect `PROBE PASS mode=old (13 targets, 0 fail)` and `resave_typed=SAME`).
  Logs: revb18-oldsaves.log, -oldsaves-save9c.log, -save789.log, -save85.log.
- Check 5: `bash RUN/tmp/revb18/runall18.sh tests` (expect `TESTS OK`, log revb18-saves-tests.log).
- Afterwards delete scratchpad/b18 after a reparse-point check (`fsutil reparsepoint query` on each dir); I did not delete it, as the two steps need it.
